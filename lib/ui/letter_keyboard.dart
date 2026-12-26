import 'package:flutter/widgets.dart';

import '../model/look.dart';
import 'frame.dart';

/// A wide key at either end of the bottom row.
class SideKey {
  const SideKey(this.label, this.face, this.onTap);

  /// Spoken by screen readers.
  final String label;
  final Widget face;
  final VoidCallback onTap;
}

/// The in-app keyboard. It never slides, never covers the grid and shows no
/// key-press popups.
class LetterKeyboard extends StatelessWidget {
  const LetterKeyboard({
    required this.onLetter,
    required this.left,
    required this.right,
    super.key,
  });

  final ValueChanged<String> onLetter;
  final SideKey left;
  final SideKey right;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, Widget face, VoidCallback onTap, int flex) =>
        Expanded(
          flex: flex,
          child: Tappable(
            label: label,
            onTap: onTap,
            // The gaps between keys belong to the keys, so no tap is lost.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: ink, width: 1.5),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Center(child: face),
              ),
            ),
          ),
        );
    List<Widget> letters(String row) => [
      for (final ch in row.split(''))
        key(ch, Text(ch, style: bold(18)), () => onLetter(ch), 10),
    ];
    Widget row(List<Widget> keys, {double inset = 0}) => SizedBox(
      height: 50,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: inset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: keys,
        ),
      ),
    );
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(letters('QWERTYUIOP')),
          row(letters('ASDFGHJKL'), inset: 19),
          row([
            key(left.label, left.face, left.onTap, 15),
            ...letters('ZXCVBNM'),
            key(right.label, right.face, right.onTap, 15),
          ]),
        ],
      ),
    );
  }
}

/// Backspace and switch-direction symbols, drawn because the body font has
/// neither and fallback fonts differ between devices.
enum KeyGlyph { backspace, swap }

class KeyIcon extends StatelessWidget {
  const KeyIcon(this.glyph, {super.key});
  final KeyGlyph glyph;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(24, 18), painter: _GlyphPainter(glyph));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph);
  final KeyGlyph glyph;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.8;
    final path = Path();
    switch (glyph) {
      case KeyGlyph.backspace:
        path
          ..addPolygon(const [
            Offset(1, 9),
            Offset(8, 2),
            Offset(23, 2),
            Offset(23, 16),
            Offset(8, 16),
          ], true)
          ..moveTo(12, 6)
          ..lineTo(18, 12)
          ..moveTo(18, 6)
          ..lineTo(12, 12);
      case KeyGlyph.swap:
        path
          ..addPolygon(const [
            Offset(2, 5),
            Offset(22, 5),
            Offset(18, 1.5),
          ], false)
          ..moveTo(22, 5)
          ..lineTo(18, 8.5)
          ..addPolygon(const [
            Offset(22, 13),
            Offset(2, 13),
            Offset(6, 9.5),
          ], false)
          ..moveTo(2, 13)
          ..lineTo(6, 16.5);
    }
    canvas.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph;
}
