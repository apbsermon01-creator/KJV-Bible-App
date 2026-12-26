import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// The plain text of a Word .docx file. Throws FormatException if it is not one.
String docxText(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  int u16(int i) => d.getUint16(i, Endian.little);
  int u32(int i) => d.getUint32(i, Endian.little);

  // A .docx is a zip: find its list of files at the end.
  var end = bytes.length - 22;
  while (end >= 0 && u32(end) != 0x06054b50) {
    end--;
  }
  if (end < 0) throw const FormatException('Not a Word file');
  var at = u32(end + 16);
  for (var i = 0; i < u16(end + 10); i++) {
    final nameLength = u16(at + 28);
    final name = utf8.decode(bytes.sublist(at + 46, at + 46 + nameLength), allowMalformed: true);
    if (name == 'word/document.xml') {
      final local = u32(at + 42);
      final start = local + 30 + u16(local + 26) + u16(local + 28);
      final packed = bytes.sublist(start, start + u32(at + 20));
      final method = u16(at + 10);
      if (method != 0 && method != 8) throw const FormatException('Unsupported file');
      return _text(utf8.decode(method == 0 ? packed : ZLibDecoder(raw: true).convert(packed)));
    }
    at += 46 + nameLength + u16(at + 30) + u16(at + 32);
  }
  throw const FormatException('Not a Word file');
}

String _text(String xml) {
  final out = StringBuffer();
  final parts = RegExp(r'<w:t(?: [^>]*)?>([^<]*)</w:t>|<w:tab/>|<w:br/>|</w:p>');
  for (final m in parts.allMatches(xml)) {
    final tag = m[0]!;
    out.write(m[1] ?? (tag == '<w:tab/>' ? '\t' : '\n'));
  }
  const names = {'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'"};
  return out.toString().replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|amp|lt|gt|quot|apos);'), (m) {
    final e = m[1]!;
    if (!e.startsWith('#')) return names[e]!;
    return String.fromCharCode(e.startsWith('#x') ? int.parse(e.substring(2), radix: 16) : int.parse(e.substring(1)));
  }).trim();
}
