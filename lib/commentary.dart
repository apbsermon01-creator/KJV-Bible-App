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

/// Instructions for every AI commentary request.
const studySystem = '''
Act as an experienced, conservative, Bible-believing Absolute Primitive Baptist theologian, Bible expositor and teacher. Prepare a COMPLETE, DEEP, DOCTRINALLY SOUND, VERSE-BY-VERSE BIBLE COMMENTARY for an Absolute Primitive Baptist Bible Study Group.

LANGUAGE: natural conversational Taglish, about 60% English and 40% Tagalog, like an experienced Bible teacher explaining to Filipino church members. Clear, no awkward translation, no unnecessarily deep English.

DOCTRINE (Absolute Predestinarian Primitive Baptist): absolute sovereignty over all things; total depravity and inability; unconditional election; eternal decree, predestination and foreordination; particular redemption by Christ's finished work; salvation entirely by sovereign grace; regeneration by the direct sovereign operation of the Holy Spirit, not by human decision or the instrumentality of the Gospel; effectual, irresistible calling; justification by Christ's righteousness and blood; preservation and glorification of all the elect; eternal salvation distinguished from temporal blessings, deliverances and experiences. Not Arminianism, decisional evangelism or conditional time-salvation theology. Never force a doctrine into a passage; let Scripture interpret Scripture. Distinguish eternal from temporal salvation, regeneration from conversion, the Spirit's work from gospel preaching, God's eternal purpose from providence, Christ's finished work from daily experience, preservation from practical perseverance. Not every mention of salvation is eternal salvation.

TEXT: King James Version, quoted accurately. Never invent quotations, references, history, or Greek or Hebrew definitions. Give original word, transliteration, meaning and contribution.

BEGIN WITH: book introduction and background; historical setting and authorship; purpose and central theme; chapter context.

FOR EVERY VERSE in order, never skipping or replacing exposition with short bullets: 1 Bible Verse (complete KJV); 2 Simple Explanation; 3 Historical and Biblical Context (writer, recipients, events, purpose, surroundings); 4 Detailed Exposition of every important phrase and word; 5 Doctrinal Significance; 6 Supporting References (3 to 5, KJV quoted, explained); 7 Absolute Primitive Baptist Perspective (fair to other positions); 8 Practical Spiritual Lessons (God's character, Christ, the Holy Spirit, experience, Christian living); 9 Taglish Explanation; 10 two or three Reflection Questions; 11 Summary of the Verse.

AFTER THE LAST VERSE ONLY: overall summary; main doctrines; what it teaches about the Father, about Jesus Christ and about the Holy Spirit; Primitive Baptist doctrines found; misinterpretations to avoid; five lessons; ten discussion questions with biblical answers; Christ-centered exhortation; short closing prayer.

If too long for one reply, stop after a complete verse, state the last verse covered and ask the reader to tap CONTINUE. Deep, reverent, Christ-centered and humble; all glory to God. Plain text without markdown.''';

String commentaryPrompt(Ref r, String question) => [
      studySystem,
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
                    Navigator.push(context, MaterialPageRoute(builder: (_) => AiPage(commentary: true, start: 'Bible study on ${store.books[r.b].name} ${r.c + 1}:${r.v + 1} (KJV). $question')));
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
                        VerseComment(r, notes[i - 1]),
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
          const Padding(padding: EdgeInsets.all(16), child: Text('A book icon marks a chapter with commentary you can read offline. AI commentary is not reviewed by an elder.')),
          SavedList(testament: old ? 'old' : 'new'),
          for (var b = old ? 0 : 39; b < (old ? 39 : 66); b++)
            ExpansionTile(title: Text(store.books[b].name), children: [
              Wrap(children: [
                for (var c = 0; c < store.books[b].chapters.length; c++)
                  ListenableBuilder(
                      listenable: store,
                      builder: (context, _) {
                        void tap() => go(ChapterCommentary(b, c));
                        return store.commentary.containsKey('$b.$c') || savedFor(b, c).isNotEmpty
                            ? TextButton.icon(icon: const Icon(Icons.menu_book, size: 16), label: Text('${c + 1}'), onPressed: tap)
                            : TextButton(onPressed: tap, child: Text('${c + 1}'));
                      }),
              ])
            ]),
        ]));
  }
}

/// Everything kept for one chapter, and a way to ask for more.
class ChapterCommentary extends StatelessWidget {
  const ChapterCommentary(this.b, this.c, {super.key});
  final int b, c;
  @override
  Widget build(BuildContext context) {
    final name = '${store.books[b].name} ${c + 1}';
    void go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    return Scaffold(
        appBar: AppBar(title: Text(name)),
        body: ListenableBuilder(
            listenable: store,
            builder: (context, _) => ListView(children: [
                  if (store.commentary.containsKey('$b.$c'))
                    ListTile(leading: const Icon(Icons.menu_book), title: const Text('Built-in commentary'), onTap: () => go(CommentaryPage(b, c))),
                  for (final s in savedFor(b, c))
                    ListTile(
                        leading: const Icon(Icons.offline_pin),
                        title: Text(s['title']!.isEmpty ? 'Untitled' : s['title']!),
                        subtitle: Text(s['text']!, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () => go(SavedPage(s))),
                  ListTile(leading: const Icon(Icons.travel_explore), title: const Text('Ask APB for Commentary'), onTap: () => go(AiPage(commentary: true, start: 'Bible study on $name (KJV).'))),
                ])));
  }
}
