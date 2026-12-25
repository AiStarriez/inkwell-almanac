import 'crossword.dart';
import 'ladder.dart';
import 'nonogram.dart';
import 'word_search.dart';

/// Keys match `game_types.key` in the planned backend.
enum GameType {
  crossword('crossword'),
  nonogram('nonogram'),
  wordLadder('word_ladder'),
  wordSearch('word_search');

  const GameType(this.key);
  final String key;

  static GameType fromKey(String key) => values.firstWhere((t) => t.key == key);
}

/// One row of the planned `puzzles` table. [data] is the jsonb column.
class Puzzle {
  const Puzzle({
    required this.id,
    required this.gameType,
    required this.difficulty,
    required this.par,
    required this.gridRows,
    required this.gridCols,
    required this.status,
    required this.version,
    required this.data,
  });

  factory Puzzle.fromJson(Map<String, dynamic> json) => Puzzle(
        id: json['id'] as String,
        gameType: GameType.fromKey(json['game_type'] as String),
        difficulty: json['difficulty'] as int,
        par: json['par'] as int,
        gridRows: json['grid_rows'] as int?,
        gridCols: json['grid_cols'] as int?,
        status: json['status'] as String,
        version: json['version'] as int,
        data: (json['data'] as Map).cast<String, dynamic>(),
      );

  final String id;
  final GameType gameType;

  /// 1 (gentle) to 5.
  final int difficulty;

  /// Target time in seconds, or the shortest number of steps for a ladder.
  final int par;

  /// Null for word ladders, which have no grid.
  final int? gridRows;
  final int? gridCols;
  final String status;
  final int version;
  final Map<String, dynamic> data;
}

/// A puzzle being played. Implementations hold no UI state beyond the cursor.
abstract interface class PuzzleGame {
  bool get isSolved;

  /// Wrong answers so far, for `attempts.mistakes_count`.
  int get mistakes;

  /// Times the player pressed Check, for `attempts.checks_count`.
  int get checks;

  /// Everything needed to resume the game later.
  Map<String, dynamic> toJson();
}

/// Starts [puzzle], or resumes it from [saved]. [ladderWords] is the word list
/// used by word ladders.
PuzzleGame openGame(
  Puzzle puzzle, {
  Map<String, dynamic>? saved,
  Set<String> ladderWords = const {},
}) =>
    switch (puzzle.gameType) {
      GameType.crossword =>
        CrosswordGame(CrosswordPuzzle.fromData(puzzle.data), saved: saved),
      GameType.nonogram =>
        NonogramGame(NonogramPuzzle.fromData(puzzle.data), saved: saved),
      GameType.wordLadder => LadderGame(
          LadderPuzzle.fromData(puzzle.data, par: puzzle.par),
          words: ladderWords,
          saved: saved),
      GameType.wordSearch =>
        WordSearchGame(WordSearchPuzzle.fromData(puzzle.data), saved: saved),
    };
