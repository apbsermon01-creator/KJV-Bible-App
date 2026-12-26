import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the whole KJV is bundled', () {
    final books = jsonDecode(File('assets/kjv.json').readAsStringSync()) as List;
    final chapters = [for (final b in books) ...b['c'] as List];
    expect(books.length, 66);
    expect(chapters.length, 1189);
    expect(chapters.fold<int>(0, (n, c) => n + (c as List).length), 31102);
  });
}
