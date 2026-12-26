import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Tried in order; the next is used only when Google says a model is not found.
const models = ['gemini-3.8-flash', 'gemini-3.5-flash', 'gemini-3.1-flash-lite'];

/// A clear message for an error reply from Google.
String explainError(int code, String body) {
  var status = '', detail = '';
  try {
    final e = jsonDecode(body)['error'];
    status = '${e['status']}';
    detail = '${e['message']}';
  } catch (_) {}
  final String message;
  if (detail.contains('API key') || body.contains('API_KEY_INVALID') || code == 401) {
    message = 'The API key is not valid. Copy it again from Google AI Studio.';
  } else if (status == 'FAILED_PRECONDITION') {
    message = 'Google requires billing for this request, for example if the free tier is not offered where you are.';
  } else if (code == 403) {
    message = 'This API key is not allowed to use Gemini. Check the key and its project.';
  } else if (code == 404) {
    message = 'None of the app’s Gemini models is available to this key. The app may need an update.';
  } else if (code == 429) {
    message = 'Quota reached. Wait and try again. If web search is on, turn it off: it needs a billed account.';
  } else if (code >= 500) {
    message = 'Google’s service is busy or down. Try again shortly.';
  } else {
    message = 'Google rejected the request.';
  }
  return '$message\n\n(Error $code${detail.isEmpty ? '' : ': $detail'})';
}

Future<String> askGemini(String key, String system, String question, {bool web = false}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    for (final model in models) {
      final request = await client.postUrl(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'));
      request.headers
        ..set('content-type', 'application/json; charset=utf-8')
        ..set('x-goog-api-key', key);
      request.add(utf8.encode(jsonEncode({
        'systemInstruction': {'parts': [{'text': system}]},
        'contents': [{'role': 'user', 'parts': [{'text': question}]}],
        if (web) 'tools': [{'google_search': {}}],
      })));
      final response = await request.close().timeout(const Duration(minutes: 2));
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(minutes: 1));
      if (response.statusCode == 404 && model != models.last) continue;
      if (response.statusCode != 200) return explainError(response.statusCode, body);
      return readAnswer(body);
    }
    return explainError(404, '');
  } on HandshakeException {
    return 'A secure connection could not be made. Check the phone’s date and time, or try another network.';
  } on SocketException catch (e) {
    return 'Could not connect to Google. Check your internet connection, VPN or data settings.\n\n(${e.message})';
  } on TimeoutException {
    return 'Google took too long to answer. Please try again.';
  } catch (e) {
    return 'The reply could not be read (${e.runtimeType}).';
  } finally {
    client.close(force: true);
  }
}

String readAnswer(String body) {
  final list = jsonDecode(body)['candidates'] as List?;
  final first = list == null || list.isEmpty ? null : list.first;
  final answer = [
    for (final p in (first?['content']?['parts'] ?? []) as List)
      if (p['text'] != null && p['thought'] != true) p['text']
  ].join().trim();
  if (answer.isEmpty) return 'Gemini gave no answer, possibly because it was blocked. Try rewording.';
  final sources = {
    for (final c in (first['groundingMetadata']?['groundingChunks'] ?? []) as List)
      if (c['web'] != null) '${c['web']['title']}: ${c['web']['uri']}'
  };
  return sources.isEmpty ? answer : '$answer\n\nSources:\n${sources.join('\n')}';
}
