import 'package:flutter/material.dart';
import 'data.dart';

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
  store.update(() => store.saved.insert(0, {'title': title.trim(), 'testament': testament, 'text': text}));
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
          if (mine.isEmpty) const ListTile(title: Text('Save an AI search result to see it here.')),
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
  bool editing = false;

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
      body: ListView(
          padding: const EdgeInsets.all(16),
          children: editing
              ? [
                  TextFormField(initialValue: widget.item['title'], decoration: const InputDecoration(labelText: 'Title'), onChanged: (v) => change('title', v)),
                  const SizedBox(height: 12),
                  TextFormField(initialValue: widget.item['text'], minLines: 10, maxLines: null, decoration: const InputDecoration(border: OutlineInputBorder()), onChanged: (v) => change('text', v)),
                ]
              : [
                  Text(widget.item['title']!, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  SelectableText(widget.item['text']!, style: TextStyle(fontSize: store.size - 1, height: 1.5)),
                ]));
}
