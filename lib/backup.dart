import 'dart:convert';
import 'dart:io';
import 'package:file_selector/file_selector.dart' hide XFile;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';

String makeBackup() => jsonEncode({
      'app': 'kjv_bible',
      'marks': store.marks.toList(),
      'hl': store.highlights,
      'notes': store.notes,
      'col': store.collections,
      'history': store.history,
      'done': store.done.toList(),
      'days': store.readDays.toList(),
      'custom': store.custom.toList(),
      'prayers': store.prayers,
      'sermons': store.sermons,
      'saved': store.saved,
      'edits': store.edits,
      'size': store.size,
      'dark': store.dark,
      'last': store.last.key,
      'listen': store.listen?.key,
    });

/// Replaces saved data with a backup. Throws, changing nothing, if the text is damaged.
void restoreBackup(String text) {
  final m = jsonDecode(text.trim()) as Map<String, dynamic>;
  if (m['app'] != 'kjv_bible') throw const FormatException('Not a backup');
  // A verse that does not exist would crash a screen later, so check each one.
  String verse(dynamic k) {
    store.text(Ref.parse(k as String));
    return k;
  }

  List<String> strings(dynamic x) => List<String>.from(x as List);
  final marks = strings(m['marks']).map(verse).toSet();
  final highlights = {for (final e in (m['hl'] as Map).entries) verse(e.key): e.value as int};
  final notes = {for (final e in (m['notes'] as Map).entries) verse(e.key): e.value as String};
  final collections = {
    for (final e in (m['col'] as Map).entries) e.key as String: strings(e.value).map(verse).toList()
  };
  final history = strings(m['history']).map(verse).toList();
  final done = strings(m['done']).toSet();
  final days = strings(m['days']).toSet();
  final custom = strings(m['custom']).toSet();
  for (final s in custom) {
    final p = s.split(':').map(int.parse).toList();
    if (p[0] < 0 || p[1] > 65 || p[0] > p[1] || p[2] < 1) throw const FormatException('Bad plan');
  }
  final prayers = [
    for (final p in m['prayers'] as List)
      <String, dynamic>{'text': p['text'] as String, 'date': p['date'] as String, 'answered': p['answered'] == true}
  ];
  // Backups made before the notebook existed keep the sermons already here.
  final sermons = m['sermons'] == null
      ? store.sermons
      : [
          for (final s in m['sermons'] as List)
            <String, String>{for (final k in ['title', 'speaker', 'date', 'passage', 'notes']) k: s[k] as String, 'category': s['category'] as String? ?? ''}
        ];
  final saved = m['saved'] == null
      ? store.saved
      : [
          for (final s in m['saved'] as List)
            <String, String>{for (final k in ['title', 'testament', 'text']) k: s[k] as String, if (s['chapter'] != null) 'chapter': s['chapter'] as String}
        ];
  final edits = m['edits'] == null ? store.edits : {for (final e in (m['edits'] as Map).entries) verse(e.key): e.value as String};
  final size = (m['size'] as num).toDouble().clamp(15, 35).toDouble();
  final dark = m['dark'] as bool;
  final last = Ref.parse(verse(m['last']));
  final listen = m['listen'] == null ? null : Ref.parse(verse(m['listen']));

  store.update(() {
    store.marks = marks;
    store.highlights = highlights;
    store.notes = notes;
    store.collections = collections;
    store.history = history;
    store.done = done;
    store.readDays = days;
    store.custom = custom;
    store.prayers = prayers;
    store.sermons = sermons;
    store.saved = saved;
    store.edits = edits;
    store.size = size;
    store.dark = dark;
    store.last = last;
    store.listen = listen;
  });
}

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final field = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void say(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> saveToDrive() async {
    try {
      final date = DateTime.now().toString().substring(0, 10);
      final file = File('${Directory.systemTemp.path}/kjv-bible-backup-$date.json');
      await file.writeAsString(makeBackup());
      await Share.shareXFiles([XFile(file.path, mimeType: 'application/json')]);
    } catch (_) {
      if (mounted) say('The backup file could not be made.');
    }
  }

  Future<void> restoreFromFile() async {
    try {
      // Some Drive apps report a .json file as plain or unknown data.
      final file = await openFile(acceptedTypeGroups: const [
        XTypeGroup(label: 'Backup', extensions: ['json'], mimeTypes: ['application/json', 'text/plain', 'application/octet-stream'])
      ]);
      if (file == null) return;
      final text = utf8.decode(await file.readAsBytes());
      if (!mounted) return;
      field.text = text;
      await restore();
    } catch (_) {
      if (mounted) say('That file could not be read.');
    }
  }

  Future<void> restore() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
              title: const Text('Replace your saved data?'),
              content: const Text('Bookmarks, notes, prayers and progress on this phone will be replaced by the backup.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Replace')),
              ],
            ));
    if (yes != true || !mounted) return;
    try {
      restoreBackup(field.text);
      say('Backup restored');
    } catch (_) {
      say('That is not a complete backup. Nothing was changed.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Backup and restore')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Back up: send the text to your email or a notes app and keep it private. It contains your notes, sermons and prayers.'),
        const Text('Automatic: if Google backup is on in your phone’s settings, Android also backs up this app to your Google account, usually about once a day. It is not instant, so save a file before uninstalling.'),
        const Divider(height: 40),
        FilledButton.icon(icon: const Icon(Icons.add_to_drive), label: const Text('Save backup to Google Drive'), onPressed: saveToDrive),
        const Text('In the list that opens, choose Drive, then Save.'),
        OutlinedButton.icon(icon: const Icon(Icons.cloud_download), label: const Text('Restore from Google Drive'), onPressed: restoreFromFile),
        const Divider(height: 40),
        FilledButton.icon(icon: const Icon(Icons.share), label: const Text('Share backup'), onPressed: () => Share.share(makeBackup(), subject: 'KJV Bible backup')),
        OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy backup'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: makeBackup()));
              if (mounted) say('Copied. Paste it somewhere safe now.');
            }),
        const Divider(height: 40),
        const Text('Restore: paste the whole backup text here.'),
        TextField(controller: field, maxLines: 6, decoration: const InputDecoration(border: OutlineInputBorder())),
        FilledButton(onPressed: restore, child: const Text('Restore')),
      ]));
}
