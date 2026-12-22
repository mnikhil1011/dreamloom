import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'frame_budget.dart';
import 'sprite_atlas.dart';
import 'sprite_bank.dart';
import 'world_camera.dart';
import 'world_effects.dart';
import 'world_scene.dart';

/// The colour locked districts are drawn in under the mist.
const silhouetteColor = Color(0xFF2A2458);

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
      final s = camera.spriteScale(f.info.ppu);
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
    final all = depthSorted([...scene.sprites, ...walkers]);
    final front = <WorldSprite>[];
    final glowing = <(SpriteFrame, Offset, double, bool, double)>[];
    for (final ws in all) {
      if (ws.overMist) {
        front.add(ws);
        continue;
      }
      _drawOne(canvas, batch, ws, view, st, glowing);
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
    final at = camera.toScreen(
      ws.bob == 0 ? p : WorldPoint(p.x, p.z, p.y + ws.bobAt(time)),
    );
    if (!f.screenRect(at, s).overlaps(view)) {
      st.culled++;
      return;
    }
    st.sprites++;
    final (sx, sy) = reducedMotion ? (1.0, 1.0) : ws.squashScale(time);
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
          const [Color(0xFF0E0C2A), Color(0xFF1B1846), Color(0xFF120F34)],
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
    // …then the moonlit meadow, matching the district discs' colour and
    // darkening towards the rim.
    canvas.drawCircle(
      Offset.zero,
      rx,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          rx,
          const [
            Color(0xFF3F74A0),
            Color(0xFF3A6B96),
            Color(0xFF2B5079),
            Color(0xFF1E3A5E),
            Color(0x001E3A5E),
          ],
          const [0, 0.35, 0.75, 0.97, 1],
        ),
    );
    canvas.restore();
  }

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
            text: m.title,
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
            text: m.hint,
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
    final a = m.opacity.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(14)),
      Paint()..color = const Color(0xFF1B1842).withValues(alpha: 0.72 * a),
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
