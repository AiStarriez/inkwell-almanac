import 'package:puzzle_core/puzzle_core.dart';

import 'library.dart';

enum AttemptStatus {
  inProgress('in_progress'),
  solved('solved'),
  abandoned('abandoned');

  const AttemptStatus(this.key);
  final String key;
}

/// One play of one daily puzzle, shaped like the planned `attempts` table so
/// it can be uploaded later. `user_id` and `device_id` are added at sync time.
class Attempt {
  const Attempt({
    required this.clientAttemptId,
    required this.puzzleId,
    required this.gameType,
    required this.dailyDate,
    required this.startedAt,
    required this.status,
    required this.mistakesCount,
    required this.checksCount,
    required this.game,
    this.finishedAt,
  });

  factory Attempt.fromJson(Map<String, dynamic> json) => Attempt(
    clientAttemptId: json['client_attempt_id'] as String,
    puzzleId: json['puzzle_id'] as String,
    gameType: GameType.fromKey(json['game_type'] as String),
    dailyDate: DateTime.parse(json['daily_date'] as String),
    startedAt: DateTime.parse(json['started_at'] as String),
    finishedAt: json['finished_at'] == null
        ? null
        : DateTime.parse(json['finished_at'] as String),
    status: AttemptStatus.values.firstWhere((s) => s.key == json['status']),
    mistakesCount: json['mistakes_count'] as int,
    checksCount: json['checks_count'] as int,
    game: (json['game'] as Map).cast<String, dynamic>(),
  );

  static String keyFor(DateTime date, GameType game) =>
      '${isoDate(date)}/${game.key}';

  final String clientAttemptId;
  final String puzzleId;
  final GameType gameType;
  final DateTime dailyDate;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final AttemptStatus status;
  final int mistakesCount;
  final int checksCount;

  /// The board, so play can resume. Stays on the device.
  final Map<String, dynamic> game;

  String get key => keyFor(dailyDate, gameType);
  bool get isSolved => status == AttemptStatus.solved;

  /// Wall-clock time, as decided in the data model.
  int? get timeSpentSeconds => finishedAt?.difference(startedAt).inSeconds;

  Attempt abandon(DateTime now) => Attempt(
    clientAttemptId: clientAttemptId,
    puzzleId: puzzleId,
    gameType: gameType,
    dailyDate: dailyDate,
    startedAt: startedAt,
    finishedAt: now,
    status: AttemptStatus.abandoned,
    mistakesCount: mistakesCount,
    checksCount: checksCount,
    game: game,
  );

  Map<String, dynamic> toJson() => {
    'client_attempt_id': clientAttemptId,
    'puzzle_id': puzzleId,
    'game_type': gameType.key,
    'daily_date': isoDate(dailyDate),
    'started_at': startedAt.toUtc().toIso8601String(),
    'finished_at': finishedAt?.toUtc().toIso8601String(),
    'time_spent_s': timeSpentSeconds,
    'status': status.key,
    'mistakes_count': mistakesCount,
    'hints_used': 0,
    'checks_count': checksCount,
    'game': game,
  };
}
