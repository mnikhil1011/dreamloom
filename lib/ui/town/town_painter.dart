import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/model/game_state.dart';
import 'sprites.g.dart';
import 'town_fx.dart';
import 'town_world.dart';

/// The sprite sheet, loaded once.
abstract final class TownAtlas {
  static ui.Image? image;
  static Future<ui.Image>? _loading;

  static Future<ui.Image> load() => _loading ??= () async {
    final data = await rootBundle.load('assets/sprites/town.png');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return image = frame.image;
  }();
}

/// Everything the painter needs to know about the game, read once per
/// build so painting never touches providers.
class TownSnapshot {
  const TownSnapshot({
    required this.game,
    required this.boosted,
    required this.aurora,
    required this.litFraction,
    required this.affordableNext,
    required this.fx,
  });

  final GameState game;
  final bool boosted;
  final bool aurora;

  /// Share of cottage windows lit, 0 to 1.
  final double litFraction;

  /// The next plot can be bought right now.
  final bool affordableNext;
  final List<TownFx> fx;
}

const _outline = Color(0xFF1A1433);
const _gold = Color(0xFFF6C75A);
const _glow = Color(0xFFFFE7A3);
const _ground = Color(0xFF223058);

/// Paints the living town: sky, hills, tiles, workshops, townsfolk and
/// effects, all in art pixels scaled to whole physical pixels.
class TownPainter extends CustomPainter {
  TownPainter({
    required this.snapshot,
    required this.clock,
    required this.atlas,
    required this.dpr,
  }) : super(repaint: clock);

  final TownSnapshot snapshot;
  final ValueListenable<double> clock;
  final ui.Image? atlas;
  final double dpr;

  final Paint _px = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  GameState get g => snapshot.game;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final cam = TownWorld.camera(size, dpr);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _sky(canvas, size, t);
    canvas.scale(cam.scale);
    canvas.translate(-cam.left, -cam.top);
    final view = Rect.fromLTWH(cam.left, cam.top, cam.viewW, cam.viewH);
    _hills(canvas, view);
    final img = atlas;
    if (img != null) {
      _groundTiles(canvas, img, view);
      _objects(canvas, img, t);
    }
    _effects(canvas, t, view);
    canvas.restore();
  }

  // --------------------------------------------------------------- sky
  static final List<Offset> _stars = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 60; i++) Offset(r.nextDouble(), r.nextDouble()),
    ];
  }();

  void _sky(Canvas canvas, Size size, double t) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.skyTop, Palette.skyBottom],
        ).createShader(Offset.zero & size),
    );
    final cam = TownWorld.camera(size, dpr);
    final s = cam.scale;
    // Sky height on screen: down to the hills.
    final skyH = ((-84 - cam.top) * s).clamp(0.0, size.height);
    if (skyH <= 0) return;
    if (snapshot.aurora) {
      for (var band = 0; band < 3; band++) {
        final p = Paint()..color = Palette.aurora[band].withValues(alpha: 0.32);
        for (var x = 0.0; x < size.width; x += s * 2) {
          final y =
              skyH * (0.25 + band * 0.12) +
              math.sin(x / 50 + t * 0.4 + band) * skyH * 0.08;
          canvas.drawRect(
            Rect.fromLTWH(_snap(x, s), _snap(y, s), s * 2, s * 3),
            p,
          );
        }
      }
    }
    final star = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final p = _stars[i];
      final y = p.dy * skyH;
      final tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * 1.3 + i * 1.7));
      star.color = _glow.withValues(alpha: tw * 0.9);
      final big = i % 9 == 0;
      canvas.drawRect(
        Rect.fromLTWH(
          _snap(p.dx * size.width, s),
          _snap(y, s),
          s * (big ? 2 : 1),
          s * (big ? 2 : 1),
        ),
        star,
      );
    }
    // Pixel clouds drifting slowly across.
    final cloud = Paint()
      ..color = const Color(0xFF3A3478).withValues(alpha: 0.7);
    final cloudLit = Paint()
      ..color = const Color(0xFF4A4490).withValues(alpha: 0.7);
    for (var k = 0; k < 3; k++) {
      final w = (18 + k * 7) * s;
      final x =
          ((t * (2 + k) * s + k * size.width * 0.4) % (size.width + w * 2)) - w;
      final y = _snap(skyH * (0.2 + k * 0.22), s);
      final cx = _snap(x, s);
      canvas.drawRect(Rect.fromLTWH(cx, y, w, 3 * s), cloud);
      canvas.drawRect(
        Rect.fromLTWH(cx + w * 0.2, y - 2 * s, w * 0.5, 2 * s),
        cloud,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx + w * 0.25, y - 2 * s, w * 0.3, s),
        cloudLit,
      );
    }
    // Now and then a shooting star.
    final shot = (t % 9) / 9;
    if (shot < 0.08) {
      final a = shot / 0.08;
      final sx = size.width * (0.15 + 0.5 * ((t ~/ 9) * 0.37 % 1)) + a * 60 * s;
      final sy = skyH * 0.15 + a * 18 * s;
      for (var k = 0; k < 6; k++) {
        star.color = _glow.withValues(alpha: (1 - k / 6) * (1 - a));
        canvas.drawRect(
          Rect.fromLTWH(
            _snap(sx - k * 3 * s, s),
            _snap(sy - k * s, s),
            s * (k == 0 ? 2 : 1),
            s,
          ),
          star,
        );
      }
    }

    // A pixel crescent moon with a soft halo, brighter when boosted.
    const mr = 7.0;
    final mx = _snap(size.width * 0.84, s);
    final my = _snap(math.min(skyH * 0.45, 18 * s), s);
    final sky = Color.lerp(
      Palette.skyTop,
      Palette.skyBottom,
      (my / size.height).clamp(0.0, 1.0),
    )!;
    for (final (k, a) in [(2.2, 0.07), (1.6, 0.10)]) {
      final halo = Color.lerp(sky, _glow, snapshot.boosted ? a * 2 : a)!;
      _disc(canvas, mx, my, mr * k, s, Paint()..color = halo);
    }
    _disc(canvas, mx, my, mr, s, Paint()..color = _gold);
    final halo = Color.lerp(sky, _glow, snapshot.boosted ? 0.2 : 0.1)!;
    _disc(canvas, mx + 3 * s, my - 2 * s, mr * 0.82, s, Paint()..color = halo);
  }

  /// A filled circle made of whole art pixels.
  static void _disc(
    Canvas c,
    double cx,
    double cy,
    double r,
    double s,
    Paint p,
  ) {
    final n = r.ceil();
    for (var j = -n; j <= n; j++) {
      final w = math.sqrt(math.max(0, r * r - j * j)).floor();
      if (w <= 0) continue;
      c.drawRect(Rect.fromLTWH(cx - w * s, cy + j * s, w * 2 * s, s), p);
    }
  }

  static double _snap(double v, double s) => (v / s).floorToDouble() * s;

  // ------------------------------------------------------------- hills
  void _hills(Canvas canvas, Rect view) {
    canvas.drawRect(
      Rect.fromLTRB(view.left, -80, view.right + 1, view.bottom + 1),
      Paint()..color = _ground,
    );
    final far = Paint()..color = const Color(0xFF1B1846);
    final near = Paint()..color = const Color(0xFF202A57);
    final light = Paint()..color = _glow;
    for (var x = view.left.floorToDouble(); x < view.right; x++) {
      final h1 = 10 + 6 * math.sin(x / 23) + 4 * math.sin(x / 9 + 1);
      canvas.drawRect(Rect.fromLTRB(x, -84 - h1, x + 1, -66), far);
      final h2 = 5 + 4 * math.sin(x / 17 + 2) + 2 * math.sin(x / 6);
      canvas.drawRect(Rect.fromLTRB(x, -76 - h2, x + 1, -64), near);
      // Far-off windows on the hills.
      final xi = x.toInt();
      if (xi % 37 == 0) {
        canvas.drawRect(Rect.fromLTWH(x, -80 - h1 * 0.4, 1, 1), light);
      }
    }
  }

  // ------------------------------------------------------------ ground
  void _groundTiles(Canvas canvas, ui.Image img, Rect view) {
    final transforms = <RSTransform>[];
    final rects = <Rect>[];
    for (var c = -9; c <= 15; c++) {
      for (var r = -9; r <= 15; r++) {
        if (c + r < -3) continue;
        final p = TownWorld.tileCenter(c, r);
        if (p.dx < view.left - 20 ||
            p.dx > view.right + 20 ||
            p.dy < view.top - 12 ||
            p.dy > view.bottom + 12) {
          continue;
        }
        final String name;
        if (TownWorld.isPlaza(c, r)) {
          name = 'plaza';
        } else if (TownWorld.isPath(c, r)) {
          name = (c + r).isEven ? 'path0' : 'path1';
        } else {
          name = 'grass${((c * 7 + r * 13) % 5) % 3}';
        }
        final s = townSprites[name]!;
        rects.add(_src(s));
        transforms.add(
          RSTransform.fromComponents(
            rotation: 0,
            scale: 1,
            anchorX: 0,
            anchorY: 0,
            translateX: p.dx - s[4],
            translateY: p.dy - s[5],
          ),
        );
      }
    }
    // Empty plots, under everything else.
    for (var i = 0; i < TownWorld.plots.length; i++) {
      if (g.looms[i].owned) continue;
      final p = TownWorld.plotCenter(i);
      final s = townSprites['plot']!;
      rects.add(_src(s));
      transforms.add(
        RSTransform.fromComponents(
          rotation: 0,
          scale: 1,
          anchorX: 0,
          anchorY: 0,
          translateX: p.dx - s[4],
          translateY: p.dy - s[5],
        ),
      );
    }
    canvas.drawAtlas(img, transforms, rects, null, null, null, _px);
  }

  static Rect _src(List<int> s) => Rect.fromLTWH(
    s[0].toDouble(),
    s[1].toDouble(),
    s[2].toDouble(),
    s[3].toDouble(),
  );

  // ----------------------------------------------------------- objects
  void _objects(Canvas canvas, ui.Image img, double t) {
    final items = <_Item>[];
    void sprite(
      String name,
      Offset at, {
      double reveal = 1,
      double dy = 0,
      void Function(Canvas)? after,
      double depth = 0,
    }) {
      items.add(
        _Item(at.dy + depth, (c) {
          _sprite(c, img, name, at, reveal: reveal, dy: dy);
          after?.call(c);
        }),
      );
    }

    // Cottages, trees and garden bits.
    for (var k = 0; k < TownWorld.houses.length; k++) {
      final h = TownWorld.houses[k].$1;
      final lit =
          ((k * 5) % TownWorld.houses.length) / TownWorld.houses.length <
          snapshot.litFraction;
      sprite('house${k % 4}_${lit ? 'on' : 'off'}', _at(h));
    }
    for (var k = 0; k < TownWorld.trees.length; k++) {
      final tr = TownWorld.trees[k];
      sprite(k % 3 == 2 ? 'pine' : 'tree${k % 2}', _at(tr));
    }
    for (var k = 0; k < TownWorld.gardens.length; k++) {
      final p = _at(TownWorld.gardens[k]);
      if (g.globalUpgrades > 0) {
        sprite('lamp', p + const Offset(0, -1));
        sprite('bush', p + const Offset(-8, 3));
      } else {
        sprite('bush', p + const Offset(0, 1));
      }
    }
    final wellFrame = (t * 3).floor() % 3;
    sprite('well$wellFrame', TownWorld.tileCenter(3, 3));

    // Workshops and everything at them.
    final next = TownWorld.nextPlot(g);
    for (var i = 0; i < TownWorld.plots.length; i++) {
      final l = g.looms[i];
      final p = TownWorld.plotCenter(i);
      if (!l.owned) {
        sprite(
          'sign',
          p + const Offset(5, 3),
          after: i == next && snapshot.affordableNext
              ? (c) => _arrow(c, p + const Offset(5, -16), t, _gold)
              : null,
        );
        continue;
      }
      final build = _fx(FxKind.build, i, t);
      final grow = _fx(FxKind.grow, i, t);
      final tier = TownWorld.tier(l.level);
      final reveal = build != null
          ? (build / 1.3).clamp(0.0, 1.0)
          : (grow != null ? (grow / 0.9).clamp(0.0, 1.0) : 1.0);
      final hop = _hop(i, t);
      final name = TownWorld.workshopSprite(i, l.level);
      if (grow != null && reveal < 1 && tier > 0) {
        // The old building stands until the new one has risen past it.
        sprite('shop${i}_t${tier - 1}', p, depth: -0.01);
      }
      final s = townSprites[name]!;
      final top = p.dy - s[5];
      sprite(
        name,
        p,
        reveal: reveal,
        dy: hop,
        after: (c) {
          if ((build != null && build < 1.5) || (grow != null && grow < 1)) {
            _sprite(c, img, 'scaffold', p + const Offset(0, 2));
          }
          if (reveal < 1) return;
          final working = l.hasHelper || l.running;
          if (!working) {
            _arrow(c, Offset(p.dx, top - 2), t, _glow);
          } else {
            _progressBar(c, Offset(p.dx, top - 2), i, t);
          }
        },
      );
      if (l.upgrades >= 1) sprite('lanterns', p + const Offset(-15, 4));
      if (l.upgrades >= 2) sprite('flowerbed', p + const Offset(11, 7));
      if (l.upgrades >= 3) sprite('banner', p + const Offset(15, -1));
      if (l.hasHelper && reveal >= 1) {
        final h = _fx(FxKind.helper, i, t);
        final drop = h == null ? 0.0 : -18 * (1 - (h / 0.45).clamp(0.0, 1.0));
        final f = (t * (l.running || l.hasHelper ? 4 : 1)).floor() % 2;
        sprite('helper${i}_$f', p + const Offset(-3, 9), dy: drop);
      }
    }

    // Dream carriers: off to the workshop for a dream, then to the well.
    final speed = snapshot.boosted ? 1.0 : 0.55;
    for (var i = 0; i < TownWorld.plots.length; i++) {
      final l = g.looms[i];
      final n = l.hasHelper ? TownWorld.carriers(l) : (l.owned ? 1 : 0);
      for (var k = 0; k < n; k++) {
        final loop = TownWorld.carrierLoop(i, k);
        final w = TownWorld.walk(
          loop.tiles,
          t,
          speed,
          (k * 0.37 + i * 0.13) % 1,
        );
        final frame = (t * 6 + k).floor() % 4;
        final name =
            'worker${i}_${w.front ? 'f' : 'b'}$frame${w.flip ? 'x' : ''}';
        final color = w.along < loop.atShop
            ? null
            : (w.along < loop.atWell ? Color(Balance.looms[i].color) : _glow);
        final pos = w.pos + Offset(((k * 5) % 7 - 3).toDouble(), 0);
        sprite(
          name,
          pos,
          after: color == null ? null : (c) => _orb(c, pos, t, color),
        );
      }
    }

    // Sleepwalkers wander the ring; sheep graze at the front.
    for (var k = 0; k < TownWorld.sleepwalkers(g); k++) {
      final w = TownWorld.walk(TownWorld.ring, t, 0.22, k / 5 + 0.05);
      final frame = (t * 3 + k).floor() % 4;
      sprite(
        'walker${k % 3}_${w.front ? 'f' : 'b'}$frame${w.flip ? 'x' : ''}',
        w.pos + const Offset(2, 2),
      );
    }
    for (var k = 0; k < 3; k++) {
      final base = TownWorld.tileCenter(6 + k, 5 - k * 2) + const Offset(4, 2);
      final sway = math.sin(t * 0.25 + k * 2);
      final frame = (t * 2 + k).floor() % 2;
      sprite(
        'sheep$frame${sway < 0 ? 'x' : ''}',
        base + Offset((sway * 8).roundToDouble(), 0),
      );
    }

    items.sort((a, b) => a.depth.compareTo(b.depth));
    for (final it in items) {
      it.draw(canvas);
    }
  }

  Offset _at(Tile t) => TownWorld.tileCenter(t.c, t.r);

  /// Draws a sprite with its anchor at [at], optionally revealed from the
  /// ground up (for the build animation).
  void _sprite(
    Canvas c,
    ui.Image img,
    String name,
    Offset at, {
    double reveal = 1,
    double dy = 0,
  }) {
    final s = townSprites[name]!;
    final x = (at.dx - s[4]).roundToDouble();
    final y = (at.dy - s[5] + dy).roundToDouble();
    final shown = (s[3] * reveal).roundToDouble();
    if (shown <= 0) return;
    final cut = s[3] - shown;
    c.drawImageRect(
      img,
      Rect.fromLTWH(s[0].toDouble(), s[1] + cut, s[2].toDouble(), shown),
      Rect.fromLTWH(x, y + cut, s[2].toDouble(), shown),
      _px,
    );
  }

  double? _fx(FxKind kind, int loom, double t) {
    for (final f in snapshot.fx) {
      if (f.kind == kind && f.loom == loom && f.aliveAt(t)) {
        return math.max(0, t - f.start);
      }
    }
    return null;
  }

  /// A little jump when a workshop levels up or is tapped.
  double _hop(int loom, double t) {
    for (final f in snapshot.fx) {
      if (f.loom != loom || !f.aliveAt(t)) continue;
      final age = t - f.start;
      final (len, height) = switch (f.kind) {
        FxKind.levelUp => (0.3, 3.0),
        FxKind.milestone => (0.45, 5.0),
        FxKind.tap => (0.2, 2.0),
        _ => (0.0, 0.0),
      };
      if (len > 0 && age >= 0 && age < len) {
        return -(height * math.sin(math.pi * age / len)).roundToDouble();
      }
    }
    return 0;
  }

  /// A bobbing arrow: "tap me" over idle workshops, "buy me" over plots.
  void _arrow(Canvas c, Offset at, double t, Color color) {
    final bob = (math.sin(t * 5) * 1.5).roundToDouble();
    final x = at.dx.roundToDouble();
    final y = at.dy.roundToDouble() - 6 + bob;
    final o = Paint()..color = _outline;
    final f = Paint()..color = color;
    const rows = [
      [-1, 3],
      [-1, 3],
      [-3, 7],
      [-2, 5],
      [-1, 3],
      [0, 1],
    ];
    for (var j = 0; j < rows.length; j++) {
      final r = rows[j];
      c.drawRect(Rect.fromLTWH(x + r[0] - 1, y + j - 1, r[1] + 2.0, 3), o);
    }
    for (var j = 0; j < rows.length; j++) {
      final r = rows[j];
      c.drawRect(
        Rect.fromLTWH(x + r[0].toDouble(), y + j, r[1].toDouble(), 1),
        f,
      );
    }
  }

  /// The cycle bar over a working loom. Very fast looms shimmer instead.
  void _progressBar(Canvas c, Offset at, int i, double t) {
    final x = at.dx.roundToDouble() - 7;
    final y = at.dy.roundToDouble() - 4;
    c.drawRect(Rect.fromLTWH(x - 1, y - 1, 16, 4), Paint()..color = _outline);
    c.drawRect(
      Rect.fromLTWH(x, y, 14, 2),
      Paint()..color = const Color(0xFF3A3470),
    );
    final cycle = TownWorld.progress(g, i);
    final fast = g.looms[i].level >= Balance.milestoneLevels[2];
    final fill = fast ? 1.0 : cycle;
    final color = Color(Balance.looms[i].color);
    c.drawRect(
      Rect.fromLTWH(x, y, (14 * fill).roundToDouble(), 2),
      Paint()..color = color,
    );
    if (fast) {
      final sx = x + ((t * 20) % 14).floorToDouble();
      c.drawRect(Rect.fromLTWH(sx, y, 2, 2), Paint()..color = Colors.white);
    }
  }

  /// A dream being carried, bobbing over the carrier's head.
  void _orb(Canvas c, Offset at, double t, Color color) {
    final x = at.dx.roundToDouble();
    final y = at.dy.roundToDouble() - 17 + (math.sin(t * 6) > 0 ? 0 : 1);
    c.drawRect(
      Rect.fromLTWH(x - 2, y - 1, 4, 4),
      Paint()..color = color.withValues(alpha: 0.35),
    );
    c.drawRect(Rect.fromLTWH(x - 1, y, 2, 2), Paint()..color = color);
    c.drawRect(Rect.fromLTWH(x - 1, y, 1, 1), Paint()..color = Colors.white);
  }

  // ----------------------------------------------------------- effects
  void _effects(Canvas canvas, double t, Rect view) {
    final p = Paint();
    // Dream puffs from working workshops' chimneys.
    for (var i = 0; i < TownWorld.plots.length; i++) {
      final l = g.looms[i];
      if (!l.owned || !(l.running || l.hasHelper)) continue;
      final base = TownWorld.plotCenter(i);
      final tier = TownWorld.tier(l.level);
      final from = base + Offset(tier >= 2 ? 10 : 7, tier >= 2 ? -36 : -27);
      final color = Color(Balance.looms[i].color);
      for (var k = 0; k < 3; k++) {
        final age = (t * 0.6 + k / 3 + i * 0.21) % 1.0;
        final pos = from + Offset(age * 6, -age * 14);
        p.color = color.withValues(alpha: (1 - age) * 0.7);
        final sz = 1.0 + (age * 3).floorToDouble();
        canvas.drawRect(
          Rect.fromLTWH(pos.dx.roundToDouble(), pos.dy.roundToDouble(), sz, sz),
          p,
        );
      }
    }

    // Dreams bubbling up from the sleeping cottages to the workshops.
    final owned = [
      for (var i = 0; i < TownWorld.plots.length; i++)
        if (g.looms[i].owned) i,
    ];
    if (owned.isNotEmpty) {
      for (var k = 0; k < TownWorld.houses.length; k++) {
        final age = (t * 0.22 + k * 0.29) % 1.0;
        final from = _at(TownWorld.houses[k].$1) + const Offset(0, -24);
        final to =
            TownWorld.plotCenter(owned[k % owned.length]) +
            const Offset(0, -30);
        final mid = Offset(
          (from.dx + to.dx) / 2,
          math.min(from.dy, to.dy) - 26,
        );
        final u = 1 - age;
        final pos = from * (u * u) + mid * (2 * u * age) + to * (age * age);
        final color = Color(Balance.looms[owned[k % owned.length]].color);
        p.color = color.withValues(alpha: math.sin(age * math.pi) * 0.85);
        canvas.drawRect(
          Rect.fromLTWH(pos.dx.roundToDouble(), pos.dy.roundToDouble(), 2, 2),
          p,
        );
        p.color = Colors.white.withValues(alpha: math.sin(age * math.pi) * 0.8);
        canvas.drawRect(
          Rect.fromLTWH(pos.dx.roundToDouble(), pos.dy.roundToDouble(), 1, 1),
          p,
        );
      }
    }

    // Fireflies drifting over the town.
    for (var k = 0; k < 14; k++) {
      final seed = k * 12.9898;
      final x =
          view.left +
          (((math.sin(seed) * 43758.5) % 1).abs() * view.width +
                  math.sin(t * 0.3 + k) * 12) %
              view.width;
      final y =
          -40 +
          ((math.cos(seed) * 9631.7) % 1).abs() * 90 +
          math.sin(t * 0.5 + k * 1.3) * 6;
      final a = 0.5 + 0.5 * math.sin(t * 2 + k);
      p.color = _glow.withValues(alpha: 0.25 + 0.6 * a);
      canvas.drawRect(
        Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), 1, 1),
        p,
      );
    }

    // Golden sparkles rising everywhere while boosted.
    if (snapshot.boosted) {
      for (var k = 0; k < 18; k++) {
        final age = (t * 0.35 + k / 18) % 1.0;
        final x = view.left + ((k * 0.618) % 1.0) * view.width;
        final y = view.bottom - age * view.height;
        p.color = _gold.withValues(alpha: math.sin(age * math.pi) * 0.9);
        canvas.drawRect(
          Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), 1, 2),
          p,
        );
      }
    }

    // Bursts for builds, milestones, hires and upgrades.
    for (final f in snapshot.fx) {
      if (!f.aliveAt(t)) continue;
      final age = t - f.start;
      final base = TownWorld.plotCenter(f.loom);
      final color = Color(Balance.looms[f.loom].color);
      switch (f.kind) {
        case FxKind.build:
          // Dust while it goes up, then a burst of confetti.
          if (age < 1.3) _dust(canvas, base, age);
          _burst(
            canvas,
            base + const Offset(0, -22),
            age - 1.25,
            30,
            color,
            f.loom,
          );
        case FxKind.grow:
          if (age < 0.9) _dust(canvas, base, age);
        case FxKind.milestone:
          _burst(canvas, base + const Offset(0, -26), age, 34, color, f.loom);
          _ring(canvas, base + const Offset(0, -14), age, _gold);
        case FxKind.levelUp:
          _burst(canvas, base + const Offset(0, -20), age, 8, color, f.loom);
        case FxKind.helper:
          _burst(
            canvas,
            base + const Offset(-3, 2),
            age - 0.4,
            14,
            _glow,
            f.loom,
          );
        case FxKind.upgrade:
          _burst(canvas, base + const Offset(0, -6), age, 18, _gold, f.loom);
          _ring(canvas, base, age, color);
        case FxKind.tap:
          _ring(canvas, base + const Offset(0, -12), age * 2.5, _glow);
      }
    }
  }

  void _burst(Canvas c, Offset at, double age, int n, Color color, int seed) {
    if (age < 0 || age > 1.2) return;
    final p = Paint();
    for (var k = 0; k < n; k++) {
      final a = (k / n) * math.pi * 2 + seed;
      final sp = 18 + ((k * 7919 + seed * 31) % 23);
      final x = at.dx + math.cos(a) * sp * age;
      final y =
          at.dy + math.sin(a) * sp * age * 0.7 - 20 * age + 30 * age * age;
      p.color = (k % 3 == 0 ? _gold : (k % 3 == 1 ? color : Colors.white))
          .withValues(alpha: (1 - age / 1.2).clamp(0.0, 1.0));
      final sz = k % 4 == 0 ? 2.0 : 1.0;
      c.drawRect(
        Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), sz, sz),
        p,
      );
    }
  }

  void _ring(Canvas c, Offset at, double age, Color color) {
    if (age > 1) return;
    final r = 4 + age * 22;
    final p = Paint()..color = color.withValues(alpha: (1 - age) * 0.8);
    for (var k = 0; k < 24; k++) {
      final a = k / 24 * math.pi * 2;
      c.drawRect(
        Rect.fromLTWH(
          (at.dx + math.cos(a) * r).roundToDouble(),
          (at.dy + math.sin(a) * r * 0.5).roundToDouble(),
          1,
          1,
        ),
        p,
      );
    }
  }

  void _dust(Canvas c, Offset at, double age) {
    final p = Paint();
    for (var k = 0; k < 8; k++) {
      final ph = (age * 1.5 + k / 8) % 1.0;
      final side = k.isEven ? -1 : 1;
      final x = at.dx + side * (8 + ph * 10) + (k % 3);
      final y = at.dy + 4 - ph * 6;
      p.color = const Color(0xFFCFC3E8).withValues(alpha: (1 - ph) * 0.7);
      final sz = 1.0 + (ph * 3).floorToDouble();
      c.drawRect(
        Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), sz, sz),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(TownPainter old) =>
      old.snapshot != snapshot || old.atlas != atlas || old.dpr != dpr;
}

class _Item {
  _Item(this.depth, this.draw);

  final double depth;
  final void Function(Canvas) draw;
}
