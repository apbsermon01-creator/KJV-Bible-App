import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';
import 'sermons.dart';
import 'ai.dart';
import 'commentary.dart';

/// Turns "John 3:16" into a verse position.
Ref ref(String s) {
  final m = RegExp(r'^(.+) (\d+):(\d+)$').firstMatch(s)!;
  return Ref(store.books.indexWhere((b) => b.name == m[1]), int.parse(m[2]!) - 1, int.parse(m[3]!) - 1);
}

// Question, correct answer, two wrong answers, reference.
const quiz = [
  ['Who built the ark?', 'Noah', 'Moses', 'Abraham', 'Genesis 6:13'],
  ['Who was sold by his brothers?', 'Joseph', 'Benjamin', 'Esau', 'Genesis 37:28'],
  ['Who saw the burning bush?', 'Moses', 'Aaron', 'Joshua', 'Exodus 3:2'],
  ['Who killed Goliath?', 'David', 'Saul', 'Jonathan', '1 Samuel 17:50'],
  ['Who was swallowed by a great fish?', 'Jonah', 'Elijah', 'Amos', 'Jonah 1:17'],
  ['Who was put in the den of lions?', 'Daniel', 'Shadrach', 'Ezekiel', 'Daniel 6:16'],
  ['Where was Jesus born?', 'Bethlehem', 'Nazareth', 'Jerusalem', 'Matthew 2:1'],
  ['Who baptized Jesus?', 'John', 'Peter', 'Andrew', 'Matthew 3:13'],
  ['Who denied Jesus three times?', 'Peter', 'Thomas', 'Judas', 'Luke 22:61'],
  ['Who climbed a tree to see Jesus?', 'Zacchaeus', 'Nicodemus', 'Bartimaeus', 'Luke 19:4'],
  ['Who asked for wisdom to judge the people?', 'Solomon', 'David', 'Samuel', '1 Kings 3:9'],
  ['Who said, "whither thou goest, I will go"?', 'Ruth', 'Naomi', 'Orpah', 'Ruth 1:16'],
];

const topics = {
  'Faith': ['Hebrews 11:1', 'Romans 10:17', '2 Corinthians 5:7'],
  'Love': ['John 3:16', '1 Corinthians 13:4', '1 John 4:19'],
  'Peace': ['John 14:27', 'Philippians 4:7', 'Isaiah 26:3'],
  'Hope': ['Jeremiah 29:11', 'Romans 15:13', 'Psalms 42:11'],
  'Forgiveness': ['1 John 1:9', 'Ephesians 4:32', 'Psalms 103:12'],
  'Strength': ['Isaiah 41:10', 'Philippians 4:13', 'Psalms 46:1'],
};

// Name, summary, where to start reading.
const people = [
  ['Abraham', 'Left his home at God’s call and trusted the promise of a son.', 'Genesis 12:1'],
  ['Joseph', 'Went from slavery and prison to governing Egypt, and forgave his brothers.', 'Genesis 37:1'],
  ['Moses', 'Led Israel out of Egypt and received the law.', 'Exodus 2:1'],
  ['Ruth', 'A Moabite widow whose loyalty brought her into David’s family line.', 'Ruth 1:1'],
  ['David', 'Shepherd, king and psalmist, who sinned gravely and repented.', '1 Samuel 16:1'],
  ['Esther', 'A queen who risked her life to save her people.', 'Esther 2:1'],
  ['Peter', 'A fisherman who failed, was restored and led the early church.', 'Matthew 4:18'],
  ['Paul', 'A persecutor who became a missionary and letter writer.', 'Acts 9:1'],
];

void go(BuildContext c, Widget page) => Navigator.push(c, MaterialPageRoute(builder: (_) => page));

class StudyTab extends StatelessWidget {
  const StudyTab({super.key});
  @override
  Widget build(BuildContext context) => ListView(children: [
        ListTile(leading: const Icon(Icons.travel_explore), title: const Text('APB Bible Search (online)'), onTap: () => go(context, const AiPage())),
        ListTile(leading: const Icon(Icons.edit_note), title: const Text('Sermon notebook'), onTap: () => go(context, const SermonList())),
        ListTile(leading: const Icon(Icons.comment), title: const Text('Old Testament Commentary'), onTap: () => go(context, const TestamentCommentary(old: true))),
        ListTile(leading: const Icon(Icons.comment), title: const Text('New Testament Commentary'), onTap: () => go(context, const TestamentCommentary(old: false))),
        ListTile(leading: const Icon(Icons.quiz), title: const Text('Bible quiz'), onTap: () => go(context, const Quiz())),
        ExpansionTile(leading: const Icon(Icons.psychology), title: const Text('Memorise a verse'), children: [
          for (final r in {...store.marks.map(Ref.parse).map((r) => r.key), for (final t in topics.values) ref(t.first).key})
            ListTile(title: Text(store.title(Ref.parse(r))), onTap: () => go(context, Memorise(Ref.parse(r)))),
        ]),
        ExpansionTile(leading: const Icon(Icons.topic), title: const Text('Bible topics'), children: [
          for (final t in topics.entries)
            ExpansionTile(title: Text(t.key), children: [for (final s in t.value) verseTile(context, ref(s))]),
        ]),
        ExpansionTile(leading: const Icon(Icons.people), title: const Text('Character studies'), children: [
          for (final p in people)
            ListTile(title: Text(p[0]), subtitle: Text('${p[1]}\nStart at ${p[2]}'), onTap: () => open(context, ref(p[2]))),
        ]),
      ]);
}

class Quiz extends StatefulWidget {
  const Quiz({super.key});
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  final questions = [...quiz]..shuffle();
  int i = 0, score = 0;
  String? chosen;
  late List<String> options = mix();
  List<String> mix() => questions[i].sublist(1, 4)..shuffle();

  @override
  Widget build(BuildContext context) {
    final done = i == questions.length;
    final q = done ? null : questions[i];
    return Scaffold(
        appBar: AppBar(title: const Text('Bible quiz')),
        body: done
            ? Center(child: Text('You scored $score of ${questions.length}', style: Theme.of(context).textTheme.headlineSmall))
            : ListView(padding: const EdgeInsets.all(16), children: [
                Text('${i + 1}. ${q![0]}', style: Theme.of(context).textTheme.titleLarge),
                for (final o in options)
                  Card(
                      child: ListTile(
                          title: Text(o),
                          trailing: chosen == null
                              ? null
                              : o == q[1]
                                  ? const Icon(Icons.check, color: Colors.green)
                                  : o == chosen
                                      ? const Icon(Icons.close, color: Colors.red)
                                      : null,
                          onTap: chosen != null
                              ? null
                              : () => setState(() {
                                    chosen = o;
                                    if (o == q[1]) score++;
                                  }))),
                if (chosen != null) ...[
                  verseTile(context, ref(q[4])),
                  FilledButton(
                      onPressed: () => setState(() {
                            i++;
                            chosen = null;
                            if (i < questions.length) options = mix();
                          }),
                      child: const Text('Next')),
                ],
              ]));
  }
}

class Memorise extends StatefulWidget {
  const Memorise(this.verse, {super.key});
  final Ref verse;
  @override
  State<Memorise> createState() => _MemoriseState();
}

class _MemoriseState extends State<Memorise> {
  int level = 0;
  @override
  Widget build(BuildContext context) {
    final words = store.text(widget.verse).trim().split(RegExp(r'\s+'));
    String show(int n) {
      final hide = (level == 1 && n % 3 == 2) || (level == 2 && n % 2 == 1) || level == 3;
      if (!hide) return words[n];
      return level == 3 ? '${words[n][0]}…' : '_____';
    }

    return Scaffold(
        appBar: AppBar(title: Text(store.title(widget.verse))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text([for (var n = 0; n < words.length; n++) show(n)].join(' '), style: TextStyle(fontSize: store.size + 2, height: 1.6)),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => setState(() => level = (level + 1) % 4), child: Text(level == 3 ? 'Show full verse' : 'Hide more words')),
        ]));
  }
}
