import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'ai.dart';
import 'saved.dart';

// Edit this to match what your church believes.
const viewpoint = 'Comment from the Absolute Predestinarian ("Absolute") Primitive Baptist position: '
    'God sovereignly predestinated all things, without being the author of sin; unconditional election; '
    'particular redemption; salvation wholly by grace, with regeneration by the direct work of the Holy Spirit, '
    'not through human means or decision; the preservation of all the elect; Scripture as the only rule of faith and practice. '
    'Do not present conditional time salvation or Arminian readings as this position.';

String commentaryPrompt(Ref r, String question) => [
      viewpoint,
      'Explain ${store.title(r)} (KJV): "${store.books[r.b].chapters[r.c][r.v]}"',
      'Cover the context, the key words, and related Scriptures with references.',
      if (question.trim().isNotEmpty) 'Also answer: ${question.trim()}',
      'Separate what the verse says from interpretation. Note where Primitive Baptists or other Christians read it differently. '
          'Do not invent quotations from elders or books.',
    ].join('\n\n');

Future<void> askCommentary(BuildContext context, Ref r) async {
  var question = '';
  await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
            title: Text('Commentary: ${store.title(r)}'),
            content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Send this to an AI app (needs internet). AI can be wrong, so test every answer by Scripture.'),
              TextField(decoration: const InputDecoration(labelText: 'Your question (optional)'), onChanged: (t) => question = t),
            ])),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
              TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: commentaryPrompt(r, question)));
                    Navigator.pop(d);
                  },
                  child: const Text('Copy')),
              TextButton(
                  onPressed: () {
                    Navigator.pop(d);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => AiPage(start: 'Explain ${store.books[r.b].name} ${r.c + 1}:${r.v + 1} (KJV). $question')));
                  },
                  child: const Text('Ask here')),
              TextButton(
                  onPressed: () {
                    Share.share(commentaryPrompt(r, question));
                    Navigator.pop(d);
                  },
                  child: const Text('Send to AI')),
            ],
          ));
}

/// Built-in offline commentary for one chapter, verse by verse.
class CommentaryPage extends StatelessWidget {
  const CommentaryPage(this.b, this.c, {super.key});
  final int b, c;
  @override
  Widget build(BuildContext context) {
    final notes = store.commentary['$b.$c']!;
    return Scaffold(
        appBar: AppBar(title: Text('${store.books[b].name} ${c + 1} commentary')),
        body: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return const Text('AI-drafted from an Absolute Primitive Baptist viewpoint. Not reviewed by an elder; test it by Scripture.');
              }
              final r = Ref(b, c, i - 1);
              return Card(
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('${store.title(r)}  ${store.books[r.b].chapters[r.c][r.v]}', style: TextStyle(fontSize: store.size - 2, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(notes[i - 1], style: TextStyle(fontSize: store.size - 2, height: 1.5)),
                      ])));
            }));
  }
}

/// Every book of one Testament, with built-in or AI commentary by chapter.
class TestamentCommentary extends StatelessWidget {
  const TestamentCommentary({super.key, required this.old});
  final bool old;
  @override
  Widget build(BuildContext context) {
    void go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    return Scaffold(
        appBar: AppBar(title: Text(old ? 'Old Testament Commentary' : 'New Testament Commentary', style: const TextStyle(fontSize: 18))),
        body: ListView(children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('A book icon marks a chapter with offline commentary (AI-drafted, not reviewed by an elder). Other chapters ask the AI, which needs internet.')),
          SavedList(testament: old ? 'old' : 'new'),
          for (var b = old ? 0 : 39; b < (old ? 39 : 66); b++)
            ExpansionTile(title: Text(store.books[b].name), children: [
              Wrap(children: [
                for (var c = 0; c < store.books[b].chapters.length; c++)
                  store.commentary.containsKey('$b.$c')
                      ? TextButton.icon(icon: const Icon(Icons.menu_book, size: 16), label: Text('${c + 1}'), onPressed: () => go(CommentaryPage(b, c)))
                      : TextButton(onPressed: () => go(AiPage(start: 'Give a verse-by-verse commentary on ${store.books[b].name} ${c + 1} (KJV).')), child: Text('${c + 1}')),
              ])
            ]),
        ]));
  }
}
