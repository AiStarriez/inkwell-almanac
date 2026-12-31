import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkwell_almanac/model/look.dart';
import 'package:inkwell_almanac/services/sound.dart';
import 'package:inkwell_almanac/ui/front_page.dart';
import 'package:inkwell_almanac/ui/splash_page.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);

  Map<String, dynamic> stored(TestApp app, String date, GameType game) =>
      jsonDecode(app.prefs.getString('attempt/$date/${game.key}')!)
          as Map<String, dynamic>;

  testWidgets('the front page shows the day', (tester) async {
    await TestApp.start(tester);
    expect(find.text('Friday, 27 November 2026'), findsOneWidget);
    expect(find.text('NO. 1 · AUTUMN EDITION'), findsOneWidget);
    expect(find.text('FOUR PUZZLES FOR A QUIET MORNING'), findsOneWidget);
    expect(find.text('0 of 4'), findsOneWidget);
  });

  testWidgets('solving all four inks the sketch and it survives a restart', (
    tester,
  ) async {
    final app = await TestApp.start(tester);
    for (final game in GameType.values) {
      app.now = app.now.add(const Duration(minutes: 5));
      await app.solve(game);
      expect(find.text('SOLVED'), findsOneWidget, reason: game.key);
      if (game != GameType.values.last) await app.home();
    }
    await app.tap(RegExp('See today’s sketch'));
    expect(find.text('The cottage gate'), findsOneWidget);
    await app.tap(RegExp('Open your almanac'));
    expect(find.text('Inked 27 Nov 2026'), findsOneWidget);
    expect(find.text('Not yet inked'), findsNWidgets(6));

    await app.launch();
    expect(find.text('4 of 4'), findsOneWidget);
    await app.tap(RegExp('^The Mini Crossword'));
    expect(find.text('SOLVED'), findsOneWidget);
  });

  testWidgets('an unfinished board resumes with the same attempt', (
    tester,
  ) async {
    final app = await TestApp.start(tester);
    await app.tap(RegExp('^The Mini Crossword'));
    await app.tap('T');
    await app.tap('X');
    await app.tap('Check');
    final before = stored(app, '2026-11-27', GameType.crossword);
    expect(before, containsPair('status', 'in_progress'));
    expect(before, containsPair('mistakes_count', 1));
    expect(before, containsPair('checks_count', 1));

    await app.launch();
    await app.tap(RegExp('^The Mini Crossword.*In progress'));
    expect(app.label('Row 1, column 1, T'), findsOneWidget);
    expect(app.label('Row 1, column 2, X, wrong'), findsOneWidget);
    app.now = app.now.add(const Duration(seconds: 90));
    await app.solve(GameType.crossword, open: false);
    final after = stored(app, '2026-11-27', GameType.crossword);
    expect(after['client_attempt_id'], before['client_attempt_id']);
    expect(after, containsPair('status', 'solved'));
    expect(after, containsPair('time_spent_s', 90));
  });

  testWidgets('a new day brings a new page and abandons unfinished puzzles', (
    tester,
  ) async {
    final app = await TestApp.start(tester);
    await app.tap(RegExp('^The Nonogram'));
    await app.tap(RegExp('^Row 1, column 1,'));
    await app.home();
    app.now = DateTime(2026, 11, 28, 7);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('NO. 2 · AUTUMN EDITION'), findsOneWidget);
    expect(find.text('FOUR PUZZLES FOR THE POTTING BENCH'), findsOneWidget);
    expect(
      stored(app, '2026-11-27', GameType.nonogram),
      containsPair('status', 'abandoned'),
    );
  });

  testWidgets('the splash opens by itself, or at once when tapped', (
    tester,
  ) async {
    final app = await TestApp.start(tester);
    await app.launch(skipSplash: false);
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(FrontPage), findsNothing);
    await tester.pump(SplashPage.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(SplashPage), findsNothing);
    expect(find.byType(FrontPage), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(FrontPage))).canPop(),
      isFalse,
    );
  });

  testWidgets('the word ladder says why a word is refused', (tester) async {
    final app = await TestApp.start(tester);
    await app.tap(RegExp('^The Word Ladder'));
    await app.tap('Enter word');
    expect(find.text('No letter changed'), findsOneWidget);
    await app.tap('Z');
    expect(find.text('No letter changed'), findsNothing);
    await app.tap('Enter word');
    expect(find.text('“ZOLD” isn’t in our word list'), findsOneWidget);
    expect(find.text('Not yet'), findsOneWidget);
    await app.tap(RegExp('^Letter 2,'));
    await app.tap('X');
    await app.tap('Enter word');
    expect(find.text('Too many letters changed'), findsOneWidget);
    await app.tap(RegExp('^Reset row'));
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('the word ladder accepts MIST, MISS, MASS', (tester) async {
    // Day 7 of the week is MIST to RAIN.
    final app = await TestApp.start(tester, now: DateTime(2026, 12, 3, 9));
    await app.tap(RegExp('^The Word Ladder'));
    for (final (at, letter) in const [(4, 'S'), (2, 'A')]) {
      await app.tap(RegExp('^Letter $at,'));
      await app.tap(letter);
      await app.tap('Enter word');
      expect(find.text('Not yet'), findsNothing);
    }
    expect(find.text('2 / 5'), findsOneWidget);
  });

  testWidgets('one unreadable record does not stop the app', (tester) async {
    final app = await TestApp.start(
      tester,
      stored: {'attempt/2026-11-26/crossword': '{oops'},
    );
    expect(find.text('0 of 4'), findsOneWidget);
    expect(app.prefs.getString('attempt/2026-11-26/crossword'), '{oops');
  });

  group('display modes', () {
    testWidgets('Boox starts in E-ink mode, phones in Mobile mode', (
      tester,
    ) async {
      var app = await TestApp.start(tester);
      await app.tap('Settings');
      expect(
        tester.getSemantics(app.label(RegExp('^E-ink'))),
        isSemantics(isSelected: true),
      );
      app = await TestApp.start(tester, maker: 'Google google');
      await app.tap('Settings');
      expect(
        tester.getSemantics(app.label(RegExp('^Mobile'))),
        isSemantics(isSelected: true),
      );
      await app.tap(RegExp('^E-ink'));
      await app.launch(maker: 'Google google');
      expect(app.prefs.getString('display_mode'), 'eink');
    });

    testWidgets('E-ink mode never animates or makes a sound', (tester) async {
      final app = await TestApp.start(tester, mode: DisplayMode.eink);
      Future<void> tapStill(Pattern text) async {
        await tester.tap(app.label(text).last);
        await tester.pump();
        expect(
          tester.binding.transientCallbackCount,
          0,
          reason: 'an animation is running after tapping $text',
        );
        await tester.pump();
      }

      await tapStill(RegExp('^The Mini Crossword'));
      expect(app.device.refreshes, 1);
      await tapStill('X');
      await tapStill('Check');
      await tapStill(RegExp('^Front page'));
      await tester.pumpAndSettle();
      final before = app.device.refreshes;
      await app.solve(GameType.wordLadder);
      expect(app.device.refreshes, before + 2); // opened, then solved
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(app.sound.played, isEmpty);
    });

    testWidgets('Mobile mode sounds each event and never refreshes', (
      tester,
    ) async {
      final app = await TestApp.start(tester, mode: DisplayMode.mobile);
      await app.solve(GameType.wordLadder);
      expect(app.sound.played.toSet(), {Sound.tap, Sound.found, Sound.solved});
      expect(app.sound.played.last, Sound.solved);
      expect(app.device.refreshes, 0);
    });
  });

  test('chimes are valid WAV files', () {
    for (final sound in Sound.values) {
      final wav = chimeWav(sound);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
      expect(
        wav.buffer.asByteData().getUint32(40, Endian.little),
        wav.length - 44,
      );
    }
  });
}
