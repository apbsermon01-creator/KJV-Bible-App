import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const App());
}

// Built once, not on every saved change.
final light = ThemeData(
    colorSchemeSeed: const Color(0xFF7A4E2D),
    scaffoldBackgroundColor: const Color(0xFFFBF6EC));
final night = ThemeData(
    colorSchemeSeed: const Color(0xFF7A4E2D), brightness: Brightness.dark);

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (_, __) => MaterialApp(
          title: 'KJV Bible',
          debugShowCheckedModeBanner: false,
          themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
          theme: light,
          darkTheme: night,
          home: const Shell(),
        ),
      );
}
