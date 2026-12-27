import 'dart:convert';
import 'dart:typed_data';

int _crc(List<int> data) {
  var c = 0xffffffff;
  for (final byte in data) {
    c ^= byte;
    for (var i = 0; i < 8; i++) {
      c = c & 1 == 1 ? (c >> 1) ^ 0xedb88320 : c >> 1;
    }
  }
  return c ^ 0xffffffff;
}

String _xml(String s) => s
    .replaceAll(RegExp(r'[\x00-\x08\x0B-\x1F]'), '')
    .replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// A simple Word file: one paragraph per line, headings in bold.
Uint8List makeDocx(String text) {
  final body = StringBuffer();
  for (var line in text.replaceAll('**', '').split('\n')) {
    final marked = line.startsWith('#');
    line = line.replaceFirst(RegExp(r'^#+\s*'), '');
    final capitals = line.trim().length > 3 && line == line.toUpperCase() && line.contains(RegExp('[A-Z]'));
    final bold = marked || capitals ? '<w:rPr><w:b/></w:rPr>' : '';
    body.write('<w:p><w:r>$bold<w:t xml:space="preserve">${_xml(line)}</w:t></w:r></w:p>');
  }
  const head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  return _zip({
    '[Content_Types].xml': '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
    '_rels/.rels': '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>',
    'word/document.xml': '$head<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>$body</w:body></w:document>',
  });
}

/// An uncompressed zip, which is all a .docx needs.
Uint8List _zip(Map<String, String> files) {
  final out = <int>[], list = <int>[];
  List<int> n2(int v) => [v & 255, (v >> 8) & 255];
  List<int> n4(int v) => [...n2(v), ...n2(v >> 16)];
  for (final f in files.entries) {
    final name = utf8.encode(f.key), data = utf8.encode(f.value);
    final common = [...n2(20), ...n2(0x800), ...n2(0), ...n4(0x00210000), ...n4(_crc(data)), ...n4(data.length), ...n4(data.length), ...n2(name.length), ...n2(0)];
    list.addAll([...n4(0x02014b50), ...n2(20), ...common, ...n2(0), ...n2(0), ...n2(0), ...n4(0), ...n4(out.length), ...name]);
    out.addAll([...n4(0x04034b50), ...common, ...name, ...data]);
  }
  final start = out.length;
  out.addAll(list);
  out.addAll([...n4(0x06054b50), ...n4(0), ...n2(files.length), ...n2(files.length), ...n4(list.length), ...n4(start), ...n2(0)]);
  return Uint8List.fromList(out);
}
