import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

// Original short reflections: verse key (book.chapter.verse from 0), title, thought, prayer.
const devotionals = [
  ['19.2.4', 'Lean on Him', 'You do not need the whole road in view to take the next step. Name the decision you keep turning over, and hand it to God before you act.', 'Lord, guide my choices today.'],
  ['18.45.0', 'A present help', 'The psalm does not promise a life without trouble. It promises company in it.', 'Father, be my refuge in what I face.'],
  ['39.10.27', 'Come and rest', 'The invitation is for the tired, not only the strong. Come as you are.', 'Jesus, I bring you what weighs on me.'],
  ['49.3.5', 'Worry into prayer', 'Turn each worry into a request, and add one thing you are thankful for.', 'God, here are my concerns, and my thanks.'],
  ['22.39.30', 'Strength renewed', 'Waiting is not wasted when it is spent trusting.', 'Lord, renew my strength as I wait.'],
  ['44.7.27', 'Working for good', 'Not everything that happens is good, yet God is able to work within all of it.', 'Help me trust you with what I cannot understand.'],
  ['24.2.21', 'New mercies', 'Yesterday does not have to set the terms for today.', 'Thank you for mercy this morning.'],
  ['5.0.8', 'Courage', 'Courage is moving forward while fear is still talking.', 'Be with me wherever I go today.'],
  ['59.4.6', 'He cares', 'You are invited to hand over your cares because you matter to Him.', 'I give you my anxious thoughts.'],
  ['58.0.4', 'Ask for wisdom', 'Not knowing what to do is a good reason to ask.', 'Give me wisdom for today.'],
];

int get today => DateTime.now().difference(DateTime(2026)).inDays;

class PrayerTab extends StatelessWidget {
  const PrayerTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final d = devotionals[today % devotionals.length];
        final verse = Ref.parse(d[0]);
        return ListView(padding: const EdgeInsets.all(12), children: [
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text("Today's devotional: ${d[1]}", style: Theme.of(context).textTheme.titleMedium),
                    verseTile(context, verse),
                    Text(d[2]),
                    const SizedBox(height: 8),
                    Text('Prayer: ${d[3]}', style: const TextStyle(fontStyle: FontStyle.italic)),
                  ]))),
          ExpansionTile(title: const Text('Prayers from Scripture'), children: [
            for (final p in const [
              ["The Lord's Prayer (Matthew 6:9)", '39.5.8'],
              ['Psalm 23', '18.22.0'],
              ['Psalm 51, for forgiveness', '18.50.0'],
              ['Psalm 91, for protection', '18.90.0'],
              ['Psalm 121, for help', '18.120.0'],
            ])
              ListTile(title: Text(p[0]), onTap: () => open(context, Ref.parse(p[1]))),
          ]),
          ListTile(
              title: Text('My prayer journal', style: Theme.of(context).textTheme.titleLarge),
              trailing: IconButton(tooltip: 'Add prayer', icon: const Icon(Icons.add), onPressed: () => addPrayer(context))),
          if (store.prayers.isEmpty) const ListTile(title: Text('Tap + to write a prayer. It stays on this phone.')),
          for (final p in store.prayers)
            Card(
                child: CheckboxListTile(
              value: p['answered'] == true,
              onChanged: (v) => store.update(() => p['answered'] = v),
              title: Text(p['text']),
              subtitle: Text('${p['date']}${p['answered'] == true ? ' · Answered' : ''}'),
              secondary: IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => deletePrayer(context, p)),
            )),
        ]);
      });
}

Future<void> addPrayer(BuildContext context) async {
  var typed = '';
  final text = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
            title: const Text('New prayer'),
            content: TextField(autofocus: true, maxLines: 5, onChanged: (t) => typed = t),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(d, typed), child: const Text('Save')),
            ],
          ));
  if (text == null || text.trim().isEmpty) return;
  final date = DateTime.now().toString().substring(0, 10);
  store.update(() => store.prayers.insert(0, {'text': text.trim(), 'date': date, 'answered': false}));
}

Future<void> deletePrayer(BuildContext context, Map<String, dynamic> p) async {
  final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
            title: const Text('Delete this prayer?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
              TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
            ],
          ));
  if (yes == true) store.update(() => store.prayers.remove(p));
}
