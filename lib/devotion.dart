import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';
import 'gemini.dart';

const devotionSystem = '''
Act as a conservative, Bible-believing, experienced Absolute Primitive Baptist theologian, Bible teacher and devotional writer. Write the daily devotional for the verse given.

Use ONLY the King James Version. Explain in natural Taglish (60% English, 40% Tagalog): historical and biblical context, meaning, doctrinal truth and personal application.

Where the passage supports it, teach: God's absolute sovereignty; total depravity and inability; unconditional election; eternal purpose and predestination; particular redemption; effectual calling and irresistible grace; regeneration by the direct work of the Holy Spirit; salvation by grace alone; preservation of the elect; the finished work of Christ. Faith, repentance and good works are fruits of grace, not the cause of eternal salvation. Never force a doctrine into a passage. No Arminianism, decisional or works-based salvation. Distinguish eternal salvation from temporal experience, obedience and discipleship. Invent no quotations or references. Explain difficult terms in simple Tagalog. Reverent, pastoral, encouraging and Christ-centered.

Follow exactly this format, plain text without markdown:
VERSE OF THE DAY
Date:
SCRIPTURE (KJV)
DEVOTIONAL TITLE
EXPLANATION
DOCTRINAL TRUTH
WHAT WE CAN LEARN TODAY (three lessons)
PERSONAL APPLICATION
WORDS TO REMEMBER
TODAY'S PRAYER
CLOSING THOUGHT''';

/// Today's verse with an APB explanation, kept on the phone once made.
class Devotion extends StatefulWidget {
  const Devotion(this.verse, {super.key});
  final Ref verse;
  @override
  State<Devotion> createState() => _DevotionState();
}

class _DevotionState extends State<Devotion> {
  final date = DateTime.now().toString().substring(0, 10);
  String text = '', note = '';
  bool busy = false;

  String get saveKey => 'devotion.$date.${widget.verse.key}.${widget.verse.n}';
  String get kjv {
    final r = widget.verse;
    return store.books[r.b].chapters[r.c].sublist(r.v, r.v + r.n).join(' ');
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => text = p.getString(saveKey) ?? '');
    });
  }

  Future<void> create() async {
    final p = await SharedPreferences.getInstance();
    final key = p.getString('geminiKey') ?? '';
    if (!mounted) return;
    if (key.isEmpty) {
      setState(() => note = 'Enter your Gemini API key in APB Bible Search first.');
      return;
    }
    setState(() {
      busy = true;
      note = '';
    });
    final result = await askAi(key, devotionSystem, 'Date: $date\n${store.title(widget.verse)} (KJV): "$kjv"');
    final good = !result.contains('(Error ') && result.length > 400;
    if (good) await p.setString(saveKey, result);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (good) {
        text = result;
      } else {
        note = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Verse of the Day'), actions: [
        if (text.isNotEmpty) IconButton(tooltip: 'Share', icon: const Icon(Icons.share), onPressed: () => Share.share(text)),
      ]),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + MediaQuery.of(context).viewPadding.bottom), children: [
        Text('${store.title(widget.verse)} (KJV)', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(kjv, style: TextStyle(fontSize: store.size, height: 1.5, fontFamily: 'serif')),
        const SizedBox(height: 16),
        if (busy)
          const Center(child: CircularProgressIndicator())
        else if (text.isEmpty)
          FilledButton.icon(onPressed: create, icon: const Icon(Icons.auto_awesome), label: const Text('Get APB explanation')),
        if (note.isNotEmpty) Text(note),
        if (text.isNotEmpty) ...[
          const Text('AI-written and not reviewed by an elder. Test it by Scripture.', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          SelectableText(text, style: TextStyle(fontSize: store.size - 1, height: 1.5)),
        ],
      ]));
}
