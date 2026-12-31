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
  const Ref(this.b, this.c, this.v, [this.n = 1]);
  /// How many verses, for a passage such as Romans 8:38-39.
  final int n;
  final int b, c, v;
  String get key => '$b.$c.$v';
  static Ref parse(String k) {
    final p = k.split('.').map(int.parse).toList();
    return Ref(p[0], p[1], p[2], p.length > 3 ? p[3] : 1);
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
  static const versions = {'kjv': 'KJV', 'tl': 'Ang Dating Biblia 1905', 'ilo': 'Ilocano ULB, Door43, CC BY-SA 4.0'};
  String version = 'kjv';
  List<List<List<String>>>? _other; // null means KJV

  String get label => versions[version]!;

  List<String> chapter(int b, int c) => _other?[b][c] ?? books[b].chapters[c];

  Future<void> setVersion(String v) async {
    if (v != 'kjv') {
      final raw = jsonDecode(await rootBundle.loadString('assets/$v.json')) as List;
      _other = [
        for (final b in raw)
          [
            for (final c in b)
              [for (final t in c) t == '' ? '(Not in this translation)' : t as String]
          ]
      ];
    } else {
      _other = null;
    }
    version = v;
    _plain = null;
    _p.setString('version', v);
    notifyListeners();
  }

  List<Map<String, String>> saved = [];
  Map<String, String> edits = {};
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
    final chosen = _p.getString('version') ?? 'kjv';
    if (versions.containsKey(chosen)) await setVersion(chosen);
    saved = [
      for (final s in jsonDecode(_p.getString('savedCommentary') ?? '[]') as List)
        Map<String, String>.from(s)
    ];
    edits = Map<String, String>.from(jsonDecode(_p.getString('edits') ?? '{}'));
    size = _p.getDouble('size') ?? 19;
    dark = _p.getBool('dark') ?? false;
    last = Ref.parse(_p.getString('last') ?? '0.0.0');
  }

  String text(Ref r) => chapter(r.b, r.c).sublist(r.v, r.v + r.n).join(' ');
  String title(Ref r) => '${books[r.b].name} ${r.c + 1}:${r.v + 1}${r.n > 1 ? '-${r.v + r.n}' : ''}';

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
  List<List<List<String>>>? _plain;
  List<List<List<String>>> get plain => _plain ??= [
    for (var b = 0; b < books.length; b++)
      [
        for (var c = 0; c < books[b].chapters.length; c++)
          [for (final v in chapter(b, c)) v.toLowerCase().replaceAll('’', "'")]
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
    _string('edits', jsonEncode(edits));
    _string('savedCommentary', jsonEncode(saved));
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
    const picks = [
      '18.114.2', '22.45.9', '26.3.34', '19.18.20', '44.10.35', '17.41.1', '18.134.5', '48.0.10', '18.102.18', '22.13.26', '48.0.3', '48.0.4', '44.7.28', '44.7.29', '44.8.10', '44.8.15', '54.0.8', '52.1.12', '43.12.47', '59.0.1', '44.2.9', '44.2.10', '44.2.22', '48.1.0', '23.16.8', '42.5.43', '42.5.64', '45.1.13', '42.2.2', '44.7.6', '42.0.12', '55.2.4', '58.0.17', '25.35.25', '25.35.26', '42.4.20', '48.1.3', '48.1.4', '44.8.14', '45.2.6', '39.0.20', '42.9.10', '42.9.14', '42.18.29', '57.9.13', '22.52.4', '59.1.23', '50.0.13', '57.8.11', '44.4.7', '42.9.27', '42.9.28', '44.7.34', '44.7.37.2', '59.0.4', '64.0.23', '49.0.5', '54.0.11', '57.6.24', '61.4.10', '57.10.0', '57.10.5', '46.4.6', '48.1.9', '47.4.21', '47.4.22', '50.2.1', '44.11.0', '32.5.7', '51.4.17', '18.118.104', '54.2.15', '42.16.16', '18.45.9', '49.3.5', '51.4.16', '18.33.0', '57.12.14', '18.99.1', '5.0.7', '44.7.27', '24.2.21.2', '18.22.0', '18.36.4', '19.2.4', '22.40.9', '18.120.1', '33.0.6', '4.30.7', '18.26.0', '50.0.17', '48.4.24', '43.19.27', '45.9.30', '59.4.6', '46.11.8', '65.20.3', '42.13.2', '45.14.56', '65.4.12', '42.2.15', '49.3.12', '22.39.30', '23.28.10', '39.10.27', '5.0.8', '18.45.0'
    ];
    final day = DateTime.now().difference(DateTime(2026)).inDays;
    return Ref.parse(picks[day % picks.length]);
  }
}

final store = Store();
