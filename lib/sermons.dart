import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'docx.dart';
import 'sermon_ai.dart';
import 'screens.dart';

/// Finds "John 3:16" or "John 3"; null if there is no such place.
Ref? findPassage(String input) {
  final m = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?').firstMatch(input.trim().toLowerCase());
  if (m == null) return null;
  var b = store.books.indexWhere((x) => x.name.toLowerCase() == m[1]);
  if (b < 0) b = store.books.indexWhere((x) => x.name.toLowerCase().startsWith(m[1]!));
  final c = int.parse(m[2]!) - 1, v = int.parse(m[3] ?? '1') - 1;
  if (b < 0 || c < 0 || c >= store.books[b].chapters.length) return null;
  if (v < 0 || v >= store.books[b].chapters[c].length) return null;
  return Ref(b, c, v);
}

const categories = ['Expository Sermon', 'Topical Sermon', 'Series Sermon'];

class SermonList extends StatelessWidget {
  const SermonList({super.key});

  void edit(BuildContext context, Map<String, String> s) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => SermonEditor(s)));

  Future<void> upload(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await openFile(acceptedTypeGroups: const [
        XTypeGroup(label: 'Word', extensions: ['docx'], mimeTypes: ['application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
      ]);
      if (file == null) return;
      if (await file.length() > 20 * 1024 * 1024) {
        messenger.showSnackBar(const SnackBar(content: Text('That file is over 20 MB. Remove its pictures and try again.')));
        return;
      }
      final notes = docxText(await file.readAsBytes());
      if (notes.isEmpty || notes.length > 200000) {
        messenger.showSnackBar(SnackBar(content: Text(notes.isEmpty ? 'No text was found in that file.' : 'That document is too long for one sermon.')));
        return;
      }
      final sermon = {
        'title': file.name.replaceAll(RegExp(r'\.docx$', caseSensitive: false), ''),
        'speaker': '',
        'date': DateTime.now().toString().substring(0, 10),
        'passage': '',
        'notes': notes,
      };
      store.update(() => store.sermons.insert(0, sermon));
      if (context.mounted) edit(context, sermon);
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not read that file. Please choose a .docx Word document.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Sermon notebook'), actions: [
        TextButton.icon(icon: const Icon(Icons.upload_file), label: const Text('Upload Word'), onPressed: () => upload(context)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New sermon'),
          onPressed: () => edit(context, {
                'title': '',
                'speaker': '',
                'date': DateTime.now().toString().substring(0, 10),
                'passage': '',
                'notes': '',
              })),
      body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => store.sermons.isEmpty
              ? const Center(child: Text('No sermon notes yet.'))
              : ListView(padding: const EdgeInsets.only(bottom: 90), children: [
                  for (final group in [...categories, ''])
                    ExpansionTile(
                        key: PageStorageKey('cat$group'),
                        initiallyExpanded: true,
                        title: Text('${group.isEmpty ? 'Uncategorized' : group} (${store.sermons.where((s) => (s['category'] ?? '') == group).length})'),
                        children: [
                  for (final s in store.sermons.where((s) => (s['category'] ?? '') == group))
                    ListTile(
                        title: Text(s['title']!.isEmpty ? 'Untitled sermon' : s['title']!),
                        subtitle: Text([s['date'], s['speaker'], s['passage']].where((x) => x!.isNotEmpty).join(' · ')),
                        onTap: () => edit(context, s)),
                        ]),
                ])));
}

class SermonEditor extends StatelessWidget {
  const SermonEditor(this.sermon, {super.key});
  final Map<String, String> sermon;

  /// Saves as you type, so a phone call or closing the app loses nothing.
  void change(String field, String value) => store.update(() {
        sermon[field] = value;
        if (!store.sermons.contains(sermon)) store.sermons.insert(0, sermon);
      });

  Widget input(String key, String label, {int lines = 1}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
          initialValue: sermon[key],
          minLines: lines,
          maxLines: lines == 1 ? 1 : null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), alignLabelWithHint: true),
          onChanged: (v) => change(key, v)));

  Future<void> delete(BuildContext context) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(title: const Text('Delete this sermon?'), actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
              TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
            ]));
    if (yes != true || !context.mounted) return;
    store.update(() => store.sermons.remove(sermon));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Sermon notes'), actions: [
        IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share),
            onPressed: () => Share.share('${sermon['title']}\n${sermon['speaker']} ${sermon['date']}\n${sermon['passage']}\n\n${sermon['notes']}')),
        IconButton(
            tooltip: 'Share as Word file',
            icon: const Icon(Icons.description),
            onPressed: () => shareWord(sermon['title']!.isEmpty ? 'Sermon' : sermon['title']!, '${sermon['title']}\n${sermon['speaker']} ${sermon['date']}\n${sermon['passage']}\n\n${sermon['notes']}')),
        IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => delete(context)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        input('title', 'Title'),
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DropdownButtonFormField<String>(
                value: categories.contains(sermon['category']) ? sermon['category'] : null,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (c) => change('category', c!))),
        input('speaker', 'Preacher'),
        input('date', 'Date'),
        input('passage', 'Bible passage, e.g. John 3:16'),
        TextButton.icon(
            icon: const Icon(Icons.menu_book),
            label: const Text('Open passage'),
            onPressed: () {
              final r = findPassage(sermon['passage']!);
              if (r == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a passage such as John 3:16')));
              } else {
                open(context, r);
              }
            }),
        input('notes', 'Notes', lines: 10),
      ]));
}
