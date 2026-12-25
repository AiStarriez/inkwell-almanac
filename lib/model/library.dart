import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:puzzle_core/puzzle_core.dart';

/// Midnight at the start of [time]'s day, in local time.
DateTime dayOf(DateTime time) => DateTime(time.year, time.month, time.day);

/// `2026-11-27`, the form used in storage and by `daily_challenges.date`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String longDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
String shortDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)} ${d.year}';

/// Northern-hemisphere season, for the masthead.
String seasonOf(DateTime d) => switch (d.month) {
  12 || 1 || 2 => 'Winter',
  3 || 4 || 5 => 'Spring',
  6 || 7 || 8 => 'Summer',
  _ => 'Autumn',
};

/// One day's page: four puzzles and the sketch they unlock.
class DailyPage {
  const DailyPage({
    required this.headline,
    required this.sketch,
    required this.puzzles,
  });

  final String headline;
  final String sketch;

  /// One per [GameType], in that order.
  final List<Puzzle> puzzles;
}

/// The bundled puzzles. Stands in for the server until the backend exists.
class PuzzleLibrary {
  PuzzleLibrary({required this.pages, required this.ladderWords});

  factory PuzzleLibrary.parse(String weekJson, String words) {
    final json = jsonDecode(weekJson) as Map<String, dynamic>;
    final byId = {
      for (final p in json['puzzles'] as List)
        (p as Map)['id'] as String: Puzzle.fromJson(p.cast<String, dynamic>()),
    };
    return PuzzleLibrary(
      pages: [
        for (final d in (json['days'] as List).cast<Map<String, dynamic>>())
          DailyPage(
            headline: d['headline'] as String,
            sketch: d['sketch'] as String,
            puzzles: [for (final id in d['puzzles'] as List) byId[id]!],
          ),
      ],
      ladderWords: words
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toSet(),
    );
  }

  static Future<PuzzleLibrary> load() async => PuzzleLibrary.parse(
    await rootBundle.loadString('assets/puzzles/week.json'),
    await rootBundle.loadString('assets/puzzles/words4.txt'),
  );

  /// Issue No. 1, the date on the prototype's front page.
  static final firstIssue = DateTime.utc(2026, 11, 27);

  final List<DailyPage> pages;
  final Set<String> ladderWords;

  /// Counted in UTC so that daylight-saving days are still one day long.
  int issueNumber(DateTime date) =>
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(firstIssue).inDays +
      1;

  /// The pages repeat in order, so everyone shares the same one each day.
  DailyPage pageFor(DateTime date) =>
      pages[(issueNumber(date) - 1) % pages.length];
}
