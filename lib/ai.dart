import 'package:flutter/material.dart';
import 'commentary.dart';
import 'saved.dart';
import 'gemini.dart';

class AiPage extends StatefulWidget {
  const AiPage({super.key, this.start = '', this.commentary = false});
  final bool commentary;
  final String start;
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  final key = TextEditingController();
  late final question = TextEditingController(text: widget.start);
  String answer = '';
  bool busy = false;

  @override
  void dispose() {
    key.dispose();
    question.dispose();
    super.dispose();
  }

  bool get study => widget.commentary || question.text.startsWith('Bible study');

  String get system => widget.commentary || question.text.startsWith('Bible study')
            ? studySystem
            : '$viewpoint Quote Scripture from the KJV. Separate Scripture from interpretation and say when you are unsure.';

  /// Asks for the next part and adds it below the one already shown.
  Future<void> carryOn() async {
    setState(() => busy = true);
    final tail = answer.length > 3000 ? answer.substring(answer.length - 3000) : answer;
    final next = await askAi(key.text.trim(), system,
        '${question.text.trim()}\n\nCONTINUE. The previous part ended as below. Go on from the next verse without repeating. If everything is finished, say so.\n\n$tail');
    if (!mounted) return;
    setState(() {
      busy = false;
      if (!next.contains('(Error ')) answer = '$answer\n\n$next';
    });
    if (next.contains('(Error ')) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next)));
  }

  Future<void> search() async {
    if (!mounted) return;
    if (key.text.trim().isEmpty || question.text.trim().isEmpty) {
      setState(() => answer = 'Enter your API key and a question.');
      return;
    }
    setState(() {
      busy = true;
      answer = '';
    });
    final result = await askAi(key.text.trim(), system, question.text.trim());
    if (!mounted) return;
    setState(() {
      busy = false;
      answer = result;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('APB Bible Search')),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + MediaQuery.of(context).viewPadding.bottom), children: [
        const Text('Needs internet and your own Gemini API key from Google AI Studio. Your question is sent to Google; on the free tier Google may use it to improve its products. AI can be wrong, so test it by Scripture.'),
        const SizedBox(height: 12),
        AiSettings(key),
        const SizedBox(height: 12),
        TextField(controller: question, minLines: 2, maxLines: 6, decoration: const InputDecoration(labelText: 'Your question', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : search, icon: const Icon(Icons.search), label: const Text('Search')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        const Text('App build 0.32', style: TextStyle(fontSize: 12)),
        if (answer.length > 100 && !answer.contains('(Error '))
          FilledButton.tonalIcon(onPressed: () => saveCommentary(context, question.text, answer), icon: const Icon(Icons.bookmark_add), label: const Text('Save to commentary')),
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
        if (study && !busy && answer.length > 100 && !answer.contains('(Error '))
          OutlinedButton.icon(onPressed: carryOn, icon: const Icon(Icons.play_arrow), label: const Text('CONTINUE')),
        if (!busy && answer.length > 100 && !answer.contains('(Error '))
          FilledButton.tonalIcon(onPressed: () => saveCommentary(context, question.text, answer), icon: const Icon(Icons.bookmark_add), label: const Text('Save to commentary')),
      ]));
}
