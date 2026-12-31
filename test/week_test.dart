import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('every day of the week fits', (tester) async {
    for (var day = 0; day < 7; day++) {
      final app = await TestApp.start(
        tester,
        now: DateTime(2026, 11, 27 + day, 9),
      );
      await app.shoot('day${day + 1}_front');
      await app.tap(RegExp('^The Mini Crossword'));
      await app.shoot('day${day + 1}_grid');
      for (var clue = 0; clue < 10; clue++) {
        app.expectNoCutText();
        await app.tap('Next clue');
      }
      await app.home();
      for (final game in GameType.values) {
        await app.solve(game);
        await app.shoot('day${day + 1}_${game.key}');
        if (game != GameType.values.last) await app.home();
      }
      await app.tap(RegExp('See today’s sketch'));
      await app.shoot('day${day + 1}_sketch');
    }
  });
}
