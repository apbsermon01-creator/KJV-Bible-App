import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

class Plan {
  const Plan(this.id, this.name, this.books, this.days);
  final String id, name;
  final List<int> books;
  final int days;
}

List<int> span(int a, int b) => [for (var i = a; i <= b; i++) i];

List<Plan> allPlans() => [
      Plan('30', 'Bible in 30 days (intensive)', span(0, 65), 30),
      Plan('90', 'Bible in 90 days', span(0, 65), 90),
      Plan('365', 'Bible in one year', span(0, 65), 365),
      Plan('ot', 'Old Testament', span(0, 38), 270),
      Plan('nt', 'New Testament', span(39, 65), 90),
      Plan('gospels', 'The Gospels', span(39, 42), 30),
      const Plan('pp', 'Psalms and Proverbs', [18, 19], 60),
      for (final s in store.custom) fromCustom(s),
    ];

Plan fromCustom(String s) {
  final p = s.split(':').map(int.parse).toList();
  return Plan('c$s', '${store.books[p[0]].name} to ${store.books[p[1]].name}', span(p[0], p[1]), p[2]);
}

int chapterCount(List<int> books) => books.fold(0, (n, b) => n + store.books[b].chapters.length);

/// The chapters for one day, spread as evenly as possible.
List<Ref> reading(Plan p, int day) {
  final all = [
    for (final b in p.books)
      for (var c = 0; c < store.books[b].chapters.length; c++) Ref(b, c, 0)
  ];
  return all.sublist(day * all.length ~/ p.days, (day + 1) * all.length ~/ p.days);
}

int doneCount(Plan p) => store.done.where((k) => k.startsWith('${p.id}/')).length;

class Plans extends StatelessWidget {
  const Plans({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(children: [
            for (final p in allPlans())
              ListTile(
                  title: Text(p.name),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${doneCount(p)} of ${p.days} days'),
                    LinearProgressIndicator(value: doneCount(p) / p.days),
                  ]),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlanPage(p)))),
            TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Create a custom plan'),
                onPressed: () => createPlan(context)),
          ]));
}

class PlanPage extends StatelessWidget {
  const PlanPage(this.plan, {super.key});
  final Plan plan;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(plan.name)),
      body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView.builder(
              itemCount: plan.days,
              itemBuilder: (context, day) {
                final key = '${plan.id}/$day';
                return Card(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CheckboxListTile(
                      title: Text('Day ${day + 1}'),
                      value: store.done.contains(key),
                      onChanged: (v) => store.complete(key, v ?? false)),
                  Wrap(children: [
                    for (final r in reading(plan, day))
                      TextButton(
                          onPressed: () => open(context, r),
                          child: Text('${store.books[r.b].name} ${r.c + 1}')),
                  ]),
                ]));
              })));
}

Future<void> createPlan(BuildContext context) async {
  var first = 0, last = 0;
  var days = '30';
  final made = await showDialog<String>(
      context: context,
      builder: (d) => StatefulBuilder(builder: (d, set) {
            Widget pick(int value, void Function(int) f) => DropdownButton<int>(
                isExpanded: true,
                value: value,
                items: [for (var i = 0; i < 66; i++) DropdownMenuItem(value: i, child: Text(store.books[i].name))],
                onChanged: (v) => set(() => f(v!)));
            return AlertDialog(
                title: const Text('Custom plan'),
                content: SingleChildScrollView(
                    child: Column(children: [
                  const Text('From'),
                  pick(first, (v) {
                    first = v;
                    if (last < v) last = v;
                  }),
                  const Text('To'),
                  pick(last, (v) {
                    last = v;
                    if (first > v) first = v;
                  }),
                  TextFormField(
                      initialValue: days,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Number of days'),
                      onChanged: (t) => days = t),
                ])),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                  TextButton(
                      onPressed: () {
                        final n = int.tryParse(days) ?? 0;
                        if (n < 1) return;
                        // Never more days than chapters, so no day is empty.
                        final max = chapterCount(span(first, last));
                        Navigator.pop(d, '$first:$last:${n > max ? max : n}');
                      },
                      child: const Text('Create')),
                ]);
          }));
  if (made != null) store.update(() => store.custom.add(made));
}
