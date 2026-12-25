import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../model/look.dart';
import '../services/juice.dart';
import 'effects.dart';
import 'frame.dart';
import 'letter_keyboard.dart';
import 'puzzle_page.dart';

class CrosswordPage extends PuzzlePage {
  const CrosswordPage({required super.date, required super.puzzle, super.key});

  @override
  PuzzlePageState<CrosswordPage, CrosswordGame> createState() =>
      _CrosswordPageState();
}

class _CrosswordPageState
    extends PuzzlePageState<CrosswordPage, CrosswordGame> {
  Cell? _lastTyped;

  @override
  PuzzleTitle get title => const PuzzleTitle(
    'The Mini Crossword',
    'Tap a square, then type. Tap again to switch direction.',
  );

  @override
  String get solvedMessage => 'Every answer in its place.';

  @override
  Widget buildTrailing() => game.isSolved
      ? const SizedBox()
      : TextLink(
          'Check',
          style: bold(14),
          alignment: Alignment.centerRight,
          onTap: _check,
        );

  void _check() => move(() {
    if (game.puzzle.openCells.every((c) => game.letterAt(c) == null)) {
      message = 'Nothing to check yet.';
      return null;
    }
    if (game.check() == 0) {
      message = 'All correct so far.';
      return null;
    }
    message = 'Struck-through letters need another look.';
    return JuiceEvent.mistake;
  });

  void _type(String letter) => move(() {
    _lastTyped = game.selected;
    game.type(letter);
    message = game.isFull ? 'Something isn’t right yet. Try Check.' : '';
    return JuiceEvent.letterPlaced;
  });

  void _erase() => move(() {
    _lastTyped = null;
    game.erase();
    message = '';
    return null;
  });

  @override
  List<Widget> buildBoard(Look look) {
    final p = game.puzzle, entry = game.entry;
    const side = 60.0;
    Widget square(Cell c) {
      if (p.isBlock(c)) return const ColoredBox(color: ink);
      final letter = game.letterAt(c);
      final selected = !game.isSolved && c == game.selected;
      final inWord = !game.isSolved && entry.cells.contains(c);
      final struck = game.isStruck(c);
      final number = p.numbers[c];
      return Tappable(
        label:
            'Row ${c.row + 1}, column ${c.col + 1}, '
            '${letter ?? 'empty'}${struck ? ', wrong' : ''}',
        selected: selected,
        onTap: () => setState(() => game.select(c)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? look.selected
                : inWord
                ? look.wordTint
                : paper,
            border: Border.all(color: ink),
          ),
          child: DecoratedBox(
            decoration: selected
                ? selectedOutline(look.accent)
                : const BoxDecoration(),
            child: Stack(
              children: [
                if (number != null)
                  Positioned(
                    left: 6,
                    top: 3,
                    child: Text(
                      '$number',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                Center(
                  child: Effect.shake(
                    trigger: struck ? slips : null,
                    child: Effect.pop(
                      trigger: c == _lastTyped ? moves : null,
                      child: Text(
                        letter ?? '',
                        style: bold(30, color: struck ? look.wrong : ink)
                            .copyWith(
                              decoration: struck
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationThickness: 2,
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return [
      Center(
        child: RepaintBoundary(
          child: Container(
            decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
            child: Column(
              children: [
                for (var r = 0; r < p.rows; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < p.cols; c++)
                        SizedBox.square(
                          dimension: side,
                          child: square((row: r, col: c)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: Container(
            height: 60,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(), bottom: BorderSide()),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _arrow(const Chevron.back(), 'Previous clue', -1),
                const SizedBox(width: 1, child: ColoredBox(color: ink)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.number} ${entry.direction.name}'
                              .toUpperCase(),
                          style: kickerStyle(heavy: true),
                        ),
                        Text(
                          entry.clue,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 15, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 1, child: ColoredBox(color: ink)),
                _arrow(const Chevron(), 'Next clue', 1),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _arrow(Widget icon, String label, int step) => Tappable(
    label: label,
    onTap: () => setState(() => game.moveClue(step)),
    child: SizedBox(width: 48, child: Center(child: icon)),
  );

  @override
  Widget buildControls(Look look) => LetterKeyboard(
    onLetter: _type,
    left: SideKey(
      'Switch between across and down',
      const KeyIcon(KeyGlyph.swap),
      () => setState(game.switchDirection),
    ),
    right: SideKey('Delete letter', const KeyIcon(KeyGlyph.backspace), _erase),
  );
}
