import 'grid.dart';
import 'puzzle.dart';

enum Direction {
  across,
  down;

  Direction get other => this == across ? down : across;
}

class CrosswordEntry {
  const CrosswordEntry({
    required this.number,
    required this.direction,
    required this.cells,
    required this.answer,
    required this.clue,
  });

  final int number;
  final Direction direction;
  final List<Cell> cells;
  final String answer;
  final String clue;
}

/// `data`: `{"grid": ["TOAST", "E#C#H", …], "clues": {"across": {"1": "…"},
/// "down": {…}}}`. `#` is a blocked square; numbers follow the usual rule.
class CrosswordPuzzle {
  CrosswordPuzzle._(this.grid, this.entries, this.numbers);

  factory CrosswordPuzzle.fromData(Map<String, dynamic> data) {
    final grid = (data['grid'] as List).cast<String>();
    final width = grid.isEmpty ? 0 : grid.first.length;
    if (width == 0 || grid.any((r) => r.length != width)) {
      throw const FormatException('Crossword rows must share one length');
    }
    if (grid.any((r) => !RegExp(r'^[A-Z#]+$').hasMatch(r))) {
      throw const FormatException('Crossword grids hold only A-Z and #');
    }
    final clues = data['clues'] as Map;
    bool open(int r, int c) =>
        r >= 0 && c >= 0 && r < grid.length && c < width && grid[r][c] != '#';

    final numbers = <Cell, int>{};
    final across = <CrosswordEntry>[], down = <CrosswordEntry>[];
    var next = 1;
    for (var r = 0; r < grid.length; r++) {
      for (var c = 0; c < width; c++) {
        if (!open(r, c)) continue;
        final startsAcross = !open(r, c - 1) && open(r, c + 1);
        final startsDown = !open(r - 1, c) && open(r + 1, c);
        if (!startsAcross && !startsDown) continue;
        final number = numbers[(row: r, col: c)] = next++;

        CrosswordEntry entry(Direction d) {
          final cells = <Cell>[];
          var rr = r, cc = c;
          while (open(rr, cc)) {
            cells.add((row: rr, col: cc));
            d == Direction.across ? cc++ : rr++;
          }
          final clue = (clues[d.name] as Map?)?['$number'] as String?;
          if (clue == null || clue.isEmpty) {
            throw FormatException('No clue for $number ${d.name}');
          }
          return CrosswordEntry(
            number: number,
            direction: d,
            cells: cells,
            answer: cells.map((p) => grid[p.row][p.col]).join(),
            clue: clue,
          );
        }

        if (startsAcross) across.add(entry(Direction.across));
        if (startsDown) down.add(entry(Direction.down));
      }
    }
    return CrosswordPuzzle._(grid, [...across, ...down], numbers);
  }

  final List<String> grid;

  /// Across entries first, then down, each in number order.
  final List<CrosswordEntry> entries;
  final Map<Cell, int> numbers;

  int get rows => grid.length;
  int get cols => grid.first.length;
  bool isBlock(Cell c) => grid[c.row][c.col] == '#';
  String solutionAt(Cell c) => grid[c.row][c.col];

  Iterable<Cell> get openCells sync* {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cell = (row: r, col: c);
        if (!isBlock(cell)) yield cell;
      }
    }
  }

  int? entryIndexAt(Cell cell, Direction d) {
    final i =
        entries.indexWhere((e) => e.direction == d && e.cells.contains(cell));
    return i < 0 ? null : i;
  }
}

class CrosswordGame implements PuzzleGame {
  CrosswordGame(this.puzzle, {Map<String, dynamic>? saved})
      : _selected = puzzle.entries.first.cells.first,
        _direction = puzzle.entries.first.direction {
    if (saved == null) return;
    (saved['letters'] as Map)
        .forEach((k, v) => _letters[cellFromKey(k as String)] = v as String);
    _struck.addAll((saved['struck'] as List).cast<String>().map(cellFromKey));
    _mistakes = saved['mistakes'] as int;
    _checks = saved['checks'] as int;
  }

  final CrosswordPuzzle puzzle;
  final Map<Cell, String> _letters = {};
  final Set<Cell> _struck = {};
  Cell _selected;
  Direction _direction;
  int _mistakes = 0;
  int _checks = 0;

  Cell get selected => _selected;
  Direction get direction => _direction;
  String? letterAt(Cell c) => _letters[c];

  /// Letters found wrong by the last [check] and not changed since.
  bool isStruck(Cell c) => _struck.contains(c);

  int get _entryIndex => puzzle.entryIndexAt(_selected, _direction)!;
  CrosswordEntry get entry => puzzle.entries[_entryIndex];
  bool get isFull => puzzle.openCells.every(_letters.containsKey);

  @override
  int get mistakes => _mistakes;
  @override
  int get checks => _checks;
  @override
  bool get isSolved =>
      puzzle.openCells.every((c) => _letters[c] == puzzle.solutionAt(c));

  /// Selects [cell]. Selecting it again switches between across and down.
  void select(Cell cell) {
    if (puzzle.isBlock(cell)) return;
    final again = cell == _selected;
    _selected = cell;
    if (again) {
      switchDirection();
    } else if (puzzle.entryIndexAt(cell, _direction) == null) {
      _direction = _direction.other;
    }
  }

  void switchDirection() {
    if (puzzle.entryIndexAt(_selected, _direction.other) != null) {
      _direction = _direction.other;
    }
  }

  void type(String letter) {
    if (isSolved) return;
    _letters[_selected] = letter;
    _struck.remove(_selected);
    final cells = entry.cells, i = cells.indexOf(_selected);
    if (i < cells.length - 1) _selected = cells[i + 1];
  }

  /// Clears the selected square, or steps back and clears if it is empty.
  void erase() {
    if (isSolved) return;
    if (!_letters.containsKey(_selected)) {
      final cells = entry.cells, i = cells.indexOf(_selected);
      if (i == 0) return;
      _selected = cells[i - 1];
    }
    _letters.remove(_selected);
    _struck.remove(_selected);
  }

  /// Moves [step] clues on, landing on the first empty square of that entry.
  void moveClue(int step) {
    final target = puzzle.entries[(_entryIndex + step) % puzzle.entries.length];
    _direction = target.direction;
    _selected = target.cells.firstWhere((c) => !_letters.containsKey(c),
        orElse: () => target.cells.first);
  }

  /// Strikes through wrong letters and returns how many there are. A letter
  /// that was already struck is not counted as a second mistake.
  int check() {
    if (isSolved) return 0;
    _checks++;
    final wrong = _letters.entries
        .where((e) => e.value != puzzle.solutionAt(e.key))
        .map((e) => e.key)
        .toSet();
    _mistakes += wrong.difference(_struck).length;
    _struck
      ..clear()
      ..addAll(wrong);
    return wrong.length;
  }

  @override
  Map<String, dynamic> toJson() => {
        'letters': {for (final e in _letters.entries) cellKey(e.key): e.value},
        'struck': _struck.map(cellKey).toList(),
        'mistakes': _mistakes,
        'checks': _checks,
      };
}
