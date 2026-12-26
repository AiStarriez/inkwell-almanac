import 'grid.dart';
import 'puzzle.dart';

/// Lengths of the filled runs in [line], in order; `[0]` for an empty line.
List<int> runsOf(Iterable<bool> line) {
  final runs = <int>[];
  var n = 0;
  for (final filled in line) {
    if (filled) {
      n++;
    } else if (n > 0) {
      runs.add(n);
      n = 0;
    }
  }
  if (n > 0) runs.add(n);
  return runs.isEmpty ? [0] : runs;
}

bool _sameRuns(List<int> a, List<int> b) =>
    a.length == b.length &&
    Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

/// `data`: `{"picture": ["010100", …], "subject": "a teacup",
/// "hint": "something warm"}`.
class NonogramPuzzle {
  NonogramPuzzle._(this.picture, this.subject, this.hint)
      : rowClues = [for (final row in picture) runsOf(row)],
        colClues = [
          for (var c = 0; c < picture.first.length; c++)
            runsOf([for (final row in picture) row[c]])
        ];

  factory NonogramPuzzle.fromData(Map<String, dynamic> data) {
    final rows = (data['picture'] as List).cast<String>();
    if (rows.isEmpty ||
        rows.first.isEmpty ||
        rows.any((r) => r.length != rows.first.length) ||
        rows.any((r) => !RegExp(r'^[01]+$').hasMatch(r))) {
      throw const FormatException('Pictures are equal-length rows of 0 and 1');
    }
    return NonogramPuzzle._(
      [
        for (final r in rows) [for (final ch in r.split('')) ch == '1']
      ],
      data['subject'] as String,
      data['hint'] as String,
    );
  }

  final List<List<bool>> picture;
  final String subject;
  final String hint;
  final List<List<int>> rowClues;
  final List<List<int>> colClues;

  int get rows => picture.length;
  int get cols => picture.first.length;

  /// Counts pictures that fit the clues, stopping at [limit]. A fair puzzle
  /// has exactly one.
  int countSolutions({int limit = 2}) {
    final options = [
      for (final clue in rowClues)
        [
          for (var bits = 0; bits < (1 << cols); bits++)
            if (_sameRuns(
                runsOf([for (var c = 0; c < cols; c++) bits >> c & 1 == 1]),
                clue))
              bits
        ]
    ];
    final chosen = <int>[];
    var found = 0;

    // Could column [c] still be completed from the rows chosen so far?
    bool fits(int c) {
      final clue = colClues[c];
      final runs = runsOf([for (final b in chosen) b >> c & 1 == 1]);
      if (chosen.length == rows) return _sameRuns(runs, clue);
      if (runs.first == 0) return true;
      if (runs.length > clue.length) return false;
      final open = chosen.last >> c & 1 == 1;
      for (var i = 0; i < runs.length; i++) {
        final growing = open && i == runs.length - 1;
        if (growing ? runs[i] > clue[i] : runs[i] != clue[i]) return false;
      }
      return true;
    }

    void place(int r) {
      if (r == rows) {
        found++;
        return;
      }
      for (final bits in options[r]) {
        if (found >= limit) return;
        chosen.add(bits);
        if (Iterable<int>.generate(cols).every(fits)) place(r + 1);
        chosen.removeLast();
      }
    }

    place(0);
    return found;
  }
}

enum NonogramMark { filled, empty }

class NonogramGame implements PuzzleGame {
  NonogramGame(this.puzzle, {Map<String, dynamic>? saved}) {
    (saved?['cells'] as Map?)?.forEach((k, v) =>
        _cells[cellFromKey(k as String)] =
            NonogramMark.values.byName(v as String));
  }

  final NonogramPuzzle puzzle;
  final Map<Cell, NonogramMark> _cells = {};

  NonogramMark? markAt(Cell c) => _cells[c];
  bool get isBlank => _cells.isEmpty;
  bool _filled(int r, int c) => _cells[(row: r, col: c)] == NonogramMark.filled;

  bool rowDone(int r) => _sameRuns(
      runsOf([for (var c = 0; c < puzzle.cols; c++) _filled(r, c)]),
      puzzle.rowClues[r]);
  bool colDone(int c) => _sameRuns(
      runsOf([for (var r = 0; r < puzzle.rows; r++) _filled(r, c)]),
      puzzle.colClues[c]);

  @override
  bool get isSolved =>
      Iterable<int>.generate(puzzle.rows).every(rowDone) &&
      Iterable<int>.generate(puzzle.cols).every(colDone);

  /// Nonograms never call a square wrong, so there is nothing to count.
  @override
  int get mistakes => 0;
  @override
  int get checks => 0;

  /// Puts [mark] on [cell], or clears it if that mark is already there.
  void tap(Cell cell, NonogramMark mark) {
    if (isSolved) return;
    if (_cells[cell] == mark) {
      _cells.remove(cell);
    } else {
      _cells[cell] = mark;
    }
  }

  void clear() {
    if (!isSolved) _cells.clear();
  }

  @override
  Map<String, dynamic> toJson() => {
        'cells': {for (final e in _cells.entries) cellKey(e.key): e.value.name},
      };
}
