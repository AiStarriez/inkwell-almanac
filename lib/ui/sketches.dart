import 'package:flutter/widgets.dart';

import '../model/look.dart';

/// A line drawing on a 100 by 100 square. Each stroke uses a small subset of
/// SVG path commands (absolute M L Q C Z), plus `O cx cy rx ry` for an
/// ellipse, so an illustrator's paths can replace these later.
class Sketch {
  Sketch(this.title, this._strokes);

  /// With its article, for use in a sentence: "the cottage gate".
  final String title;
  final List<String> _strokes;

  String get heading => '${title[0].toUpperCase()}${title.substring(1)}';

  late final List<Path> paths = [for (final s in _strokes) parseStroke(s)];
}

@visibleForTesting
Path parseStroke(String source) {
  final path = Path();
  final tokens = source.trim().split(RegExp(r'[\s,]+'));
  var i = 0;
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    switch (tokens[i++]) {
      case 'M':
        path.moveTo(n(), n());
      case 'L':
        // Any number of points may follow one L.
        do {
          path.lineTo(n(), n());
        } while (i < tokens.length && double.tryParse(tokens[i]) != null);
      case 'Q':
        path.quadraticBezierTo(n(), n(), n(), n());
      case 'C':
        path.cubicTo(n(), n(), n(), n(), n(), n());
      case 'O':
        path.addOval(
          Rect.fromCenter(
            center: Offset(n(), n()),
            width: n() * 2,
            height: n() * 2,
          ),
        );
      case 'Z':
        path.close();
      case final other:
        throw FormatException('Unknown path command $other in "$source"');
    }
  }
  return path;
}

final sketches = <String, Sketch>{
  // The splash page's emblem. No day unlocks it.
  'inkwell': Sketch('the inkwell', [
    // Bottle: neck, shoulders, body, label
    'M 34 50 L 62 50 L 62 56 L 34 56 Z', 'M 37 56 L 37 61', 'M 59 56 L 59 61',
    'M 37 61 C 26 63 22 67 22 73 L 22 86 Q 22 90 26 90 L 70 90 '
        'Q 74 90 74 86 L 74 73 C 74 67 70 63 59 61',
    'M 32 71 L 64 71 L 64 83 L 32 83 Z', 'M 37 75 L 59 75', 'M 41 79 L 55 79',
    'O 48 50 11 2',
    // Quill: shaft, vane, barbs
    'M 47 50 C 52 34 64 18 84 6',
    'M 54 34 C 50 22 64 8 84 6 C 84 22 74 34 58 38 Z',
    'M 60 26 L 58 19', 'M 65 20.5 L 64 13', 'M 71 15 L 71 9.5',
    'M 60 26 L 70 28', 'M 65 20.5 L 76 21.5', 'M 71 15 L 81 15',
    // Table and a drop of ink
    'M 6 90 L 22 90', 'M 74 90 L 94 90', 'M 12 95 L 40 95', 'M 52 95 L 82 95',
    'M 84 78 C 80 83 81 86 84 86 C 87 86 88 83 84 78',
  ]),
  'gate': Sketch('the cottage gate', [
    // Posts with caps
    'M 16 86 L 16 36 L 26 36 L 26 86', 'M 14 36 L 28 36 L 21 28 Z',
    'M 74 86 L 74 36 L 84 36 L 84 86', 'M 72 36 L 86 36 L 79 28 Z',
    // Rails and brace
    'M 26 54 L 74 54', 'M 26 58 L 74 58', 'M 26 74 L 74 74', 'M 26 78 L 74 78',
    // Pickets, rising to the middle
    'M 30 84 L 30 47 L 33 43 L 36 47 L 36 84',
    'M 39 84 L 39 42 L 42 38 L 45 42 L 45 84',
    'M 47 84 L 47 40 L 50 36 L 53 40 L 53 84',
    'M 55 84 L 55 42 L 58 38 L 61 42 L 61 84',
    'M 64 84 L 64 47 L 67 43 L 70 47 L 70 84',
    'O 70 66 1.6 1.6',
    // Rose arch
    'M 18 28 C 18 4 82 4 82 28', 'M 23 28 C 24 10 76 10 77 28',
    'O 22 19 3 3', 'O 22 19 1.2 1.2', 'O 35 11 3 3', 'O 35 11 1.2 1.2',
    'O 50 9 3.4 3.4', 'O 50 9 1.4 1.4', 'O 65 11 3 3', 'O 65 11 1.2 1.2',
    'O 78 19 3 3', 'O 78 19 1.2 1.2',
    'M 28 14 Q 26 9 30 9 Q 31 12 28 14', 'M 42 9 Q 40 4 44 5 Q 45 7 42 9',
    'M 58 9 Q 57 4 61 5 Q 61 8 58 9', 'M 72 14 Q 71 9 75 10 Q 75 13 72 14',
    // Ground, path and grass
    'M 4 86 L 34 86', 'M 66 86 L 96 86',
    'M 34 86 Q 30 91 22 96', 'M 66 86 Q 70 91 78 96',
    'M 44 90 L 52 90', 'M 38 94 L 47 94', 'M 55 94 L 63 94',
    'M 8 86 L 6 79', 'M 9 86 L 9 77', 'M 10 86 L 13 80',
    'M 90 86 L 88 80', 'M 91 86 L 91 77', 'M 92 86 L 95 79',
  ]),
  'fern': Sketch('the potted fern', [
    // Pot
    'M 32 62 L 68 62 L 68 69 L 32 69 Z', 'M 35 69 L 39 90 L 61 90 L 65 69',
    'M 30 90 L 70 90 L 67 94 L 33 94 Z',
    'M 57 72 L 55 87', 'M 60 72 L 57.5 87', 'M 62.5 72 L 60 87',
    // Fronds: a stem, then its leaves
    'M 50 62 C 50 44 50 28 50 10',
    'M 50 20 L 45 15', 'M 50 20 L 55 15', 'M 50 28 L 43 22', 'M 50 28 L 57 22',
    'M 50 36 L 42 30', 'M 50 36 L 58 30', 'M 50 44 L 43 38', 'M 50 44 L 57 38',
    'M 48 62 C 44 42 34 28 20 24',
    'M 28 28 L 28 21', 'M 28 28 L 21 31', 'M 34 33 L 35 25', 'M 34 33 L 26 37',
    'M 39 40 L 32 44', 'M 43 48 L 36 51',
    'M 52 62 C 56 42 66 28 80 24',
    'M 72 28 L 72 21', 'M 72 28 L 79 31', 'M 66 33 L 65 25', 'M 66 33 L 74 37',
    'M 61 40 L 68 44', 'M 57 48 L 64 51',
    'M 46 62 C 38 50 24 46 12 56',
    'M 20 50 L 17 44', 'M 20 50 L 20 58', 'M 28 49 L 26 42', 'M 28 49 L 27 57',
    'M 36 52 L 33 60',
    'M 54 62 C 62 50 76 46 88 56',
    'M 80 50 L 83 44', 'M 80 50 L 80 58', 'M 72 49 L 74 42', 'M 72 49 L 73 57',
    'M 64 52 L 67 60',
    'M 10 94 L 26 94', 'M 74 94 L 90 94',
  ]),
  'lantern': Sketch('the storm lantern', [
    // Handle, cap, glass, base
    'M 34 34 C 28 2 72 2 66 34', 'O 50 10 3 3',
    'M 42 18 L 58 18 L 62 26 L 38 26 Z', 'M 34 26 L 66 26 L 66 32 L 34 32 Z',
    'M 37 32 C 28 46 28 62 38 72', 'M 63 32 C 72 46 72 62 62 72',
    'M 34 72 L 66 72 L 66 77 L 34 77 Z', 'M 36 77 L 30 88 L 70 88 L 64 77',
    'M 33 82 L 67 82', 'M 66 74 L 74 74', 'O 76 74 2 2',
    // Flame
    'M 50 40 C 42 52 42 58 50 62 C 58 58 58 52 50 40',
    'M 50 50 C 47 55 47 58 50 60 C 53 58 53 55 50 50',
    'M 47 72 L 47 65 L 53 65 L 53 72', 'M 50 65 L 50 61',
    'M 35 44 Q 33 52 36 60',
    // Light
    'M 24 40 L 14 34', 'M 22 52 L 10 52', 'M 24 64 L 14 70',
    'M 76 40 L 86 34', 'M 78 52 L 90 52', 'M 80 63 L 87 67',
    // Table
    'M 8 88 L 92 88', 'M 20 92 L 48 92', 'M 60 92 L 78 92',
  ]),
  'books': Sketch('the stack of books', [
    // Bottom book
    'M 14 76 L 80 76 Q 85 82 80 88 L 14 88 Q 9 82 14 76',
    'M 20 76 Q 16 82 20 88', 'M 26 80 L 78 80', 'M 26 84 L 78 84',
    // Middle book
    'M 24 63 L 86 63 L 86 76', 'M 24 63 Q 18 69.5 24 76',
    'M 80 76 L 86 76',
    'M 79 63 L 79 76', 'M 74 63 L 74 76', 'M 32 69.5 L 66 69.5',
    // Top book, with a ribbon
    'M 18 51 L 74 51 Q 79 57 74 63 L 18 63 Q 13 57 18 51',
    'M 24 51 Q 20 57 24 63', 'M 30 55 L 72 55', 'M 30 59 L 72 59',
    'M 62 63 L 62 72 L 64.5 69 L 67 72 L 67 63',
    // Cup and steam
    'M 34 32 L 60 32 C 60 44 56 48 52 49 L 42 49 C 38 48 34 44 34 32',
    'O 47 32 13 2.6', 'M 60 35 C 70 33 70 44 58 43', 'M 30 51 L 64 51',
    'M 42 26 C 37 20 47 17 42 10', 'M 52 26 C 47 20 57 17 52 10',
    // Spectacles and shelf
    'O 74 94 4 2.6', 'O 85 94 4 2.6', 'M 78 94 Q 79.5 92 81 94',
    'M 6 88 L 94 88', 'M 10 94 L 40 94',
  ]),
  'teapot': Sketch('the brown teapot', [
    // Body, lid, foot
    'M 32 42 C 16 52 18 80 36 82 L 62 82 C 80 80 82 52 66 42 Z',
    'M 34 42 C 36 32 62 32 64 42',
    'O 49 31 3.2 3.2',
    'M 38 82 L 36 87 L 62 87 L 60 82',
    // Spout and handle
    'M 23 56 C 14 54 14 44 6 40 L 12 37 C 20 42 20 48 28 46',
    'M 72 50 C 92 42 94 72 75 72', 'M 74 55 C 85 50 87 67 77 67',
    // Glaze band and shading
    'M 23 58 Q 49 64 75 58', 'M 22 62 Q 49 68 76 62',
    'M 66 70 L 60 78', 'M 70 68 L 62 79', 'M 72 71 L 66 79',
    'M 36 48 Q 30 52 29 56',
    // Steam
    'M 8 32 C 3 26 13 22 8 14', 'M 15 30 C 11 25 19 21 15 15',
    // Leaf sprig on the pot, table
    'M 44 80 Q 47 74 46 70', 'M 46 74 Q 40 74 40 70 Q 45 69 46 74',
    'M 46 72 Q 52 72 53 68 Q 47 67 46 72',
    'M 4 87 L 96 87', 'M 14 92 L 44 92', 'M 56 92 L 84 92',
  ]),
  'sailboat': Sketch('the little sailboat', [
    // Hull and mast
    'M 20 66 L 80 66 Q 76 79 66 80 L 34 80 Q 25 78 20 66',
    'M 23 71 L 77.5 71', 'M 50 66 L 50 12', 'M 50 12 L 60 15 L 50 18',
    // Sails
    'M 53 20 Q 74 40 76 61 L 53 61 Z', 'M 47 24 Q 30 42 26 61 L 47 61 Z',
    'M 53 34 L 64 34', 'M 53 47 L 71 47', 'M 47 38 L 37 38', 'M 47 50 L 30 50',
    // Sun and gulls
    'O 18 20 7 7', 'M 18 9 L 18 6', 'M 29 20 L 32 20', 'M 7 20 L 4 20',
    'M 26 12 L 28 10', 'M 10 12 L 8 10', 'M 26 28 L 28 30', 'M 10 28 L 8 30',
    'M 76 22 Q 79 18 82 22 Q 85 18 88 22',
    'M 84 32 Q 86 29 88 32 Q 90 29 92 32',
    // Sea
    'M 4 82 Q 10 78 16 82 Q 22 86 28 82 Q 34 78 40 82 Q 46 86 52 82 '
        'Q 58 78 64 82 Q 70 86 76 82 Q 82 78 88 82 Q 92 85 96 82',
    'M 14 89 Q 20 85 26 89 Q 32 93 38 89',
    'M 56 90 Q 62 86 68 90 Q 74 94 80 90',
    'M 36 95 Q 41 92 46 95',
  ]),
  'umbrella': Sketch('the garden umbrella', [
    // Canopy with scalloped edge, ribs
    'M 14 48 C 16 6 84 6 86 48',
    'M 14 48 Q 23 40 32 48 Q 41 40 50 48 Q 59 40 68 48 Q 77 40 86 48',
    'M 50 16 L 50 10', 'M 50 16 Q 34 28 32 48', 'M 50 16 Q 66 28 68 48',
    // Shaft and hook
    'M 50 44 L 50 80 C 50 90 36 90 37 80',
    'M 53 45 L 53 80 C 53 94 33 94 34 80 L 37 80',
    'M 74 30 L 78 40', 'M 70 26 L 74 38', 'M 66 23 L 69 33',
    // Rain
    'M 10 16 L 7 23', 'M 22 8 L 19 15', 'M 80 8 L 77 15', 'M 92 18 L 89 25',
    'M 8 36 L 5 43', 'M 95 40 L 92 47', 'M 14 60 L 11 67', 'M 26 58 L 23 65',
    'M 74 58 L 71 65', 'M 88 60 L 85 67', 'M 20 76 L 17 83', 'M 66 74 L 63 81',
    'M 82 76 L 79 83',
    // Puddle
    'O 46 94 28 3', 'O 46 94 14 1.3', 'M 82 94 L 94 94', 'M 5 94 L 13 94',
  ]),
};

class SketchView extends StatefulWidget {
  const SketchView(this.name, {this.drawIn = false, super.key});

  final String name;

  /// Draws the lines one after another when animations are allowed.
  final bool drawIn;

  @override
  State<SketchView> createState() => _SketchViewState();
}

class _SketchViewState extends State<SketchView>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
    value: widget.drawIn ? 0 : 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 1;
    } else if (_progress.value == 0) {
      _progress.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Sketch of ${sketches[widget.name]!.title}',
    child: CustomPaint(
      size: Size.infinite,
      painter: _SketchPainter(sketches[widget.name]!, _progress),
    ),
  );
}

class _SketchPainter extends CustomPainter {
  _SketchPainter(this.sketch, this.progress) : super(repaint: progress);
  final Sketch sketch;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 0.9;
    final reached = progress.value * sketch.paths.length;
    for (final (i, path) in sketch.paths.indexed) {
      final part = (reached - i).clamp(0.0, 1.0);
      if (part == 1) {
        canvas.drawPath(path, pen);
      } else if (part > 0) {
        for (final metric in path.computeMetrics()) {
          canvas.drawPath(metric.extractPath(0, metric.length * part), pen);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) =>
      old.sketch != sketch || old.progress != progress;
}
