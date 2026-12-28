import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'crew.dart';
import 'frame_budget.dart';
import 'sprite_atlas.dart';
import 'sprite_bank.dart';
import 'clock_hands.dart';
import 'world_camera.dart';
import 'world_effects.dart';
import 'world_scene.dart';
import '../../core/i18n.dart';

/// Where a station's bubble and upgrade badge sit, from its sprite's
/// screen rect [r] and ground point [at]. Shared by the painter and the
/// hit test.
abstract final class StationFxLayout {
  static Offset bubble(Rect r, Offset at) =>
      Offset(at.dx, r.top + r.height * 0.18 - 14);

  /// Where a dream mote floats: over the roof, drifting a little.
  static Offset mote(Rect r, Offset at, double t) => Offset(
    at.dx - half(r, at) * 0.45 + 5 * math.sin(t * 0.9),
    r.top + r.height * 0.14 - 26 + 4 * math.sin(t * 1.7),
  );
  static const double moteHitRadius = 30;

  /// Half the building's width: its left side, as the moon shadow makes
  /// the picture wider on the right.
  static double half(Rect r, Offset at) =>
      math.max(r.width * 0.2, math.min(at.dx - r.left, r.width / 2));

  static Offset badge(Rect r, Offset at) =>
      Offset(at.dx + half(r, at) * 0.86, r.top + r.height * 0.32);

  /// The badge's width in dp: 18 up close, 12 far out, and a dot past that
  /// or for what isn't among the three best.
  static double badgeSize(double zoom, {bool dot = false}) =>
      dot || zoom < 0.7 ? badgeDot : (18 * zoom).clamp(badgeFar, 18).toDouble();

  static const double badgeFar = 12;
  static const double badgeDot = 6;

  /// Taps this close to the badge's centre hit it (a 48 dp target).
  static const double badgeHitRadius = 24;

  /// Taps this close to the bubble's centre count as a tap on the station.
  static const double bubbleHitRadius = 24;
}

/// A soft patch of colour on the meadow.
class _Patch {
  _Patch(this.at, this.radius, Color color)
    : paint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1,
          [
            color,
            color.withValues(alpha: color.a * 0.55),
            color.withValues(alpha: 0),
          ],
          const [0, 0.55, 1],
        );

  final WorldPoint at;
  final double radius;
  final Paint paint;
}

/// What grows on the meadow: the same on every phone.
abstract final class _MeadowLife {
  static final List<_Patch> patches = () {
    final r = math.Random(18);
    const colors = [
      Color(0x7A5FB08F), // moss in the light
      Color(0x667A62B8), // lavender
      Color(0x5C7FC4D0), // moonlight
      Color(0x73254A63), // shade
      Color(0x4DD58FA0), // the last rose of dusk
    ];
    return [
      for (var i = 0; i < 90; i++)
        () {
          final a = r.nextDouble() * math.pi * 2;
          final d = math.sqrt(r.nextDouble()) * 21;
          return _Patch(
            WorldPoint(math.cos(a) * d, math.sin(a) * d),
            1.3 + r.nextDouble() * 2.4,
            colors[i % colors.length],
          );
        }(),
    ];
  }();

  static const sizes = [0.12, 0.1, 0.1, 0.07];
  static const colors = [
    Color(0xD9E9E4FF),
    Color(0xD9E3B4F0),
    Color(0xCCFFE6A0),
    Color(0x8C7FD6BE),
  ];
  static final flowerPaint = Paint()..strokeCap = StrokeCap.round;

  /// Little clumps, by colour, in flattened ground units.
  static final List<List<Offset>> flowers = () {
    final r = math.Random(81);
    final out = [for (final _ in colors) <Offset>[]];
    for (var i = 0; i < 260; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = 2.6 + math.sqrt(r.nextDouble()) * 18;
      final c = Offset(math.cos(a) * d, math.sin(a) * d);
      final kind = i % 3;
      for (var k = 0; k < 7; k++) {
        final o = Offset(r.nextDouble() - 0.5, r.nextDouble() - 0.5) * 0.9;
        out[k < 3 ? 3 : kind].add(c + o);
      }
    }
    return out;
  }();
}

/// The colour locked districts are drawn in under the mist.
const silhouetteColor = Color(0xFF2A2458);

/// How much of a waiting building shows through its dark shape: enough to
/// see roofs and doors. As a flat shape the round first Post looked like
/// somebody sitting there.
const silhouetteShows = 0.3;

/// Collects consecutive `drawAtlas` sprites that share a page and blend
/// mode, and draws them in one call.
class _Batch {
  ui.Image? _img;
  BlendMode _blend = BlendMode.srcOver;
  BlendMode _colorBlend = BlendMode.modulate;
  final _xf = <RSTransform>[];
  final _rects = <Rect>[];
  final _colors = <Color>[];
  final _paint = Paint()..filterQuality = FilterQuality.medium;
  int drawCalls = 0;

  void add(
    Canvas c,
    ui.Image img,
    Rect src,
    RSTransform xf,
    Color color, {
    BlendMode blend = BlendMode.srcOver,
    BlendMode colorBlend = BlendMode.modulate,
  }) {
    if (!identical(img, _img) || blend != _blend || colorBlend != _colorBlend) {
      flush(c);
      _img = img;
      _blend = blend;
      _colorBlend = colorBlend;
    }
    _xf.add(xf);
    _rects.add(src);
    _colors.add(color);
  }

  void flush(Canvas c) {
    final img = _img;
    if (img == null || _xf.isEmpty) return;
    _paint.blendMode = _blend;
    c.drawAtlas(img, _xf, _rects, _colors, _colorBlend, null, _paint);
    drawCalls++;
    _xf.clear();
    _rects.clear();
    _colors.clear();
  }
}

/// Per-frame numbers for tests and the debug overlay.
class WorldPaintStats {
  int sprites = 0;
  int culled = 0;
  int drawCalls = 0;
  int walkers = 0;
  int particles = 0;
  double paintMs = 0;
}

/// Draws a [WorldScene]: night meadow, district grounds, depth-sorted
/// sprites with additive glow, bloom, fireflies, particles and mist.
class WorldPainter extends CustomPainter {
  WorldPainter({
    required this.scene,
    required this.bank,
    required this.camera,
    required this.clock,
    required this.budget,
    required this.fireflies,
    required this.particles,
    this.mistTile,
    this.stats,
    this.reducedMotion = false,
    super.repaint,
  });

  final WorldScene scene;
  final SpriteBank bank;
  final WorldCamera camera;

  /// Scene seconds, read at paint time (the ticker only repaints).
  final double Function() clock;
  double get time => clock();
  final FrameBudget budget;
  final Fireflies fireflies;
  final ParticleSystem particles;
  final ui.Image? mistTile;
  final WorldPaintStats? stats;
  final bool reducedMotion;

  static final _labelCache = <String, (TextPainter, TextPainter)>{};

  @override
  void paint(Canvas canvas, Size size) {
    final sw = Stopwatch()..start();
    camera.updateViewport(size, notify: false);
    bank.beginFrame();
    final st = stats ?? WorldPaintStats();
    st
      ..sprites = 0
      ..culled = 0;
    final batch = _Batch();
    final view = Offset.zero & size;
    canvas.clipRect(view);

    _paintSky(canvas, size);
    _paintMeadow(canvas);

    for (final g in scene.grounds) {
      final f = bank.frame(g.sprite);
      if (f == null) continue;
      final s = camera.spriteScale(f.info.ppu) * g.scale;
      final at = camera.toScreen(g.pos);
      if (!f.screenRect(at, s).overlaps(view)) continue;
      _addRegion(
        canvas,
        batch,
        f.color,
        f,
        at,
        s,
        Color.fromRGBO(255, 255, 255, g.opacity),
      );
    }
    batch.flush(canvas);

    // Sprites, back to front, with their sharp glow straight after each.
    final walkers = scene.walkers.take(budget.walkerCap);
    st.walkers = walkers.length;
    final all = depthSorted([...scene.sprites, ...walkers, ...scene.crew]);
    final front = <WorldSprite>[];
    final glowing = <(SpriteFrame, Offset, double, bool, double)>[];
    for (final ws in all) {
      if (ws.overMist) {
        front.add(ws);
        continue;
      }
      _drawOne(canvas, batch, ws, view, st, glowing);
      if (ws is CrewMember) _drawLoad(canvas, batch, ws, view);
    }
    batch.flush(canvas);

    if (budget.softGlow) {
      for (final (f, at, s, flip, g) in glowing) {
        final soft = f.softGlow;
        if (soft == null) continue;
        _addRegion(
          canvas,
          batch,
          soft,
          f,
          at,
          s,
          Color.fromRGBO(255, 255, 255, (g * 0.7).clamp(0, 1)),
          blend: BlendMode.plus,
          flip: flip,
        );
      }
      batch.flush(canvas);
    }

    _paintFireflies(canvas, batch);
    _paintParticles(canvas, batch);
    batch.flush(canvas);
    _paintClock(canvas);
    _paintStationFx(canvas, view);
    _paintFlights(canvas, batch);

    for (final m in scene.mists) {
      _paintMist(canvas, m, view);
    }
    for (final ws in depthSorted(front)) {
      _drawOne(canvas, batch, ws, view, st, glowing);
    }
    batch.flush(canvas);
    for (final m in scene.mists) {
      _paintMistLabel(canvas, m);
    }

    if (bank.frameCount % 120 == 0) bank.trim();
    st
      ..drawCalls = batch.drawCalls
      ..particles = particles.particles.length
      ..paintMs = sw.elapsedMicroseconds / 1000;
  }

  /// A goods picture at screen point [c] (its middle), [scale] of its
  /// size on the map.
  void _goods(
    Canvas canvas,
    _Batch batch,
    String sprite,
    Offset c,
    double scale, {
    double opacity = 1,
  }) {
    final f = bank.frame(sprite);
    if (f == null) return;
    final s = camera.spriteScale(f.info.ppu) * scale;
    final box = f.screenRect(Offset.zero, s);
    final at = c - box.center;
    final color = Color.fromRGBO(255, 255, 255, opacity);
    _addRegion(canvas, batch, f.color, f, at, s, color);
  }

  /// What a worker carries, over their head.
  void _drawLoad(Canvas canvas, _Batch batch, CrewMember c, Rect view) {
    final load = c.carries;
    if (load == null) return;
    final sway = reducedMotion ? 0.0 : math.sin(time * 9 + c.phase) * 0.03;
    final at = camera.toScreen(
      WorldPoint(c.pos.x, c.pos.z, 0.56 * c.scale + 0.2 + sway),
    );
    if (!view.inflate(40).contains(at)) return;
    _goods(canvas, batch, load, at, loadScale);
  }

  /// How big a carried load is drawn.
  static const double loadScale = 0.72;

  /// Goods hopping from hand to building, and dreamlight on its way up to
  /// the counter.
  void _paintFlights(Canvas canvas, _Batch batch) {
    for (final f in scene.flights) {
      final k = f.share;
      final a = camera.toScreen(f.from);
      final to = f.to;
      if (to != null) {
        final b = camera.toScreen(to);
        final rise = math.sin(k * math.pi) * f.lift * camera.ppu;
        final at = Offset.lerp(a, b, k)! - Offset(0, rise);
        _goods(canvas, batch, f.sprite, at, f.scale * (1 - 0.45 * k * k));
        continue;
      }
      // Up out of the chimney, a moment to be seen, then to the counter.
      final top = a - Offset(0, 46 * math.min(1, k / 0.35));
      final u = k < 0.5 ? 0.0 : math.pow((k - 0.5) * 2, 3).toDouble();
      final at = Offset.lerp(top, counter, u)!;
      _goods(canvas, batch, f.sprite, at, f.scale * (1 - 0.4 * u));
    }
    batch.flush(canvas);
  }

  /// Where the dreamlight counter is on the screen.
  static Offset counter = const Offset(40, 40);

  void _drawOne(
    Canvas canvas,
    _Batch batch,
    WorldSprite ws,
    Rect view,
    WorldPaintStats st,
    List<(SpriteFrame, Offset, double, bool, double)> glowing,
  ) {
    final f = bank.frame(ws.nameAt(time));
    if (f == null) return;
    final s = camera.spriteScale(f.info.ppu) * ws.scale;
    final p = ws.pos;
    final up = ws is CrewMember && !reducedMotion ? ws.hop : ws.bobAt(time);
    var at = camera.toScreen(up == 0 ? p : WorldPoint(p.x, p.z, p.y + up));
    if (!f.screenRect(at, s).overlaps(view)) {
      st.culled++;
      return;
    }
    st.sprites++;
    var (sx, sy) = reducedMotion ? (1.0, 1.0) : ws.squashScale(time);
    if (ws.tierUpAt != null && !reducedMotion) {
      final k = ws.tierUpScale(time);
      sx *= k;
      sy *= k;
    }
    var shake = 0.0;
    if (ws.fx case final fx? when !reducedMotion && fx.badgeGold && !fx.dot) {
      if (fx.plot) {
        final k = time % 4;
        if (k < 0.5) shake = 2 * (1 - k / 0.5) * math.sin(k * 45);
      } else {
        final b = 0.012 * math.sin(time * 2.6);
        sx *= 1 - b;
        sy *= 1 + b;
      }
    }
    if (shake != 0) at += Offset(shake, 0);
    final squashed = sx != 1 || sy != 1;
    final tinted = ws.tint != null && f.info.roof
        ? bank.tinted(f.name, ws.tint!)
        : null;
    if (squashed || tinted != null || (ws.flip && f.flipped == null)) {
      batch.flush(canvas);
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(sx * (ws.flip ? -1 : 1), sy);
      canvas.translate(-at.dx, -at.dy);
      final paint = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, ws.opacity);
      if (ws.silhouette) {
        paint.colorFilter = const ColorFilter.mode(
          silhouetteColor,
          BlendMode.srcIn,
        );
      }
      final dst = f.screenRect(at, s);
      if (tinted != null) {
        canvas.drawImageRect(
          tinted,
          Rect.fromLTWH(
            0,
            0,
            tinted.width.toDouble(),
            tinted.height.toDouble(),
          ),
          dst,
          paint,
        );
      } else {
        canvas.drawImageRect(f.color.page, f.color.rect, dst, paint);
      }
      if (ws.silhouette) {
        canvas.drawImageRect(
          f.color.page,
          f.color.rect,
          dst,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromRGBO(
              255,
              255,
              255,
              ws.opacity * silhouetteShows,
            ),
        );
      }
      final g = ws.silhouette ? 0.0 : ws.glowAt(time);
      final glow = f.glow;
      if (g > 0 && glow != null) {
        canvas.drawImageRect(
          glow.page,
          glow.rect,
          dst,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = Color.fromRGBO(255, 255, 255, (g * 0.6).clamp(0, 1)),
        );
      }
      canvas.restore();
      if (g > 0 && !squashed && !ws.flip) glowing.add((f, at, s, false, g));
      _drawTurning(canvas, batch, ws, at, s * sx);
      return;
    }
    final useFlip = ws.flip && f.flipped != null;
    if (ws.silhouette) {
      _addRegion(
        canvas,
        batch,
        f.color,
        f,
        at,
        s,
        silhouetteColor.withValues(alpha: ws.opacity),
        // drawAtlas blends the colour (dst) with the image (src): keep the
        // colour where the sprite is opaque.
        colorBlend: BlendMode.dstIn,
      );
      _addRegion(
        canvas,
        batch,
        f.color,
        f,
        at,
        s,
        Color.fromRGBO(255, 255, 255, ws.opacity * silhouetteShows),
      );
      return;
    }
    _addRegion(
      canvas,
      batch,
      useFlip ? f.flipped! : f.color,
      f,
      at,
      s,
      Color.fromRGBO(255, 255, 255, ws.opacity),
      flip: useFlip,
    );
    final g = ws.glowAt(time) * ws.opacity;
    final glow = f.glow;
    if (g > 0 && glow != null && !useFlip) {
      _addRegion(
        canvas,
        batch,
        glow,
        f,
        at,
        s,
        Color.fromRGBO(255, 255, 255, (g * 0.6).clamp(0, 1)),
        blend: BlendMode.plus,
      );
    }
    if (g > 0 && !useFlip) glowing.add((f, at, s, false, g));
    _drawTurning(canvas, batch, ws, at, s);
  }

  /// A building's turning layer (the well's crank, a loom's wheel),
  /// rotating about its pivot while the station works; slower with
  /// reduced motion.
  void _drawTurning(
    Canvas canvas,
    _Batch batch,
    WorldSprite ws,
    Offset at,
    double s,
  ) {
    final name = ws.fx?.turning;
    if (name == null || ws.silhouette) return;
    final f = bank.frame(name);
    final pivot = f?.info.pivot;
    if (f == null || pivot == null) return;
    batch.flush(canvas);
    final fx = ws.fx!;
    final speed = fx.kind == StationFxKind.well ? 2.4 : 4.0;
    final angle = fx.working
        ? (time + ws.phase) * speed * (reducedMotion ? 0.3 : 1)
        : 0.0;
    final topLeft = at - f.anchor * s;
    final p = topLeft + pivot * s;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle);
    canvas.translate(-pivot.dx * s, -pivot.dy * s);
    final dst = Rect.fromLTWH(0, 0, f.info.width * s, f.info.height * s);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, ws.opacity);
    canvas.drawImageRect(f.color.page, f.color.rect, dst, paint);
    final glow = f.glow;
    if (glow != null && fx.working) {
      canvas.drawImageRect(
        glow.page,
        glow.rect,
        dst,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = const Color(0x88FFFFFF),
      );
    }
    canvas.restore();
  }

  /// Adds a region of [f] with its anchor at [at], [s] screen pixels per
  /// full-size pixel.
  void _addRegion(
    Canvas canvas,
    _Batch batch,
    AtlasRegion r,
    SpriteFrame f,
    Offset at,
    double s,
    Color color, {
    BlendMode blend = BlendMode.srcOver,
    BlendMode colorBlend = BlendMode.modulate,
    bool flip = false,
  }) {
    final ax = flip ? f.info.width - f.anchor.dx : f.anchor.dx;
    final k = s / r.pixelScale;
    batch.add(
      canvas,
      r.page,
      r.rect,
      RSTransform(
        k,
        0,
        at.dx + (r.origin.dx - ax) * s,
        at.dy + (r.origin.dy - f.anchor.dy) * s,
      ),
      color,
      blend: blend,
      colorBlend: colorBlend,
    );
  }

  // ------------------------------------------------------- station fx

  static final _textCache = <String, TextPainter>{};

  static TextPainter _text(String key, TextSpan Function() span) =>
      _textCache.putIfAbsent(
        key,
        () =>
            TextPainter(text: span(), textDirection: TextDirection.ltr)
              ..layout(),
      );

  static TextPainter _icon(int code, double size, Color color) => _text(
    'i$code-$size-${color.toARGB32()}',
    () => TextSpan(
      text: String.fromCharCode(code),
      style: TextStyle(
        fontFamily: 'MaterialIcons',
        fontSize: size,
        color: color,
        height: 1,
      ),
    ),
  );

  /// The clock tower's hands, after its light so they stay dark.
  void _paintClock(Canvas canvas) {
    for (final ws in scene.sprites) {
      final name = ws.nameAt(time);
      if (ws.silhouette || !ClockHands.heights.containsKey(name)) continue;
      final f = bank.frame(name);
      if (f == null) continue;
      final (sx, sy) = reducedMotion ? (1.0, 1.0) : ws.squashScale(time);
      final at = camera.toScreen(ws.pos);
      final s = camera.spriteScale(f.info.ppu) * ws.scale;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(sx, sy)
        ..translate(-f.anchor.dx * s, -f.anchor.dy * s);
      ClockHands.draw(canvas, name, s, ClockHands.now.value);
      canvas.restore();
    }
  }

  /// Working animations, progress rings, queue pips, ready and blocked
  /// bubbles and upgrade badges over the stations (cheap vector shapes,
  /// a handful per station).
  void _paintStationFx(Canvas canvas, Rect view) {
    for (final m in scene.crew) {
      if (!m.point || !scene.hands) continue;
      _paintHand(
        canvas,
        camera.toScreen(WorldPoint(m.pos.x, m.pos.z, 0.3)) + const Offset(8, 4),
      );
    }
    for (final ws in scene.sprites) {
      if (ws.id == scene.handOn && scene.hands) {
        _paintHand(
          canvas,
          camera.toScreen(
                WorldPoint(ws.pos.x, ws.pos.z, ws.pos.y + ws.bobAt(time)),
              ) +
              const Offset(8, 2),
        );
      }
      final fx = ws.fx;
      if (fx == null) continue;
      final f = bank.frame(ws.nameAt(time));
      if (f == null) continue;
      final s = camera.spriteScale(f.info.ppu) * ws.scale;
      final at = camera.toScreen(ws.pos);
      final r = f.screenRect(at, s);
      if (!r.inflate(80).overlaps(view)) continue;
      fx.syncBubble(time);
      final up = ws.tierUpAt;
      if (up != null && time - up < 0.9) {
        _paintScaffold(canvas, r, at, time - up);
      }
      if (fx.best) _paintBestGlow(canvas, r, at);
      if (fx.working) _paintWork(canvas, ws, fx, at, r);
      final rx = math.max(18.0, StationFxLayout.half(r, at) * 0.8);
      final base = Rect.fromCenter(center: at, width: rx * 2, height: rx * 0.9);
      if (fx.working && !fx.keeper && fx.progress > 0) {
        canvas.drawOval(
          base,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0x55FFFFFF),
        );
        canvas.drawArc(
          base,
          -math.pi / 2,
          fx.progress * math.pi * 2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round
            ..color = fx.color,
        );
      }
      if (fx.kind == StationFxKind.well && !fx.keeper) {
        _paintGauge(canvas, fx, Offset(r.left + r.width * 0.12, at.dy), r);
      }
      final pulse = reducedMotion ? 0.6 : 0.5 + 0.5 * math.sin(time * 4);
      if (fx.ready == ReadyKind.ready || fx.skillReady) {
        canvas.drawOval(
          base.inflate(3 + 3 * pulse),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = (fx.skillReady ? const Color(0xFFF6C75A) : fx.color)
                .withValues(alpha: 0.35 + 0.45 * pulse),
        );
      }
      final top = StationFxLayout.bubble(r, at);
      if (fx.ready != ReadyKind.none) {
        _paintBubble(canvas, fx, top);
      } else if (fx.makes != null || fx.rate != null) {
        _paintSign(canvas, fx, top);
      }
      if (fx.queued > 0) _paintPips(canvas, fx, top);
      if (fx.taps > 0 || fx.moted) _paintTaps(canvas, fx, base);
      if (fx.mote) {
        _paintMote(
          canvas,
          StationFxLayout.mote(r, at, time),
          light: fx.moteLight,
        );
      }
      if (fx.star != null) _paintStar(canvas, fx.star!, at);
      if (fx.chip) continue;
      if (fx.badge) _paintBadge(canvas, fx, StationFxLayout.badge(r, at));
      if (!scene.hands) continue;
      if (fx.best && fx.badge) {
        _paintHand(canvas, StationFxLayout.badge(r, at) + const Offset(6, 12));
      } else if (fx.point) {
        _paintHand(canvas, Offset(at.dx + 8, r.center.dy + 10));
      }
    }
  }

  void _paintWork(
    Canvas canvas,
    WorldSprite ws,
    StationFx fx,
    Offset at,
    Rect r,
  ) {
    final t = reducedMotion ? time * 0.3 : time;
    final dot = Paint();
    switch (fx.kind) {
      case StationFxKind.well:
        // Moonlight rising from the water in a slow swirl.
        for (var i = 0; i < 5; i++) {
          final k = ((t * 0.7 + i / 5) % 1);
          final a = t * 2 + i * 1.3;
          final p = Offset(
            at.dx + math.cos(a) * r.width * 0.12,
            at.dy - r.height * (0.25 + 0.5 * k),
          );
          dot.color = const Color(0xFFB8F0FF).withValues(alpha: 1 - k);
          canvas.drawCircle(p, 2.5 + 2 * (1 - k), dot);
        }
        if (fx.turning == null) {
          // A crank turning at the well's side.
          final c = Offset(at.dx + r.width * 0.3, at.dy - r.height * 0.35);
          final a = t * 4;
          final paint = Paint()
            ..color = const Color(0xFFE8D2A0)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round;
          canvas.drawCircle(c, 5, paint);
          canvas.drawLine(
            c,
            c + Offset(math.cos(a), math.sin(a) * 0.6) * 12,
            paint,
          );
        }
      case StationFxKind.loom:
        final from = fx.from;
        if (from != null && !fx.keeper) {
          // A thread of moonlight from the well with motes running down it.
          final a = camera.toScreen(WorldPoint(from.x, from.z, 0.6));
          final b = Offset(at.dx, at.dy - r.height * 0.4);
          final mid = Offset((a.dx + b.dx) / 2, math.min(a.dy, b.dy) - 40);
          final path = Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = const Color(0x88B8F0FF),
          );
          for (var i = 0; i < 4; i++) {
            final k = (t * 0.8 + i / 4) % 1;
            final u = 1 - k;
            final p = Offset(
              u * u * a.dx + 2 * u * k * mid.dx + k * k * b.dx,
              u * u * a.dy + 2 * u * k * mid.dy + k * k * b.dy,
            );
            dot.color = const Color(0xFFDFF7FF);
            canvas.drawCircle(p, 2.4, dot);
          }
        }
        if (fx.turning == null) {
          // A spinning wheel with spokes.
          final c = Offset(at.dx - r.width * 0.2, at.dy - r.height * 0.3);
          final rad = math.max(8.0, r.width * 0.09);
          final paint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = fx.color;
          canvas.drawCircle(c, rad, paint);
          for (var i = 0; i < 6; i++) {
            final a = t * 5 + i * math.pi / 3;
            canvas.drawLine(
              c,
              c + Offset(math.cos(a), math.sin(a)) * rad,
              paint,
            );
          }
        }
        // Thread curling off the wheel in the loom's colour.
        for (var i = 0; i < 3; i++) {
          final k = (t * 1.2 + i / 3) % 1;
          dot.color = fx.color.withValues(alpha: 1 - k);
          canvas.drawCircle(
            Offset(
              at.dx + math.sin(t * 3 + i) * r.width * 0.15,
              at.dy - r.height * (0.45 + 0.35 * k),
            ),
            2 + 2 * (1 - k),
            dot,
          );
        }
      case StationFxKind.post:
        // The carriers take the letters out (1.8).
        break;
      case StationFxKind.venue:
        // Its show is in the picture.
        break;
    }
  }

  /// Scaffolding over a building in the first part of its tier-up show,
  /// fading as the new look arrives.
  void _paintScaffold(Canvas canvas, Rect r, Offset at, double k) {
    final f = bank.frame('prop_scaffold');
    if (f == null) return;
    final s = r.width * 1.05 / f.info.width;
    final topLeft = at - f.anchor * s;
    final dst = Rect.fromLTWH(
      topLeft.dx,
      topLeft.dy,
      f.info.width * s,
      f.info.height * s,
    );
    final a = k < 0.6 ? 1.0 : 1 - (k - 0.6) / 0.3;
    canvas.drawImageRect(
      f.color.page,
      f.color.rect,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, a.clamp(0.0, 1.0)),
    );
  }

  /// The bucket gauge beside the well: how much moonlight it holds.
  void _paintGauge(Canvas canvas, StationFx fx, Offset bottom, Rect r) {
    final h = math.max(26.0, r.height * 0.35);
    final box = Rect.fromLTWH(bottom.dx - 4, bottom.dy - h, 8, h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()..color = const Color(0xCC2F2468),
    );
    final fill = Rect.fromLTRB(
      box.left + 1.5,
      box.bottom - (h - 3) * fx.fill - 1.5,
      box.right - 1.5,
      box.bottom - 1.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(fill, const Radius.circular(3)),
      Paint()..color = const Color(0xFF8FD8FF),
    );
  }

  void _paintBubble(Canvas canvas, StationFx fx, Offset c) {
    final since = fx.readyAt == null ? 1.0 : time - fx.readyAt!;
    // A 200 ms squash-and-stretch pop, then a gentle bob.
    var scale = 1.0;
    var dy = 0.0;
    if (!reducedMotion) {
      if (since < 0.2) {
        scale = 0.6 + 0.5 * math.sin(since / 0.2 * math.pi / 2);
      }
      dy = math.sin(time * 3) * 3;
    }
    final ready = fx.ready == ReadyKind.ready;
    final fill = ready ? const Color(0xF2FFF6E0) : const Color(0xE6524E73);
    final ink = ready ? const Color(0xFF3A2A12) : const Color(0xFFE4DCFF);
    canvas.save();
    canvas.translate(c.dx, c.dy + dy);
    canvas.scale(scale);
    if (ready) {
      final icon = _icon(fx.icon, 20, ink);
      final box = Rect.fromCenter(center: Offset.zero, width: 34, height: 34);
      canvas.drawCircle(
        Offset.zero,
        19,
        Paint()..color = fx.color.withValues(alpha: 0.9),
      );
      canvas.drawCircle(Offset.zero, 16, Paint()..color = fill);
      canvas.drawPath(
        Path()
          ..moveTo(-5, 15)
          ..lineTo(0, 24)
          ..lineTo(5, 15),
        Paint()..color = fill,
      );
      final makes = fx.makes == null ? null : bank.frame(fx.makes!);
      if (makes != null) {
        _picture(canvas, makes, box.center, 27);
      } else {
        icon.paint(
          canvas,
          Offset(
            box.center.dx - icon.width / 2,
            box.center.dy - icon.height / 2,
          ),
        );
      }
    } else {
      final label = _text(
        'need-${fx.need}',
        () => TextSpan(
          text: tr(fx.need ?? ''),
          style: const TextStyle(
            fontFamily: 'Baloo2',
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            fontVariations: [FontVariation.weight(700)],
            color: Color(0xFFE4DCFF),
          ),
        ),
      );
      final w = label.width + 18, h = label.height + 8;
      final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(h / 2)),
        Paint()..color = fill,
      );
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
    }
    canvas.restore();
  }

  /// [f] drawn [size] px across, centred on [c].
  void _picture(Canvas canvas, SpriteFrame f, Offset c, double size) {
    final k = size / math.max(f.info.width, f.info.height);
    canvas.drawImageRect(
      f.color.page,
      f.color.rect,
      Rect.fromCenter(
        center: c,
        width: f.info.width * k,
        height: f.info.height * k,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// A busy or keeper-run station's sign: what it makes. Quieter than the
  /// bubble that asks for a tap.
  void _paintSign(Canvas canvas, StationFx fx, Offset c) {
    final f = fx.makes == null ? null : bank.frame(fx.makes!);
    if (f == null && (fx.makes != null || fx.rate == null)) return;
    final rate = fx.rate == null ? null : _label(fx.rate!, 14);
    final w = rate == null
        ? 28.0
        : f == null
        ? rate.width + 20
        : 28.0 + rate.width + 6;
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w, height: 28),
      const Radius.circular(14),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xE63F3089));
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = fx.color.withValues(alpha: 0.75),
    );
    if (f == null) {
      rate!.paint(canvas, c - Offset(rate.width / 2, rate.height / 2));
      return;
    }
    final left = box.left + 14;
    _picture(canvas, f, Offset(left, c.dy), 19);
    rate?.paint(canvas, Offset(left + 13, c.dy - rate.height / 2));
  }

  /// A short number on the map; the cache is emptied when it grows, as the
  /// numbers keep changing.
  static TextPainter _label(
    String text,
    double size, [
    Color color = const Color(0xFFF4F1FF),
  ]) {
    if (_textCache.length > 400) _textCache.clear();
    return _text(
      'l$text-$size-${color.toARGB32()}',
      () => TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Baloo2',
          fontSize: size,
          fontWeight: FontWeight.w800,
          fontVariations: const [FontVariation.weight(800)],
          color: color,
          height: 1,
        ),
      ),
    );
  }

  void _paintPips(Canvas canvas, StationFx fx, Offset c) {
    final n = fx.queued.clamp(0, 3);
    final y = c.dy - 30;
    for (var i = 0; i < n; i++) {
      final p = Offset(c.dx + (i - (n - 1) / 2) * 12, y);
      canvas.drawCircle(p, 5, Paint()..color = const Color(0xFF17143E));
      canvas.drawCircle(p, 3.5, Paint()..color = fx.color);
    }
  }

  /// The taps at work: a dot each along the building's front rim. All
  /// five burn while a caught mote does.
  void _paintTaps(Canvas canvas, StationFx fx, Rect base) {
    final rim = base.inflate(9);
    for (var i = 0; i < 5; i++) {
      final a = math.pi * (0.78 - 0.14 * i);
      final p =
          rim.center +
          Offset(math.cos(a) * rim.width / 2, math.sin(a) * rim.height / 2);
      final on = fx.moted || i < fx.taps;
      canvas
        ..drawCircle(p, on ? 6 : 4.5, Paint()..color = const Color(0x99100C2C))
        ..drawCircle(
          p,
          on ? 4.5 : 3,
          Paint()
            ..color = !on
                ? const Color(0x88E4DCFF)
                : fx.moted
                ? const Color(0xFFB79CFF)
                : const Color(0xFFFFC94D),
        );
    }
  }

  /// A dream mote: a small moonlit bubble with a star in it.
  void _paintMote(Canvas canvas, Offset c, {bool light = false}) {
    final k = reducedMotion ? 0.7 : 0.7 + 0.3 * math.sin(time * 3);
    canvas
      ..drawCircle(
        c,
        34,
        Paint()
          ..shader = ui.Gradient.radial(c, 34, [
            light
                ? Color.fromRGBO(255, 214, 110, 0.8 * k)
                : Color.fromRGBO(199, 170, 255, 0.75 * k),
            light ? const Color(0x00FFD66E) : const Color(0x00C7AAFF),
          ]),
      )
      ..drawCircle(
        c,
        16,
        Paint()
          ..shader = ui.Gradient.radial(
            c - const Offset(5, 6),
            22,
            light
                ? const [
                    Color(0xFFFFFFFF),
                    Color(0xFFFFE9A8),
                    Color(0xFFF2A93B),
                  ]
                : const [
                    Color(0xFFFFFFFF),
                    Color(0xFFE2D2FF),
                    Color(0xFF9A7BF0),
                  ],
            const [0, 0.4, 1],
          ),
      )
      ..drawCircle(
        c,
        16,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFFF4D6),
      );
    final star = _icon(
      Icons.star_rounded.codePoint,
      20,
      const Color(0xFFFFC94D),
    );
    star.paint(canvas, c - Offset(star.width / 2, star.height / 2));
    if (reducedMotion) return;
    for (var i = 0; i < 4; i++) {
      final a = time * 1.6 + i * math.pi / 2;
      canvas.drawCircle(
        c + Offset(math.cos(a) * 25, math.sin(a) * 11),
        2.2,
        Paint()..color = const Color(0xFFFFE9A8),
      );
    }
  }

  /// A soft light on the ground around the best buy.
  void _paintBestGlow(Canvas canvas, Rect r, Offset at) {
    final rx = math.max(26.0, StationFxLayout.half(r, at) * 1.25);
    final k = reducedMotion ? 0.8 : 0.75 + 0.25 * math.sin(time * 2.2);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(1, 0.5)
      ..drawCircle(
        Offset.zero,
        rx,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            rx,
            [
              Color.fromRGBO(255, 211, 106, 0.55 * k),
              Color.fromRGBO(255, 211, 106, 0.28 * k),
              const Color(0x00FFD36A),
            ],
            const [0, 0.6, 1],
          ),
      )
      ..restore();
  }

  /// A thin bar at a building's foot: how far to its next doubling (2.0).
  void _paintStar(Canvas canvas, double share, Offset at) {
    if (camera.zoom < 0.7) return;
    final w = 40 * camera.zoom;
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: at + const Offset(0, 5), width: w, height: 5),
      const Radius.circular(2.5),
    );
    canvas
      ..drawRRect(box.inflate(1), Paint()..color = const Color(0x99100C2C))
      ..save()
      ..clipRRect(box)
      ..drawRect(
        Rect.fromLTWH(box.left, box.top, w * share, box.height),
        Paint()..color = const Color(0xFFFFC94D),
      )
      ..restore();
  }

  /// The upgrade badge (1.9): a small lantern-gold disc with an ink
  /// chevron, at the building's corner.
  void _paintBadge(Canvas canvas, StationFx fx, Offset at) {
    final d = StationFxLayout.badgeSize(camera.zoom, dot: fx.dot);
    final bob = fx.best && !reducedMotion ? 2.5 * math.sin(time * 3.2) : 0.0;
    final c = at + Offset(0, bob);
    final rad = d / 2;
    canvas
      ..drawCircle(
        c + const Offset(0, 1),
        rad + 1,
        Paint()..color = const Color(0x55100C2C),
      )
      ..drawCircle(c, rad, Paint()..color = const Color(0xFFFFC94D));
    if (d >= StationFxLayout.badgeFar) {
      final w = d * 0.24;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - w, c.dy + w * 0.55)
          ..lineTo(c.dx, c.dy - w * 0.55)
          ..lineTo(c.dx + w, c.dy + w * 0.55),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = d * 0.13
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF2A1F4E),
      );
    }
    final gain = fx.gain;
    if (!fx.best || gain == null || !scene.hands) return;
    // What it brings, while the player is new.
    final text = _label(gain, 15, const Color(0xFF3A2A12));
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c - const Offset(0, 25),
        width: text.width + 16,
        height: 24,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xFFFFE9A8));
    text.paint(canvas, box.center - Offset(text.width / 2, text.height / 2));
  }

  /// A hand tapping at [tip]: "this one".
  void _paintHand(Canvas canvas, Offset tip) {
    final dy = reducedMotion ? 0.0 : 5 * math.sin(time * 6);
    final edge = _icon(
      Icons.touch_app_rounded.codePoint,
      36,
      const Color(0xFF2A1F4E),
    );
    final hand = _icon(
      Icons.touch_app_rounded.codePoint,
      32,
      const Color(0xFFFFFFFF),
    );
    final at = tip + Offset(0, dy + 12);
    edge.paint(canvas, at - Offset(edge.width / 2, edge.height / 2));
    hand.paint(canvas, at - Offset(hand.width / 2, hand.height / 2));
  }

  static final _stars = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 70; i++)
        (r.nextDouble(), r.nextDouble(), 0.3 + r.nextDouble() * 0.7),
    ];
  }();

  void _paintSky(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF1B1840), Color(0xFF4B3A8C), Color(0xFF8A5C9C)],
          const [0, 0.5, 1],
        ),
    );
    // A slow-parallax starfield, seen past the island's rim.
    final c = camera.toScreen(const WorldPoint(0, 0));
    final p = Paint();
    for (final (x, y, b) in _stars) {
      final sx = (x * size.width * 1.6 + c.dx * 0.15) % size.width;
      final sy = (y * size.height * 1.6 + c.dy * 0.15) % size.height;
      final tw = 0.6 + 0.4 * math.sin(time * (0.8 + b) + x * 40);
      p.color = Color.fromRGBO(230, 226, 255, 0.55 * b * tw);
      canvas.drawCircle(Offset(sx, sy), 0.6 + b, p);
    }
  }

  void _paintMeadow(Canvas canvas) {
    final r = scene.groundRadius;
    final c = camera.toScreen(const WorldPoint(0, 0));
    final rx = camera.ppu * r;
    // The circle x² + z² = r² projects to an ellipse 2r·ppu by r·ppu.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(1, 0.5);
    // The island's dark underside, a little lower…
    canvas.drawCircle(
      Offset(0, camera.ppu * 1.4),
      rx * 1.005,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(0, camera.ppu * 1.4),
          rx * 1.005,
          const [Color(0xFF0B0A24), Color(0xFF0B0A24), Color(0x000B0A24)],
          const [0, 0.97, 1],
        ),
    );
    // …then the meadow at dusk, moss teal, darkening towards the rim.
    canvas.drawCircle(
      Offset.zero,
      rx,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          rx,
          const [
            Color(0xFF468884),
            Color(0xFF3E7A7A),
            Color(0xFF315F6C),
            Color(0xFF24495A),
            Color(0x0024495A),
          ],
          const [0, 0.35, 0.75, 0.97, 1],
        ),
    );
    _paintMeadowLife(canvas);
    canvas.restore();
  }

  /// The meadow is not one flat blue (1.8): soft patches of moss, lavender
  /// and moonlight, and wildflowers between them. All in ground space, so
  /// it lies flat; nothing here is allocated per frame.
  void _paintMeadowLife(Canvas canvas) {
    final view = canvas.getLocalClipBounds();
    final ppu = camera.ppu;
    for (final p in _MeadowLife.patches) {
      final c = _flat(p.at) * ppu;
      final r = p.radius * ppu;
      if (!view.overlaps(Rect.fromCircle(center: c, radius: r))) continue;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(r);
      canvas.drawCircle(Offset.zero, 1, p.paint);
      canvas.restore();
    }
    for (final (i, points) in _MeadowLife.flowers.indexed) {
      final shown = <Offset>[];
      for (final p in points) {
        final at = p * ppu;
        if (view.contains(at)) shown.add(at);
      }
      if (shown.isEmpty) continue;
      canvas.drawPoints(
        ui.PointMode.points,
        shown,
        _MeadowLife.flowerPaint
          ..strokeWidth = ppu * _MeadowLife.sizes[i]
          ..color = _MeadowLife.colors[i],
      );
    }
  }

  /// A ground point one unit big, before the picture is flattened.
  static Offset _flat(WorldPoint p) =>
      Offset((p.x - p.z) * math.sqrt1_2, (p.x + p.z) * math.sqrt1_2);

  void _paintFireflies(Canvas canvas, _Batch batch) {
    final dot = GlowDot.shared;
    final cap = reducedMotion ? budget.fireflyCap ~/ 2 : budget.fireflyCap;
    final t = reducedMotion ? time * 0.3 : time;
    final size = camera.ppu * 0.16;
    for (final (p, b) in fireflies.at(t, cap)) {
      final at = camera.toScreen(p);
      final k = size / 64;
      batch.add(
        canvas,
        dot.image,
        dot.src,
        RSTransform(k, 0, at.dx - 32 * k, at.dy - 32 * k),
        Color.fromRGBO(255, 236, 150, 0.25 + 0.75 * b),
        blend: BlendMode.plus,
      );
    }
  }

  void _paintParticles(Canvas canvas, _Batch batch) {
    final dot = GlowDot.shared;
    final z = camera.zoom;
    for (final p in particles.particles) {
      final at = camera.toScreen(p.anchor) + p.pos * z;
      final life = 1 - p.age / p.life;
      final k = p.size * z / 64 * (0.6 + 0.4 * life);
      batch.add(
        canvas,
        dot.image,
        dot.src,
        RSTransform(k, 0, at.dx - 32 * k, at.dy - 32 * k),
        p.color.withValues(alpha: life.clamp(0, 1)),
        blend: BlendMode.plus,
      );
    }
  }

  void _paintMist(Canvas canvas, MistZone m, Rect view) {
    if (m.opacity <= 0) return;
    final c =
        camera.toScreen(m.centre) - Offset(0, camera.ppu * m.radius * 0.25);
    final rx = camera.ppu * m.radius * 1.05;
    final ry = camera.ppu * m.radius * 0.8;
    final bounds = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    if (!bounds.overlaps(view)) return;
    canvas.saveLayer(bounds, Paint());
    // A dusky base so silhouettes melt into the night.
    canvas.drawRect(
      bounds,
      Paint()
        ..color = const Color(0xFF2A2660).withValues(alpha: 0.55 * m.opacity),
    );
    final tile = mistTile;
    if (tile != null && budget.mistTexture) {
      final drift = reducedMotion ? 0.0 : time * 8;
      final scale = camera.zoom * 1.1;
      canvas.drawRect(
        bounds,
        Paint()
          ..color = Color.fromRGBO(255, 255, 255, 0.65 * m.opacity)
          ..filterQuality = FilterQuality.low
          ..shader = ImageShader(
            tile,
            TileMode.repeated,
            TileMode.repeated,
            (Matrix4Ish.translateScale(
              c.dx + drift,
              c.dy + drift * 0.3,
              scale,
            )),
          ),
      );
      // A second, slower layer the other way gives depth.
      canvas.drawRect(
        bounds,
        Paint()
          ..color = Color.fromRGBO(255, 255, 255, 0.35 * m.opacity)
          ..filterQuality = FilterQuality.low
          ..shader = ImageShader(
            tile,
            TileMode.repeated,
            TileMode.repeated,
            (Matrix4Ish.translateScale(
              c.dx - drift * 0.6 + 200,
              c.dy + 90,
              scale * 1.7,
            )),
          ),
      );
    } else {
      for (var i = 0; i < 4; i++) {
        final a = time * 0.15 + i * 1.7;
        canvas.drawCircle(
          c + Offset(math.cos(a) * rx * 0.3, math.sin(a) * ry * 0.25),
          rx * 0.45,
          Paint()
            ..color = const Color(0xFF8A86C8)
                .withValues(alpha: 0.3 * m.opacity),
        );
      }
    }
    // Soft edge: fade the layer out towards the oval's rim.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(1, ry / rx);
    canvas.drawCircle(
      Offset.zero,
      rx,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.radial(
          Offset.zero,
          rx,
          const [Color(0xFFFFFFFF), Color(0xEEFFFFFF), Color(0x00FFFFFF)],
          const [0, 0.55, 1],
        ),
    );
    canvas.restore();
    // Outside the circle dstIn did nothing: clear the corners.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(bounds)
        ..addOval(bounds),
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
  }

  void _paintMistLabel(Canvas canvas, MistZone m) {
    if (m.opacity <= 0.05) return;
    final (title, hint) = _labelCache.putIfAbsent(
      '${m.id}|${m.title}|${m.hint}',
      () => (
        TextPainter(
          text: TextSpan(
            text: tr(m.title),
            style: const TextStyle(
              fontFamily: 'Baloo2',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF4F1FF),
              fontVariations: [FontVariation.weight(700)],
              shadows: [Shadow(color: Color(0xCC0E0C2A), blurRadius: 6)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
        TextPainter(
          text: TextSpan(
            text: tr(m.hint),
            style: const TextStyle(
              fontFamily: 'Baloo2',
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: Color(0xE6E4DCFF),
              shadows: [Shadow(color: Color(0xCC0E0C2A), blurRadius: 6)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      ),
    );
    final c = camera.toScreen(m.centre) + Offset(0, camera.ppu * 0.62);
    final w = math.max(title.width, hint.width) + 28;
    final h = title.height + hint.height + 12;
    final box = Rect.fromCenter(center: c, width: w, height: h);
    // Not behind the counters at the top.
    if (box.top < 110) return;
    final a = m.opacity.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(14)),
      Paint()..color = const Color(0xFF2F2468).withValues(alpha: 0.78 * a),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFF6C75A).withValues(alpha: 0.55 * a),
    );
    title.paint(canvas, Offset(c.dx - title.width / 2, box.top + 5));
    hint.paint(
      canvas,
      Offset(c.dx - hint.width / 2, box.top + 5 + title.height),
    );
  }

  @override
  bool shouldRepaint(WorldPainter old) => true;
}

/// Small helpers for the column-major 4×4 matrices shaders take.
abstract final class Matrix4Ish {
  static Float64List translateScale(double tx, double ty, double s) =>
      Float64List.fromList([
        s, 0, 0, 0, //
        0, s, 0, 0,
        0, 0, 1, 0,
        tx, ty, 0, 1,
      ]);
}
