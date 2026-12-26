import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/look.dart';
import '../providers.dart';
import 'settings_page.dart';

/// Lays a page out at the prototype's width of 412 and scales the result to
/// the screen. Pages therefore never scroll, which would smear on e-ink, and
/// tablets get larger squares instead of empty space.
class PageFrame extends StatelessWidget {
  const PageFrame({required this.child, this.overlay, super.key});

  static const width = 412.0;

  /// The least height any page needs. Shorter screens scale down to fit.
  static const minHeight = 764.0;

  final Widget child;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: paper,
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final byWidth = box.maxWidth / width;
          final byHeight = box.maxHeight / minHeight;
          final scale = byWidth < byHeight ? byWidth : byHeight;
          return FittedBox(
            child: SizedBox(
              width: width,
              height: box.maxHeight / scale,
              // Sizes are fixed by the layout, so text scales with the page.
              child: MediaQuery.withNoTextScaling(
                child: DefaultTextStyle(
                  style: bodyStyle,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: child,
                        ),
                      ),
                      if (overlay != null)
                        Positioned.fill(child: IgnorePointer(child: overlay)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// A tappable area with a spoken label. Shows no press feedback of its own.
class Tappable extends StatelessWidget {
  const Tappable({
    required this.onTap,
    required this.label,
    required this.child,
    this.selected,
    super.key,
  });

  final VoidCallback? onTap;
  final String label;
  final bool? selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    selected: selected,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    ),
  );
}

/// A text link with a full-height tap area.
class TextLink extends StatelessWidget {
  const TextLink(
    this.text, {
    required this.onTap,
    this.style,
    this.alignment = Alignment.center,
    super.key,
  });

  final String text;
  final VoidCallback onTap;
  final TextStyle? style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: text,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
      alignment: alignment,
      child: Text(text, style: style),
    ),
  );
}

class BoxButton extends StatelessWidget {
  const BoxButton(this.text, {required this.onTap, super.key});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: text,
    child: Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: Border.all(color: ink, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Center(widthFactor: 1, child: Text(text, style: bold(15))),
    ),
  );
}

/// An arrow head. Drawn, because the body font's own are too small to see.
class Chevron extends StatelessWidget {
  const Chevron({this.size = 20, this.color = ink, super.key}) : _back = false;
  const Chevron.back({this.size = 20, this.color = ink, super.key})
    : _back = true;

  final double size;
  final Color color;
  final bool _back;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size / 2, size),
    painter: _ChevronPainter(color, back: _back),
  );
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter(this.color, {required this.back});
  final Color color;
  final bool back;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = back ? 0.0 : size.width, tail = size.width - tip;
    canvas.drawPath(
      Path()
        ..moveTo(tail, 0)
        ..lineTo(tip, size.height / 2)
        ..lineTo(tail, size.height),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = size.height > 14 ? 2.2 : 1.6,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      old.color != color || old.back != back;
}

/// The bar at the top of every inner page.
class PageHeader extends ConsumerWidget {
  const PageHeader({this.trailing, this.showSettings = true, super.key});

  final Widget? trailing;
  final bool showSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    height: 48,
    decoration: const BoxDecoration(border: Border(bottom: BorderSide())),
    child: Row(
      children: [
        Expanded(
          child: Tappable(
            label: 'Front page',
            onTap: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const SizedBox(
              height: 48,
              child: Row(
                spacing: 7,
                children: [Chevron.back(size: 12), Text('Front page')],
              ),
            ),
          ),
        ),
        if (showSettings) const SettingsLink(),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: trailing ?? const SizedBox(),
          ),
        ),
      ],
    ),
  );
}

class SettingsLink extends ConsumerWidget {
  const SettingsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Tappable(
    label: 'Settings',
    onTap: () => openPage(context, ref, const SettingsPage()),
    child: const SizedBox(
      height: 48,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            CustomPaint(size: Size.square(18), painter: _GearPainter()),
            Text('Settings'),
          ],
        ),
      ),
    ),
  );
}

class _GearPainter extends CustomPainter {
  const _GearPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 24)
      ..drawCircle(Offset.zero, 3.2, pen)
      ..drawCircle(Offset.zero, 6.5, pen);
    for (var i = 0; i < 8; i++) {
      canvas
        ..drawLine(const Offset(0, -9.5), const Offset(0, -6.5), pen)
        ..rotate(3.14159265 / 4);
    }
  }

  @override
  bool shouldRepaint(_GearPainter old) => false;
}

/// Title and one or two lines of instructions.
class PuzzleTitle extends StatelessWidget {
  const PuzzleTitle(this.title, this.help, {super.key});

  final String title;
  final String help;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(header: true, child: Text(title, style: masthead(30))),
      Text(help, style: italic(13), textAlign: TextAlign.center),
    ],
  );
}

/// Two thin rules, as printed above a newspaper column.
class DoubleRule extends StatelessWidget {
  const DoubleRule({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 3.5,
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(), bottom: BorderSide()),
    ),
  );
}

/// Opens [page]: a slide where motion is allowed, otherwise an instant switch.
Future<void> openPage(BuildContext context, WidgetRef ref, Widget page) {
  final time = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : ref.read(lookProvider).time(240);
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: time,
      reverseTransitionDuration: time,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) => time == Duration.zero
          ? child
          : SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero)
                  .animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
    ),
  );
}
