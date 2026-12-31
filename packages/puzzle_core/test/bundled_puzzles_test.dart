import 'dart:convert';
import 'dart:io';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

/// Checks that every bundled puzzle is well formed, fair and solvable.
void main() {
  final assets = Directory('../../assets/puzzles');
  final json = jsonDecode(File('${assets.path}/week.json').readAsStringSync())
      as Map<String, dynamic>;
  final words = File('${assets.path}/words4.txt')
      .readAsStringSync()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final puzzles = [
    for (final p in json['puzzles'] as List)
      Puzzle.fromJson(p as Map<String, dynamic>)
  ];
  final byId = {for (final p in puzzles) p.id: p};

  test('the word list holds distinct four-letter words', () {
    expect(words.where((w) => !RegExp(r'^[A-Z]{4}$').hasMatch(w)), isEmpty);
    expect(words.toSet().length, words.length);
  });

  test('seven days, one puzzle of each game per day, none reused', () {
    final days = (json['days'] as List).cast<Map<String, dynamic>>();
    expect(days, hasLength(7));
    final ids = <String>[];
    for (final day in days) {
      final today = (day['puzzles'] as List).cast<String>();
      expect(today.map((id) => byId[id]!.gameType).toList(), GameType.values);
      ids.addAll(today);
    }
    expect(ids.toSet(), byId.keys.toSet());
    expect(ids.toSet().length, ids.length);
    expect(puzzles.length, byId.length);
    expect(days.map((d) => d['sketch']).toSet(), hasLength(7));
  });

  test('the ladder accepts everyday words but not offensive ones', () {
    expect(
        words,
        containsAll([
          'MASS', 'MESS', 'BOSS', 'TOSS', 'VEIN', 'RAID', 'BAIT', 'GIST',
          'BASS', 'HISS', 'FUSS', 'VAIN', 'LASS', 'LOIN' //
        ]));
    expect(words, everyElement(matches(r'^[A-Z]{4}$')));
    expect(words.toSet(), hasLength(words.length));
    // Mild stand-ins for the words that were filtered out.
    for (final w in ['CRAP', 'PISS', 'TURD']) {
      expect(words, isNot(contains(w)));
    }
  });

  test('every day has a differently shaped crossword', () {
    final shapes = [
      for (final p in puzzles)
        if (p.gameType == GameType.crossword)
          (p.data['grid'] as List).join('/').replaceAll(RegExp('[A-Z]'), '.')
    ];
    expect(shapes.toSet(), hasLength(shapes.length));
  });

  for (final p in puzzles) {
    test('${p.id} is fair', () {
      expect(p.status, 'published');
      expect(p.difficulty, inInclusiveRange(1, 5));
      switch (p.gameType) {
        case GameType.crossword:
          final c = CrosswordPuzzle.fromData(p.data);
          expect((c.rows, c.cols), (p.gridRows, p.gridCols));
          expect(c.entries.map((e) => e.answer).toSet(),
              hasLength(c.entries.length));
          for (final cell in c.openCells) {
            expect(c.entries.any((e) => e.cells.contains(cell)), isTrue,
                reason: '$cell is in no word');
          }
          final clues = p.data['clues'] as Map;
          expect(
              (clues['across'] as Map).length + (clues['down'] as Map).length,
              c.entries.length);
          for (final e in c.entries) {
            expect(e.clue.toUpperCase(), isNot(contains(e.answer)));
          }
        case GameType.nonogram:
          final n = NonogramPuzzle.fromData(p.data);
          expect((n.rows, n.cols), (p.gridRows, p.gridCols));
          expect(n.countSolutions(), 1);
        case GameType.wordLadder:
          final l = LadderPuzzle.fromData(p.data, par: p.par);
          expect(words, containsAll([l.start, l.goal]));
          expect(shortestLadder(words.toSet(), l.start, l.goal)!.length - 1,
              p.par);
        case GameType.wordSearch:
          final s = WordSearchPuzzle.fromData(p.data);
          expect((s.rows, s.cols), (p.gridRows, p.gridCols));
          expect(s.words, hasLength(7));
          for (final w in s.words) {
            expect(s.occurrences(w), 1, reason: w);
          }
      }
    });
  }
}
