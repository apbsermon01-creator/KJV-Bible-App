import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kjv_bible/backup.dart';
import 'package:kjv_bible/data.dart';
import 'package:kjv_bible/learn.dart';
import 'package:kjv_bible/main.dart';
import 'package:kjv_bible/screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await store.load();
  });

  test('a backup restores, and damaged text changes nothing', () {
    store.update(() => store.notes['0.0.0'] = 'kept');
    final saved = makeBackup();
    store.update(store.notes.clear);
    restoreBackup(saved);
    expect(store.notes['0.0.0'], 'kept');
    expect(() => restoreBackup(saved.substring(0, 40)), throwsFormatException);
    expect(store.notes['0.0.0'], 'kept');
  });

  testWidgets('every tab opens on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const App());
    for (final icon in [Icons.menu_book, Icons.event_note, Icons.favorite, Icons.school, Icons.bookmark, Icons.home]) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(icon)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('search finds words with an apostrophe', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Search())));
    await tester.enterText(find.byType(TextField), "lord's");
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.textContaining('0 found'), findsNothing);
  });

  testWidgets('memorise can hide words in every verse offered', (tester) async {
    for (final list in topics.values) {
      await tester.pumpWidget(MaterialApp(home: Memorise(ref(list.first), key: UniqueKey())));
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Hide more words'));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    }
  });
}
