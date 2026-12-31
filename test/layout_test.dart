import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkwell_almanac/model/look.dart';
import 'package:inkwell_almanac/ui/splash_page.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'harness.dart';

/// Opens every screen at several sizes; an overflow fails the test. Pictures
/// are written to build/shots for a person to look at.
void main() {
  setUpAll(loadFonts);

  const screens = {
    'palma': palma,
    'small_phone': Size(360, 616),
    'tall_phone': Size(412, 900),
    'tablet': Size(800, 1200),
  };

  screens.forEach((name, size) {
    for (final mode in DisplayMode.values) {
      testWidgets('$name in ${mode.name} mode', (tester) async {
        final app = await TestApp.start(tester, size: size, mode: mode);
        Future<void> shot(String s) => app.shoot('${name}_${mode.name}_$s');
        await app.launch(skipSplash: false);
        await tester.pump(const Duration(milliseconds: 2400));
        await shot('splash');
        await tester.tap(find.byType(SplashPage));
        await tester.pumpAndSettle();
        await shot('front');
        await app.tap('Settings');
        await shot('settings');
        await app.home();

        await app.tap(RegExp('^The Mini Crossword'));
        for (final key in ['T', 'O', 'X']) {
          await app.tap(key);
        }
        await app.tap('Check');
        await shot('crossword');
        await app.solve(GameType.crossword, open: false);
        await shot('crossword_solved');
        await app.home();

        await app.tap(RegExp('^The Nonogram'));
        for (var c = 1; c <= 5; c++) {
          await app.tap(RegExp('^Row 2, column $c,'));
        }
        await app.tap('Mark empty');
        await app.tap(RegExp('^Row 2, column 6,'));
        await shot('nonogram');
        await app.home();

        await app.tap(RegExp('^The Word Ladder'));
        await app.tap(RegExp('^Letter 3,'));
        await app.tap('R');
        await app.tap('Enter word');
        await app.tap('Z');
        await app.tap('Enter word');
        await shot('ladder');
        await app.tap(RegExp('^Reset row'));
        // A long, wandering climb still has to fit.
        for (var i = 0; i < 5; i++) {
          for (final (at, letter) in const [(1, 'W'), (1, 'L'), (1, 'C')]) {
            await app.tap(RegExp('^Letter $at,'));
            await app.tap(letter);
            await app.tap('Enter word');
          }
        }
        expect(app.scaleOf(app.label(RegExp('^Letter 1,'))), closeTo(1, 0.01));
        await shot('ladder_long');
        await app.home();

        await app.tap(RegExp('^The Word Search'));
        await app.tap(RegExp('row 1, column 1(,|\$)'));
        await app.tap(RegExp('row 1, column 8(,|\$)'));
        await app.tap(RegExp('row 9, column 1(,|\$)'));
        await shot('search');
        await app.tap(RegExp('row 9, column 1(,|\$)'));
        await app.solve(GameType.wordSearch, open: false);
        await shot('search_solved');
        await app.home();
        await shot('front_later');
        await app.tap(RegExp('Open your almanac'));
        await shot('almanac');
      });
    }
  });
}
