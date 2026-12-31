import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'plans.dart';
import 'prayer.dart';
import 'learn.dart';
import 'audio.dart';
import 'backup.dart';
import 'commentary.dart';
import 'saved.dart';
import 'devotion.dart';
import 'sermon_ai.dart';
import 'study.dart';

void open(BuildContext c, Ref r) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => Reader(r)));

Widget verseTile(BuildContext c, Ref r) => ListTile(
      title: Text(store.title(r)),
      subtitle: Text([store.text(r), if (store.notes[r.key] != null) 'Note: ${store.notes[r.key]}'].join('\n')),
      onTap: () => open(c, r),
    );

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pages = [
          ListView(padding: const EdgeInsets.all(12), children: [
            Card(child: Column(children: [
              const Padding(padding: EdgeInsets.only(top: 12), child: Text('Verse of the Day')),
              verseTile(context, store.verseOfDay()),
              TextButton.icon(icon: const Icon(Icons.wb_sunny), label: const Text('Today’s devotional'), onPressed: () => go(context, Devotion(store.verseOfDay()))),
            ])),
            Card(child: ListTile(
              leading: const Icon(Icons.local_fire_department),
              title: Text('Reading streak: ${store.streak()} ${store.streak() == 1 ? 'day' : 'days'}'),
              subtitle: const Text('Tick a reading plan day to keep it going'),
              onTap: () => setState(() => tab = 2),
            )),
            if (store.listen != null)
              Card(child: ListTile(
                leading: const Icon(Icons.headphones),
                title: const Text('Continue listening'),
                subtitle: Text(store.title(store.listen!)),
                onTap: () => go(context, Listen(store.listen!)),
              )),
            Card(child: ListTile(
              leading: const Icon(Icons.auto_stories),
              title: const Text('Continue reading'),
              subtitle: Text('${store.books[store.last.b].name} ${store.last.c + 1}'),
              onTap: () => open(context, store.last),
            )),
          ]),
          ListView(children: [
            for (var b = 0; b < 66; b++) ...[
              if (b == 0 || b == 39)
                ListTile(title: Text(b == 0 ? 'Old Testament' : 'New Testament', style: Theme.of(context).textTheme.titleLarge)),
              ExpansionTile(title: Text(store.books[b].name), children: [
                Wrap(children: [
                  for (var c = 0; c < store.books[b].chapters.length; c++)
                    TextButton(onPressed: () => open(context, Ref(b, c, 0)), child: Text('${c + 1}')),
                ])
              ]),
            ]
          ]),
          const Plans(),
          const PrayerTab(),
          const StudyTab(),
          const Library(),
        ];
        return Scaffold(
          appBar: AppBar(title: const Text('Holy Bible'), actions: [
            const VersionButton(),
            IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Search')), body: const Search())))),
            IconButton(
                tooltip: 'Backup and restore',
                icon: const Icon(Icons.settings_backup_restore),
                onPressed: () => go(context, const BackupPage())),
            IconButton(
                tooltip: 'Light or dark',
                icon: const Icon(Icons.brightness_6),
                onPressed: () => store.update(() => store.dark = !store.dark)),
          ]),
          body: pages[tab],
          bottomNavigationBar: NavigationBar(
            labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.menu_book), label: 'Bible'),
              NavigationDestination(icon: Icon(Icons.event_note), label: 'Plans'),
              NavigationDestination(icon: Icon(Icons.favorite), label: 'Prayer'),
              NavigationDestination(icon: Icon(Icons.school), label: 'Study'),
              NavigationDestination(icon: Icon(Icons.bookmark), label: 'My Library'),
            ],
          ),
        );
      });
}

class Search extends StatefulWidget {
  const Search({super.key});
  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  List<Ref> hits = [];
  String note = 'Type a word, or a reference such as John 3:16';

  void run(String input) {
    final q = input.trim().toLowerCase().replaceAll('’', "'");
    final found = <Ref>[];
    final m = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$').firstMatch(q);
    if (m != null) {
      var b = store.books.indexWhere((x) => x.name.toLowerCase() == m[1]);
      if (b < 0) b = store.books.indexWhere((x) => x.name.toLowerCase().startsWith(m[1]!));
      final c = int.parse(m[2]!) - 1, v = int.parse(m[3] ?? '1') - 1;
      if (b >= 0 && c >= 0 && c < store.books[b].chapters.length && v >= 0 && v < store.books[b].chapters[c].length) {
        found.add(Ref(b, c, v));
      }
    }
    if (found.isEmpty && q.length > 2) {
      for (var b = 0; b < 66; b++) {
        final ch = store.books[b].chapters;
        for (var c = 0; c < ch.length; c++) {
          for (var v = 0; v < ch[c].length; v++) {
            if (store.plain[b][c][v].contains(q)) found.add(Ref(b, c, v));
          }
        }
      }
    }
    setState(() {
      hits = found.take(200).toList();
      note = '${found.length} found${found.length > 200 ? ', showing the first 200' : ''}';
    });
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(onSubmitted: run, textInputAction: TextInputAction.search, decoration: const InputDecoration(labelText: 'Search', border: OutlineInputBorder()))),
        Text(note),
        Expanded(child: ListView.builder(itemCount: hits.length, itemBuilder: (c, i) => verseTile(c, hits[i]))),
      ]);
}

class Reader extends StatefulWidget {
  const Reader(this.start, {super.key});
  final Ref start;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  late int b = widget.start.b, c = widget.start.c;
  late int target = widget.start.v;
  final targetKey = GlobalKey();
  final selected = <int>{};

  void toggle(int v) => setState(() => selected.contains(v) ? selected.remove(v) : selected.add(v));

  List<Ref> get picked => [for (final v in selected.toList()..sort()) Ref(b, c, v)];

  String get passage => [for (final r in picked) '${store.title(r)} ${store.text(r)}', '(${store.label})'].join('\n');

  void sermon(List<Ref> refs) {
    final book = store.books[b].name;
    final numbers = [for (final r in refs) r.v + 1];
    final name = refs.length == store.books[b].chapters[c].length ? '$book ${c + 1}' : '$book ${c + 1}:${numbers.join(', ')}';
    go(context, SermonCreator(refs, name: name));
  }

  Widget selectionBar() {
    Widget button(IconData i, String tip, VoidCallback f) => IconButton(tooltip: tip, icon: Icon(i), onPressed: f);
    return BottomAppBar(
        padding: EdgeInsets.zero,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      button(Icons.close, 'Cancel', () => setState(selected.clear)),
      Text('${selected.length}'),
      button(Icons.copy, 'Copy', () => Clipboard.setData(ClipboardData(text: passage))),
      button(Icons.share, 'Share', () => Share.share(passage)),
      button(Icons.bookmark_add, 'Bookmark', () => store.update(() => store.marks.addAll(picked.map((r) => r.key)))),
      button(Icons.highlight, 'Highlight', () => store.update(() {
            for (final r in picked) {
              store.highlights[r.key] = Colors.amber.value;
            }
          })),
      button(Icons.record_voice_over, 'Create sermon', () => sermon(picked)),
      button(Icons.playlist_add, 'Add to collection', () => addToCollection(context, picked)),
    ]));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      store.visit(Ref(b, c, target));
      final t = targetKey.currentContext;
      if (t != null && target > 0) Scrollable.ensureVisible(t);
    });
  }

  void move(int step) {
    var nb = b, nc = c + step;
    if (nc < 0) {
      if (b == 0) return;
      nb--;
      nc = store.books[nb].chapters.length - 1;
    } else if (nc >= store.books[b].chapters.length) {
      if (b == 65) return;
      nb++;
      nc = 0;
    }
    setState(() {
      b = nb;
      c = nc;
      target = 0;
      selected.clear();
    });
    store.visit(Ref(b, c, 0));
  }

  void actions(Ref r) {
    final full = '"${store.text(r)}" ${store.title(r)} (${store.label})';
    showModalBottomSheet(
        context: context,
        builder: (sheet) {
          Widget item(IconData i, String label, VoidCallback f) => ListTile(
              leading: Icon(i),
              title: Text(label),
              onTap: () {
                Navigator.pop(sheet);
                f();
              });
          return SafeArea(
              child: SingleChildScrollView(
                  child: Column(children: [
            item(Icons.bookmark, store.marks.contains(r.key) ? 'Remove bookmark' : 'Bookmark',
                () => store.update(() => store.marks.contains(r.key) ? store.marks.remove(r.key) : store.marks.add(r.key))),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final color in [Colors.amber, Colors.green, Colors.blue, Colors.pink])
                IconButton(
                    icon: Icon(Icons.circle, color: color),
                    onPressed: () {
                      Navigator.pop(sheet);
                      store.update(() => store.highlights[r.key] = color.value);
                    }),
              IconButton(
                  icon: const Icon(Icons.format_color_reset),
                  onPressed: () {
                    Navigator.pop(sheet);
                    store.update(() => store.highlights.remove(r.key));
                  }),
            ]),
            item(Icons.playlist_add, 'Add to collection', () => addToCollection(context, [r])),
            item(Icons.auto_awesome, 'AI commentary', () => askCommentary(context, r)),
            item(Icons.record_voice_over, 'Create sermon', () => sermon([r])),
            item(Icons.edit_note, 'Note', () => editNote(r)),
            item(Icons.copy, 'Copy', () => Clipboard.setData(ClipboardData(text: full))),
            item(Icons.share, 'Share', () => Share.share(full)),
          ])));
        });
  }

  Future<void> editNote(Ref r) async {
    final field = TextEditingController(text: store.notes[r.key]);
    final value = await showDialog<String>(
        context: context,
        builder: (d) => AlertDialog(
              title: Text(store.title(r)),
              content: TextField(controller: field, maxLines: 5, autofocus: true),
              actions: [
                TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(d, field.text), child: const Text('Save')),
              ],
            ));
    if (value == null) return;
    store.update(() => value.trim().isEmpty ? store.notes.remove(r.key) : store.notes[r.key] = value);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final verses = store.chapter(b, c);
        return Scaffold(
          appBar: AppBar(title: Text('${store.books[b].name} ${c + 1}'), actions: [
            if (store.commentary.containsKey('$b.$c'))
              IconButton(tooltip: 'Commentary', icon: const Icon(Icons.comment), onPressed: () => go(context, CommentaryPage(b, c))),
            const VersionButton(),
            IconButton(tooltip: 'Listen', icon: const Icon(Icons.headphones), onPressed: () => go(context, Listen(Ref(b, c, 0)))),
            IconButton(tooltip: 'Smaller text', icon: const Icon(Icons.text_decrease), onPressed: () => store.update(() => store.size = (store.size - 2).clamp(15, 35).toDouble())),
            IconButton(tooltip: 'Larger text', icon: const Icon(Icons.text_increase), onPressed: () => store.update(() => store.size = (store.size + 2).clamp(15, 35).toDouble())),
          ]),
          body: SingleChildScrollView(
              key: ValueKey('$b.$c'),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ChapterSaved(b, c),
                OutlinedButton.icon(
                    icon: const Icon(Icons.record_voice_over),
                    label: const Text('Create sermon from this chapter'),
                    onPressed: () => sermon([for (var v = 0; v < verses.length; v++) Ref(b, c, v)])),
                for (var v = 0; v < verses.length; v++)
                  InkWell(
                    key: v == target ? targetKey : null,
                    onTap: () => selected.isEmpty ? actions(Ref(b, c, v)) : toggle(v),
                    onLongPress: () => toggle(v),
                    child: Container(
                      color: selected.contains(v) ? Theme.of(context).colorScheme.primaryContainer : store.highlights['$b.$c.$v'] == null ? null : Color(store.highlights['$b.$c.$v']!).withAlpha(70),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('${v + 1}  ${verses[v]}${store.marks.contains('$b.$c.$v') ? '  🔖' : ''}', style: TextStyle(fontSize: store.size, height: 1.5, fontFamily: 'serif')),
                        if (store.notes['$b.$c.$v'] != null)
                          InkWell(
                              onTap: () => editNote(Ref(b, c, v)),
                              child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text('✎ ${store.notes['$b.$c.$v']}', style: TextStyle(fontSize: store.size - 3, fontStyle: FontStyle.italic)))),
                      ]),
                    ),
                  ),
              ])),
          bottomNavigationBar: selected.isNotEmpty ? selectionBar() : BottomAppBar(
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: () => move(-1), child: const Text('‹ Previous')),
            TextButton(onPressed: () => move(1), child: const Text('Next ›')),
          ])),
        );
      });
}

class VersionButton extends StatelessWidget {
  const VersionButton({super.key});
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
      tooltip: 'Bible version',
      icon: const Icon(Icons.translate),
      initialValue: store.version,
      onSelected: store.setVersion,
      itemBuilder: (_) => const [
            PopupMenuItem(value: 'kjv', child: Text('English (KJV)')),
            PopupMenuItem(value: 'tl', child: Text('Tagalog (1905)')),
            PopupMenuItem(value: 'ilo', child: Text('Ilocano (© Door43, CC BY-SA 4.0)')),
          ]);
}
