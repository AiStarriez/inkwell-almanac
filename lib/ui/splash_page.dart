import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/library.dart';
import '../model/look.dart';
import '../providers.dart';
import 'frame.dart';
import 'front_page.dart';
import 'sketches.dart';

/// The almanac's cover, shown each time the app starts. It opens by itself
/// after a moment, or at once when tapped.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  static const shownFor = Duration(milliseconds: 2500);

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  late final Timer _timer;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashPage.shownFor, _open);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _open() {
    if (_opened || !mounted) return;
    _opened = true;
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    // Replaces the splash, so Back from the front page leaves the app.
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: time,
        reverseTransitionDuration: time,
        pageBuilder: (_, _, _) => const FrontPage(),
        transitionsBuilder: (_, animation, _, child) => time == Duration.zero
            ? child
            : FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = ref.watch(todayProvider);
    final issue = ref.watch(libraryProvider).issueNumber(date);
    return Tappable(
      label: 'The Inkwell Almanac. Open today’s page',
      onTap: _open,
      child: PageFrame(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(border: Border.all(color: ink)),
            child: Column(
              children: [
                Text(
                  'NO. $issue · ${seasonOf(date).toUpperCase()} EDITION',
                  style: kickerStyle(),
                ),
                const Spacer(),
                Text('The', style: masthead(34)),
                Text('Inkwell', style: masthead(76)),
                Text('Almanac', style: masthead(76)),
                const Spacer(),
                const SizedBox.square(
                  dimension: 230,
                  child: SketchView('inkwell', drawIn: true),
                ),
                const Spacer(),
                const DoubleRule(),
                const SizedBox(height: 12),
                Text(
                  'Four small puzzles a day, best with tea.',
                  style: italic(16),
                ),
                const SizedBox(height: 4),
                Text(longDate(date), style: bodyStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
