import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/look.dart';
import '../providers.dart';
import '../services/juice.dart';
import 'effects.dart';
import 'frame.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  static const _word = 'INKED';
  final _inked = <int>{};
  int? _last;
  int _taps = 0;

  bool get _complete => _inked.length == _word.length;

  void _tap(int i) {
    setState(() {
      if (!_inked.remove(i)) _inked.add(i);
      _last = i;
      _taps++;
    });
    ref
        .read(juiceProvider)
        .send(_complete ? JuiceEvent.puzzleSolved : JuiceEvent.letterPlaced);
  }

  void _choose(DisplayMode mode) {
    ref.read(displayModeProvider.notifier).choose(mode);
    ref.read(juiceProvider).send(JuiceEvent.letterPlaced);
  }

  @override
  Widget build(BuildContext context) {
    final look = ref.watch(lookProvider);
    Widget heading(String text) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Semantics(
          header: true,
          child: Text(text.toUpperCase(), style: kickerStyle(heavy: true)),
        ),
        const DoubleRule(),
      ],
    );
    return PageFrame(
      overlay: _complete ? const Confetti() : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          PageHeader(
            showSettings: false,
            trailing: Text('THE INKWELL ALMANAC', style: kickerStyle()),
          ),
          Text('Settings', style: masthead(36), textAlign: TextAlign.center),
          heading('Display mode'),
          _ModeCard(
            mode: DisplayMode.eink,
            title: 'E-ink',
            text:
                'Still pages: no motion, sound or vibration. '
                'One clean refresh after each solve.',
            note: 'Default on Boox and other e-readers',
            onChoose: _choose,
          ),
          _ModeCard(
            mode: DisplayMode.mobile,
            title: 'Mobile',
            text:
                'Colour, animation, sound and vibration as you place letters '
                'and solve puzzles.',
            note: 'Default on phones and tablets',
            onChoose: _choose,
          ),
          heading('Try it'),
          const Text('Tap the squares to feel the difference.'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              for (var i = 0; i < _word.length; i++)
                Tappable(
                  label:
                      'Square ${i + 1}, '
                      '${_inked.contains(i) ? _word[i] : 'empty'}',
                  onTap: () => _tap(i),
                  child: Effect.pop(
                    trigger: _last == i ? _taps : null,
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: !_inked.contains(i)
                            ? paper
                            : look.motion
                            ? look.wordTint
                            : look.selected,
                        border: Border.all(color: ink, width: 2),
                      ),
                      child: Text(
                        _inked.contains(i) ? _word[i] : '',
                        style: bold(28, color: look.accent),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 20,
            child: Center(
              child: Text(
                !_complete
                    ? ''
                    : look.motion
                    ? 'Inked! That’s Mobile mode.'
                    : 'Inked. That’s E-ink mode: calm and still.',
                style: italic(14, color: look.accent),
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: const BoxDecoration(border: Border(top: BorderSide())),
            child: Text(
              'Your choice is saved on this device and applies to every '
              'puzzle.',
              style: italic(12),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends ConsumerWidget {
  const _ModeCard({
    required this.mode,
    required this.title,
    required this.text,
    required this.note,
    required this.onChoose,
  });

  final DisplayMode mode;
  final String title;
  final String text;
  final String note;
  final ValueChanged<DisplayMode> onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(displayModeProvider) == mode;
    final accent = on ? Look.of(mode).accent : ink;
    return Tappable(
      label: '$title. $text $note.',
      selected: on,
      onTap: () => onChoose(mode),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: !on
              ? paper
              : mode == DisplayMode.mobile
              ? const Color(0xFFE8EFF8)
              : const Color(0xFFFFFFFF),
          border: Border.all(color: accent, width: on ? 3 : 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Container(
              width: 22,
              height: 22,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: accent, width: 2),
              ),
              child: on
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(title, style: bold(19)),
                  Text(text),
                  Text(note, style: italic(12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
