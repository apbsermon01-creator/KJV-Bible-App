import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _base = 'https://generativelanguage.googleapis.com/v1beta';
/// Used in order until a model is chosen; the next is tried only on "not found".
const _defaults = ['gemini-3.8-flash', 'gemini-3.5-flash', 'gemini-3.1-flash-lite'];

String explainError(int code, String body) {
  var status = '', detail = '';
  try {
    final e = jsonDecode(body)['error'];
    status = '${e['status']}';
    detail = '${e['message']}';
  } catch (_) {}
  final String message;
  if (detail.contains('API key') || body.contains('API_KEY_INVALID') || code == 401) {
    message = 'The Gemini API key is not valid. Copy it again from Google AI Studio.';
  } else if (status == 'FAILED_PRECONDITION') {
    message = 'Google requires billing for this request.';
  } else {
    message = switch (code) {
      403 => 'This key is not allowed to use Gemini. Check the key and its project.',
      404 => 'That model is not available. Load the models and choose another.',
      429 => 'Quota reached. Wait and try again, or choose a lighter model.',
      >= 500 => 'Google’s service is busy or down. Try again shortly.',
      _ => 'Google rejected the request.',
    };
  }
  return '$message\n\n(Error $code${detail.isEmpty ? '' : ': $detail'})';
}

/// A clear message for a connection that never reached Google.
/// [otherWorks] says whether another address could be looked up.
String explainSocket(String message, {bool otherWorks = false}) {
  final String text;
  if (message.contains('Failed host lookup')) {
    text = otherWorks
        ? 'DNS problem: the internet works, but Google’s address cannot be found. Turn off Private DNS, VPN or ad blocking, or try another network.'
        : 'DNS problem: this app cannot look up any address. Check that Wi-Fi or mobile data works, and that your phone’s settings allow this app to use both.';
  } else if (message.toLowerCase().contains('timed out')) {
    text = 'Connection timed out. The network is too slow or is blocking Google.';
  } else {
    text = 'The connection to Google failed. Check your network or VPN.';
  }
  return '$text\n\n($message)';
}

Future<bool> _canLookUp(String host) async {
  try {
    return (await InternetAddress.lookup(host).timeout(const Duration(seconds: 8))).isNotEmpty;
  } catch (_) {
    return false;
  }
}

/// Sends one request. Returns the status code and the reply text.
Future<(int, String)> _send(String path, String key, [Map<String, dynamic>? data]) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final uri = Uri.parse('$_base$path');
    final request = data == null ? await client.getUrl(uri) : await client.postUrl(uri);
    request.headers
      ..set('content-type', 'application/json; charset=utf-8')
      ..set('x-goog-api-key', key);
    if (data != null) request.add(utf8.encode(jsonEncode(data)));
    final response = await request.close().timeout(const Duration(minutes: 10));
    final body = await response.transform(utf8.decoder).join().timeout(const Duration(minutes: 1));
    return (response.statusCode, body);
  } finally {
    client.close(force: true);
  }
}

Future<String> _connectionError(Object e) async {
  if (e is HandshakeException) return 'A secure connection could not be made. Check the phone’s date and time, or try another network.';
  if (e is SocketException) return explainSocket(e.message, otherWorks: await _canLookUp('example.com'));
  if (e is TimeoutException) return 'Timed out: the answer took too long. Please try again.';
  return 'The reply could not be read (${e.runtimeType}).';
}

Future<String> askAi(String key, String system, String question) async {
  final chosen = (await SharedPreferences.getInstance()).getString('geminiModel') ?? '';
  final models = chosen.isEmpty ? _defaults : [chosen];
  try {
    var code = 404;
    var body = '';
    for (final model in models) {
      (code, body) = await _send('/models/$model:generateContent', key, {
        'systemInstruction': {'parts': [{'text': system}]},
        'contents': [{'role': 'user', 'parts': [{'text': question}]}],
      });
      if (code != 404) break;
    }
    if (code != 200) return explainError(code, body);
    final list = jsonDecode(body)['candidates'] as List?;
    final first = list == null || list.isEmpty ? null : list.first;
    var answer = [
      for (final p in (first?['content']?['parts'] ?? []) as List)
        if (p['text'] != null && p['thought'] != true) p['text']
    ].join().trim();
    if (answer.isEmpty) return 'Gemini gave no answer. Try rewording or another model.';
    if (first['finishReason'] == 'MAX_TOKENS') {
      answer += '\n\n[CUT OFF: the model reached its length limit. Try another model.]';
    }
    return answer;
  } catch (e) {
    return _connectionError(e);
  }
}

/// The key box and model list, shared by AI search and the sermon creator.
class AiSettings extends StatefulWidget {
  const AiSettings(this.keyField, {super.key});
  final TextEditingController keyField;
  @override
  State<AiSettings> createState() => _AiSettingsState();
}

class _AiSettingsState extends State<AiSettings> {
  List<String> models = [];
  String? model;
  String note = '';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      widget.keyField.text = p.getString('geminiKey') ?? '';
      final saved = p.getString('geminiModel');
      if (saved != null) {
        setState(() {
          model = saved;
          models = [saved];
        });
      }
    });
  }

  Future<void> load() async {
    setState(() => note = 'Loading…');
    var message = '';
    var found = <String>[];
    try {
      final (code, body) = await _send('/models?pageSize=1000', widget.keyField.text.trim());
      if (code == 200) {
        found = [
          for (final m in jsonDecode(body)['models'] as List)
            if ((m['supportedGenerationMethods'] as List? ?? []).contains('generateContent') && '${m['name']}'.contains('gemini'))
              '${m['name']}'.replaceFirst('models/', '')
        ]..sort();
        if (found.isEmpty) message = 'No models were listed for this key.';
      } else {
        message = explainError(code, body);
      }
    } catch (e) {
      message = await _connectionError(e);
    }
    if (!mounted) return;
    setState(() {
      note = message;
      if (found.isNotEmpty) {
        models = found.toSet().toList();
        if (!models.contains(model)) model = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
            controller: widget.keyField,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (v) async => (await SharedPreferences.getInstance()).setString('geminiKey', v.trim()),
            decoration: const InputDecoration(labelText: 'Gemini API key (kept on this phone)', border: OutlineInputBorder())),
        TextButton(onPressed: load, child: const Text('Load models')),
        if (models.isNotEmpty)
          DropdownButton<String>(
              isExpanded: true,
              hint: const Text('Automatic model'),
              value: model,
              items: [for (final m in models) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (v) async {
                setState(() => model = v);
                (await SharedPreferences.getInstance()).setString('geminiModel', v!);
              }),
        if (note.isNotEmpty) Text(note),
        const SizedBox(height: 8),
      ]);
}
