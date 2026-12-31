import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../model/look.dart';
import '../services/juice.dart';
import 'effects.dart';
import 'frame.dart';
import 'letter_keyboard.dart';
import 'puzzle_page.dart';

class LadderPage extends PuzzlePage {
  const LadderPage({required super.date, required super.puzzle, super.key});

  @override
  PuzzlePageState<LadderPage, LadderGame> createState() => _LadderPageState();
}

class _LadderPageState extends PuzzlePageState<LadderPage, LadderGame> {
  /// Why the last word was refused, until the player changes something.
  ({String title, String text})? _refused;

  @override
  PuzzleTitle get title => PuzzleTitle(
    'The Word Ladder',
    'Change one letter at a time to climb from ${game.puzzle.start} to '
        '${game.puzzle.goal}. Tap a letter, type a new one, press Enter.',
  );

  @override
  String get solvedMessage => game.steps <= game.puzzle.par
      ? 'Solved at par!'
      : 'Solved in ${game.steps} steps. Par is ${game.puzzle.par}.';

  @override
  Widget buildTrailing() => Semantics(
    label: '${game.steps} steps, par ${game.puzzle.par}',
    excludeSemantics: true,
    child: Text('${game.steps} / ${game.puzzle.par}', style: bold(14)),
  );

  @override
  double get messageHeight => 50;

  /// Refusals are a solid block with a cross: on e-ink there is no colour,
  /// shake or sound to draw the eye, and small print is easy to miss.
  @override
  Widget buildMessage(Look look) {
    final refused = _refused;
    if (refused == null) return super.buildMessage(look);
    return Container(
      color: look.wrong,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 16,
        children: [
          const CustomPaint(size: Size.square(20), painter: _CrossPainter()),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(refused.title, maxLines: 1, style: bold(17, color: paper)),
                Text(
                  refused.text,
                  maxLines: 1,
                  style: bodyStyle.copyWith(color: paper),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _enter() => move(() {
    final tried = game.current;
    switch (game.enter()) {
      case LadderResult.climbed || LadderResult.solved:
        message = '';
        return JuiceEvent.wordFound;
      case LadderResult.notOneLetter:
        final changed = lettersChanged(tried, game.rungs.last);
        message = '';
        _refused = changed == 0
            ? (
                title: 'No letter changed',
                text: 'Change one letter, then press Enter.',
              )
            : (
                title: 'Too many letters changed',
                text: 'You changed $changed. Change only one at a time.',
              );
        return JuiceEvent.mistake;
      case LadderResult.unknownWord:
        message = '';
        _refused = (
          title: '“$tried” isn’t in our word list',
          text: 'Try a different letter.',
        );
        return JuiceEvent.mistake;
    }
  });

  void _back() => move(() {
    final typed = game.current != game.rungs.last;
    _refused = null;
    if (game.back()) message = typed ? 'Row reset.' : 'Stepped back one rung.';
    return null;
  });

  @override
  List<Widget> buildBoard(Look look) {
    Widget rung(String tag, List<Widget> letters) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        SizedBox(
          width: 44,
          child: Text(tag, style: italic(12), textAlign: TextAlign.right),
        ),
        ...letters,
        const SizedBox(width: 44),
      ],
    );
    List<Widget> still(String word, {Color color = ink, bool goal = false}) => [
      for (final ch in word.split(''))
        CustomPaint(
          painter: _BoxPainter(dashed: goal),
          child: SizedBox(
            width: 52,
            height: 48,
            child: Center(
              child: Text(
                ch,
                style: goal
                    ? const TextStyle(fontSize: 26)
                    : bold(26, color: color),
              ),
            ),
          ),
        ),
    ];

    final rungs = game.rungs, solved = game.isSolved;
    // Only the start and the latest rungs show on a long climb. Scrolling
    // would smear on e-ink, and shrinking them all makes them hard to tap.
    final firstShown = solved || rungs.length <= 5 ? 1 : rungs.length - 3;
    final ladder = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        for (final (i, word) in rungs.indexed)
          if (i == 1 && firstShown > 1)
            Text('${firstShown - 1} more rungs', style: italic(12))
          else if (i == 0 || i >= firstShown)
            Effect.slideIn(
              key: ValueKey(i),
              trigger: i > 0 && i == rungs.length - 1 && moves > 0
                  ? word
                  : null,
              child: rung(
                i == 0 ? 'Start' : '$i',
                still(
                  word,
                  color: solved && i == rungs.length - 1 && look.motion
                      ? look.done
                      : ink,
                ),
              ),
            ),
        if (!solved) ...[
          Effect.shake(
            trigger: slips == 0 ? null : slips,
            child: rung(_refused == null ? 'Next' : 'Not yet', [
              for (final (i, ch) in game.current.split('').indexed)
                _currentLetter(look, i, ch),
            ]),
          ),
          rung('Goal', still(game.puzzle.goal, goal: true)),
        ],
      ],
    );
    return [
      Expanded(
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(), bottom: BorderSide()),
          ),
          // The finished ladder shows every rung, however small.
          child: FittedBox(fit: BoxFit.scaleDown, child: ladder),
        ),
      ),
    ];
  }

  Widget _currentLetter(Look look, int i, String ch) {
    final selected = i == game.position;
    final changed = ch != game.rungs.last[i];
    return Tappable(
      label: 'Letter ${i + 1}, $ch',
      selected: selected,
      onTap: () => setState(() => game.select(i)),
      child: Container(
        width: 52,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? look.selected : paper,
          border: Border.all(
            color: selected ? look.accent : ink,
            width: selected ? 4 : 2,
          ),
        ),
        child: Effect.pop(
          trigger: changed ? ch : null,
          child: Text(
            ch,
            style: bold(26).copyWith(
              color: changed && _refused != null ? look.wrong : ink,
              decoration: !changed
                  ? null
                  : _refused == null
                  ? TextDecoration.underline
                  : TextDecoration.lineThrough,
              decorationThickness: 2,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildControls(Look look) => LetterKeyboard(
    onLetter: (ch) => move(() {
      _refused = null;
      game.type(ch);
      message = '';
      return JuiceEvent.letterPlaced;
    }),
    left: SideKey('Enter word', Text('Enter', style: bold(14)), _enter),
    right: SideKey(
      'Reset row or step back',
      const KeyIcon(KeyGlyph.backspace),
      _back,
    ),
  );
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = paper
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    canvas
      ..drawLine(Offset.zero, size.bottomRight(Offset.zero), pen)
      ..drawLine(size.topRight(Offset.zero), size.bottomLeft(Offset.zero), pen);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => false;
}

class _BoxPainter extends CustomPainter {
  const _BoxPainter({required this.dashed});
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()..addRect((Offset.zero & size).deflate(0.75));
    if (!dashed) {
      canvas.drawPath(outline, pen);
      return;
    }
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 5), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.dashed != dashed;
}
