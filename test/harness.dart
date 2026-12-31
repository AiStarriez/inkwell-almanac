import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkwell_almanac/app.dart';
import 'package:inkwell_almanac/model/library.dart';
import 'package:inkwell_almanac/model/look.dart';
import 'package:inkwell_almanac/providers.dart';
import 'package:inkwell_almanac/services/device_adapter.dart';
import 'package:inkwell_almanac/services/sound.dart';
import 'package:inkwell_almanac/ui/splash_page.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Palma's screen in logical pixels, less its system bars.
const palma = Size(439, 800);

final library = PuzzleLibrary.parse(
  File('assets/puzzles/week.json').readAsStringSync(),
  File('assets/puzzles/words4.txt').readAsStringSync(),
);

class SilentPlayer implements SoundPlayer {
  final played = <Sound>[];
  @override
  void play(Sound sound) => played.add(sound);
}

class CountingDevice implements DeviceAdapter {
  int refreshes = 0;
  @override
  Future<void> fullRefresh() async => refreshes++;
}

Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File('assets/fonts/$f').readAsBytes().then(ByteData.sublistView),
      );
    }
    return loader.load();
  }

  await load('Masthead', ['ManufacturingConsent-Regular.ttf']);
  await load('Body', [
    'OldStandardTT-Regular.ttf',
    'OldStandardTT-Bold.ttf',
    'OldStandardTT-Italic.ttf',
  ]);
}

/// The running app with a clock the test controls.
class TestApp {
  TestApp(this.tester, this.prefs, this.now);

  final WidgetTester tester;
  final SharedPreferences prefs;
  DateTime now;
  final sound = SilentPlayer();
  final device = CountingDevice();
  final _shot = GlobalKey();

  static Future<TestApp> start(
    WidgetTester tester, {
    DateTime? now,
    String maker = 'ONYX',
    DisplayMode? mode,
    Size size = palma,
    Map<String, Object> stored = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      ...stored,
      'display_mode': ?mode?.name,
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final app = TestApp(
      tester,
      await SharedPreferences.getInstance(),
      now ?? DateTime(2026, 11, 27, 9),
    );
    await app.launch(maker: maker);
    return app;
  }

  /// Starts the app from scratch, as after being closed.
  Future<void> launch({String maker = 'ONYX', bool skipSplash = true}) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: ProviderScope(
          key: UniqueKey(),
          overrides: [
            libraryProvider.overrideWithValue(library),
            prefsProvider.overrideWithValue(prefs),
            deviceMakerProvider.overrideWithValue(maker),
            clockProvider.overrideWithValue(() => now),
            soundProvider.overrideWithValue(sound),
            deviceProvider.overrideWithValue(device),
          ],
          child: const InkwellApp(),
        ),
      ),
    );
    // Settling here could outlast the splash, which closes itself.
    await tester.pump();
    if (skipSplash) {
      await tester.tap(find.byType(SplashPage));
      await tester.pumpAndSettle();
      device.refreshes = 0;
    }
  }

  Finder label(Pattern label) => find.bySemanticsLabel(label);

  Future<void> tap(Pattern text) async {
    await tester.tap(label(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> home() => tap(RegExp('^Front page'));

  /// Plays today's [game] to the end through the screen.
  Future<void> solve(GameType game, {bool open = true}) async {
    final puzzle = library.pageFor(now).puzzles[game.index];
    if (open) {
      await tap(
        RegExp(switch (game) {
          GameType.crossword => '^The Mini Crossword\\.',
          GameType.nonogram => '^The Nonogram\\.',
          GameType.wordLadder => '^The Word Ladder\\.',
          GameType.wordSearch => '^The Word Search\\.',
        }),
      );
    }
    String at(Cell c) => 'ow ${c.row + 1}, column ${c.col + 1}(,|\$)';
    switch (game) {
      case GameType.crossword:
        final p = CrosswordPuzzle.fromData(puzzle.data);
        for (final c in p.openCells) {
          await tap(RegExp(at(c)));
          await tap(p.solutionAt(c));
        }
      case GameType.nonogram:
        final p = NonogramPuzzle.fromData(puzzle.data);
        for (var r = 0; r < p.rows; r++) {
          for (var c = 0; c < p.cols; c++) {
            if (p.picture[r][c]) await tap(RegExp(at((row: r, col: c))));
          }
        }
      case GameType.wordLadder:
        final start = puzzle.data['start'] as String;
        final path = shortestLadder(
          library.ladderWords,
          start,
          puzzle.data['goal'] as String,
        )!;
        for (var i = 1; i < path.length; i++) {
          final at = [
            0,
            1,
            2,
            3,
          ].firstWhere((k) => path[i][k] != path[i - 1][k]);
          await tap(RegExp('^Letter ${at + 1},'));
          await tap(path[i][at]);
          await tap('Enter word');
        }
      case GameType.wordSearch:
        final p = WordSearchPuzzle.fromData(puzzle.data);
        for (final word in p.words) {
          final line = findWord(p, word);
          await tap(RegExp(at(line.first)));
          await tap(RegExp(at(line.last)));
        }
    }
  }

  /// How much the page's own layout has shrunk [finder], beyond the scaling
  /// of the whole page.
  double scaleOf(Finder finder) {
    final page = tester.getRect(find.bySemanticsLabel('Q')).height / 50;
    final box = tester.renderObject<RenderBox>(finder);
    return tester.getRect(finder).height / box.size.height / page;
  }

  /// Fails if any text on screen has been cut short.
  void expectNoCutText() {
    for (final p in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
    }
  }

  Future<void> shoot(String name) async {
    expectNoCutText();
    final boundary =
        _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/shots/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(png!.buffer.asUint8List());
    });
  }
}

List<Cell> findWord(WordSearchPuzzle p, String word) {
  for (var r = 0; r < p.rows; r++) {
    for (var c = 0; c < p.cols; c++) {
      for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
        final end = (
          row: r + dr * (word.length - 1),
          col: c + dc * (word.length - 1),
        );
        if (end.row < 0 || end.row >= p.rows || end.col >= p.cols) continue;
        final line = lineBetween((row: r, col: c), end)!;
        if (line.map(p.letterAt).join() == word) return line;
      }
    }
  }
  throw StateError('$word is not in the grid');
}
