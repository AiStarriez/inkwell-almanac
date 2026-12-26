import 'dart:convert';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

Map<String, dynamic> roundTrip(PuzzleGame g) =>
    jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>;

Cell at(int r, int c) => (row: r, col: c);

void main() {
  group('crossword', () {
    final puzzle = CrosswordPuzzle.fromData({
      'grid': ['TOAST', 'E#C#H', 'PEONY', 'I#R#M', 'DENSE'],
      'clues': {
        'across': {'1': 'a', '4': 'b', '5': 'c'},
        'down': {'1': 'd', '2': 'e', '3': 'f'},
      },
    });
    void typeAll(CrosswordGame g, String s) => s.split('').forEach(g.type);

    test('numbers entries across then down', () {
      expect(puzzle.entries.map((e) => '${e.number}${e.answer}'),
          ['1TOAST', '4PEONY', '5DENSE', '1TEPID', '2ACORN', '3THYME']);
    });

    test('typing advances and stops at the end of the word', () {
      final g = CrosswordGame(puzzle);
      typeAll(g, 'TOAST');
      expect(g.selected, at(0, 4));
      expect(g.letterAt(at(0, 2)), 'A');
    });

    test('tapping again switches direction only where words cross', () {
      final g = CrosswordGame(puzzle)..select(at(0, 0));
      expect(g.direction, Direction.down);
      g.select(at(0, 1));
      expect(g.direction, Direction.across);
      g.select(at(0, 1));
      expect(g.direction, Direction.across);
      g.select(at(1, 1)); // a block
      expect(g.selected, at(0, 1));
    });

    test('erase clears, then steps back', () {
      final g = CrosswordGame(puzzle);
      typeAll(g, 'TO');
      g.erase();
      expect(g.selected, at(0, 1));
      expect(g.letterAt(at(0, 1)), isNull);
      expect(g.letterAt(at(0, 0)), 'T');
    });

    test('check strikes wrong letters and counts each mistake once', () {
      final g = CrosswordGame(puzzle);
      typeAll(g, 'TXA');
      expect(g.check(), 1);
      expect(g.check(), 1);
      expect((g.mistakes, g.checks), (1, 2));
      g
        ..select(at(0, 1))
        ..type('O');
      expect(g.isStruck(at(0, 1)), isFalse);
    });

    test('moveClue wraps and lands on the first empty square', () {
      final g = CrosswordGame(puzzle)..moveClue(-1);
      expect((g.entry.answer, g.selected), ('THYME', at(0, 4)));
      g
        ..type('T')
        ..moveClue(1)
        ..moveClue(-1);
      expect(g.selected, at(1, 4));
    });

    test('solves, locks, and survives saving', () {
      final g = CrosswordGame(puzzle);
      for (final c in puzzle.openCells) {
        expect(g.isSolved, isFalse);
        if (g.selected != c) g.select(c);
        g.type(puzzle.solutionAt(c));
      }
      expect(g.isSolved, isTrue);
      g
        ..type('Z')
        ..erase();
      expect(g.isSolved, isTrue);
      expect(CrosswordGame(puzzle, saved: roundTrip(g)).isSolved, isTrue);
    });
  });

  group('nonogram', () {
    NonogramPuzzle picture(List<String> rows) =>
        NonogramPuzzle.fromData({'picture': rows, 'subject': '', 'hint': ''});
    final puzzle = picture(['111', '010', '010']);

    test('clues and solution counts', () {
      expect(runsOf([true, false, true, true]), [1, 2]);
      expect(runsOf([false, false]), [0]);
      expect(puzzle.rowClues, [
        [3],
        [1],
        [1]
      ]);
      expect(puzzle.countSolutions(), 1);
      expect(picture(['10', '01']).countSolutions(), 2);
    });

    test('marks toggle, solve, lock and save', () {
      final g = NonogramGame(puzzle)
        ..tap(at(2, 2), NonogramMark.empty)
        ..tap(at(1, 0), NonogramMark.filled)
        ..tap(at(1, 0), NonogramMark.filled);
      expect(g.markAt(at(1, 0)), isNull);
      for (final c in [at(0, 0), at(0, 1), at(0, 2), at(1, 1), at(2, 1)]) {
        g.tap(c, NonogramMark.filled);
      }
      expect(g.isSolved, isTrue);
      g.clear();
      expect(g.isSolved, isTrue);
      final back = NonogramGame(puzzle, saved: roundTrip(g));
      expect(back.isSolved, isTrue);
      expect(back.markAt(at(2, 2)), NonogramMark.empty);
    });
  });

  group('ladder', () {
    final puzzle = LadderPuzzle(start: 'COLD', goal: 'WARM', par: 4);
    const words = {'CORD', 'CARD', 'WARD', 'WORD'};
    LadderResult climb(LadderGame g, int position, String letter) {
      g
        ..select(position)
        ..type(letter);
      return g.enter();
    }

    test('rejects bad rungs and accepts good ones', () {
      final g = LadderGame(puzzle, words: words);
      expect(g.enter(), LadderResult.notOneLetter);
      expect(climb(g, 0, 'Z'), LadderResult.unknownWord);
      expect(g.mistakes, 1);
      expect(g.back(), isTrue);
      expect(g.current, 'COLD');
      expect(g.back(), isFalse);
      expect(climb(g, 2, 'R'), LadderResult.climbed);
      expect(climb(g, 1, 'A'), LadderResult.climbed);
      expect(climb(g, 0, 'W'), LadderResult.climbed);
      expect(LadderGame(puzzle, words: words, saved: roundTrip(g)).rungs,
          ['COLD', 'CORD', 'CARD', 'WARD']);
      expect(climb(g, 3, 'M'), LadderResult.solved);
      expect((g.steps, g.isSolved, g.back()), (4, true, false));
    });

    test('shortestLadder finds the shortest path or null', () {
      expect(shortestLadder({...words, 'WARM'}, 'COLD', 'WARM'), hasLength(5));
      expect(shortestLadder({'CORD'}, 'COLD', 'WARM'), isNull);
    });
  });

  group('word search', () {
    final puzzle = WordSearchPuzzle(
        theme: '', grid: ['CAT', 'XOX', 'DXE'], words: ['CAT', 'COE']);

    test('reads lines both ways and rejects bent ones', () {
      final g = WordSearchGame(puzzle);
      expect(g.tap(at(0, 0)), WordSearchResult.started);
      expect(g.tap(at(0, 0)), WordSearchResult.cancelled);
      g.tap(at(0, 0));
      expect(g.tap(at(1, 2)), WordSearchResult.notStraight);
      expect(g.start, at(1, 2));
      expect(g.tap(at(1, 0)), WordSearchResult.miss);
      expect(g.mistakes, 1);
      g.tap(at(0, 2));
      expect(g.tap(at(0, 0)), WordSearchResult.found);
      expect(g.foundWordAt(at(0, 1)), 0);
      g.tap(at(0, 0));
      expect(g.tap(at(0, 2)), WordSearchResult.alreadyFound);
      final back = WordSearchGame(puzzle, saved: roundTrip(g));
      expect(back.isFound('CAT'), isTrue);
      back.tap(at(0, 0));
      expect(back.tap(at(2, 2)), WordSearchResult.allFound);
      back.reset();
      expect(back.isSolved, isTrue);
    });
  });
}
