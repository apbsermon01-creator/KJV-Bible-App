
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'commentary.dart';

// Claude Sonnet 5.6
const model = 'claude-sonnet-5-6';

const secureStorage = FlutterSecureStorage();
const String apiKeyName = 'apiKey';

/// Send one question to Claude AI.
Future<String> askAi(String apiKey, String question) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);

  try {
    final request = await client.postUrl(
      Uri.parse('https://api.anthropic.com/v1/messages'),
    );

    request.headers
      ..set('content-type', 'application/json; charset=utf-8')
      ..set('x-api-key', apiKey)
      ..set('anthropic-version', '2023-06-01');

    request.add(utf8.encode(jsonEncode({
      'model': model,
      'max_tokens': 4000,
      'system': '''
$viewpoint

Use the King James Version of the Bible.
Explain Scripture carefully and faithfully.
Provide supporting Bible references.
Separate the actual words of Scripture from interpretation.
Never invent Bible quotations or historical sources.
Explain disagreements honestly and respectfully.
''',
      'messages': [
        {
          'role': 'user',
          'content': question,
        }
      ],
    })));

    final response = await request
        .close()
        .timeout(const Duration(minutes: 3));

    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(minutes: 1));

    final data = jsonDecode(body) as Map<String, dynamic>;

    if (response.statusCode == 401) {
      return 'Invalid API key. Please check your Claude API key.';
    }

    if (response.statusCode == 429) {
      return 'API rate limit or insufficient credits. Check your Anthropic account.';
    }

    if (response.statusCode != 200) {
      final error = data['error'];
      final message = error is Map
          ? error['message']?.toString()
          : null;

      return 'Claude API error ${response.statusCode}: '
          '${message ?? 'Please try again.'}';
    }

    final content = data['content'];

    if (content is! List) {
      return 'Invalid response from Claude. Please try again.';
    }

    final answer = content
        .whereType<Map>()
        .where((block) => block['type'] == 'text')
        .map((block) => block['text']?.toString() ?? '')
        .where((text) => text.isNotEmpty)
        .join('\n')
        .trim();

    if (answer.isEmpty) {
      return 'No answer received. Please try again.';
    }

    return answer;

  } on SocketException {
    return 'No internet connection. Please connect to the internet.';
  } on TimeoutException {
    return 'Claude took too long to respond. Please try again.';
  } on FormatException {
    return 'Invalid response from Claude. Please try again.';
  } catch (_) {
    return 'Something went wrong. Check your internet and API settings.';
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

  late final question =
      TextEditingController(text: widget.start);

  String answer = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    loadSavedKey();
  }

  /// Load the saved key and migrate the old SharedPreferences key.
  Future<void> loadSavedKey() async {
    try {
      final saved = await secureStorage.read(key: apiKeyName);
      final prefs = await SharedPreferences.getInstance();
      final oldKey = prefs.getString(apiKeyName);

      String? value = saved;

      if ((saved == null || saved.isEmpty) &&
          oldKey != null &&
          oldKey.isNotEmpty) {
        await secureStorage.write(
          key: apiKeyName,
          value: oldKey,
        );
        value = oldKey;
      }

      // Remove the old unencrypted copy.
      await prefs.remove(apiKeyName);

      if (mounted) {
        key.text = value ?? '';
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          answer = 'Could not access secure API key storage.';
        });
      }
    }
  }

  /// Forget the saved API key.
  Future<void> clearSavedKey() async {
    await secureStorage.delete(key: apiKeyName);

    key.clear();

    if (!mounted) return;

    setState(() {
      answer = 'Saved API key removed.';
    });
  }

  /// Ask Claude AI.
  Future<void> search() async {
    final apiKey = key.text.trim();
    final prompt = question.text.trim();

    if (apiKey.isEmpty || prompt.isEmpty) {
      setState(() {
        answer = 'Enter your Claude API key and a question.';
      });
      return;
    }

    setState(() {
      busy = true;
      answer = '';
    });

    try {
      // Save the key securely on this phone.
      await secureStorage.write(
        key: apiKeyName,
        value: apiKey,
      );

      final result = await askAi(apiKey, prompt);

      if (!mounted) return;

      setState(() {
        answer = result;
        busy = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        busy = false;
        answer = 'Unable to save the API key or connect to Claude.';
      });
    }
  }

  @override
  void dispose() {
    key.dispose();
    question.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Bible Commentary'),
        actions: [
          IconButton(
            tooltip: 'Forget API key',
            icon: const Icon(Icons.delete_outline),
            onPressed: busy ? null : clearSavedKey,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Ask Claude AI for King James Bible commentary '
            'from an Absolute Primitive Baptist viewpoint. '
            'Internet access and your own paid Claude API '
            'account are required. Always test answers by Scripture.',
          ),

          const SizedBox(height: 16),

          TextField(
            controller: key,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Claude API key',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.key),
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: question,
            minLines: 3,
            maxLines: 7,
            decoration: const InputDecoration(
              labelText: 'Ask a Bible question',
              hintText: 'Example: Explain John 3:16 verse by verse.',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: busy ? null : search,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate AI Commentary'),
          ),

          if (busy)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),

          if (answer.isNotEmpty) ...[
            const SizedBox(height: 20),

            const Text(
              'AI Commentary',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            SelectableText(
              answer,
              style: const TextStyle(
                fontSize: 17,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
