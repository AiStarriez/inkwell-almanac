import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'model/attempt.dart';
import 'model/library.dart';
import 'model/look.dart';
import 'services/device_adapter.dart';
import 'services/juice.dart';
import 'services/sound.dart';

// Loaded before the app starts and supplied as overrides in main.dart.
final libraryProvider = Provider<PuzzleLibrary>(
  (_) => throw UnimplementedError(),
);
final prefsProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError(),
);

/// The device maker's name, or an empty string if unknown.
final deviceMakerProvider = Provider<String>((_) => '');

final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
final soundProvider = Provider<SoundPlayer>((_) => ChimePlayer());
final deviceProvider = Provider<DeviceAdapter>(
  (ref) => DeviceAdapter.forMaker(ref.watch(deviceMakerProvider)),
);

final displayModeProvider = NotifierProvider<DisplayModeNotifier, DisplayMode>(
  DisplayModeNotifier.new,
);

class DisplayModeNotifier extends Notifier<DisplayMode> {
  static const _key = 'display_mode';

  @override
  DisplayMode build() {
    final saved = ref.read(prefsProvider).getString(_key);
    return DisplayMode.values.asNameMap()[saved] ??
        DeviceAdapter.defaultMode(ref.read(deviceMakerProvider));
  }

  void choose(DisplayMode mode) {
    state = mode;
    ref.read(prefsProvider).setString(_key, mode.name);
  }
}

final lookProvider = Provider<Look>(
  (ref) => Look.of(ref.watch(displayModeProvider)),
);

final juiceProvider = Provider<JuiceService>(
  (ref) => switch (ref.watch(displayModeProvider)) {
    DisplayMode.eink => EinkJuice(ref.watch(deviceProvider)),
    DisplayMode.mobile => MobileJuice(ref.watch(soundProvider)),
  },
);

/// Today's date. Call [TodayNotifier.refresh] when the app may have been left
/// open past midnight.
final todayProvider = NotifierProvider<TodayNotifier, DateTime>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dayOf(ref.read(clockProvider)());

  void refresh() {
    final now = dayOf(ref.read(clockProvider)());
    if (now != state) state = now;
  }
}

/// Every attempt on this device, by [Attempt.key].
final attemptsProvider =
    NotifierProvider<AttemptsNotifier, Map<String, Attempt>>(
      AttemptsNotifier.new,
    );

class AttemptsNotifier extends Notifier<Map<String, Attempt>> {
  static const _prefix = 'attempt/';

  @override
  Map<String, Attempt> build() {
    final prefs = ref.read(prefsProvider);
    final attempts = <String, Attempt>{};
    for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      try {
        final a = Attempt.fromJson(
          jsonDecode(prefs.getString(key)!) as Map<String, dynamic>,
        );
        attempts[a.key] = a;
      } catch (e) {
        // One unreadable record must not lock the player out of the app. It
        // is left in storage rather than deleted.
        debugPrint('Skipping unreadable $key: $e');
      }
    }
    // Watching the date reruns this at rollover: a daily left unfinished on an
    // earlier day is abandoned.
    final today = ref.watch(todayProvider);
    final now = ref.read(clockProvider)();
    for (final a in attempts.values.toList()) {
      if (a.status == AttemptStatus.inProgress && a.dailyDate.isBefore(today)) {
        _write(attempts[a.key] = a.abandon(now));
      }
    }
    return attempts;
  }

  void save(Attempt attempt) {
    state = {...state, attempt.key: attempt};
    _write(attempt);
  }

  void _write(Attempt a) => ref
      .read(prefsProvider)
      .setString('$_prefix${a.key}', jsonEncode(a.toJson()));
}

/// How many of a day's four puzzles are solved.
final solvedCountProvider = Provider.family<int, DateTime>((ref, date) {
  final attempts = ref.watch(attemptsProvider);
  return GameType.values
      .where((g) => attempts[Attempt.keyFor(date, g)]?.isSolved ?? false)
      .length;
});

/// Days on which all four puzzles were solved, oldest first, by sketch name.
final inkedSketchesProvider = Provider<Map<String, List<DateTime>>>((ref) {
  final library = ref.watch(libraryProvider);
  final solved = <DateTime, int>{};
  for (final a in ref.watch(attemptsProvider).values) {
    if (a.isSolved) solved.update(a.dailyDate, (n) => n + 1, ifAbsent: () => 1);
  }
  final days = [
    for (final e in solved.entries)
      if (e.value == GameType.values.length) e.key,
  ]..sort();
  final inked = <String, List<DateTime>>{};
  for (final d in days) {
    (inked[library.pageFor(d).sketch] ??= []).add(d);
  }
  return inked;
});
