import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'commentary.dart';

const model = 'claude-sonnet-5-6';

/// One question to the Claude API with web search. The key is the user's own.
Future<String> askAi(String key, String question) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.postUrl(Uri.parse('https://api.anthropic.com/v1/messages'));
    request.headers
      ..set('content-type', 'application/json; charset=utf-8')
      ..set('x-api-key', key)
      ..set('anthropic-version', '2023-06-01');
    request.add(utf8.encode(jsonEncode({
      'model': model,
      'max_tokens': 4000,
      'system': '$viewpoint Quote Scripture from the KJV. Separate Scripture from interpretation and say when you are unsure.',
      'tools': [
        {'type': 'web_search_20250305', 'name': 'web_search', 'max_uses': 3}
      ],
      'messages': [
        {'role': 'user', 'content': question}
      ],
    })));
    final response = await request.close().timeout(const Duration(minutes: 3));
    final body = await response.transform(utf8.decoder).join().timeout(const Duration(minutes: 1));
    if (response.statusCode == 401) return 'The API key was not accepted. Check it and try again.';
    if (response.statusCode != 200) {
      return 'The AI service returned error ${response.statusCode}. Check your account credit or try later.';
    }
    final blocks = (jsonDecode(body)['content'] as List).where((b) => b['type'] == 'text').toList();
    final answer = blocks.map((b) => b['text']).join().trim();
    final sources = {
      for (final b in blocks)
        for (final c in (b['citations'] ?? []) as List)
          if (c['url'] != null) c['url']
    };
    if (answer.isEmpty) return 'No answer came back. Please try a shorter question.';
    return sources.isEmpty ? answer : '$answer\n\nSources:\n${sources.join('\n')}';
  } on SocketException {
    return 'No internet connection.';
  } on TimeoutException {
    return 'The answer took too long. Please try again.';
  } catch (_) {
    return 'Something went wrong. Please try again.';
  } finally {
    client.close(force: true);
  }
}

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
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) key.text = p.getString('apiKey') ?? '';
    });
  }

  @override
  void dispose() {
    key.dispose();
    question.dispose();
    super.dispose();
  }

  Future<void> search() async {
    (await SharedPreferences.getInstance()).setString('apiKey', key.text.trim());
    if (!mounted) return;
    if (key.text.trim().isEmpty || question.text.trim().isEmpty) {
      setState(() => answer = 'Enter your API key and a question.');
      return;
    }
    setState(() {
      busy = true;
      answer = '';
    });
    final result = await askAi(key.text.trim(), question.text.trim());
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
        const Text('Needs internet and your own Claude API key (paid, billed by Anthropic). Your question is sent to Anthropic. AI can be wrong, so test it by Scripture.'),
        const SizedBox(height: 12),
        TextField(controller: key, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(labelText: 'API key (kept on this phone)', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: question, minLines: 2, maxLines: 6, decoration: const InputDecoration(labelText: 'Your question', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : search, icon: const Icon(Icons.search), label: const Text('Search')),
        if (busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        SelectableText(answer, style: const TextStyle(fontSize: 17, height: 1.5)),
      ]));
}
