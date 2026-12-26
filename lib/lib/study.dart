import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

Future<void> addToCollection(BuildContext context, List<Ref> refs) async {
  final keys = [for (final r in refs) r.key];
  var typed = '';
  final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
            title: const Text('Add to collection'),
            content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final n in store.collections.keys)
                ListTile(title: Text(n), onTap: () => Navigator.pop(d, n)),
              TextField(
                  decoration: const InputDecoration(labelText: 'New collection name'),
                  onChanged: (t) => typed = t),
            ])),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(d, typed), child: const Text('Create')),
            ],
          ));
  if (name == null || name.trim().isEmpty) return;
  store.update(() => store.collections[name.trim()] =
      {...?store.collections[name.trim()], ...keys}.toList());
}

class Library extends StatelessWidget {
  const Library({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final saved = {...store.marks, ...store.highlights.keys, ...store.notes.keys};
        return ListView(children: [
          for (final e in store.collections.entries)
            ExpansionTile(
                leading: const Icon(Icons.folder),
                title: Text('${e.key} (${e.value.length})'),
                children: [
                  for (final k in e.value) verseTile(context, Ref.parse(k)),
                  TextButton(
                      onPressed: () => store.update(() => store.collections.remove(e.key)),
                      child: const Text('Delete collection')),
                ]),
          ExpansionTile(leading: const Icon(Icons.history), title: const Text('Reading history'), children: [
            for (final k in store.history)
              ListTile(
                  title: Text('${store.books[Ref.parse(k).b].name} ${Ref.parse(k).c + 1}'),
                  onTap: () => open(context, Ref.parse(k))),
          ]),
          ExpansionTile(
              leading: const Icon(Icons.bookmark),
              initiallyExpanded: true,
              title: const Text('Saved verses'),
              children: [
                if (saved.isEmpty) const ListTile(title: Text('Tap a verse while reading to save it.')),
                for (final k in saved) verseTile(context, Ref.parse(k)),
              ]),
        ]);
      });
}
