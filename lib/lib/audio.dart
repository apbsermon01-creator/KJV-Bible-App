import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'data.dart';

final speeds = {0.4: '0.8×', 0.5: '1×', 0.65: '1.3×', 0.8: '1.6×'};

class Listen extends StatefulWidget {
  const Listen(this.start, {super.key});
  final Ref start;
  @override
  State<Listen> createState() => _ListenState();
}

class _ListenState extends State<Listen> {
  final tts = FlutterTts();
  late int b = widget.start.b, c = widget.start.c, v = widget.start.v;
  bool playing = false;
  double rate = 0.5;

  @override
  void initState() {
    super.initState();
        tts.setCompletionHandler(() {
      if (mounted && playing) step(1);
    });
    tts.setErrorHandler((message) {
      if (!mounted) return;
      setState(() => playing = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The phone voice could not play. Check its text-to-speech settings.')));
    });
  }

  @override
  void dispose() {
    playing = false;
    tts.stop();
    super.dispose();
  }

  Future<void> speak() async {
    await tts.stop();
    await tts.setLanguage(const {'kjv': 'en-US', 'tl': 'fil-PH', 'ilo': 'fil-PH'}[store.version]!);
    await tts.setSpeechRate(rate);
    if (mounted && playing) await tts.speak(store.chapter(b, c)[v]);
  }

  void jump(int nb, int nc, int nv) {
    setState(() {
      b = nb;
      c = nc;
      v = nv;
    });
    store.update(() => store.listen = Ref(b, c, v));
    if (playing) speak();
  }

  void chapter(int dir, {bool atEnd = false}) {
    var nb = b, nc = c + dir;
    if (nc < 0) {
      if (b == 0) return;
      nb--;
      nc = store.books[nb].chapters.length - 1;
    } else if (nc >= store.books[b].chapters.length) {
      if (b == 65) {
        setState(() => playing = false);
        return;
      }
      nb++;
      nc = 0;
    }
    jump(nb, nc, atEnd ? store.books[nb].chapters[nc].length - 1 : 0);
  }

  void step(int dir) {
    final n = v + dir;
    if (n < 0) {
      chapter(-1, atEnd: true);
    } else if (n >= store.books[b].chapters[c].length) {
      chapter(1);
    } else {
      jump(b, c, n);
    }
  }

  void toggle() {
    setState(() => playing = !playing);
    if (playing) {
      store.update(() => store.listen = Ref(b, c, v));
      speak();
    } else {
      tts.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final verses = store.chapter(b, c);
    Widget button(IconData i, String tip, VoidCallback f) => IconButton(iconSize: 34, tooltip: tip, icon: Icon(i), onPressed: f);
    return Scaffold(
        appBar: AppBar(title: Text('Listen · ${store.books[b].name} ${c + 1}')),
        body: Column(children: [
          LinearProgressIndicator(value: (v + 1) / verses.length),
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Text('${v + 1}  ${verses[v]}', style: TextStyle(fontSize: store.size + 3, height: 1.6)))),
          Text('Verse ${v + 1} of ${verses.length}'),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            button(Icons.fast_rewind, 'Previous chapter', () => chapter(-1)),
            button(Icons.skip_previous, 'Previous verse', () => step(-1)),
            button(playing ? Icons.pause_circle : Icons.play_circle, playing ? 'Pause' : 'Play', toggle),
            button(Icons.skip_next, 'Next verse', () => step(1)),
            button(Icons.fast_forward, 'Next chapter', () => chapter(1)),
          ]),
          SafeArea(
              child: Wrap(spacing: 8, children: [
            for (final s in speeds.entries)
              ChoiceChip(
                  label: Text(s.value),
                  selected: rate == s.key,
                  onSelected: (_) {
                    setState(() => rate = s.key);
                    if (playing) speak();
                  }),
          ])),
        ]));
  }
}
