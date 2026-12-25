import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/library.dart';
import '../model/look.dart';
import '../providers.dart';
import 'frame.dart';
import 'sketches.dart';

/// The sketchbook: one frame per sketch, filled in as days are finished.
class AlmanacPage extends ConsumerWidget {
  const AlmanacPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inked = ref.watch(inkedSketchesProvider);
    final names = [for (final p in ref.watch(libraryProvider).pages) p.sketch];
    final cells = [
      for (final name in names)
        _Plate(name: name, days: inked[name] ?? const []),
    ];
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PageHeader(
            trailing: Text(
              '${inked.length} / ${names.length}',
              style: bold(14),
            ),
          ),
          const PuzzleTitle(
            'Your Almanac',
            'Finish all four puzzles in a day to ink in its sketch.',
          ),
          const DoubleRule(),
          for (var i = 0; i < cells.length; i += 2)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  Expanded(child: cells[i]),
                  if (i + 1 < cells.length)
                    Expanded(child: cells[i + 1])
                  else
                    Expanded(
                      child: Center(
                        child: Text(
                          inked.length == names.length
                              ? 'Every plate is inked.\nWhat a lovely week.'
                              : 'Take your time.\nThe pages come round again.',
                          style: italic(14),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Plate extends ConsumerWidget {
  const _Plate({required this.name, required this.days});

  final String name;
  final List<DateTime> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = sketches[name]!, done = days.isNotEmpty;
    final caption = done ? 'Inked ${shortDate(days.first)}' : 'Not yet inked';
    return Tappable(
      label: '${sketch.title}. $caption.',
      onTap: done ? () => openPage(context, ref, SketchPage(name: name)) : null,
      child: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: ink, width: done ? 1.5 : 0.75),
                ),
                child: done
                    ? Padding(
                        padding: const EdgeInsets.all(4),
                        child: SketchView(name),
                      )
                    : Center(child: Text('?', style: masthead(40))),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(sketch.heading, style: bold(13)),
          Text(caption, style: italic(11)),
        ],
      ),
    );
  }
}

/// One sketch at full size. With [drawIn] it draws itself, where motion is
/// allowed.
class SketchPage extends ConsumerWidget {
  const SketchPage({required this.name, this.drawIn = false, super.key});

  final String name;
  final bool drawIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sketch = sketches[name]!;
    final days = ref.watch(inkedSketchesProvider)[name] ?? const [];
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          const PageHeader(),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(border: Border.all(color: ink)),
              child: AspectRatio(
                aspectRatio: 1,
                child: SketchView(name, drawIn: drawIn),
              ),
            ),
          ),
          Text(
            sketch.heading,
            style: masthead(32),
            textAlign: TextAlign.center,
          ),
          if (days.isNotEmpty)
            Text(
              days.length == 1
                  ? 'Inked ${longDate(days.first)}'
                  : 'First inked ${longDate(days.first)}, '
                        'and ${days.length} times in all',
              style: italic(14),
              textAlign: TextAlign.center,
            ),
          const Spacer(),
          if (drawIn)
            Center(
              child: BoxButton(
                'Open your almanac',
                onTap: () => openPage(context, ref, const AlmanacPage()),
              ),
            ),
        ],
      ),
    );
  }
}
