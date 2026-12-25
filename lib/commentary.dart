import 'package:flutter/material.dart';
import 'data.dart';

class CommentaryPage extends StatelessWidget {
  const CommentaryPage(this.b, this.c, {super.key});
  final int b, c;
  @override
  Widget build(BuildContext context) {
    final list = store.commentary['$b.$c']!;
    return Scaffold(
        appBar: AppBar(title: Text('${store.books[b].name} ${c + 1} commentary')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('AI-written from an Absolute Predestinarian Primitive Baptist viewpoint. Not Scripture, and not an official church statement. Prove all things by the Bible.', style: TextStyle(fontStyle: FontStyle.italic)),
          for (var v = 0; v < list.length; v++) ...[
            const Divider(height: 32),
            Text('${v + 1}  ${store.books[b].chapters[c][v]}', style: TextStyle(fontSize: store.size, fontFamily: 'serif')),
            const SizedBox(height: 8),
            Text(list[v], style: TextStyle(fontSize: store.size - 2)),
          ],
        ]));
  }
}
