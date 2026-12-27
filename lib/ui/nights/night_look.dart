import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../config/nights.dart';

/// The colours of a special night, and the small shapes everything in it is
/// drawn with: plain paths and see-through discs, no pictures and no blur,
/// so a cheap phone draws them without noticing.
class NightStyle {
  const NightStyle({
    required this.wash,
    required this.accent,
    required this.colors,
    required this.shape,
    this.garland = false,
    this.rises = false,
    this.count = 14,
  });

  /// Laid over the whole town (its own see-through colour).
  final Color wash;

  /// Rings, bars and words.
  final Color accent;

  /// What drifts and what is caught, taken in turn.
  final List<Color> colors;
  final NightShape shape;

  /// A string of the shapes hangs under the top bar.
  final bool garland;

  /// They float up instead of down.
  final bool rises;

  /// How many drift through the air at once.
  final int count;

  static const Map<NightLook, NightStyle> _all = {
    NightLook.silver: NightStyle(
      wash: Color(0x2EC9DCFF),
      accent: Color(0xFFDCE8FF),
      colors: [Color(0xFFF4F8FF), Color(0xFFC9DCFF)],
      shape: NightShape.mote,
      rises: true,
    ),
    NightLook.shadow: NightStyle(
      wash: Color(0x42120A33),
      accent: Color(0xFFB8F29A),
      colors: [Color(0xFFD8FF9E), Color(0xFF9EF2C0)],
      shape: NightShape.mote,
      rises: true,
    ),
    NightLook.colours: NightStyle(
      wash: Color(0x1FFF7AC8),
      accent: Color(0xFFFF9DD2),
      colors: [
        Color(0xFFFF5FA8),
        Color(0xFFFFC93C),
        Color(0xFF4FD1FF),
        Color(0xFF7BE07B),
        Color(0xFFB98AFF),
      ],
      shape: NightShape.puff,
      rises: true,
      count: 18,
    ),
    NightLook.lamps: NightStyle(
      wash: Color(0x24FF9A3C),
      accent: Color(0xFFFFC94D),
      colors: [Color(0xFFFFB13C), Color(0xFFFF8A4C)],
      shape: NightShape.lamp,
      garland: true,
      rises: true,
      count: 10,
    ),
    NightLook.crescent: NightStyle(
      wash: Color(0x245CE0B8),
      accent: Color(0xFFFFE08A),
      colors: [Color(0xFFFFE08A), Color(0xFF9EF2D8)],
      shape: NightShape.star,
      garland: true,
    ),
    NightLook.lanterns: NightStyle(
      wash: Color(0x24FF4C4C),
      accent: Color(0xFFFFD36E),
      colors: [Color(0xFFFF5B4C), Color(0xFFFF8A3C)],
      shape: NightShape.lantern,
      garland: true,
      rises: true,
      count: 9,
    ),
    NightLook.blossom: NightStyle(
      wash: Color(0x1FFFE066),
      accent: Color(0xFFFFE38A),
      colors: [Color(0xFFFFB3C9), Color(0xFFFFD84D), Color(0xFFFFFFFF)],
      shape: NightShape.flower,
      garland: true,
    ),
    NightLook.hearts: NightStyle(
      wash: Color(0x24FF7AA8),
      accent: Color(0xFFFFA9C8),
      colors: [Color(0xFFFF7AA0), Color(0xFFFFB3CC)],
      shape: NightShape.heart,
      rises: true,
    ),
    NightLook.clouds: NightStyle(
      wash: Color(0x2EB8A6FF),
      accent: Color(0xFFD9CCFF),
      colors: [Color(0xFFFFFFFF), Color(0xFFE3DAFF)],
      shape: NightShape.cloud,
      count: 8,
    ),
    NightLook.snow: NightStyle(
      wash: Color(0x2EBFE4FF),
      accent: Color(0xFFCDEBFF),
      colors: [Color(0xFFFFFFFF), Color(0xFFD6EEFF)],
      shape: NightShape.flake,
      count: 24,
    ),
    NightLook.fireworks: NightStyle(
      wash: Color(0x291A1466),
      accent: Color(0xFFFFD36E),
      colors: [
        Color(0xFFFFD36E),
        Color(0xFFFF8FB8),
        Color(0xFF8FE0FF),
        Color(0xFFB8F29A),
      ],
      shape: NightShape.burst,
      count: 8,
    ),
    NightLook.stars: NightStyle(
      wash: Color(0x291E2A7A),
      accent: Color(0xFFFFE7A3),
      colors: [Color(0xFFFFF1C2), Color(0xFFB8DCFF)],
      shape: NightShape.star,
    ),
  };

  static NightStyle of(NightLook look) => _all[look]!;
}

enum NightShape {
  mote,
  puff,
  lamp,
  star,
  lantern,
  flower,
  heart,
  cloud,
  flake,
  burst,
}

final _fill = Paint();
final _line = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;

Path _starPath(Offset c, double r, int points, double inner) {
  final p = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = -math.pi / 2 + i * math.pi / points;
    final d = i.isEven ? r : r * inner;
    final at = c + Offset(math.cos(a), math.sin(a)) * d;
    i == 0 ? p.moveTo(at.dx, at.dy) : p.lineTo(at.dx, at.dy);
  }
  return p..close();
}

/// Draws one [shape] around [c], about [r] in radius.
void paintNightShape(
  Canvas canvas,
  NightShape shape,
  Offset c,
  double r,
  Color color, {
  double alpha = 1,
}) {
  Color a(Color x, [double k = 1]) => x.withValues(alpha: x.a * alpha * k);
  void disc(Offset at, double d, Color x, [double k = 1]) =>
      canvas.drawCircle(at, d, _fill..color = a(x, k));
  const white = Color(0xFFFFFFFF);
  switch (shape) {
    case NightShape.mote:
      disc(c, r, color, 0.25);
      disc(c, r * 0.62, color, 0.55);
      disc(c, r * 0.34, white);
    case NightShape.puff:
      for (var i = 0; i < 5; i++) {
        final t = i * math.pi * 2 / 5 + r;
        disc(
          c + Offset(math.cos(t), math.sin(t)) * r * 0.42,
          r * 0.5,
          color,
          0.5,
        );
      }
      disc(c, r * 0.45, color);
    case NightShape.lamp:
      disc(c - Offset(0, r * 0.35), r * 0.75, const Color(0xFFFFD98A), 0.3);
      canvas
        ..drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..quadraticBezierTo(
              c.dx + r * 0.5,
              c.dy - r * 0.2,
              c.dx,
              c.dy + r * 0.1,
            )
            ..quadraticBezierTo(c.dx - r * 0.5, c.dy - r * 0.2, c.dx, c.dy - r),
          _fill..color = a(const Color(0xFFFFF1B8)),
        )
        ..drawPath(
          Path()
            ..moveTo(c.dx - r * 0.85, c.dy)
            ..quadraticBezierTo(c.dx, c.dy + r * 1.4, c.dx + r * 0.85, c.dy)
            ..close(),
          _fill..color = a(color),
        );
    case NightShape.star:
      disc(c, r, color, 0.22);
      canvas.drawPath(_starPath(c, r * 0.85, 5, 0.5), _fill..color = a(color));
    case NightShape.lantern:
      disc(c, r, const Color(0xFFFFC46B), 0.25);
      canvas
        ..drawOval(
          Rect.fromCenter(center: c, width: r * 1.5, height: r * 1.3),
          _fill..color = a(color),
        )
        ..drawOval(
          Rect.fromCenter(center: c, width: r * 0.6, height: r * 1.3),
          _fill..color = a(const Color(0xFFFFE08A), 0.55),
        );
      for (final s in [-1.0, 1.0]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: c + Offset(0, s * r * 0.66),
            width: r * 0.7,
            height: r * 0.2,
          ),
          _fill..color = a(const Color(0xFFFFD36E)),
        );
      }
      canvas.drawLine(
        c + Offset(0, r * 0.75),
        c + Offset(0, r * 1.15),
        _line
          ..strokeWidth = r * 0.12
          ..color = a(const Color(0xFFFFD36E)),
      );
    case NightShape.flower:
      for (var i = 0; i < 5; i++) {
        final t = -math.pi / 2 + i * math.pi * 2 / 5;
        disc(c + Offset(math.cos(t), math.sin(t)) * r * 0.52, r * 0.4, color);
      }
      disc(c, r * 0.3, const Color(0xFFFFA53C));
    case NightShape.heart:
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy + r * 0.85)
          ..cubicTo(
            c.dx - r * 1.5,
            c.dy - r * 0.1,
            c.dx - r * 0.7,
            c.dy - r * 1.15,
            c.dx,
            c.dy - r * 0.35,
          )
          ..cubicTo(
            c.dx + r * 0.7,
            c.dy - r * 1.15,
            c.dx + r * 1.5,
            c.dy - r * 0.1,
            c.dx,
            c.dy + r * 0.85,
          ),
        _fill..color = a(color),
      );
    case NightShape.cloud:
      disc(c + Offset(-r * 0.55, r * 0.15), r * 0.45, color);
      disc(c + Offset(r * 0.55, r * 0.15), r * 0.45, color);
      disc(c + Offset(0, -r * 0.1), r * 0.62, color);
    case NightShape.flake:
      _line
        ..strokeWidth = math.max(1, r * 0.2)
        ..color = a(color);
      for (var i = 0; i < 3; i++) {
        final t = i * math.pi / 3;
        final d = Offset(math.cos(t), math.sin(t)) * r * 0.9;
        canvas.drawLine(c - d, c + d, _line);
      }
    case NightShape.burst:
      _line
        ..strokeWidth = math.max(1, r * 0.13)
        ..color = a(color);
      for (var i = 0; i < 10; i++) {
        final t = i * math.pi / 5;
        final d = Offset(math.cos(t), math.sin(t));
        canvas.drawLine(c + d * r * 0.35, c + d * r * 0.9, _line);
      }
      disc(c, r * 0.18, white);
  }
}

/// One of the night's shapes by itself: on a button, in a list.
class NightGlyph extends StatelessWidget {
  const NightGlyph(this.look, {super.key, this.size = 40});

  final NightLook look;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GlyphPainter(look));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.look);
  final NightLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final s = NightStyle.of(look);
    paintNightShape(
      canvas,
      s.shape,
      size.center(Offset.zero),
      size.shortestSide * 0.42,
      s.colors.first,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.look != look;
}

/// The real moon at [phase] (see Moon.phase), as the northern half of the
/// world sees it.
class MoonDisc extends StatelessWidget {
  const MoonDisc({super.key, required this.phase, this.size = 40});

  final double phase;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: MoonPainter(phase));
}

class MoonPainter extends CustomPainter {
  const MoonPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.44;
    canvas
      ..drawCircle(c, r * 1.12, _fill..color = const Color(0x33DCE8FF))
      ..drawCircle(c, r, _fill..color = const Color(0xFF4A4486));
    // The lit half, and the edge of the shadow as half an ellipse.
    final waxing = phase < 0.5;
    final edge = math.cos(phase * 2 * math.pi);
    final box = Rect.fromCircle(center: c, radius: r);
    final lit = Path()
      ..addArc(box, waxing ? -math.pi / 2 : math.pi / 2, math.pi);
    final w = r * edge.abs();
    final oval = Path()
      ..addOval(Rect.fromCenter(center: c, width: w * 2, height: r * 2));
    canvas.drawPath(
      Path.combine(
        edge > 0 ? PathOperation.difference : PathOperation.union,
        lit..close(),
        oval,
      ),
      _fill..color = const Color(0xFFFFF6DA),
    );
    // Its seas, on the lit part only.
    canvas
      ..save()
      ..clipPath(
        Path.combine(
          edge > 0 ? PathOperation.difference : PathOperation.union,
          lit,
          oval,
        ),
      );
    for (final (x, y, d) in const [
      (-0.3, -0.25, 0.24),
      (0.25, 0.1, 0.18),
      (-0.1, 0.42, 0.14),
    ]) {
      canvas.drawCircle(
        c + Offset(x, y) * r,
        d * r,
        _fill..color = const Color(0x40B9A878),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MoonPainter old) => old.phase != phase;
}

/// The air over the town: a breath of colour, a garland, and the night's
/// shapes drifting by. Pure in [time], so it holds still when asked to.
class NightAir extends CustomPainter {
  NightAir({
    required this.look,
    required this.time,
    required this.garlandTop,
    this.still = false,
  }) : super(repaint: time);

  final NightLook look;

  /// Seconds.
  final ValueNotifier<double> time;

  /// Where the garland hangs from.
  final double garlandTop;
  final bool still;

  static double _unit(int i, int k) {
    final v = math.sin(i * 127.1 + k * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = NightStyle.of(look);
    final t = time.value;
    canvas.drawRect(Offset.zero & size, _fill..color = s.wash);
    if (s.garland) _garland(canvas, size, s, t);
    final n = still ? s.count ~/ 2 : s.count;
    for (var i = 0; i < n; i++) {
      final r = 5.0 + 6 * _unit(i, 1);
      final color = s.colors[i % s.colors.length];
      if (s.shape == NightShape.burst) {
        // Fireworks open high up, one after the other.
        final life = (t * 0.35 + _unit(i, 2)) % 1;
        final round = (t * 0.35 + _unit(i, 2)).floor();
        paintNightShape(
          canvas,
          s.shape,
          Offset(
            size.width * (0.08 + 0.84 * _unit(i, 3 + round % 7)),
            size.height * (0.16 + 0.34 * _unit(i, 13 + round % 5)),
          ),
          8 + 34 * math.sqrt(life),
          color,
          alpha: 0.8 * (1 - life),
        );
        continue;
      }
      final pace = 0.012 + 0.02 * _unit(i, 4);
      var y = (_unit(i, 5) + t * pace) % 1;
      if (s.rises) y = 1 - y;
      final x =
          _unit(i, 6) + 0.03 * math.sin(t * (0.3 + 0.4 * _unit(i, 7)) + i);
      // They come and go softly at the top and the bottom.
      final fade = (math.min(y, 1 - y) * 7).clamp(0.0, 1.0);
      paintNightShape(
        canvas,
        s.shape,
        Offset(x * size.width, y * size.height),
        r,
        color,
        alpha: 0.6 * fade,
      );
    }
  }

  void _garland(Canvas canvas, Size size, NightStyle s, double t) {
    const span = 96.0;
    final arcs = math.max(2, (size.width / span).round());
    final w = size.width / arcs;
    for (var i = 0; i < arcs; i++) {
      final a = Offset(i * w, garlandTop);
      final low = Offset(a.dx + w / 2, garlandTop + 26);
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(low.dx, low.dy, a.dx + w, a.dy),
        _line
          ..strokeWidth = 1.4
          ..color = s.accent.withValues(alpha: 0.55),
      );
      for (final (k, u) in const [0.0, 0.25, 0.5, 0.75].indexed) {
        final drop = 2 * u * (1 - u) * 26;
        final sway = still ? 0.0 : math.sin(t * 1.3 + i * 1.7 + k) * 1.5;
        paintNightShape(
          canvas,
          s.shape,
          Offset(a.dx + w * u + sway, garlandTop + drop + 8),
          7,
          s.colors[(i * 4 + k) % s.colors.length],
        );
      }
    }
  }

  @override
  bool shouldRepaint(NightAir old) =>
      old.look != look ||
      old.time != time ||
      old.garlandTop != garlandTop ||
      old.still != still;
}
