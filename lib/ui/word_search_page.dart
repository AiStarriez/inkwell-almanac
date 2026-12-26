import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../model/look.dart';
import '../services/juice.dart';
import 'effects.dart';
import 'frame.dart';
import 'puzzle_page.dart';

class WordSearchPage extends PuzzlePage {
  const WordSearchPage({required super.date, required super.puzzle, super.key});

  @override
  PuzzlePageState<WordSearchPage, WordSearchGame> createState() =>
      _WordSearchPageState();
}

class _WordSearchPageState
    extends PuzzlePageState<WordSearchPage, WordSearchGame> {
  @override
  PuzzleTitle get title => PuzzleTitle(
    'The Word Search',
    'Tap a word’s first letter, then its last. Words run across, down or '
        'diagonally. Theme: ${game.puzzle.theme}.',
  );

  @override
  String get solvedMessage => 'All ${game.puzzle.words.length} words found!';

  @override
  Widget buildTrailing() => Semantics(
    label: '${game.foundCount} of ${game.puzzle.words.length} words found',
    excludeSemantics: true,
    child: Text(
      '${game.foundCount} / ${game.puzzle.words.length}',
      style: bold(14),
    ),
  );

  void _tap(Cell c) => move(() {
    switch (game.tap(c)) {
      case WordSearchResult.started:
        message = 'Now tap the word’s last letter.';
        return JuiceEvent.letterPlaced;
      case WordSearchResult.cancelled:
        message = '';
        return null;
      case WordSearchResult.notStraight:
        message = 'Words run in straight lines. New first letter chosen.';
        return null;
      case WordSearchResult.miss:
        message = 'No word there. Try another pair.';
        return JuiceEvent.mistake;
      case WordSearchResult.alreadyFound:
        message = 'Already found ${game.lastWord}.';
        return null;
      case WordSearchResult.found || WordSearchResult.allFound:
        message = 'Found ${game.lastWord}!';
        return JuiceEvent.wordFound;
    }
  });

  @override
  List<Widget> buildBoard(Look look) {
    final p = game.puzzle;
    Widget square(Cell c) {
      final word = game.foundWordAt(c), start = c == game.start;
      final latest = word != null && p.words[word] == game.lastWord;
      return Tappable(
        label:
            '${p.letterAt(c)}, row ${c.row + 1}, column ${c.col + 1}'
            '${word == null ? '' : ', part of a found word'}',
        selected: start,
        onTap: () => _tap(c),
        child: Container(
          width: 41,
          height: 41,
          decoration: BoxDecoration(
            color: start
                ? look.selected
                : word == null
                ? paper
                : look.foundTint(word),
            border: Border.all(color: const Color(0xFFB8B3A6), width: 0.5),
          ),
          foregroundDecoration: start ? selectedOutline(look.accent) : null,
          alignment: Alignment.center,
          child: Effect.pop(
            trigger: latest ? game.lastWord : null,
            child: Text(
              p.letterAt(c),
              style: word != null || start
                  ? bold(21)
                  : const TextStyle(fontSize: 21, height: 1.15),
            ),
          ),
        ),
      );
    }

    Widget listed(int i) {
      final word = p.words[i], found = game.isFound(word);
      return Expanded(
        child: Semantics(
          label: '$word${found ? ', found' : ''}',
          excludeSemantics: true,
          child: Row(
            spacing: 8,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: !found
                      ? null
                      : look.motion
                      ? look.foundTint(i)
                      : ink,
                  border: Border.all(color: ink, width: 1.5),
                ),
              ),
              Text(
                word,
                style: bold(16, color: found ? fadedInk : ink).copyWith(
                  letterSpacing: 1,
                  decoration: found ? TextDecoration.lineThrough : null,
                  decorationThickness: 2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return [
      Center(
        child: Effect.shake(
          trigger: slips == 0 ? null : slips,
          child: RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: ink, width: 2.5),
              ),
              child: Column(
                children: [
                  for (var r = 0; r < p.rows; r++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var c = 0; c < p.cols; c++)
                          square((row: r, col: c)),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(), bottom: BorderSide()),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < p.words.length; i += 2)
                  SizedBox(
                    height: 25,
                    child: Row(
                      children: [
                        listed(i),
                        if (i + 1 < p.words.length)
                          listed(i + 1)
                        else
                          const Spacer(),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget buildControls(Look look) => Center(
    child: BoxButton(
      'Start over',
      onTap: () => move(() {
        game.reset();
        message = '';
        return null;
      }),
    ),
  );
}
