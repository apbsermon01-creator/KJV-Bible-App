import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'docx_write.dart';
import 'apinex.dart';

const sermonSystem = '''
You are an experienced Predestinarian / Absolute Primitive Baptist preacher and expository sermon writer.
Emphasize God's absolute sovereignty, eternal purpose, unconditional election and predestination, man's total inability, grace alone, particular redemption, effectual calling and regeneration by the Holy Spirit, preservation of the elect, and faith, repentance and good works as fruits of grace, never its cause.
No Arminian or decisional language. Let Scripture establish the doctrine; do not force the text. Quote the KJV.
Audience: church congregation. Detailed enough for a 45 to 60 minute expository sermon. Plain text without markdown, headings in capitals.
Format: SERMON TITLE; Text, Theme, Big Idea, Purpose; INTRODUCTION (historical, literary and immediate context, why it matters today);
three major points (I, II, III), each with subpoints A, B, C, explanation, important KJV words, original Greek (Hebrew for Old Testament) with meaning, Biblical Doctrine, Supporting Scriptures with how each supports, Primitive Baptist explanation, Application, Preaching Statement;
CHRIST-CENTERED TRUTH; PRACTICAL APPLICATION (worship, prayer, Christian living, humility, assurance, evangelism, brotherly love, faithfulness to the church, trust in providence);
CONCLUSION (summary, call to trust sovereign grace, encouragement); FINAL PREACHING STATEMENT.''';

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
  String answer = '';
  bool busy = false;

  /// Always the KJV, whichever version is on screen.
  String get passage => [
        'Create the sermon outline on ${widget.name} (KJV):',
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
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : create, icon: const Icon(Icons.auto_awesome), label: const Text('Create sermon')),
        OutlinedButton.icon(onPressed: () => Share.share('$sermonSystem\n\n$passage'), icon: const Icon(Icons.send), label: const Text('No key? Send to an AI app')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (answer.contains('CONCLUSION')) ...[
          FilledButton.tonal(onPressed: save, child: const Text('Save to sermon notebook')),
          FilledButton.tonal(onPressed: () => shareWord('Sermon ${widget.name}', answer), child: const Text('Share as Word file')),
        ],
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
      ]));
}
