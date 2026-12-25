import 'dart:convert';
import 'package:flutter/foundation.dart';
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
  Map<String, List<String>> collections = {};
  List<String> history = [];
  Set<String> done = {}, readDays = {}, custom = {};
  List<Map<String, dynamic>> prayers = [];
  Ref? listen;
  List<Map<String, String>> sermons = [];
  Map<String, List<String>> commentary = {};
  double size = 19;
  bool dark = false;
  Ref last = const Ref(0, 0, 0);

  Future<void> load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/kjv.json')) as List;
    books = [
      for (final b in raw)
        Book(b['n'], [for (final c in b['c']) List<String>.from(c)])
    ];
    final notesOn = jsonDecode(await rootBundle.loadString('assets/commentary.json')) as Map;
    commentary = {for (final e in notesOn.entries) e.key as String: List<String>.from(e.value)};
    _p = await SharedPreferences.getInstance();
    marks = (_p.getStringList('marks') ?? []).toSet();
    highlights = Map<String, int>.from(jsonDecode(_p.getString('hl') ?? '{}'));
    notes = Map<String, String>.from(jsonDecode(_p.getString('notes') ?? '{}'));
    collections = {
      for (final e in (jsonDecode(_p.getString('col') ?? '{}') as Map).entries)
        e.key as String: List<String>.from(e.value)
    };
    history = _p.getStringList('history') ?? [];
    done = (_p.getStringList('done') ?? []).toSet();
    readDays = (_p.getStringList('days') ?? []).toSet();
    custom = (_p.getStringList('custom') ?? []).toSet();
    prayers = [
      for (final p in jsonDecode(_p.getString('prayers') ?? '[]') as List)
        Map<String, dynamic>.from(p)
    ];
    final heard = _p.getString('listen');
    if (heard != null) listen = Ref.parse(heard);
    sermons = [
      for (final s in jsonDecode(_p.getString('sermons') ?? '[]') as List)
        Map<String, String>.from(s)
    ];
    size = _p.getDouble('size') ?? 19;
    dark = _p.getBool('dark') ?? false;
    last = Ref.parse(_p.getString('last') ?? '0.0.0');
  }

  String text(Ref r) => books[r.b].chapters[r.c][r.v];
  String title(Ref r) => '${books[r.b].name} ${r.c + 1}:${r.v + 1}';

  final _saved = <String, String>{};

  void _string(String k, String v) {
    if (_saved[k] == v) return;
    _saved[k] = v;
    _p.setString(k, v);
  }

  void _list(String k, List<String> v) {
    final joined = v.join('|');
    if (_saved[k] == joined) return;
    _saved[k] = joined;
    _p.setStringList(k, v);
  }

  /// Lower-case text for search, built once on the first search.
  late final List<List<List<String>>> plain = [
    for (final b in books)
      [
        for (final c in b.chapters)
          [for (final v in c) v.toLowerCase().replaceAll('’', "'")]
      ]
  ];

  void update(VoidCallback change) {
    change();
    _list('marks', marks.toList());
    _string('hl', jsonEncode(highlights));
    _string('notes', jsonEncode(notes));
    _string('col', jsonEncode(collections));
    _list('history', history);
    _list('done', done.toList());
    _list('days', readDays.toList());
    _list('custom', custom.toList());
    _string('prayers', jsonEncode(prayers));
    if (listen != null) _string('listen', listen!.key);
    _string('sermons', jsonEncode(sermons));
    _p.setDouble('size', size);
    _p.setBool('dark', dark);
    _string('last', last.key);
    notifyListeners();
  }

  void visit(Ref r) => update(() {
        last = r;
        final chapter = '${r.b}.${r.c}.0';
        history.remove(chapter);
        history.insert(0, chapter);
        if (history.length > 50) history.removeLast();
      });

  String _date(DateTime t) => '${t.year}-${t.month}-${t.day}';

  /// Ticking or unticking a plan day. A tick counts today toward the streak.
  void complete(String key, bool value) => update(() {
        if (value) {
          done.add(key);
          readDays.add(_date(DateTime.now()));
        } else {
          done.remove(key);
        }
      });

  int streak() {
    final now = DateTime.now();
    DateTime back(int n) => DateTime(now.year, now.month, now.day - n);
    var i = readDays.contains(_date(now)) ? 0 : 1;
    var count = 0;
    while (readDays.contains(_date(back(i++)))) {
      count++;
    }
    return count;
  }

  Ref verseOfDay() {
    const picks = ['42.2.15', '18.22.0', '19.2.4', '49.3.12', '44.7.27', '22.39.30', '23.28.10', '39.10.27', '5.0.8', '18.45.0'];
    final day = DateTime.now().difference(DateTime(2026)).inDays;
    return Ref.parse(picks[day % picks.length]);
  }
}

final store = Store();
