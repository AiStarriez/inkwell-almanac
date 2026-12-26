import 'dart:math';

import 'package:flutter/widgets.dart';

/// Plays a short effect each time [trigger] changes to a new non-null value.
/// Does nothing at all when animations are disabled, which is always the case
/// in E-ink mode.
class Effect extends StatefulWidget {
  const Effect.pop({required this.trigger, required this.child, super.key})
    : _build = _pop,
      _milliseconds = 180,
      _onMount = false;
  const Effect.shake({required this.trigger, required this.child, super.key})
    : _build = _shake,
      _milliseconds = 360,
      _onMount = false;

  /// Also plays when first shown.
  const Effect.stamp({required this.trigger, required this.child, super.key})
    : _build = _stamp,
      _milliseconds = 450,
      _onMount = true;

  /// Also plays when first shown.
  const Effect.slideIn({required this.trigger, required this.child, super.key})
    : _build = _slide,
      _milliseconds = 260,
      _onMount = true;

  final Object? trigger;
  final Widget child;
  final Widget Function(double t, Widget child) _build;
  final int _milliseconds;
  final bool _onMount;

  static Widget _pop(double t, Widget child) =>
      Transform.scale(scale: 1 + 0.16 * sin(pi * t), child: child);
  static Widget _shake(double t, Widget child) => Transform.translate(
    offset: Offset(-5 * sin(4 * pi * t) * (1 - t), 0),
    child: child,
  );
  static Widget _stamp(double t, Widget child) => Opacity(
    opacity: min(1, t * 2),
    child: Transform.scale(
      scale: 1 + 0.6 * pow(1 - t, 3).toDouble(),
      child: child,
    ),
  );
  static Widget _slide(double t, Widget child) => Opacity(
    opacity: t,
    child: Transform.translate(offset: Offset(0, -14 * (1 - t)), child: child),
  );

  @override
  State<Effect> createState() => _EffectState();
}

class _EffectState extends State<Effect> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget._milliseconds),
    value: 1,
  );
  bool _mounted = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _play() {
    if (!_still && widget.trigger != null) _controller.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still) _controller.value = 1;
    if (!_mounted && widget._onMount) _play();
    _mounted = true;
  }

  @override
  void didUpdateWidget(Effect old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    // At rest every effect is the identity, so skip the transform.
    builder: (_, child) => _controller.value == 1
        ? child!
        : widget._build(_controller.value, child!),
  );
}

/// One burst of falling paper. Draws nothing when animations are disabled.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ConfettiPainter(_controller));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time) : super(repaint: time);
  final Animation<double> time;

  static const _colors = [
    Color(0xFFB3261E),
    Color(0xFF1F4E8C),
    Color(0xFFE0A100),
    Color(0xFF2E7D32),
    Color(0xFF8E44AD),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 1) return;
    for (var i = 0; i < 22; i++) {
      final t = ((time.value * 2.6 - (i % 7) * 0.08) / (1.6 + (i % 5) * 0.2));
      if (t <= 0 || t >= 1) continue;
      canvas
        ..save()
        ..translate(
          size.width * ((i * 37) % 96) / 100,
          -24 + (size.height + 40) * t * t,
        )
        ..rotate(3 * pi * t)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: 6.0 + (i % 3) * 3,
            height: 10.0 + (i % 4) * 3,
          ),
          Paint()..color = _colors[i % 5].withValues(alpha: 1 - t * t),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.time != time;
}
