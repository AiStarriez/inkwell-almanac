import 'package:flutter/widgets.dart';

enum DisplayMode { eink, mobile }

const ink = Color(0xFF1A1A1A);
const paper = Color(0xFFF3F1EA);
const softInk = Color(0xFF3A3A3A);
const fadedInk = Color(0xFF6B6B6B);
const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF1F4E8C);

/// How a display mode looks and moves. Screens read these values and never ask
/// which mode is on.
class Look {
  const Look._({
    required this.motion,
    required this.accent,
    required this.kicker,
    required this.wordTint,
    required this.wrong,
    required this.done,
    required this.foundTints,
  });

  static const eink = Look._(
    motion: false,
    accent: ink,
    kicker: softInk,
    wordTint: Color(0xFFDEDAD0),
    wrong: ink,
    done: fadedInk,
    foundTints: [Color(0xFFD6D1C4)],
  );

  static const mobile = Look._(
    motion: true,
    accent: _blue,
    kicker: _blue,
    wordTint: Color(0xFFDCE6F2),
    wrong: Color(0xFFB3261E),
    done: Color(0xFF2E7D32),
    foundTints: [
      Color(0xFFF6D58E),
      Color(0xFFBFD7F2),
      Color(0xFFC8E6C9),
      Color(0xFFF8C8C0),
      Color(0xFFE1CFF0),
      Color(0xFFFFE0B2),
      Color(0xFFCDEBEB),
    ],
  );

  static Look of(DisplayMode mode) => mode == DisplayMode.eink ? eink : mobile;

  /// False means nothing on screen may animate.
  final bool motion;
  final Color accent;
  final Color kicker;

  /// Squares in the word being solved.
  final Color wordTint;
  final Color wrong;
  final Color done;
  final List<Color> foundTints;

  Color get selected => _white;
  Color foundTint(int word) => foundTints[word % foundTints.length];

  /// The real duration when motion is on, otherwise zero.
  Duration time(int milliseconds) =>
      motion ? Duration(milliseconds: milliseconds) : Duration.zero;
}

const bodyStyle = TextStyle(
  fontFamily: 'Body',
  color: ink,
  fontSize: 14,
  height: 1.3,
  decoration: TextDecoration.none,
);

TextStyle masthead(double size) =>
    bodyStyle.copyWith(fontFamily: 'Masthead', fontSize: size, height: 1.1);

TextStyle bold(double size, {Color color = ink}) => bodyStyle.copyWith(
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
);

TextStyle italic(double size, {Color color = softInk}) => bodyStyle.copyWith(
  fontSize: size,
  fontStyle: FontStyle.italic,
  color: color,
);

TextStyle kickerStyle({Color color = ink, bool heavy = false}) =>
    bodyStyle.copyWith(
      fontSize: 11,
      letterSpacing: 0.9,
      color: color,
      fontWeight: heavy ? FontWeight.w700 : null,
    );
