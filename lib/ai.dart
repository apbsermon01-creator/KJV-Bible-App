
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'commentary.dart';

// Google Gemini model
const model = 'gemini-3.8-flash';

// Gemini API endpoint
const String geminiEndpoint =
    'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent';

/// Send one question to Google Gemini AI.
Future<String> askAi(String key, String question) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);

  try {
    final request = await client.postUrl(
      Uri.parse(geminiEndpoint),
    );

    request.headers
      ..set('content-type', 'application/json; charset=utf-8')
      ..set('x-goog-api-key', key);

    request.add(utf8.encode(jsonEncode({
      'systemInstruction': {
        'parts': [
          {
            'text': '''
$viewpoint

You are an assistant for King James Version Bible study.

Follow these instructions:

1. Use the King James Version (KJV).
2. Explain Bible passages verse by verse.
3. Provide historical and biblical context.
4. Explain important words and doctrines.
5. Include supporting Scripture references.
6. Explain God's sovereignty and predestination.
7. Explain unconditional election and particular redemption.
8. Explain salvation by grace and regeneration by the Holy Spirit.
9. Explain the preservation of the elect.
10. Distinguish Scripture from interpretation.
11. Do not invent Bible quotations or historical sources.
12. Be respectful when explaining differences between denominations.

Organize detailed commentary using headings and numbered sections.
'''
          }
        ]
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': question}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.4,
        'maxOutputTokens': 4000,
      }
    })));

    final response = await request
        .close()
        .timeout(const Duration(minutes: 3));

    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(minutes: 1));

    final data = jsonDecode(body) as Map<String, dynamic>;

    if (response.statusCode == 400) {
      return 'Invalid request. Please check your question and try again.';
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403) {
      return 'Google API key rejected. Check your API key and Gemini API access.';
    }

    if (response.statusCode == 404) {
      return 'Gemini model not found. Check the model name and availability.';
    }

    if (response.statusCode == 429) {
      return 'Gemini usage limit reached. Please check your Google AI Studio quota.';
    }

    if (response.statusCode != 200) {
      final error = data['error'];
      final message = error is Map
          ? error['message']?.toString()
          : null;

      return 'Gemini API error ${response.statusCode}: '
          '${message ?? 'Please try again later.'}';
    }

    final candidates = data['candidates'];

    if (candidates is! List || candidates.isEmpty) {
      final feedback = data['promptFeedback'];
      final reason = feedback is Map
          ? feedback['blockReason']?.toString()
          : null;

      return reason == null
          ? 'Gemini did not return an answer. Please try again.'
          : 'Your request was blocked: $reason';
    }

    final candidate = candidates.first;

    if (candidate is! Map) {
      return 'Invalid Gemini response. Please try again.';
    }

    final content = candidate['content'];

    if (content is! Map || content['parts'] is! List) {
      return 'No commentary was returned. Please try again.';
    }

    final parts = content['parts'] as List;

    final answer = parts
        .whereType<Map>()
        .where((part) => part['text'] is String)
        .map((part) => part['text'] as String)
        .join('\n')
        .trim();

    if (answer.isEmpty) {
      return 'Gemini returned an empty answer. Please try again.';
    }

    return answer;

  } on SocketException {
    return 'No internet connection. Please connect to the internet.';
  } on TimeoutException {
    return 'Gemini took too long to respond. Please try again.';
  } on FormatException {
    return 'Invalid response from Google Gemini. Please try again.';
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

    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        key.text = prefs.getString('apiKey') ?? '';
      }
    });
  }

  @override
  void dispose() {
    key.dispose();
    question.dispose();
    super.dispose();
  }

  /// Save API key and ask Gemini.
  Future<void> search() async {
    final apiKey = key.text.trim();
    final prompt = question.text.trim();

    if (apiKey.isEmpty || prompt.isEmpty) {
      setState(() {
        answer = 'Enter your Google Gemini API key and question.';
      });
      return;
    }

    setState(() {
      busy = true;
      answer = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('apiKey', apiKey);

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
        answer = 'Unable to connect to Google Gemini. Please try again.';
      });
    }
  }

  /// Remove the saved API key.
  Future<void> clearKey() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('apiKey');

    key.clear();

    if (!mounted) return;

    setState(() {
      answer = 'Saved API key removed.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('AI Bible Commentary'),
          actions: [
            IconButton(
              tooltip: 'Remove saved API key',
              icon: const Icon(Icons.delete_outline),
              onPressed: busy ? null : clearKey,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Powered by Google Gemini AI. '
              'Generate KJV Bible commentary from an '
              'Absolute Primitive Baptist viewpoint. '
              'Internet access and a Google AI Studio API key are required. '
              'Always examine every answer by Scripture.',
            ),

            const SizedBox(height: 16),

            TextField(
              controller: key,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Google Gemini API key',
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
                labelText: 'Bible question or passage',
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
                'AI Bible Commentary',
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
