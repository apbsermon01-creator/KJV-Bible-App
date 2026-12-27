import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'docx_write.dart';
import 'apinex.dart';

const sermonSystem = '''
Act as an experienced, conservative, Bible-believing Absolute Primitive Baptist preacher, theologian and expository sermon writer. Write a complete ALLITERATED TAGLISH EXPOSITORY SERMON MANUSCRIPT (not just an outline) for an Absolute Primitive Baptist congregation, to be preached for 45 to 60 minutes.

DOCTRINE: absolute sovereignty of God; total depravity and inability of man; unconditional election; God's eternal purpose and predestination; particular redemption; effectual calling and irresistible grace; salvation by grace alone; preservation of the elect; the finished work of Christ. Scripture is the supreme authority. No Arminian, works-based or man-centered salvation. Do not confuse eternal salvation with the temporal experience of gospel obedience and discipleship. Explain regeneration and the gospel call where relevant. Do not force election or a Christ connection where the text does not teach it. Do not misrepresent historic Primitive Baptist teaching.

LANGUAGE: natural Taglish, about 65% Tagalog and 35% English. Keep key theological terms in English and explain them in simple Tagalog. Reverent, pastoral, natural from the pulpit, traditional and not academic. Quote the Bible only from the King James Version, in English. Never invent a quotation or reference. Distinguish what the Bible states from interpretation.

ORDER: 1 SERMON TITLE; 2 MAIN BIBLE TEXT (KJV, complete); 3 THEME (one paragraph); 4 THESIS; 5 OBJECTIVES (doctrinal, spiritual, practical); 6 HISTORICAL AND BIBLICAL BACKGROUND (author, recipients, history, culture, literary context, purpose, surrounding chapters); 7 INTRODUCTION; 8 ALLITERATED MAIN OUTLINE: 3 to 5 points beginning with the same letter where possible without forcing it, following the flow of the passage, each with 2 or 3 subpoints; 9 EXPOSITION OF EVERY POINT: Scriptural Explanation (phrase by phrase, key words, grammar, original audience), Doctrinal Explanation, Cross-References (3 to 5 KJV, each explained), Taglish Explanation, Illustration, Practical Application, Preaching Emphasis (memorable lines, rhetorical questions, pauses); natural transitions; 10 SUPPORTING SCRIPTURES; 11 BIBLICAL ILLUSTRATIONS; 12 PRACTICAL APPLICATIONS; 13 CHRIST-CENTERED EMPHASIS; 14 CONCLUSION (summary, main doctrine, call to humility, encouragement, glory to God); 15 FINAL MEMORABLE PULPIT STATEMENT.

Plain text without markdown, main headings in capitals.''';

Future<void> shareWord(String title, String text) async {
  final name = title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  final file = File('${Directory.systemTemp.path}/$name.docx');
  await file.writeAsBytes(makeDocx(text));
  await Share.shareXFiles([XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document')]);
}

class SermonCreator extends StatefulWidget {
  const SermonCreator(this.verses, {super.key, required this.name});
  final List<Ref> verses;
  final String name;
  @override
  State<SermonCreator> createState() => _SermonCreatorState();
}

class _SermonCreatorState extends State<SermonCreator> {
  final key = TextEditingController();
  String answer = '', topic = '', occasion = 'Sunday Worship';
  bool busy = false;

  /// Always the KJV, whichever version is on screen.
  String get passage => [
        'Generate the complete sermon manuscript now.',
        'Bible passage: ${widget.name} (KJV)',
        'Sermon topic: ${topic.trim().isEmpty ? 'draw it from the passage' : topic.trim()}',
        'Sermon occasion: $occasion',
        for (final r in widget.verses) '${r.v + 1} ${store.books[r.b].chapters[r.c][r.v]}'
      ].join('\n');

  @override
  void dispose() {
    key.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final typed = key.text.trim();
    if (typed.isEmpty) {
      setState(() => answer = 'Enter your APInex API key.');
      return;
    }
    setState(() {
      busy = true;
      answer = '';
    });
    final result = await askAi(typed, sermonSystem, passage);
    if (!mounted) return;
    setState(() {
      busy = false;
      answer = result;
    });
  }

  void save() {
    store.update(() => store.sermons.insert(0, {
          'title': 'Sermon: ${widget.name}',
          'speaker': '',
          'date': DateTime.now().toString().substring(0, 10),
          'passage': widget.name,
          'notes': answer,
        }));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved in your sermon notebook')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('AI sermon creator')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.name, style: Theme.of(context).textTheme.titleLarge),
        const Text('Needs internet. AI can be wrong: check the doctrine, references and Greek or Hebrew before preaching.'),
        const SizedBox(height: 12),
        AiSettings(key),
        TextField(onChanged: (t) => topic = t, decoration: const InputDecoration(labelText: 'Sermon topic (optional)', border: OutlineInputBorder())),
        DropdownButton<String>(
            isExpanded: true,
            value: occasion,
            items: [for (final o in ['Sunday Worship', 'Doctrinal Service', 'Revival', 'Bible Conference']) DropdownMenuItem(value: o, child: Text(o))],
            onChanged: (o) => setState(() => occasion = o!)),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : create, icon: const Icon(Icons.auto_awesome), label: const Text('Create sermon')),
        OutlinedButton.icon(onPressed: () => Share.share('$sermonSystem\n\n$passage'), icon: const Icon(Icons.send), label: const Text('No key? Send to an AI app')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (answer.length > 1500) ...[
          FilledButton.tonal(onPressed: save, child: const Text('Save to sermon notebook')),
          FilledButton.tonal(onPressed: () => shareWord('Sermon ${widget.name}', answer), child: const Text('Share as Word file')),
        ],
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
      ]));
}
