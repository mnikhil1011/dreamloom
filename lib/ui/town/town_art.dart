import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../config/balance.dart';

/// Where light shows on a sprite, relative to its anchor, in world units.
class Spot {
  const Spot(this.dx, this.dy, [this.r = 3]);

  final double dx;
  final double dy;
  final double r;
}

/// One piece of town art: its size and anchor in world units, how to draw
/// it, and the spots that glow (windows) or turn (loom wheels).
class ArtDef {
  ArtDef(
    this.name,
    this.w,
    this.h,
    this.ax,
    this.ay,
    this.paint, {
    this.windows = const [],
    this.wheel,
    this.top,
  });

  final String name;
  final double w;
  final double h;

  /// The point that stands on the ground, from the top-left.
  final double ax;
  final double ay;
  final void Function(Canvas c) paint;
  final List<Spot> windows;
  final Spot? wheel;

  /// Just above the roof and its emblem, for markers.
  final Spot? top;
}

/// A baked sprite: where it is in the atlas.
class Baked {
  const Baked(this.def, this.src);

  final ArtDef def;
  final Rect src;
}

/// All town art, drawn as smooth vector shapes (gradients, soft shadows,
/// rounded forms) and baked once into one texture at the phone's
/// resolution, so it is crisp on every screen and cheap to draw.
class TownArt {
  TownArt._(this.image, this.sprites, this.scale);

  final ui.Image image;
  final Map<String, Baked> sprites;

  /// Atlas pixels per world unit.
  final double scale;

  static final Map<String, ArtDef> defs = {
    for (final d in _allDefs()) d.name: d,
  };

  static TownArt? _cached;
  static Future<TownArt>? _building;
  static double _buildingScale = 0;

  /// The baked art for [scale] atlas pixels per world unit, reusing the
  /// last bake when it is close enough.
  static TownArt? get current => _cached;

  static Future<TownArt> bake(double scale) {
    final s = scale.clamp(2.0, 6.0).ceilToDouble();
    final c = _cached;
    if (c != null && c.scale >= s) return Future.value(c);
    if (_building != null && _buildingScale >= s) return _building!;
    _buildingScale = s;
    return _building = _bake(s).then((art) {
      _cached?.image.dispose();
      _cached = art;
      return art;
    });
  }

  static Future<TownArt> _bake(double s) async {
    // Shelf-pack every sprite into an atlas 2048 pixels wide.
    const atlasW = 2048.0;
    final list = defs.values.toList()..sort((a, b) => b.h.compareTo(a.h));
    final places = <String, Rect>{};
    var x = 0.0;
    var y = 0.0;
    var rowH = 0.0;
    for (final d in list) {
      // A gutter round each sprite so filtering never bleeds neighbours in.
      final w = (d.w * s).ceilToDouble() + 6;
      final h = (d.h * s).ceilToDouble() + 6;
      if (x + w > atlasW) {
        x = 0;
        y += rowH;
        rowH = 0;
      }
      places[d.name] = Rect.fromLTWH(x + 3, y + 3, d.w * s, d.h * s);
      x += w;
      rowH = math.max(rowH, h);
    }
    final atlasH = y + rowH;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    for (final d in list) {
      final r = places[d.name]!;
      canvas.save();
      canvas.translate(r.left, r.top);
      canvas.clipRect(Rect.fromLTWH(0, 0, r.width, r.height));
      canvas.scale(s);
      d.paint(canvas);
      canvas.restore();
    }
    final image = await rec.endRecording().toImage(
      atlasW.toInt(),
      atlasH.ceil(),
    );
    return TownArt._(image, {
      for (final d in list) d.name: Baked(d, places[d.name]!),
    }, s);
  }

  /// Test seam: forget the cached bake.
  @visibleForTesting
  static void reset() {
    _cached = null;
    _building = null;
    _buildingScale = 0;
  }
}

// ===================================================================== art

const _ink = Color(0xFF231C4A);
const _wallLit = Color(0xFFEDE6FF);
const _wallShade = Color(0xFFB9ACE6);
const _warm = Color(0xFFFFE2A0);
const _warmHot = Color(0xFFFFC560);
const _wood = Color(0xFF8C5A48);
const _woodLight = Color(0xFFB57C5E);
const _leaf = Color(0xFF3E8C93);
const _leafLight = Color(0xFF6BC2B8);
const _leafDark = Color(0xFF2A6274);
const _gold = Color(0xFFF6C75A);

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color _shade(Color c, double t) => _mix(c, const Color(0xFF241B52), t);
Color _tint(Color c, double t) => _mix(c, Colors.white, t);

Paint _fill(Color c) => Paint()..color = c;

Paint _grad(Offset a, Offset b, List<Color> colors) => Paint()
  ..shader = ui.Gradient.linear(a, b, colors, [
    for (var k = 0; k < colors.length; k++) k / (colors.length - 1),
  ]);

/// A soft contact shadow on the ground.
void _shadow(Canvas c, Offset at, double rx, double ry) {
  c.drawOval(
    Rect.fromCenter(center: at, width: rx * 2, height: ry * 2),
    Paint()
      ..color = const Color(0x55120C33)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
  );
}

/// Point on a wall of an iso block. Left wall runs from the left corner to
/// the front corner; right wall from the front corner to the right corner.
Offset _onWall(bool left, double cx, double by, double hw, double u, double v) {
  final hh = hw / 2;
  return left
      ? Offset(cx - hw + u, by + u / 2 - v)
      : Offset(cx + u, by + hh - u / 2 - v);
}

Path _quad(Offset a, Offset b, Offset c, Offset d) => Path()
  ..moveTo(a.dx, a.dy)
  ..lineTo(b.dx, b.dy)
  ..lineTo(c.dx, c.dy)
  ..lineTo(d.dx, d.dy)
  ..close();

Path _wallRect(
  bool left,
  double cx,
  double by,
  double hw,
  double u,
  double v,
  double w,
  double h,
) => _quad(
  _onWall(left, cx, by, hw, u, v),
  _onWall(left, cx, by, hw, u + w, v),
  _onWall(left, cx, by, hw, u + w, v + h),
  _onWall(left, cx, by, hw, u, v + h),
);

/// A block with a soft vertical gradient on each wall and a lit top edge.
void _block(
  Canvas c,
  double cx,
  double by,
  double hw,
  double h, {
  Color lit = _wallLit,
  Color shade = _wallShade,
  Color? top,
}) {
  final hh = hw / 2;
  final l = _quad(
    Offset(cx - hw, by),
    Offset(cx, by + hh),
    Offset(cx, by + hh - h),
    Offset(cx - hw, by - h),
  );
  c.drawPath(
    l,
    _grad(Offset(0, by - h), Offset(0, by + hh), [lit, _mix(lit, shade, 0.45)]),
  );
  final r = _quad(
    Offset(cx, by + hh),
    Offset(cx + hw, by),
    Offset(cx + hw, by - h),
    Offset(cx, by + hh - h),
  );
  c.drawPath(
    r,
    _grad(Offset(0, by - h), Offset(0, by + hh), [shade, _shade(shade, 0.25)]),
  );
  if (top != null) {
    c.drawPath(
      _quad(
        Offset(cx - hw, by - h),
        Offset(cx, by - h - hh),
        Offset(cx + hw, by - h),
        Offset(cx, by + hh - h),
      ),
      _fill(top),
    );
  }
  // Soft ambient occlusion along the ground line, and a lit front edge.
  c.drawLine(
    Offset(cx, by + hh - 0.3),
    Offset(cx, by + hh - h + 0.3),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.6,
  );
  final ao = Paint()
    ..shader = ui.Gradient.linear(Offset(0, by + hh), Offset(0, by + hh - 4), [
      const Color(0x40201848),
      const Color(0x00201848),
    ]);
  c.drawPath(l, ao);
  c.drawPath(r, ao);
}

/// A hip roof over a block's top, with an overhang, gradient and rim light.
double _roof(
  Canvas c,
  double cx,
  double ty,
  double hw,
  double rise,
  Color color, {
  double overhang = 2.5,
}) {
  final w = hw + overhang;
  final hh = w / 2;
  final apex = Offset(cx, ty - rise);
  final left = Offset(cx - w, ty + 0.6);
  final front = Offset(cx, ty + hh + 0.6);
  final right = Offset(cx + w, ty + 0.6);
  // Underside shadow band.
  c.drawPath(
    _quad(left, front, right, Offset(cx, ty + 1.6))..close(),
    _fill(_shade(color, 0.55)),
  );
  final lp = Path()
    ..moveTo(left.dx, left.dy)
    ..lineTo(front.dx, front.dy)
    ..lineTo(apex.dx, apex.dy)
    ..close();
  c.drawPath(
    lp,
    _grad(apex, front, [_tint(color, 0.25), color, _shade(color, 0.1)]),
  );
  final rp = Path()
    ..moveTo(front.dx, front.dy)
    ..lineTo(right.dx, right.dy)
    ..lineTo(apex.dx, apex.dy)
    ..close();
  c.drawPath(rp, _grad(apex, right, [_shade(color, 0.2), _shade(color, 0.42)]));
  // Gentle shingle lines.
  final lines = Paint()
    ..color = _shade(color, 0.3).withValues(alpha: 0.35)
    ..strokeWidth = 0.35;
  for (var k = 1; k < 4; k++) {
    final t = k / 4;
    final a = Offset.lerp(apex, left, t)!;
    final b = Offset.lerp(apex, front, t)!;
    final d = Offset.lerp(apex, right, t)!;
    c.drawLine(a, b, lines);
    c.drawLine(b, d, lines);
  }
  // Rim light on the ridge and eaves.
  final rim = Paint()
    ..color = Colors.white.withValues(alpha: 0.55)
    ..strokeWidth = 0.6
    ..strokeCap = StrokeCap.round;
  c.drawLine(front, apex, rim);
  c.drawLine(left, front, rim..color = Colors.white.withValues(alpha: 0.25));
  return apex.dy;
}

void _window(
  Canvas c,
  bool left,
  double cx,
  double by,
  double hw,
  double u,
  double v,
  double w,
  double h,
  List<Spot> spots,
  Offset anchor,
) {
  final frame = _wallRect(left, cx, by, hw, u - 0.5, v - 0.5, w + 1, h + 1);
  c.drawPath(frame, _fill(left ? _wood : _shade(_wood, 0.2)));
  final glass = _wallRect(left, cx, by, hw, u, v, w, h);
  final top = _onWall(left, cx, by, hw, u + w / 2, v + h);
  final bottom = _onWall(left, cx, by, hw, u + w / 2, v);
  c.drawPath(glass, _grad(top, bottom, [_warm, _warmHot]));
  // Mullion.
  c.drawLine(
    _onWall(left, cx, by, hw, u + w / 2, v),
    _onWall(left, cx, by, hw, u + w / 2, v + h),
    Paint()
      ..color = _shade(_wood, 0.1)
      ..strokeWidth = 0.4,
  );
  final mid = _onWall(left, cx, by, hw, u + w / 2, v + h / 2);
  spots.add(Spot(mid.dx - anchor.dx, mid.dy - anchor.dy, math.max(w, h) * 0.9));
}

void _door(Canvas c, double cx, double by, double hw, double u, double h) {
  final p = _wallRect(true, cx, by, hw, u, 0, 3.4, h);
  c.drawPath(
    p,
    _grad(_onWall(true, cx, by, hw, u, h), _onWall(true, cx, by, hw, u, 0), [
      _woodLight,
      _wood,
    ]),
  );
  // Arched top hint and a brass knob.
  final knob = _onWall(true, cx, by, hw, u + 2.7, h * 0.45);
  c.drawCircle(knob, 0.45, _fill(_gold));
  // Warm light spilling under the door.
  final sill = _onWall(true, cx, by, hw, u + 1.7, 0);
  c.drawOval(
    Rect.fromCenter(
      center: sill + const Offset(-0.8, 1.2),
      width: 6,
      height: 2,
    ),
    Paint()
      ..color = _warm.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
}

void _chimney(Canvas c, Offset base, double h) {
  final r = Rect.fromLTWH(base.dx - 1.6, base.dy - h, 3.2, h);
  c.drawRRect(
    RRect.fromRectAndRadius(r, const Radius.circular(0.6)),
    _grad(r.topLeft, r.topRight, [
      const Color(0xFFB8909E),
      const Color(0xFF8E6C80),
    ]),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(base.dx - 2.1, base.dy - h - 0.8, 4.2, 1.3),
      const Radius.circular(0.6),
    ),
    _fill(const Color(0xFF7E5E73)),
  );
}

// ----------------------------------------------------------- emblems

/// The rooftop emblem of each loom, drawn as small vector icons.
void _emblem(Canvas c, String loom, Offset at, Color color) {
  final p = Paint()..isAntiAlias = true;
  switch (loom) {
    case 'flying': // a pair of wings
      for (final s in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(
            at.dx + s * 6,
            at.dy - 7,
            at.dx + s * 8,
            at.dy - 2,
          )
          ..quadraticBezierTo(
            at.dx + s * 5,
            at.dy - 1.5,
            at.dx + s * 6,
            at.dy + 1,
          )
          ..quadraticBezierTo(at.dx + s * 3, at.dy + 0.5, at.dx, at.dy + 1.5)
          ..close();
        c.drawPath(path, p..color = Colors.white);
        c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.4
            ..color = _tint(color, 0.2),
        );
      }
    case 'sweet': // a cupcake with a cherry
      final cup = _quad(
        at + const Offset(-3, -1),
        at + const Offset(3, -1),
        at + const Offset(2.2, 3),
        at + const Offset(-2.2, 3),
      );
      c.drawPath(cup, p..color = const Color(0xFFD99A6C));
      c.drawOval(
        Rect.fromCenter(
          center: at + const Offset(0, -2),
          width: 7.5,
          height: 5,
        ),
        p..color = const Color(0xFFFFC4DE),
      );
      c.drawCircle(
        at + const Offset(0.4, -4.8),
        1.2,
        p..color = const Color(0xFFE84A6F),
      );
    case 'ocean': // a leaping fish
      final fish = Path()
        ..moveTo(at.dx - 4, at.dy)
        ..quadraticBezierTo(at.dx, at.dy - 4, at.dx + 4, at.dy)
        ..quadraticBezierTo(at.dx, at.dy + 3, at.dx - 4, at.dy)
        ..moveTo(at.dx - 3.5, at.dy)
        ..lineTo(at.dx - 6.5, at.dy - 2.5)
        ..lineTo(at.dx - 6.5, at.dy + 2.5)
        ..close();
      c.drawPath(fish, p..color = color);
      c.drawCircle(at + const Offset(2.2, -0.6), 0.6, p..color = _ink);
    case 'friends': // a heart balloon on a string
      c.drawLine(
        at + const Offset(0, 1),
        at + const Offset(0, 5),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 0.4,
      );
      final heart = Path()
        ..moveTo(at.dx, at.dy + 1)
        ..cubicTo(at.dx - 6, at.dy - 3, at.dx - 2, at.dy - 7, at.dx, at.dy - 4)
        ..cubicTo(at.dx + 2, at.dy - 7, at.dx + 6, at.dy - 3, at.dx, at.dy + 1);
      c.drawPath(heart, p..color = const Color(0xFFFF7E9A));
      c.drawCircle(
        at + const Offset(-1.6, -3.8),
        0.7,
        p..color = Colors.white70,
      );
    case 'adventure': // a pennant flag
      c.drawLine(
        at + const Offset(-2, 4),
        at + const Offset(-2, -6),
        Paint()
          ..color = _gold
          ..strokeWidth = 0.7,
      );
      final flag = Path()
        ..moveTo(at.dx - 1.7, at.dy - 6)
        ..quadraticBezierTo(at.dx + 2, at.dy - 6.5, at.dx + 5, at.dy - 4)
        ..quadraticBezierTo(at.dx + 2, at.dy - 2.5, at.dx - 1.7, at.dy - 2)
        ..close();
      c.drawPath(flag, p..color = const Color(0xFFFF6F61));
    case 'space': // a little rocket
      final body = Path()
        ..moveTo(at.dx, at.dy - 7)
        ..quadraticBezierTo(at.dx + 3, at.dy - 3, at.dx + 2, at.dy + 2)
        ..lineTo(at.dx - 2, at.dy + 2)
        ..quadraticBezierTo(at.dx - 3, at.dy - 3, at.dx, at.dy - 7);
      c.drawPath(body, p..color = Colors.white);
      c.drawCircle(
        at + const Offset(0, -2.5),
        1,
        p..color = const Color(0xFF6FB6FF),
      );
      for (final s in [-1.0, 1.0]) {
        c.drawPath(
          _quad(
            at + Offset(s * 2, 0),
            at + Offset(s * 3.6, 2.6),
            at + Offset(s * 2, 2),
            at + Offset(s * 2, 2),
          ),
          p..color = const Color(0xFFFF6F7D),
        );
      }
      c.drawOval(
        Rect.fromCenter(
          center: at + const Offset(0, 3.2),
          width: 2.4,
          height: 2.4,
        ),
        p..color = _warmHot,
      );
    case 'music': // a double note
      final g = Paint()
        ..color = color
        ..strokeWidth = 0.9;
      c.drawLine(at + const Offset(-2, 3), at + const Offset(-2, -5), g);
      c.drawLine(at + const Offset(3, 2), at + const Offset(3, -6), g);
      c.drawLine(
        at + const Offset(-2, -5),
        at + const Offset(3, -6),
        g..strokeWidth = 1.6,
      );
      c.drawOval(
        Rect.fromCenter(
          center: at + const Offset(-3.2, 3.3),
          width: 3.2,
          height: 2.4,
        ),
        p..color = color,
      );
      c.drawOval(
        Rect.fromCenter(
          center: at + const Offset(1.8, 2.3),
          width: 3.2,
          height: 2.4,
        ),
        p..color = color,
      );
    case 'time': // a clock face
      c.drawCircle(at, 4.6, p..color = _gold);
      c.drawCircle(at, 3.7, p..color = const Color(0xFFFFF7E6));
      final hand = Paint()
        ..color = _ink
        ..strokeWidth = 0.6
        ..strokeCap = StrokeCap.round;
      c.drawLine(at, at + const Offset(0, -2.8), hand);
      c.drawLine(at, at + const Offset(2, 0.6), hand);
  }
}

// --------------------------------------------------------------- workshops

ArtDef _workshop(int i, int tier) {
  final def = Balance.looms[i];
  final color = Color(def.color);
  const w = 52.0;
  const h = 92.0;
  const cx = 26.0;
  const by = 74.0;
  const anchor = Offset(cx, by);
  final windows = <Spot>[];
  Spot? wheel;
  Spot? top;
  void paint(Canvas c) {
    windows.clear();
    _shadow(c, const Offset(cx, by + 2), 15, 5.5);
    final hw = [10.0, 12.0, 12.5, 14.0][tier];
    final bh = [11.0, 15.0, 15.0, 18.0][tier];
    // Stone footing in the loom's colour from the second tier.
    if (tier >= 1) {
      _block(
        c,
        cx,
        by,
        hw + 1.2,
        2.2,
        lit: _tint(color, 0.1),
        shade: _shade(color, 0.3),
      );
    }
    final base = by - (tier >= 1 ? 2.2 : 0);
    _block(c, cx, base, hw, bh);
    _door(c, cx, base, hw, hw / 2 - 1.7, tier >= 3 ? 6.5 : 5.2);
    if (tier == 0) {
      _window(c, false, cx, base, hw, 3, 4, 3.4, 4, windows, anchor);
    } else {
      _window(c, false, cx, base, hw, 2, bh - 9, 3.6, 4.6, windows, anchor);
      _window(
        c,
        false,
        cx,
        base,
        hw,
        hw - 5.8,
        bh - 9,
        3.6,
        4.6,
        windows,
        anchor,
      );
      _window(c, true, cx, base, hw, 1.2, bh - 8, 2.6, 3.8, windows, anchor);
    }
    final ty = base - bh;
    double apex;
    if (tier < 2) {
      apex = _roof(c, cx, ty, hw, tier == 0 ? 10 : 12, color);
      if (tier == 1) _chimney(c, Offset(cx + 7.5, ty - 1), 7);
    } else {
      // A tower rising from the hall.
      c.drawPath(
        _quad(
          Offset(cx - hw - 1.5, ty),
          Offset(cx, ty - (hw + 1.5) / 2),
          Offset(cx + hw + 1.5, ty),
          Offset(cx, ty + (hw + 1.5) / 2),
        ),
        _grad(Offset(cx, ty - 6), Offset(cx, ty + 6), [
          _tint(color, 0.2),
          _shade(color, 0.25),
        ]),
      );
      final thw = tier == 2 ? 7.5 : 8.5;
      final th = tier == 2 ? 11.0 : 15.0;
      final tby = ty + 1;
      _chimney(c, Offset(cx + hw - 1.5, ty + 0.5), 6);
      _block(c, cx, tby, thw, th);
      _window(c, false, cx, tby, thw, 2.2, th - 7.5, 3, 4.4, windows, anchor);
      _window(c, true, cx, tby, thw, 2.4, th - 7.5, 3, 4.4, windows, anchor);
      apex = _roof(c, cx, tby - th, thw, tier == 2 ? 11 : 14, color);
      if (tier == 3) {
        // Gold trim and pennants for the grand hall.
        final trim = Paint()
          ..color = _gold
          ..strokeWidth = 0.8;
        final tw = thw + 2.5;
        c.drawLine(
          Offset(cx - tw, tby - th + 0.6),
          Offset(cx, tby - th + tw / 2 + 0.6),
          trim,
        );
        c.drawLine(
          Offset(cx, tby - th + tw / 2 + 0.6),
          Offset(cx + tw, tby - th + 0.6),
          trim..color = const Color(0xFFD9A441),
        );
        for (final s in [-1.0, 1.0]) {
          final pole = Offset(cx + s * (hw + 1), ty - 1);
          c.drawLine(
            pole,
            pole + const Offset(0, -9),
            Paint()
              ..color = _gold
              ..strokeWidth = 0.6,
          );
          final flag = Path()
            ..moveTo(pole.dx, pole.dy - 9)
            ..lineTo(pole.dx + s * 4.5, pole.dy - 7.6)
            ..lineTo(pole.dx, pole.dy - 6.2)
            ..close();
          c.drawPath(flag, _fill(_tint(color, 0.15)));
        }
      }
    }
    _emblem(c, def.id, Offset(cx, apex - 4.5), color);
    top = Spot(0, apex - 10 - by);
    // The loom wheel turns on the right wall.
    final wc = _onWall(
      false,
      cx,
      base,
      hw,
      hw * 0.55,
      tier == 0 ? 8.5 : bh - 3.3,
    );
    wheel = Spot(wc.dx - anchor.dx, wc.dy - anchor.dy, tier == 0 ? 2.4 : 3.0);
  }

  // Run once to collect the spots without an atlas.
  final rec = ui.PictureRecorder();
  paint(Canvas(rec));
  rec.endRecording().dispose();
  return ArtDef(
    'shop${i}_t$tier',
    w,
    h,
    cx,
    by,
    paint,
    windows: List.of(windows),
    wheel: wheel,
    top: top,
  );
}

// ---------------------------------------------------------------- cottages

ArtDef _cottage(int k) {
  const roofs = [
    Color(0xFF9C86E0),
    Color(0xFF79A6E6),
    Color(0xFFD98CB4),
    Color(0xFF7FC3B4),
  ];
  const cx = 18.0;
  const by = 40.0;
  const anchor = Offset(cx, by);
  final windows = <Spot>[];
  Spot? top;
  void paint(Canvas c) {
    windows.clear();
    _shadow(c, const Offset(cx, by + 2.5), 14, 5);
    final hw = 10.0;
    final bh = 9.0 + (k % 3) * 1.5;
    _block(
      c,
      cx,
      by,
      hw,
      bh,
      lit: const Color(0xFFDCD3F5),
      shade: const Color(0xFFA699D6),
    );
    _door(c, cx, by, hw, 3.2, 4.6);
    _window(c, false, cx, by, hw, 2.4, bh - 6.5, 2.8, 3.4, windows, anchor);
    _window(c, false, cx, by, hw, 6.4, bh - 6.5, 2.8, 3.4, windows, anchor);
    final apex = _roof(c, cx, by - bh, hw, 9 + (k % 2) * 2, roofs[k % 4]);
    top = Spot(0, apex - by);
    if (k.isEven) _chimney(c, Offset(cx + 5.5, by - bh - 2.5), 6);
  }

  final rec = ui.PictureRecorder();
  paint(Canvas(rec));
  rec.endRecording().dispose();
  return ArtDef(
    'house$k',
    36,
    50,
    cx,
    by,
    paint,
    windows: List.of(windows),
    top: top,
  );
}

// ------------------------------------------------------------- characters

/// A townsperson in pyjamas and a nightcap, facing front or back. Legs are
/// drawn live so they can swing.
ArtDef _person(String name, Color cap, Color body, {required bool back}) {
  void paint(Canvas c) {
    const cx = 6.0;
    // Body: a rounded capsule with a soft gradient.
    final torso = RRect.fromRectAndRadius(
      const Rect.fromLTWH(cx - 3.4, 8.2, 6.8, 7.6),
      const Radius.circular(3),
    );
    c.drawRRect(
      torso,
      _grad(const Offset(cx - 3, 8), const Offset(cx + 3, 16), [
        _tint(body, 0.15),
        _shade(body, 0.2),
      ]),
    );
    // Head.
    const head = Offset(cx, 6);
    c.drawCircle(
      head,
      3.6,
      _grad(const Offset(cx - 3, 3), const Offset(cx + 3, 9), [
        const Color(0xFFFFE3CC),
        const Color(0xFFF2BFA0),
      ]),
    );
    if (!back) {
      c.drawCircle(const Offset(cx - 1.3, 6.4), 0.45, _fill(_ink));
      c.drawCircle(const Offset(cx + 1.3, 6.4), 0.45, _fill(_ink));
      c.drawCircle(
        const Offset(cx - 2.3, 7.4),
        0.7,
        _fill(const Color(0x55FF8FA3)),
      );
      c.drawCircle(
        const Offset(cx + 2.3, 7.4),
        0.7,
        _fill(const Color(0x55FF8FA3)),
      );
    }
    // Nightcap flopping to one side, with a pom-pom.
    final capPath = Path()
      ..moveTo(cx - 3.8, 5.2)
      ..quadraticBezierTo(cx - 3, 0.6, cx + 1, 0.8)
      ..quadraticBezierTo(cx + 5, 1.2, cx + 6.4, 4)
      ..quadraticBezierTo(cx + 3, 3, cx + 3.8, 5.2)
      ..close();
    c.drawPath(
      capPath,
      _grad(const Offset(cx, 0), const Offset(cx, 6), [_tint(cap, 0.2), cap]),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(cx - 4, 4.4, 8, 1.6),
        const Radius.circular(0.8),
      ),
      _fill(_tint(cap, 0.55)),
    );
    c.drawCircle(const Offset(cx + 6.6, 4.4), 1.1, _fill(Colors.white));
  }

  return ArtDef(name, 13, 17, 6, 16.5, paint);
}

// -------------------------------------------------------------- scenery

ArtDef _tree(int k) {
  void paint(Canvas c) {
    _shadow(c, const Offset(11, 31), 8, 3);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(9.6, 18, 2.8, 13),
        const Radius.circular(1.2),
      ),
      _grad(const Offset(9, 0), const Offset(13, 0), [_woodLight, _wood]),
    );
    final blobs = [
      (const Offset(11, 14), 8.6, _leafDark),
      (const Offset(8.5, 11.5), 6.8, _leaf),
      (const Offset(13.5, 10.5), 6.2, _leaf),
      (const Offset(10.5, 8), 5.2, _leafLight),
    ];
    for (final (o, r, col) in blobs) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            o - Offset(r * 0.35, r * 0.4),
            r * 1.3,
            [_tint(col, 0.15), _shade(col, 0.2)],
          ),
      );
    }
    final rnd = math.Random(7 + k);
    for (var j = 0; j < 5; j++) {
      final p = Offset(5 + rnd.nextDouble() * 12, 6 + rnd.nextDouble() * 12);
      c.drawCircle(p, 0.9, _fill(k.isEven ? const Color(0xFFFFB6D5) : _warm));
    }
  }

  return ArtDef('tree$k', 22, 34, 11, 31, paint);
}

ArtDef _pine() {
  void paint(Canvas c) {
    _shadow(c, const Offset(8, 31), 6, 2.4);
    c.drawRect(const Rect.fromLTWH(7, 24, 2, 7), _fill(_wood));
    for (var k = 0; k < 4; k++) {
      final y = 6.0 + k * 5;
      final w = 3.5 + k * 1.8;
      final tri = Path()
        ..moveTo(8, y - 6)
        ..quadraticBezierTo(8 + w * 0.6, y - 1, 8 + w, y + 2)
        ..quadraticBezierTo(8, y + 3.2, 8 - w, y + 2)
        ..quadraticBezierTo(8 - w * 0.6, y - 1, 8, y - 6);
      c.drawPath(
        tri,
        _grad(Offset(8 - w, y), Offset(8 + w, y), [
          const Color(0xFF4C9C98),
          const Color(0xFF285E6E),
        ]),
      );
    }
    c.drawCircle(const Offset(8, 0.8), 0.9, _fill(_warm));
  }

  return ArtDef('pine', 16, 33, 8, 31, paint);
}

ArtDef _simple(
  String name,
  double w,
  double h,
  double ax,
  double ay,
  void Function(Canvas c) paint, {
  List<Spot> windows = const [],
}) => ArtDef(name, w, h, ax, ay, paint, windows: windows);

List<ArtDef> _allDefs() => [
  for (var i = 0; i < Balance.looms.length; i++)
    for (var t = 0; t < 4; t++) _workshop(i, t),
  for (var k = 0; k < 4; k++) _cottage(k),
  _tree(0),
  _tree(1),
  _pine(),
  for (var i = 0; i < Balance.looms.length; i++) ...[
    _person(
      'worker${i}_f',
      Color(Balance.looms[i].color),
      _mix(Color(Balance.looms[i].color), const Color(0xFF4A3F8A), 0.45),
      back: false,
    ),
    _person(
      'worker${i}_b',
      Color(Balance.looms[i].color),
      _mix(Color(Balance.looms[i].color), const Color(0xFF4A3F8A), 0.45),
      back: true,
    ),
  ],
  for (final (k, col) in const [
    (0, Color(0xFF9DB1FF)),
    (1, Color(0xFFFFB1CC)),
    (2, Color(0xFFA8E3BE)),
  ]) ...[
    _person('walker${k}_f', _tint(col, 0.3), col, back: false),
    _person('walker${k}_b', _tint(col, 0.3), col, back: true),
  ],
  _simple('bush', 14, 9, 7, 7.5, (c) {
    _shadow(c, const Offset(7, 7.5), 6, 1.8);
    for (final (o, r) in const [
      (Offset(4.5, 5), 3.6),
      (Offset(9, 5), 3.8),
      (Offset(7, 3.4), 3.4),
    ]) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(o - const Offset(1, 1.2), r * 1.4, [
            _leafLight,
            _leafDark,
          ]),
      );
    }
    c.drawCircle(const Offset(5, 3.5), 0.7, _fill(const Color(0xFFFFB6D5)));
    c.drawCircle(const Offset(9.5, 4.2), 0.7, _fill(_warm));
  }),
  _simple('lamp', 6, 20, 3, 19, (c) {
    _shadow(c, const Offset(3, 19), 2.5, 1);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2.4, 5, 1.2, 14),
        const Radius.circular(0.6),
      ),
      _fill(const Color(0xFF4B4383)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0.8, 0.8, 4.4, 4.6),
        const Radius.circular(1.2),
      ),
      _fill(const Color(0xFF4B4383)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1.5, 1.6, 3, 3),
        const Radius.circular(0.8),
      ),
      _grad(const Offset(0, 1.5), const Offset(0, 4.6), [
        Colors.white,
        _warmHot,
      ]),
    );
  }, windows: const [Spot(0, -16, 6)]),
  _simple('lanterns', 10, 13, 5, 12.5, (c) {
    c.drawLine(
      const Offset(5, 12.5),
      const Offset(5, 3),
      Paint()
        ..color = _wood
        ..strokeWidth = 0.9,
    );
    c.drawLine(
      const Offset(1, 3),
      const Offset(9, 3),
      Paint()
        ..color = _wood
        ..strokeWidth = 0.7,
    );
    for (final x in [1.6, 8.4]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 5.6), width: 2.8, height: 3.6),
          const Radius.circular(1.2),
        ),
        _grad(Offset(x, 4), Offset(x, 7.5), [_warm, const Color(0xFFFF9F55)]),
      );
    }
  }, windows: const [Spot(-3.4, -6.9, 4), Spot(3.4, -6.9, 4)]),
  _simple('flowerbed', 20, 11, 10, 8, (c) {
    c.drawOval(
      const Rect.fromLTWH(1, 3, 18, 8),
      _fill(const Color(0xFF5C4775)),
    );
    final rnd = math.Random(31);
    const cols = [
      Color(0xFFFFB6D5),
      Color(0xFFFFE2A0),
      Color(0xFFA9D8FF),
      Color(0xFFD6B8FF),
    ];
    for (var j = 0; j < 14; j++) {
      final p = Offset(3 + rnd.nextDouble() * 14, 4.5 + rnd.nextDouble() * 5);
      c.drawCircle(p + const Offset(0, -0.8), 0.5, _fill(_leafLight));
      c.drawCircle(p, 0.9, _fill(cols[j % 4]));
    }
  }),
  _simple('banner', 10, 22, 1.5, 21, (c) {
    c.drawLine(
      const Offset(1.5, 21),
      const Offset(1.5, 1),
      Paint()
        ..color = const Color(0xFFD9A441)
        ..strokeWidth = 0.9,
    );
    c.drawCircle(const Offset(1.5, 1), 1, _fill(_gold));
    final flag = Path()
      ..moveTo(2, 2.5)
      ..lineTo(9.5, 2.5)
      ..lineTo(9.5, 11.5)
      ..lineTo(5.75, 9.6)
      ..lineTo(2, 11.5)
      ..close();
    c.drawPath(
      flag,
      _grad(const Offset(2, 2), const Offset(9, 11), [
        const Color(0xFFFFE08A),
        _gold,
      ]),
    );
    c.drawCircle(const Offset(5.75, 5.8), 1.5, _fill(Colors.white));
  }),
  _simple('scaffold', 40, 46, 20, 42, (c) {
    final pole = Paint()
      ..color = _woodLight
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final x in [5.0, 20.0, 35.0]) {
      c.drawLine(Offset(x, 44), Offset(x, 4), pole);
    }
    for (final y in [10.0, 21.0, 32.0]) {
      c.drawLine(Offset(4, y), Offset(36, y), pole..color = _wood);
    }
    c.drawLine(
      const Offset(5, 40),
      const Offset(20, 10),
      pole..strokeWidth = 0.8,
    );
    c.drawLine(const Offset(20, 40), const Offset(35, 10), pole);
  }),
  _simple('sign', 12, 15, 6, 14.5, (c) {
    c.drawRect(const Rect.fromLTWH(5.2, 6, 1.6, 8.5), _fill(_wood));
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0.5, 0.8, 11, 6.4),
      const Radius.circular(1.4),
    );
    c.drawRRect(
      board,
      _grad(const Offset(0, 0), const Offset(0, 7), [
        const Color(0xFFF7E8CC),
        const Color(0xFFD9BE96),
      ]),
    );
    c.drawRRect(
      board,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = _wood,
    );
    // A little "+" for "build here".
    final plus = Paint()
      ..color = const Color(0xFF8C6E5A)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(6, 2.4), const Offset(6, 5.6), plus);
    c.drawLine(const Offset(4.4, 4), const Offset(7.6, 4), plus);
  }),
  _simple('well', 36, 32, 18, 24, (c) {
    _shadow(c, const Offset(18, 26), 16, 6);
    // Stone ring.
    c.drawOval(
      const Rect.fromLTWH(3, 16, 30, 14),
      _fill(const Color(0xFF8A7CC6)),
    );
    c.drawOval(
      const Rect.fromLTWH(3, 14, 30, 13),
      _grad(const Offset(0, 14), const Offset(0, 27), [
        const Color(0xFFC9BFF0),
        const Color(0xFF9C8FD8),
      ]),
    );
    c.drawOval(
      const Rect.fromLTWH(6, 15.6, 24, 9.4),
      _grad(const Offset(0, 15), const Offset(0, 25), [
        const Color(0xFF8EE6FF),
        const Color(0xFF4CA9E0),
      ]),
    );
    // Arch with a crescent moon.
    final arch = Paint()
      ..color = _woodLight
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(7, 20), const Offset(7, 6), arch);
    c.drawLine(const Offset(29, 20), const Offset(29, 6), arch..color = _wood);
    c.drawArc(
      const Rect.fromLTWH(7, 1, 22, 11),
      math.pi,
      math.pi,
      false,
      arch..color = _woodLight,
    );
    c.drawCircle(const Offset(18, 2.4), 2.6, _fill(_gold));
    c.drawCircle(const Offset(19.2, 1.6), 2.1, _fill(const Color(0xFF5A4E9E)));
  }, windows: const [Spot(0, -4, 12)]),
  _simple('sheep', 14, 11, 7, 10, (c) {
    _shadow(c, const Offset(7, 10), 5.5, 1.4);
    for (final (o, r) in const [
      (Offset(4.5, 5.5), 3.2),
      (Offset(8, 5.2), 3.4),
      (Offset(6.2, 3.8), 3.0),
      (Offset(7, 6.6), 3.0),
    ]) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(o - const Offset(1, 1), r * 1.5, [
            Colors.white,
            const Color(0xFFD6D0F2),
          ]),
      );
    }
    c.drawOval(
      const Rect.fromLTWH(9.6, 3, 3.6, 3.4),
      _fill(const Color(0xFF5D5291)),
    );
    c.drawCircle(const Offset(12, 4.2), 0.45, _fill(Colors.white));
  }),
  _simple('cat', 10, 9, 5, 8.5, (c) {
    const fur = Color(0xFF3B3463);
    c.drawOval(const Rect.fromLTWH(1.5, 3.5, 6, 5), _fill(fur));
    c.drawCircle(const Offset(6.5, 3.4), 2.3, _fill(fur));
    for (final x in [5.2, 7.6]) {
      c.drawPath(
        _quad(
          Offset(x - 0.9, 2),
          Offset(x, 0),
          Offset(x + 0.9, 2),
          Offset(x, 2),
        ),
        _fill(fur),
      );
    }
    c.drawCircle(const Offset(5.8, 3.3), 0.45, _fill(_warm));
    c.drawCircle(const Offset(7.4, 3.3), 0.45, _fill(_warm));
  }),
  _simple('glow', 16, 16, 8, 8, (c) {
    c.drawCircle(
      const Offset(8, 8),
      8,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(8, 8),
          8,
          [
            Colors.white,
            Colors.white.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0),
          ],
          const [0, 0.35, 1],
        ),
    );
  }),
  _simple('cloud', 40, 14, 20, 7, (c) {
    final p = Paint()
      ..color = const Color(0xFF5A5299)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6);
    for (final (o, r) in const [
      (Offset(10, 8.5), 4.5),
      (Offset(17, 6), 5.6),
      (Offset(25, 6.8), 5.0),
      (Offset(31, 8.6), 3.8),
    ]) {
      c.drawCircle(o, r, p);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, 7.5, 29, 5),
        const Radius.circular(2.5),
      ),
      p,
    );
  }),
];
