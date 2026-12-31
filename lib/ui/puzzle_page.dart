import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:uuid/uuid.dart';

import '../model/attempt.dart';
import '../model/look.dart';
import '../providers.dart';
import '../services/juice.dart';
import 'almanac_page.dart';
import 'crossword_page.dart';
import 'effects.dart';
import 'frame.dart';
import 'ladder_page.dart';
import 'nonogram_page.dart';
import 'word_search_page.dart';

/// A page for playing one of [date]'s puzzles.
abstract class PuzzlePage extends ConsumerStatefulWidget {
  const PuzzlePage({required this.date, required this.puzzle, super.key});

  factory PuzzlePage.of(DateTime date, Puzzle puzzle) =>
      switch (puzzle.gameType) {
        GameType.crossword => CrosswordPage(date: date, puzzle: puzzle),
        GameType.nonogram => NonogramPage(date: date, puzzle: puzzle),
        GameType.wordLadder => LadderPage(date: date, puzzle: puzzle),
        GameType.wordSearch => WordSearchPage(date: date, puzzle: puzzle),
      };

  final DateTime date;
  final Puzzle puzzle;
}

/// Loads, saves and finishes the attempt, so each game's page only has to
/// draw its board and turn taps into moves.
abstract class PuzzlePageState<W extends PuzzlePage, G extends PuzzleGame>
    extends ConsumerState<W> {
  late final G game;
  late final String _attemptId;
  late final DateTime _startedAt;
  bool _solvedNow = false;

  /// The line under the board.
  String message = '';

  /// Counts moves and mistakes, to set off effects.
  int moves = 0;
  int slips = 0;

  String get solvedMessage;

  /// The board and anything else between the title and the bottom controls.
  List<Widget> buildBoard(Look look);

  /// Replaced by the "Solved" panel once the puzzle is finished.
  Widget buildControls(Look look);

  /// Room kept for [buildMessage], so the page never shifts when it changes.
  double get messageHeight => 20;

  Widget buildMessage(Look look) => Center(
    child: Text(message, maxLines: 1, style: italic(14, color: ink)),
  );

  PuzzleTitle get title;
  Widget? buildTrailing() => null;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(
      attemptsProvider,
    )[Attempt.keyFor(widget.date, widget.puzzle.gameType)];
    // A saved board only fits the puzzle it was started on.
    final resumed = saved?.puzzleId == widget.puzzle.id ? saved : null;
    _attemptId = resumed?.clientAttemptId ?? const Uuid().v4();
    _startedAt = resumed?.startedAt ?? ref.read(clockProvider)();
    game = openGame(
      widget.puzzle,
      saved: resumed?.game,
      ladderWords: ref.read(libraryProvider).ladderWords,
    ) as G;
  }

  /// Runs a change to the board, saves it, and reports [change]'s result.
  /// Does nothing once the puzzle is solved.
  void move(JuiceEvent? Function() change) {
    if (game.isSolved) return;
    JuiceEvent? event;
    setState(() {
      event = change();
      if (event == JuiceEvent.mistake) {
        slips++;
      } else {
        moves++;
      }
      if (game.isSolved) {
        _solvedNow = true;
        event = JuiceEvent.puzzleSolved;
      }
    });
    final solved = game.isSolved;
    ref
        .read(attemptsProvider.notifier)
        .save(
          Attempt(
            clientAttemptId: _attemptId,
            puzzleId: widget.puzzle.id,
            gameType: widget.puzzle.gameType,
            dailyDate: widget.date,
            startedAt: _startedAt,
            finishedAt: solved ? ref.read(clockProvider)() : null,
            status: solved ? AttemptStatus.solved : AttemptStatus.inProgress,
            mistakesCount: game.mistakes,
            checksCount: game.checks,
            game: game.toJson(),
          ),
        );
    if (event case final e?) ref.read(juiceProvider).send(e);
  }

  @override
  Widget build(BuildContext context) {
    final look = ref.watch(lookProvider);
    final solved = game.isSolved;
    return PageFrame(
      overlay: _solvedNow ? const Confetti() : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PageHeader(trailing: buildTrailing()),
          title,
          ...buildBoard(look),
          Semantics(
            liveRegion: true,
            child: SizedBox(
              height: solved ? 20 : messageHeight,
              child: solved
                  ? Center(
                      child: Effect.stamp(
                        trigger: _solvedNow ? true : null,
                        child: Text(
                          solvedMessage,
                          maxLines: 1,
                          style: bold(14, color: look.accent),
                        ),
                      ),
                    )
                  : buildMessage(look),
            ),
          ),
          if (solved)
            _SolvedPanel(date: widget.date, stamped: _solvedNow)
          else
            buildControls(look),
        ],
      ),
    );
  }
}

class _SolvedPanel extends ConsumerWidget {
  const _SolvedPanel({required this.date, required this.stamped});

  final DateTime date;
  final bool stamped;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(lookProvider);
    final count = ref.watch(solvedCountProvider(date));
    final complete = count == GameType.values.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Effect.stamp(
          trigger: stamped ? true : null,
          child: Transform.rotate(
            angle: -0.06,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: look.accent, width: 2.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'SOLVED',
                style: bold(18, color: look.accent).copyWith(letterSpacing: 3),
              ),
            ),
          ),
        ),
        if (complete)
          BoxButton(
            'See today’s sketch',
            onTap: () => openPage(
              context,
              ref,
              SketchPage(
                name: ref.read(libraryProvider).pageFor(date).sketch,
                drawIn: true,
              ),
            ),
          )
        else
          BoxButton(
            '$count of 4 · Next puzzle',
            onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
      ],
    );
  }
}

/// A thick outline inside a square. The selected square is never filled, so
/// it cannot be mistaken for a blocked one.
BoxDecoration selectedOutline(Color color) =>
    BoxDecoration(border: Border.all(color: color, width: 4));
