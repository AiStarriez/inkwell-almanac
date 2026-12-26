import 'grid.dart';
import 'puzzle.dart';

/// Cells from [a] to [b] inclusive, or null unless they share a row, column or
/// diagonal.
List<Cell>? lineBetween(Cell a, Cell b) {
  final dr = b.row - a.row, dc = b.col - a.col;
  if (dr == 0 && dc == 0) return null;
  if (dr != 0 && dc != 0 && dr.abs() != dc.abs()) return null;
  final length = dr.abs() > dc.abs() ? dr.abs() : dc.abs();
  return [
    for (var i = 0; i <= length; i++)
      (row: a.row + dr.sign * i, col: a.col + dc.sign * i)
  ];
}

/// `data`: `{"theme": "the winter kitchen", "grid": ["CINNAMONG", …],
/// "words": ["CINNAMON", …]}`.
class WordSearchPuzzle {
  WordSearchPuzzle({
    required this.theme,
    required this.grid,
    required this.words,
  }) {
    if (grid.isEmpty || grid.any((r) => r.length != grid.first.length)) {
      throw const FormatException('Word search rows must share one length');
    }
  }

  factory WordSearchPuzzle.fromData(Map<String, dynamic> data) =>
      WordSearchPuzzle(
        theme: data['theme'] as String,
        grid: (data['grid'] as List).cast<String>(),
        words: (data['words'] as List).cast<String>(),
      );

  final String theme;
  final List<String> grid;
  final List<String> words;

  int get rows => grid.length;
  int get cols => grid.first.length;
  String letterAt(Cell c) => grid[c.row][c.col];

  /// How many times [word] can be read in the grid, in any of the eight
  /// directions. A fair puzzle has each word exactly once.
  int occurrences(String word) {
    var n = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            if (dr == 0 && dc == 0) continue;
            var i = 0;
            while (i < word.length) {
              final rr = r + dr * i, cc = c + dc * i;
              if (rr < 0 || cc < 0 || rr >= rows || cc >= cols) break;
              if (grid[rr][cc] != word[i]) break;
              i++;
            }
            if (i == word.length) n++;
          }
        }
      }
    }
    return n;
  }
}

enum WordSearchResult {
  started,
  cancelled,
  notStraight,
  miss,
  alreadyFound,
  found,
  allFound,
}

class WordSearchGame implements PuzzleGame {
  WordSearchGame(this.puzzle, {Map<String, dynamic>? saved}) {
    if (saved == null) return;
    (saved['found'] as Map).forEach((word, ends) {
      final [a, b] = (ends as List).cast<String>();
      _found[word as String] = lineBetween(cellFromKey(a), cellFromKey(b))!;
    });
    _mistakes = saved['mistakes'] as int;
  }

  final WordSearchPuzzle puzzle;
  final Map<String, List<Cell>> _found = {};
  Cell? _start;
  String? _lastWord;
  int _mistakes = 0;

  Cell? get start => _start;

  /// The word named by the latest `found`, `allFound` or `alreadyFound`.
  String? get lastWord => _lastWord;
  int get foundCount => _found.length;
  bool isFound(String word) => _found.containsKey(word);

  /// Index in [WordSearchPuzzle.words] of a found word covering [cell]; the
  /// most recently found wins where words cross.
  int? foundWordAt(Cell cell) {
    int? index;
    for (final e in _found.entries) {
      if (e.value.contains(cell)) index = puzzle.words.indexOf(e.key);
    }
    return index;
  }

  @override
  int get mistakes => _mistakes;
  @override
  int get checks => 0;
  @override
  bool get isSolved => puzzle.words.every(_found.containsKey);

  WordSearchResult tap(Cell cell) {
    if (isSolved) return WordSearchResult.allFound;
    final from = _start;
    if (from == null) {
      _start = cell;
      return WordSearchResult.started;
    }
    if (from == cell) {
      _start = null;
      return WordSearchResult.cancelled;
    }
    final line = lineBetween(from, cell);
    if (line == null) {
      _start = cell;
      return WordSearchResult.notStraight;
    }
    _start = null;
    final read = line.map(puzzle.letterAt).join();
    final reversed = read.split('').reversed.join();
    final word = puzzle.words.contains(read)
        ? read
        : puzzle.words.contains(reversed)
            ? reversed
            : null;
    if (word == null) {
      _mistakes++;
      return WordSearchResult.miss;
    }
    _lastWord = word;
    if (_found.containsKey(word)) return WordSearchResult.alreadyFound;
    _found[word] = line;
    return isSolved ? WordSearchResult.allFound : WordSearchResult.found;
  }

  void reset() {
    if (isSolved) return;
    _found.clear();
    _start = null;
  }

  @override
  Map<String, dynamic> toJson() => {
        'found': {
          for (final e in _found.entries)
            e.key: [cellKey(e.value.first), cellKey(e.value.last)]
        },
        'mistakes': _mistakes,
      };
}
