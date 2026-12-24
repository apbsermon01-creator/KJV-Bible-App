import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Book {
  Book(this.name, this.chapters);
  final String name;
  final List<List<String>> chapters;
}

/// A verse position: book index, chapter and verse (both from 0).
class Ref {
  const Ref(this.b, this.c, this.v);
  final int b, c, v;
  String get key => '$b.$c.$v';
  static Ref parse(String k) {
    final p = k.split('.').map(int.parse).toList();
    return Ref(p[0], p[1], p[2]);
  }
}

class Store extends ChangeNotifier {
  late SharedPreferences _p;
  List<Book> books = [];
  Set<String> marks = {};
  Map<String, int> highlights = {};
  Map<String, String> notes = {};
  double size = 19;
  bool dark = false;
  Ref last = const Ref(0, 0, 0);

  Future<void> load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/kjv.json')) as List;
    books = [
      for (final b in raw)
        Book(b['n'], [for (final c in b['c']) List<String>.from(c)])
    ];
    _p = await SharedPreferences.getInstance();
    marks = (_p.getStringList('marks') ?? []).toSet();
    highlights = Map<String, int>.from(jsonDecode(_p.getString('hl') ?? '{}'));
    notes = Map<String, String>.from(jsonDecode(_p.getString('notes') ?? '{}'));
    size = _p.getDouble('size') ?? 19;
    dark = _p.getBool('dark') ?? false;
    last = Ref.parse(_p.getString('last') ?? '0.0.0');
  }

  String text(Ref r) => books[r.b].chapters[r.c][r.v];
  String title(Ref r) => '${books[r.b].name} ${r.c + 1}:${r.v + 1}';

  void update(VoidCallback change) {
    change();
    _p.setStringList('marks', marks.toList());
    _p.setString('hl', jsonEncode(highlights));
    _p.setString('notes', jsonEncode(notes));
    _p.setDouble('size', size);
    _p.setBool('dark', dark);
    _p.setString('last', last.key);
    notifyListeners();
  }

  Ref verseOfDay() {
    const picks = ['42.2.15', '18.22.0', '19.2.4', '49.3.12', '44.7.27', '22.39.30', '23.28.10', '39.10.27', '5.0.8', '18.45.0'];
    final day = DateTime.now().difference(DateTime(2026)).inDays;
    return Ref.parse(picks[day % picks.length]);
  }
}

final store = Store();
