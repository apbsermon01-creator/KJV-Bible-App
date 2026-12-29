import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'commentary.dart';
import 'data.dart';
import 'gemini.dart';

/// Asks for a title and Testament, then keeps an AI result on the phone.
Future<void> saveCommentary(BuildContext context, String question, String text) async {
  // Guess the Testament from the longest book name in the question.
  var book = -1;
  for (var b = 0; b < store.books.length; b++) {
    final name = store.books[b].name;
    if (question.toLowerCase().contains(name.toLowerCase()) && (book < 0 || name.length > store.books[book].name.length)) book = b;
  }
  var testament = book >= 39 ? 'new' : 'old';
  var title = question.trim();
  final yes = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
          builder: (d, set) => AlertDialog(
                title: const Text('Save to commentary'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(initialValue: title, maxLines: 2, decoration: const InputDecoration(labelText: 'Title'), onChanged: (t) => title = t),
                  for (final t in const ['old', 'new'])
                    ListTile(
                        leading: Icon(testament == t ? Icons.radio_button_checked : Icons.radio_button_off),
                        title: Text(t == 'old' ? 'Old Testament' : 'New Testament'),
                        onTap: () => set(() => testament = t)),
                ])),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                  TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
                ],
              )));
  if (yes != true) return;
  store.update(() => store.saved.insert(0, {'title': title.trim(), 'testament': testament, 'text': text, 'chapter': chapterIn('$title\n$question')}));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved. Find it in Study, under that Testament’s commentary.')));
  }
}

/// The saved results for one Testament.
class SavedList extends StatelessWidget {
  const SavedList({super.key, required this.testament});
  final String testament;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final mine = store.saved.where((s) => s['testament'] == testament).toList();
        return ExpansionTile(leading: const Icon(Icons.offline_pin), title: Text('My saved commentary (${mine.length})'), children: [
          if (mine.isEmpty) const ListTile(title: Text('Save an APB search result to see it here.')),
          for (final s in mine)
            ListTile(
                title: Text(s['title']!.isEmpty ? 'Untitled' : s['title']!),
                subtitle: Text(s['text']!, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SavedPage(s)))),
        ]);
      });
}

class SavedPage extends StatefulWidget {
  const SavedPage(this.item, {super.key});
  final Map<String, String> item;
  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  bool editing = false, busy = false;

  /// Asks for the next part and adds it to this saved entry.
  Future<void> carryOn() async {
    final messenger = ScaffoldMessenger.of(context);
    final key = (await SharedPreferences.getInstance()).getString('geminiKey') ?? '';
    if (key.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Enter your Gemini API key in APB Bible Search first.')));
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    final text = widget.item['text']!;
    final tail = text.length > 3000 ? text.substring(text.length - 3000) : text;
    final next = await askAi(key, studySystem,
        '${widget.item['title']}\n\nCONTINUE. The previous part ended as below. Go on from the next verse without repeating. If everything is finished, say so.\n\n$tail');
    // Keep the new part even if this screen was closed while waiting.
    final failed = next.contains('(Error ') || next.length < 200;
    if (!failed) store.update(() => widget.item['text'] = '${widget.item['text']}\n\n$next');
    if (!mounted) return;
    setState(() => busy = false);
    if (failed) messenger.showSnackBar(SnackBar(content: Text(next)));
  }

  /// Saves as you type.
  void change(String key, String value) => store.update(() => widget.item[key] = value);

  Future<void> delete() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(title: const Text('Delete this commentary?'), actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
              TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
            ]));
    if (yes != true || !mounted) return;
    store.update(() => store.saved.remove(widget.item));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(editing ? 'Editing' : 'Saved commentary'), actions: [
        IconButton(tooltip: editing ? 'Done' : 'Edit', icon: Icon(editing ? Icons.check : Icons.edit), onPressed: () => setState(() => editing = !editing)),
        IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: delete),
      ]),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + MediaQuery.of(context).viewPadding.bottom),
          children: editing
              ? [
                  TextFormField(initialValue: widget.item['title'], decoration: const InputDecoration(labelText: 'Title'), onChanged: (v) => change('title', v)),
                  TextFormField(
                      decoration: const InputDecoration(labelText: 'Show in chapter, e.g. John 3'),
                      onChanged: (v) {
                        final at = chapterIn(v);
                        if (at.isNotEmpty) change('chapter', at);
                      }),
                  const SizedBox(height: 12),
                  TextFormField(initialValue: widget.item['text'], minLines: 10, maxLines: null, decoration: const InputDecoration(border: OutlineInputBorder()), onChanged: (v) => change('text', v)),
                ]
              : [
                  Text(widget.item['title']!, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  SelectableText(widget.item['text']!, style: TextStyle(fontSize: store.size - 1, height: 1.5)),
                  const SizedBox(height: 16),
                  if (busy)
                    const Center(child: CircularProgressIndicator())
                  else
                    FilledButton.icon(onPressed: carryOn, icon: const Icon(Icons.play_arrow), label: const Text('CONTINUE')),
                ]));
}

/// "b.c" for the first book-and-chapter named in the text, or ''.
String chapterIn(String text) {
  final low = text.toLowerCase();
  var found = '';
  var longest = 0;
  for (var b = 0; b < store.books.length; b++) {
    final name = store.books[b].name.toLowerCase();
    final m = RegExp('\\b${RegExp.escape(name)}\\s+(\\d+)').firstMatch(low);
    if (m == null || name.length <= longest) continue;
    final c = int.parse(m[1]!) - 1;
    if (c < 0 || c >= store.books[b].chapters.length) continue;
    found = '$b.$c';
    longest = name.length;
  }
  return found;
}

/// Saved commentary for the chapter being read.
class ChapterSaved extends StatelessWidget {
  const ChapterSaved(this.b, this.c, {super.key});
  final int b, c;
  @override
  Widget build(BuildContext context) {
    final mine = store.saved.where((s) => (s['chapter'] ?? chapterIn(s['title']!)) == '$b.$c').toList();
    if (mine.isEmpty) return const SizedBox.shrink();
    return Card(
        child: ExpansionTile(leading: const Icon(Icons.offline_pin), title: Text('Saved commentary (${mine.length})'), children: [
      for (final s in mine)
        ListTile(
            title: Text(s['title']!.isEmpty ? 'Untitled' : s['title']!),
            trailing: const Icon(Icons.edit),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SavedPage(s)))),
    ]));
  }
}

/// A built-in verse comment that the reader can change, and put back.
class VerseComment extends StatelessWidget {
  const VerseComment(this.verse, this.original, {super.key});
  final Ref verse;
  final String original;

  Future<void> edit(BuildContext context) async {
    var text = store.edits[verse.key] ?? original;
    final result = await showDialog<String>(
        context: context,
        builder: (d) => AlertDialog(
              title: Text(store.title(verse)),
              content: TextFormField(initialValue: text, minLines: 4, maxLines: 10, onChanged: (t) => text = t),
              actions: [
                TextButton(onPressed: () => Navigator.pop(d, original), child: const Text('Restore original')),
                TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(d, text), child: const Text('Save')),
              ],
            ));
    if (result == null) return;
    store.update(() => result == original || result.trim().isEmpty ? store.edits.remove(verse.key) : store.edits[verse.key] = result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(store.edits[verse.key] ?? original, style: TextStyle(fontSize: store.size - 2, height: 1.5)),
            Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(icon: const Icon(Icons.edit, size: 18), label: Text(store.edits.containsKey(verse.key) ? 'Edit (changed by you)' : 'Edit'), onPressed: () => edit(context))),
          ]));
}

List<Map<String, String>> savedFor(int b, int c) =>
    store.saved.where((s) => (s['chapter'] ?? chapterIn(s['title']!)) == '$b.$c').toList();
