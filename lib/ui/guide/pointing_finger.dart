import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A friendly cartoon hand pointing with its index finger, drawn as
/// vectors so it is crisp at any size. The fingertip is at the top-left
/// of the box: the painter points up-left by [angle] from straight up.
class PointingFingerPainter extends CustomPainter {
  const PointingFingerPainter({this.press = 0, this.angle = -0.6});

  /// 0..1: how far the finger is pushed in (a small squash).
  final double press;

  /// Rotation from straight up, in radians (negative leans left).
  final double angle;

  /// Where the fingertip lands, as a fraction of the box.
  static const tip = Offset(0.18, 0.06);

  static const _skin = Color(0xFFFFF4EA);
  static const _shade = Color(0xFFF2D9CC);
  static const _ink = Color(0xFF2B2560);
  static const _cuff = Color(0xFFF6C75A);

  @override
  void paint(Canvas canvas, Size size) {
    // Design space: a 100 x 150 hand, fingertip at (50, 4), pointing up.
    final k = size.height / 150;
    final tipPx = Offset(size.width * tip.dx, size.height * tip.dy);
    canvas.save();
    canvas.translate(tipPx.dx, tipPx.dy);
    canvas.rotate(angle);
    canvas.scale(k * (1 + press * 0.04), k * (1 - press * 0.08));
    canvas.translate(-50, -4);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..color = _ink;
    final fill = Paint()..color = _skin;
    final shade = Paint()..color = _shade;

    // Soft shadow under the whole hand.
    final shadowPath = _handPath();
    canvas.drawPath(
      shadowPath.shift(const Offset(5, 7)),
      Paint()
        ..color = const Color(0x55000018)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    final hand = _handPath();
    canvas.drawPath(hand, fill);
    // A little shading down the palm's right side.
    canvas.save();
    canvas.clipPath(hand);
    canvas.drawRect(const Rect.fromLTWH(60, 40, 40, 110), shade);
    canvas.restore();
    canvas.drawPath(hand, outline);

    // Three curled fingers over the palm's right side.
    for (var i = 0; i < 3; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(56, 58.0 + i * 17, 34, 18),
        const Radius.circular(9),
      );
      canvas.drawRRect(r, Paint()..color = _skin);
      canvas.drawRRect(r, outline..strokeWidth = 4);
    }

    // Fingernail.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(43, 9, 14, 12),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFFFE3E8),
    );
    // Knuckle crease on the pointing finger.
    canvas.drawLine(
      const Offset(43, 40),
      const Offset(55, 40),
      outline..strokeWidth = 3,
    );

    // Thumb, tucked over the palm.
    final thumb = RRect.fromRectAndRadius(
      const Rect.fromLTWH(26, 70, 36, 18),
      const Radius.circular(9),
    );
    canvas.drawRRect(thumb, Paint()..color = _skin);
    canvas.drawRRect(thumb, outline..strokeWidth = 4);

    // Cuff.
    final cuff = RRect.fromRectAndRadius(
      const Rect.fromLTWH(30, 118, 56, 22),
      const Radius.circular(7),
    );
    canvas.drawRRect(cuff, Paint()..color = _cuff);
    canvas.drawRRect(cuff, outline..strokeWidth = 4);
    // Sparkle on the cuff (it is a dream hand, after all).
    _star(canvas, const Offset(58, 129), 4.5, Paint()..color = _ink);

    canvas.restore();
  }

  /// Index finger and palm as one outline.
  static Path _handPath() {
    return Path()
      ..moveTo(40, 14)
      ..arcToPoint(const Offset(60, 14), radius: const Radius.circular(10))
      ..lineTo(61, 52)
      ..cubicTo(72, 50, 86, 52, 86, 64)
      ..lineTo(86, 106)
      ..cubicTo(86, 118, 78, 122, 70, 122)
      ..lineTo(42, 122)
      ..cubicTo(30, 122, 24, 112, 24, 100)
      ..lineTo(24, 74)
      ..cubicTo(24, 62, 32, 58, 40, 58)
      ..close();
  }

  static void _star(Canvas c, Offset o, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final rr = i.isEven ? r : r * 0.4;
      final pt = o + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(PointingFingerPainter old) =>
      old.press != press || old.angle != angle;
}
