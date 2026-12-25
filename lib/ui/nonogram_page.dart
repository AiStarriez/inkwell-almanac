import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../model/look.dart';
import '../services/juice.dart';
import 'effects.dart';
import 'frame.dart';
import 'puzzle_page.dart';

class NonogramPage extends PuzzlePage {
  const NonogramPage({required super.date, required super.puzzle, super.key});

  @override
  PuzzlePageState<NonogramPage, NonogramGame> createState() =>
      _NonogramPageState();
}

class _NonogramPageState extends PuzzlePageState<NonogramPage, NonogramGame> {
  NonogramMark _tool = NonogramMark.filled;
  Cell? _lastTapped;

  @override
  PuzzleTitle get title => PuzzleTitle(
    'The Nonogram',
    'Each number is a run of filled squares, in order. '
        'The hidden picture is ${game.puzzle.hint}.',
  );

  @override
  String get solvedMessage => 'It’s ${game.puzzle.subject}!';

  @override
  Widget buildTrailing() => game.isSolved || game.isBlank
      ? const SizedBox()
      : TextLink(
          'Clear',
          style: bold(14),
          alignment: Alignment.centerRight,
          onTap: () => move(() {
            _lastTapped = null;
            game.clear();
            return null;
          }),
        );

  @override
  List<Widget> buildBoard(Look look) {
    final p = game.puzzle;
    const side = 48.0, gutter = 68.0;
    TextStyle clue(bool done) => bold(16, color: done ? look.done : ink);

    Widget square(Cell c) {
      final mark = game.markAt(c);
      // A heavier rule after every third square makes counting easier.
      BorderSide rule(int i, int count) => i == count - 1
          ? BorderSide.none
          : BorderSide(color: ink, width: i % 3 == 2 ? 2.5 : 1);
      return Tappable(
        label:
            'Row ${c.row + 1}, column ${c.col + 1}, '
            '${switch (mark) {
              NonogramMark.filled => 'filled',
              NonogramMark.empty => 'marked empty',
              null => 'blank',
            }}',
        onTap: () => move(() {
          _lastTapped = c;
          game.tap(c, _tool);
          return JuiceEvent.letterPlaced;
        }),
        child: Effect.pop(
          trigger: c == _lastTapped ? moves : null,
          child: Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              color: mark == NonogramMark.filled ? look.accent : paper,
              border: Border(
                right: rule(c.col, p.cols),
                bottom: rule(c.row, p.rows),
              ),
            ),
            child: mark == NonogramMark.empty
                ? Center(
                    child: Text('×', style: bold(24, color: look.wrong)),
                  )
                : null,
          ),
        ),
      );
    }

    return [
      Expanded(
        child: Center(
          child: RepaintBoundary(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  // Lines the row clues up with the squares inside the frame.
                  padding: const EdgeInsets.only(bottom: 2.5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var r = 0; r < p.rows; r++)
                        SizedBox(
                          width: gutter,
                          height: side,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            spacing: 8,
                            children: [
                              for (final n in p.rowClues[r])
                                Text('$n', style: clue(game.rowDone(r))),
                              const SizedBox(),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var c = 0; c < p.cols; c++)
                          SizedBox(
                            width: side,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Column(
                                children: [
                                  for (final n in p.colClues[c])
                                    Text('$n', style: clue(game.colDone(c))),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: ink, width: 2.5),
                      ),
                      child: Column(
                        children: [
                          for (var r = 0; r < p.rows; r++)
                            Row(
                              children: [
                                for (var c = 0; c < p.cols; c++)
                                  square((row: r, col: c)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget buildControls(Look look) {
    Widget tool(NonogramMark mark, String label, Widget Function(Color) icon) {
      final on = _tool == mark, front = on ? paper : ink;
      return Expanded(
        child: Tappable(
          label: label,
          selected: on,
          onTap: () => setState(() => _tool = mark),
          child: Container(
            height: 54,
            color: on ? ink : paper,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                icon(front),
                Text(label, style: bold(17, color: front)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      spacing: 8,
      children: [
        Text('TAP MODE', style: kickerStyle()),
        Container(
          decoration: BoxDecoration(border: Border.all(color: ink, width: 1.5)),
          child: Row(
            children: [
              tool(
                NonogramMark.filled,
                'Fill',
                (color) => SizedBox.square(
                  dimension: 16,
                  child: ColoredBox(color: color),
                ),
              ),
              tool(
                NonogramMark.empty,
                'Mark empty',
                (color) => Text('×', style: bold(22, color: color)),
              ),
            ],
          ),
        ),
        Text(
          'Tap a square again to clear it. Finished rows and columns fade.',
          style: italic(12),
        ),
      ],
    );
  }
}
