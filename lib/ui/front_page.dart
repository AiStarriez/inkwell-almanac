import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../model/attempt.dart';
import '../model/library.dart';
import '../model/look.dart';
import '../providers.dart';
import 'almanac_page.dart';
import 'frame.dart';
import 'puzzle_page.dart';
import 'sketches.dart';

class FrontPage extends ConsumerWidget {
  const FrontPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(todayProvider);
    final library = ref.watch(libraryProvider);
    final page = library.pageFor(date);
    final solved = ref.watch(solvedCountProvider(date));
    final complete = solved == page.puzzles.length;
    final sketch = sketches[page.sketch]!.title;
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide()),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'NO. ${library.issueNumber(date)} · '
                    '${seasonOf(date).toUpperCase()} EDITION',
                    style: kickerStyle(),
                  ),
                ),
                const SettingsLink(),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              'The Inkwell Almanac',
              style: masthead(42),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          const DoubleRule(),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide()),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(longDate(date), style: const TextStyle(fontSize: 12)),
                Text('The Daily Puzzle Page', style: italic(12, color: ink)),
              ],
            ),
          ),
          const Spacer(),
          Text(
            page.headline.toUpperCase(),
            style: bold(22).copyWith(letterSpacing: 0.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Solve them in any order. Finish all four and a new sketch is '
            'inked into your almanac.',
            style: italic(14),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          for (final (i, puzzle) in page.puzzles.indexed)
            _Entry(date: date, puzzle: puzzle, pageNumber: i + 2),
          const SizedBox(height: 1, child: ColoredBox(color: ink)),
          const Spacer(),
          Semantics(
            label: 'Today’s progress: $solved of 4 solved',
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                const Text('Today’s progress', style: TextStyle(fontSize: 13)),
                for (var i = 0; i < page.puzzles.length; i++)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: i < solved ? ink : null,
                      border: Border.all(color: ink, width: 1.5),
                    ),
                  ),
                Text('$solved of 4', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          TextLink(
            complete
                ? 'Inked today: $sketch. Open your almanac'
                : 'To be sketched: $sketch. Open your almanac',
            style: italic(13).copyWith(decoration: TextDecoration.underline),
            onTap: () => openPage(context, ref, const AlmanacPage()),
          ),
          const DoubleRule(),
          const SizedBox(height: 4),
          Text(
            'PRINTED IN INK · NO ADS · NO TIMERS',
            style: kickerStyle().copyWith(fontSize: 10, letterSpacing: 1.2),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Entry extends ConsumerWidget {
  const _Entry({
    required this.date,
    required this.puzzle,
    required this.pageNumber,
  });

  final DateTime date;
  final Puzzle puzzle;
  final int pageNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(lookProvider);
    final attempt = ref.watch(
      attemptsProvider.select((a) => a[Attempt.keyFor(date, puzzle.gameType)]),
    );
    final solved = attempt?.isSolved ?? false;
    final minutes = '${(puzzle.par / 60).round()} min';
    final data = puzzle.data;
    final (section, title, text, length) = switch (puzzle.gameType) {
      GameType.crossword => (
        'Words',
        'The Mini Crossword',
        '${_clueCount(data)} gentle clues on a 5×5 grid.',
        minutes,
      ),
      GameType.nonogram => (
        'Logic',
        'The Nonogram',
        'Fill squares to find ${data['hint']}.',
        minutes,
      ),
      GameType.wordLadder => (
        'Words',
        'The Word Ladder',
        'Climb from ${data['start']} to ${data['goal']}, one letter at a time.',
        'Par ${puzzle.par}',
      ),
      GameType.wordSearch => (
        'Words',
        'The Word Search',
        'Seven hidden words: ${data['theme']}.',
        minutes,
      ),
    };
    final state = solved
        ? 'Solved'
        : attempt == null
        ? length
        : 'In progress';
    return Tappable(
      label: '$title. $text $state.',
      onTap: () => openPage(context, ref, PuzzlePage.of(date, puzzle)),
      child: Container(
        height: 84,
        decoration: const BoxDecoration(border: Border(top: BorderSide())),
        child: Row(
          spacing: 14,
          children: [
            CustomPaint(
              size: const Size.square(56),
              painter: _Thumbnail(puzzle),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Page $pageNumber · $section · $state'.toUpperCase(),
                    style: kickerStyle(color: look.kicker, heavy: solved),
                  ),
                  Text(title, style: bold(20)),
                  Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            if (solved)
              CustomPaint(
                size: const Size(20, 16),
                painter: _TickPainter(look.accent),
              )
            else
              Chevron(color: look.accent),
          ],
        ),
      ),
    );
  }
}

String _clueCount(Map<String, dynamic> data) {
  final clues = data['clues'] as Map;
  final n = (clues['across'] as Map).length + (clues['down'] as Map).length;
  const words = ['Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten'];
  return n >= 5 && n <= 10 ? words[n - 5] : '$n';
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(1, size.height * 0.55)
      ..lineTo(size.width * 0.38, size.height - 2)
      ..lineTo(size.width - 1, 1),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_TickPainter old) => old.color != color;
}

/// The little engraving beside each entry. Decorative: it never gives away
/// the puzzle.
class _Thumbnail extends CustomPainter {
  const _Thumbnail(this.puzzle);
  final Puzzle puzzle;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72);
    final fill = Paint()..color = ink;
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final frame = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    void grid(int n, Iterable<(int, int)> filled) {
      final cell = 70 / n;
      for (final (r, c) in filled) {
        canvas.drawRect(
          Rect.fromLTWH(1 + c * cell, 1 + r * cell, cell, cell),
          fill,
        );
      }
      for (var i = 1; i < n; i++) {
        final at = 1 + i * cell;
        canvas
          ..drawLine(Offset(at, 1), Offset(at, 71), pen)
          ..drawLine(Offset(1, at), Offset(71, at), pen);
      }
      canvas.drawRect(const Rect.fromLTWH(1, 1, 70, 70), frame);
    }

    void text(String s, double x, double y, double size) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: bold(size)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(x - painter.width / 2, y - painter.height / 2),
      );
      painter.dispose();
    }

    switch (puzzle.gameType) {
      case GameType.crossword:
        grid(5, const [(1, 1), (1, 3), (3, 1), (3, 3)]);
      case GameType.nonogram:
        grid(4, const [(1, 0), (1, 1), (1, 2), (2, 1), (2, 2), (3, 1), (3, 2)]);
      case GameType.wordLadder:
        canvas
          ..drawLine(const Offset(10, 2), const Offset(10, 70), frame)
          ..drawLine(const Offset(62, 2), const Offset(62, 70), frame);
        for (final y in [18.0, 30.0, 42.0, 54.0]) {
          canvas.drawLine(Offset(10, y), Offset(62, y), pen);
        }
        text(puzzle.data['start'] as String, 36, 10, 14);
        text(puzzle.data['goal'] as String, 36, 63, 14);
      case GameType.wordSearch:
        const letters = 'TEAKOPSWN';
        for (var i = 0; i < 9; i++) {
          text(letters[i], 14 + (i % 3) * 22, 16 + (i ~/ 3) * 21, 15);
        }
        canvas
          ..drawRect(const Rect.fromLTWH(1, 1, 70, 70), frame)
          ..drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(5, 7, 62, 18),
              const Radius.circular(9),
            ),
            pen,
          );
    }
  }

  @override
  bool shouldRepaint(_Thumbnail old) => old.puzzle != puzzle;
}
