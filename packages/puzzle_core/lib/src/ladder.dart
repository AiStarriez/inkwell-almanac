import 'puzzle.dart';

/// Number of positions where two equal-length words differ.
int lettersChanged(String a, String b) {
  var n = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) n++;
  }
  return n;
}

/// The shortest ladder from [start] to [goal] through [words], both ends
/// included, or null if there is none.
List<String>? shortestLadder(Set<String> words, String start, String goal) {
  final cameFrom = <String, String?>{start: null};
  var frontier = [start];
  while (frontier.isNotEmpty) {
    if (cameFrom.containsKey(goal)) {
      final path = <String>[];
      for (String? w = goal; w != null; w = cameFrom[w]) {
        path.add(w);
      }
      return path.reversed.toList();
    }
    final next = <String>[];
    for (final from in frontier) {
      for (final w in words) {
        if (w.length == from.length &&
            !cameFrom.containsKey(w) &&
            lettersChanged(from, w) == 1) {
          cameFrom[w] = from;
          next.add(w);
        }
      }
    }
    frontier = next;
  }
  return null;
}

/// `data`: `{"start": "COLD", "goal": "WARM", "word_list": "enable-4"}`.
class LadderPuzzle {
  LadderPuzzle({required this.start, required this.goal, required this.par}) {
    if (start.length != goal.length || start == goal) {
      throw const FormatException(
          'A ladder joins two different words of one length');
    }
  }

  factory LadderPuzzle.fromData(Map<String, dynamic> data,
          {required int par}) =>
      LadderPuzzle(
          start: data['start'] as String,
          goal: data['goal'] as String,
          par: par);

  final String start;
  final String goal;

  /// Fewest possible steps.
  final int par;
}

enum LadderResult { climbed, solved, notOneLetter, unknownWord }

class LadderGame implements PuzzleGame {
  LadderGame(this.puzzle,
      {required Set<String> words, Map<String, dynamic>? saved})
      : _words = {...words, puzzle.start, puzzle.goal},
        _rungs = saved == null
            ? [puzzle.start]
            : (saved['rungs'] as List).cast<String>().toList(),
        _mistakes = saved?['mistakes'] as int? ?? 0 {
    _current = _rungs.last;
  }

  final LadderPuzzle puzzle;
  final Set<String> _words;
  final List<String> _rungs;
  late String _current;
  int _position = 0;
  int _mistakes;

  List<String> get rungs => List.unmodifiable(_rungs);
  String get current => _current;
  int get position => _position;
  int get steps => _rungs.length - 1;

  @override
  int get mistakes => _mistakes;
  @override
  int get checks => 0;
  @override
  bool get isSolved => _rungs.last == puzzle.goal;

  void select(int position) => _position = position;

  void type(String letter) {
    if (isSolved) return;
    _current = _current.replaceRange(_position, _position + 1, letter);
  }

  LadderResult enter() {
    if (isSolved) return LadderResult.solved;
    if (lettersChanged(_current, _rungs.last) != 1) {
      return LadderResult.notOneLetter;
    }
    if (!_words.contains(_current)) {
      _mistakes++;
      return LadderResult.unknownWord;
    }
    _rungs.add(_current);
    return isSolved ? LadderResult.solved : LadderResult.climbed;
  }

  /// Undoes typing on the current rung, or steps back one rung if there is
  /// none. Returns false when already at the start.
  bool back() {
    if (isSolved) return false;
    if (_current == _rungs.last) {
      if (_rungs.length == 1) return false;
      _rungs.removeLast();
    }
    _current = _rungs.last;
    return true;
  }

  @override
  Map<String, dynamic> toJson() => {'rungs': _rungs, 'mistakes': _mistakes};
}
