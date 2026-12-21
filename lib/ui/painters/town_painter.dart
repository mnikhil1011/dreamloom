import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A house in the skyline, laid out once from a fixed seed.
class _House {
  _House(this.rect, this.roofHeight, this.windows);

  final Rect rect;
  final double roofHeight;

  /// Window rectangles in unit coordinates of the house.
  final List<Rect> windows;
}

/// Draws the night town: sky gradient, optional aurora, twinkling stars,
/// the moon, a row of houses whose windows light up as looms are bought,
/// and dream wisps drifting from the roofs towards the workshop.
class TownPainter extends CustomPainter {
  TownPainter({
    required this.time,
    required this.litFraction,
    required this.wisps,
    this.aurora = false,
    this.boosted = false,
  });

  /// Seconds since the scene started, for animation.
  final double time;

  /// Share of windows lit, 0 to 1.
  final double litFraction;

  /// Number of wisps drifting (more looms, more wisps).
  final int wisps;
  final bool aurora;
  final bool boosted;

  static final List<Offset> _stars = _makeStars();
  static List<_House>? _houseCache;
  static Size? _houseCacheSize;

  static List<Offset> _makeStars() {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 70; i++) Offset(r.nextDouble(), r.nextDouble() * 0.7),
    ];
  }

  static List<_House> _houses(Size size) {
    if (_houseCache != null && _houseCacheSize == size) return _houseCache!;
    final r = math.Random(5);
    final houses = <_House>[];
    var x = -10.0;
    while (x < size.width + 10) {
      final w = 34 + r.nextDouble() * 40;
      final h = size.height * (0.18 + r.nextDouble() * 0.22);
      final rect = Rect.fromLTWH(x, size.height - h, w, h);
      final cols = w > 56 ? 3 : 2;
      final rows = (h / 22).floor().clamp(1, 5);
      final windows = <Rect>[];
      for (var row = 0; row < rows; row++) {
        for (var col = 0; col < cols; col++) {
          windows.add(
            Rect.fromLTWH(
              (col + 0.5) / cols - 0.11,
              0.18 + row * (0.78 / rows),
              0.22,
              0.5 / rows,
            ),
          );
        }
      }
      houses.add(_House(rect, 8 + r.nextDouble() * 14, windows));
      x += w + 2 + r.nextDouble() * 6;
    }
    _houseCache = houses;
    _houseCacheSize = size;
    return houses;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Palette.skyTop, Palette.skyBottom],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    if (aurora) _paintAurora(canvas, size);

    // Stars twinkle slowly, each on its own phase.
    final starPaint = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final twinkle =
          0.45 + 0.55 * (0.5 + 0.5 * math.sin(time * 1.3 + i * 1.7));
      starPaint.color = Palette.windowGlow.withValues(alpha: twinkle * 0.85);
      canvas.drawCircle(
        Offset(s.dx * size.width, s.dy * size.height),
        i % 7 == 0 ? 1.6 : 1.0,
        starPaint,
      );
    }

    // Moon with a soft glow.
    final moon = Offset(size.width * 0.82, size.height * 0.24);
    final r = size.height * 0.11;
    canvas.drawCircle(
      moon,
      r * 2.2,
      Paint()
        ..color = Palette.moonGold.withValues(alpha: boosted ? 0.28 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(moon, r, Paint()..color = Palette.moonGold);
    canvas.drawCircle(
      moon.translate(r * 0.45, -r * 0.3),
      r * 0.85,
      Paint()..color = Palette.skyTop.withValues(alpha: 0.92),
    );

    _paintHouses(canvas, size);
    _paintWisps(canvas, size);
  }

  void _paintAurora(Canvas canvas, Size size) {
    for (var band = 0; band < 3; band++) {
      final path = Path();
      final baseY = size.height * (0.18 + band * 0.08);
      path.moveTo(0, baseY);
      for (var x = 0.0; x <= size.width; x += 8) {
        path.lineTo(x, baseY + math.sin(x / 40 + time * 0.4 + band) * 10);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = Palette.aurora[band].withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
  }

  void _paintHouses(Canvas canvas, Size size) {
    final houses = _houses(size);
    final total = houses.fold<int>(0, (n, h) => n + h.windows.length);
    final lit = (total * litFraction.clamp(0.0, 1.0)).round();
    final body = Paint()..color = const Color(0xFF0E0C2B);
    final roof = Paint()..color = const Color(0xFF0A0922);
    final windowOff = Paint()..color = const Color(0xFF1E1B4A);
    final glow = Paint()
      ..color = Palette.windowGlow.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final windowOn = Paint()..color = Palette.windowGlow;
    // Light windows in a scattered but stable order.
    var index = 0;
    for (final h in houses) {
      final rr = RRect.fromRectAndCorners(
        h.rect,
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      );
      canvas.drawRRect(rr, body);
      final roofPath = Path()
        ..moveTo(h.rect.left - 3, h.rect.top + 2)
        ..lineTo(h.rect.center.dx, h.rect.top - h.roofHeight)
        ..lineTo(h.rect.right + 3, h.rect.top + 2)
        ..close();
      canvas.drawPath(roofPath, roof);
      for (final w in h.windows) {
        final rect = Rect.fromLTWH(
          h.rect.left + w.left * h.rect.width,
          h.rect.top + w.top * h.rect.height,
          w.width * h.rect.width,
          w.height * h.rect.height,
        );
        final order = (index * 37) % total;
        final on = order < lit;
        final wr = RRect.fromRectAndRadius(rect, const Radius.circular(2));
        if (on) {
          canvas.drawRRect(wr.inflate(3), glow);
          canvas.drawRRect(wr, windowOn);
        } else {
          canvas.drawRRect(wr, windowOff);
        }
        index++;
      }
    }
  }

  void _paintWisps(Canvas canvas, Size size) {
    if (wisps <= 0) return;
    final target = Offset(size.width * 0.5, size.height * 0.08);
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (var i = 0; i < wisps; i++) {
      final phase = ((time * 0.12) + i / wisps) % 1.0;
      final startX = size.width * ((i * 0.618) % 1.0);
      final start = Offset(startX, size.height * 0.68);
      final control = Offset(
        startX + math.sin(i * 2.3) * 60,
        size.height * 0.35,
      );
      final p = _quad(start, control, target, phase);
      final fade = math.sin(phase * math.pi);
      paint.color = Palette.windowGlow.withValues(alpha: 0.8 * fade);
      canvas.drawCircle(p, 2.5 + 1.5 * fade, paint);
    }
  }

  static Offset _quad(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }

  @override
  bool shouldRepaint(TownPainter old) =>
      old.time != time ||
      old.litFraction != litFraction ||
      old.wisps != wisps ||
      old.aurora != aurora ||
      old.boosted != boosted;
}
