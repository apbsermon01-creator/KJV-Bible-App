import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'commentary.dart';
import 'gemini.dart';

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
  bool busy = false, web = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) key.text = p.getString('geminiKey') ?? '';
    });
  }

  @override
  void dispose() {
    key.dispose();
    question.dispose();
    super.dispose();
  }

  Future<void> search() async {
    (await SharedPreferences.getInstance()).setString('geminiKey', key.text.trim());
    if (!mounted) return;
    if (key.text.trim().isEmpty || question.text.trim().isEmpty) {
      setState(() => answer = 'Enter your API key and a question.');
      return;
    }
    setState(() {
      busy = true;
      answer = '';
    });
    final result = await askGemini(key.text.trim(),
        '$viewpoint Quote Scripture from the KJV. Separate Scripture from interpretation and say when you are unsure.',
        question.text.trim(), web: web);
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
        const Text('Needs internet and your own Gemini API key from Google AI Studio. Your question is sent to Google; on the free tier Google may use it to improve its products. AI can be wrong, so test it by Scripture.'),
        const SizedBox(height: 12),
        TextField(controller: key, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(labelText: 'API key (kept on this phone)', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: question, minLines: 2, maxLines: 6, decoration: const InputDecoration(labelText: 'Your question', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        SwitchListTile(title: const Text('Search the web too'), subtitle: const Text('Needs a billed Google account'), value: web, onChanged: busy ? null : (v) => setState(() => web = v)),
        FilledButton.icon(onPressed: busy ? null : search, icon: const Icon(Icons.search), label: const Text('Search')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        const Text('App build 0.18', style: TextStyle(fontSize: 12)),
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
      ]));
}
