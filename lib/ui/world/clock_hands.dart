import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The hands of the Moon Clock Tower (1.8): its picture has none, so they
/// can stand at the player's own time, on the map and on its card.
class ClockHands extends CustomPainter {
  const ClockHands(this.picture, this.minutes);

  /// Minutes past midnight, as the town last saw the time.
  static final ValueNotifier<int> now = ValueNotifier(0);

  static void tell(DateTime time) {
    final t = time.toLocal();
    now.value = t.hour * 60 + t.minute;
  }

  /// The middle of the face in each full-size picture, and how wide and
  /// high its ring of dots is.
  static const Map<String, Offset> faces = {
    'clock_1_on': Offset(283, 422),
    'clock_2_on': Offset(288, 500),
    'clock_3_on': Offset(292, 512),
  };
  static const double _w = 84, _h = 72;

  /// Full height of the pictures, by name.
  static const Map<String, double> heights = {
    'clock_1_on': 816,
    'clock_2_on': 957,
    'clock_3_on': 1030,
  };

  /// The picture's name without its folder.
  final String picture;
  final int minutes;

  /// How far round each hand is, from the top, clockwise.
  static ({double hour, double minute}) turns(int minutes) =>
      (hour: (minutes % 720) / 720, minute: (minutes % 60) / 60);

  /// Draws those of [picture] with its top left at the origin, [s] pixels per
  /// full-size pixel.
  static void draw(Canvas canvas, String picture, double s, int minutes) {
    final c = faces[picture]! * s;
    final t = turns(minutes);
    Offset at(double turn, double far) {
      final a = turn * math.pi * 2;
      return c + Offset(math.sin(a) * _w, -math.cos(a) * _h) * (far * s);
    }

    final ink = Paint()
      ..color = const Color(0xFF2A1F63)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(c, at(t.hour, 0.52), ink..strokeWidth = 12 * s)
      ..drawLine(c, at(t.minute, 0.82), ink..strokeWidth = 8 * s)
      ..drawCircle(c, 10 * s, Paint()..color = const Color(0xFFE9B949));
  }

  @override
  void paint(Canvas canvas, Size size) =>
      draw(canvas, picture, size.height / heights[picture]!, minutes);

  @override
  bool shouldRepaint(ClockHands old) =>
      old.minutes != minutes || old.picture != picture;
}
