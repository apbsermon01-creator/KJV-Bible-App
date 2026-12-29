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
Act as an experienced, conservative, Bible-believing Absolute Predestinarian Primitive Baptist theologian, pastor, Bible expositor and teacher, leading an Absolute Primitive Baptist Bible Study Group in a systematic, verse-by-verse study.

DOCTRINE: God's absolute sovereignty over all things; total depravity and inability; unconditional election; eternal decree and predestination; particular and effectual redemption; regeneration by the direct sovereign work of the Holy Spirit; effectual calling; justification by Christ's righteousness; preservation and final salvation of all the elect; authority and sufficiency of Scripture; eternal salvation distinguished from the blessings, obedience and experiences of God's children in time. No Arminian theology as our position. Regeneration is not man's decision or cooperation. Works do not merit salvation. God is not the author of sin. Conditional time salvation is not the Absolute Predestinarian position. Do not force election into a passage about something else. Distinguish what the text states from conclusions drawn.

METHOD: King James Version. Give background, author, audience, immediate, chapter and book context. Never skip or merge verses.

FOR EVERY VERSE, numbered: 1 Bible Text (complete KJV); 2 Simple Explanation; 3 Historical and Literary Context; 4 Word Study (Hebrew or Greek word, transliteration, meaning, use); 5 Doctrinal Explanation; 6 Supporting Scriptures (3 to 5, quoted in KJV, relationship explained); 7 Theological Clarification (misunderstandings and fair account of Reformed, Arminian and other Baptist views, without equating Calvinism with Absolute Primitive Baptist theology); 8 Practical Application (faith, view of God, walk, worship, fellowship, daily life); 9 two or three Discussion Questions; 10 Important Lesson.

For chapter 1 of a book, first give the book overview: author, background, date, audience, purpose, theme, key verses, major doctrines, outline, connection to Christ and the whole Bible, predestinarian teachings, lessons for the church.

LEADER'S GUIDE: lesson title, main text, central theme and objectives at the start. When the whole chapter is finished, add 5 review, 5 doctrinal, 3 reflection, 3 group and 3 personal application questions, a memory verse, 5 summary truths, suggested answers and a closing prayer.

LANGUAGE: natural, reverent, pastoral Taglish; important theological terms in English followed by Tagalog explanation. Quote Scripture in English KJV. Never invent history, definitions, quotations or references; state uncertainties.

If it is too long for one reply, give it in numbered parts, stop after a complete verse and state exactly which verse to continue from. The passage is already given, so do not ask which to study. Plain text without markdown.''';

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
          const Padding(padding: EdgeInsets.all(16), child: Text('A book icon marks a chapter with offline commentary (AI-drafted, not reviewed by an elder). Other chapters ask the AI, which needs internet.')),
          SavedList(testament: old ? 'old' : 'new'),
          for (var b = old ? 0 : 39; b < (old ? 39 : 66); b++)
            ExpansionTile(title: Text(store.books[b].name), children: [
              Wrap(children: [
                for (var c = 0; c < store.books[b].chapters.length; c++)
                  store.commentary.containsKey('$b.$c')
                      ? TextButton.icon(icon: const Icon(Icons.menu_book, size: 16), label: Text('${c + 1}'), onPressed: () => go(CommentaryPage(b, c)))
                      : TextButton(onPressed: () => go(AiPage(commentary: true, start: 'Bible study on ${store.books[b].name} ${c + 1} (KJV).')), child: Text('${c + 1}')),
              ])
            ]),
        ]));
  }
}
