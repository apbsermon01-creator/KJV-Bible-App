import 'package:flutter/material.dart';
import 'commentary.dart';
import 'apinex.dart';

class AiPage extends StatefulWidget {
  const AiPage({super.key, this.start = ''});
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
    final result = await askAi(key.text.trim(),
        '$viewpoint Quote Scripture from the KJV. Separate Scripture from interpretation and say when you are unsure.',
        question.text.trim());
    if (!mounted) return;
    setState(() {
      busy = false;
      answer = result;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('AI Bible search')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Needs internet and your own APInex key (prepaid). Your question goes through APInex, a third-party service, to the model you choose. AI can be wrong, so test it by Scripture.'),
        const SizedBox(height: 12),
        AiSettings(key),
        const SizedBox(height: 12),
        TextField(controller: question, minLines: 2, maxLines: 6, decoration: const InputDecoration(labelText: 'Your question', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : search, icon: const Icon(Icons.search), label: const Text('Search')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        const Text('App build 0.20', style: TextStyle(fontSize: 12)),
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
      ]));
}
