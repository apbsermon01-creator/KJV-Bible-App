import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _base = 'https://api.apinex.bond/v1';

String explainError(int code, String body) {
  var detail = '';
  try {
    final e = jsonDecode(body)['error'];
    detail = '${e is Map ? e['message'] : e}';
  } catch (_) {}
  final message = switch (code) {
    401 => 'The APInex API key is not valid.',
    402 => 'Your APInex balance is not enough.',
    403 => 'This key is not allowed to use that model. Check your APInex account and balance.',
    404 => 'That model is not available. Load the models and choose another.',
    429 => 'Quota or rate limit reached. Check your balance, or wait and try again.',
    >= 500 => 'APInex or the model is busy or down. Try again shortly.',
    _ => 'APInex rejected the request.',
  };
  return '$message\n\n(Error $code${detail.isEmpty ? '' : ': $detail'})';
}

/// A clear message for a connection that never reached Google.
/// [otherWorks] says whether another address could be looked up.
String explainSocket(String message, {bool otherWorks = false}) {
  final String text;
  if (message.contains('Failed host lookup')) {
    text = otherWorks
        ? 'DNS problem: the internet works, but APInex’s address cannot be found. Turn off Private DNS, VPN or ad blocking, or try another network.'
        : 'DNS problem: this app cannot look up any address. Check that Wi-Fi or mobile data works, and that your phone’s settings allow this app to use both.';
  } else if (message.toLowerCase().contains('timed out')) {
    text = 'Connection timed out. The network is too slow or is blocking APInex.';
  } else {
    text = 'The connection to APInex failed. Check your network or VPN.';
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
      ..set('authorization', 'Bearer $key');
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
  final model = (await SharedPreferences.getInstance()).getString('apinexModel') ?? '';
  if (model.isEmpty) return 'Load the models and choose one first.';
  try {
    final (code, body) = await _send('/chat/completions', key, {
      'model': model,
      'messages': [
        {'role': 'system', 'content': system},
        {'role': 'user', 'content': question}
      ],
    });
    if (code != 200) return explainError(code, body);
    final choice = jsonDecode(body)['choices'][0];
    var answer = '${choice['message']['content'] ?? ''}'.trim();
    if (choice['finish_reason'] == 'length' && answer.isNotEmpty) {
      answer += '\n\n[CUT OFF: the model reached its length limit. Try a model with longer replies.]';
    }
    return answer.isEmpty ? 'No answer came back. Try another model.' : answer;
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
      widget.keyField.text = p.getString('apinexKey') ?? '';
      final saved = p.getString('apinexModel');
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
      final (code, body) = await _send('/models', widget.keyField.text.trim());
      if (code == 200) {
        found = [for (final m in jsonDecode(body)['data'] as List) '${m['id']}']..sort();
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
            onChanged: (v) async => (await SharedPreferences.getInstance()).setString('apinexKey', v.trim()),
            decoration: const InputDecoration(labelText: 'APInex API key (kept on this phone)', border: OutlineInputBorder())),
        TextButton(onPressed: load, child: const Text('Load models')),
        if (models.isNotEmpty)
          DropdownButton<String>(
              isExpanded: true,
              hint: const Text('Choose a model'),
              value: model,
              items: [for (final m in models) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (v) async {
                setState(() => model = v);
                (await SharedPreferences.getInstance()).setString('apinexModel', v!);
              }),
        if (note.isNotEmpty) Text(note),
        const SizedBox(height: 8),
      ]);
}
