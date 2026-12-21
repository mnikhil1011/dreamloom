import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/towns.dart';
import '../../game/model/game_state.dart';
import 'town_art.dart';
import 'town_fx.dart';
import 'town_world.dart';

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
    this.tide = 1,
  });

  final GameState game;
  final bool boosted;
  final bool aurora;

  /// Share of cottage windows lit, 0 to 1.
  final double litFraction;

  /// The next plot can be bought right now.
  final bool affordableNext;
  final List<TownFx> fx;

  /// Harbour tide multiplier right now (1 elsewhere).
  final double tide;
}

const _gold = Color(0xFFF6C75A);
const _warm = Color(0xFFFFD98A);
const _dreamBlue = Color(0xFF9FD8FF);

/// Paints the living town: a soft night sky, rolling hills, the ground
/// with its cobbled paths, the workshops and cottages, townsfolk at work
/// and everything glowing, puffing and popping around them.
///
/// The art is smooth vector work baked once into [art] at the screen's
/// resolution; this painter places it, and draws the moving bits (legs,
/// loom wheels, light, particles) live each frame.
class TownPainter extends CustomPainter {
  TownPainter({
    required this.snapshot,
    required this.clock,
    required this.art,
    required this.dpr,
  }) : super(repaint: clock);

  final TownSnapshot snapshot;
  final ValueListenable<double> clock;
  final TownArt? art;
  final double dpr;

  final Paint _img = Paint()..filterQuality = FilterQuality.medium;
  final Paint _p = Paint()..isAntiAlias = true;

  GameState get g => snapshot.game;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final cam = TownWorld.camera(size, dpr);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final skyH = ((-78 - cam.top) * cam.scale).clamp(0.0, size.height);
    _sky(canvas, size, skyH, t);
    canvas.drawImageRect(
      _Ground.image(size, dpr, cam, g.town),
      Rect.fromLTWH(0, 0, size.width * dpr, size.height * dpr),
      Offset.zero & size,
      _img,
    );
    canvas.scale(cam.scale);
    canvas.translate(-cam.left, -cam.top);
    final view = Rect.fromLTWH(cam.left, cam.top, cam.viewW, cam.viewH);
    if (g.town == Towns.harbour) _sea(canvas, view, t);
    if (g.town == Towns.isles && art != null) _islets(canvas, art!, view, t);
    _plots(canvas, t);
    final a = art;
    if (a != null) {
      _objects(canvas, a, t);
      _lights(canvas, a, t, view);
    }
    _effects(canvas, t, view);
    canvas.restore();
  }

  // =============================================================== sky
  static final List<(Offset, double)> _stars = () {
    final r = math.Random(11);
    return [
      for (var i = 0; i < 70; i++)
        (Offset(r.nextDouble(), r.nextDouble()), 0.6 + r.nextDouble() * 1.1),
    ];
  }();

  void _sky(Canvas canvas, Size size, double skyH, double t) {
    final full = Offset.zero & size;
    canvas.drawRect(
      full,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [Palette.skyTop, Palette.skyBottom, const Color(0xFF3B2F72)],
          const [0, 0.55, 1],
        ),
    );
    if (skyH <= 0) return;
    final s = size.width / 360;

    // Aurora: soft ribbons that ripple slowly.
    if (snapshot.aurora) {
      for (var band = 0; band < 3; band++) {
        final path = Path();
        final base = skyH * (0.22 + band * 0.13);
        final amp = skyH * 0.07;
        path.moveTo(0, base);
        for (var x = 0.0; x <= size.width + 8; x += 8) {
          path.lineTo(x, base + math.sin(x / 60 + t * 0.35 + band * 1.7) * amp);
        }
        for (var x = size.width + 8; x >= 0; x -= 8) {
          path.lineTo(
            x,
            base + skyH * 0.09 + math.sin(x / 45 + t * 0.3 + band) * amp * 0.6,
          );
        }
        path.close();
        final c = Palette.aurora[band];
        canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, base - amp),
              Offset(0, base + skyH * 0.12),
              [
                c.withValues(alpha: 0),
                c.withValues(alpha: 0.28 + 0.08 * math.sin(t + band)),
                c.withValues(alpha: 0),
              ],
              const [0, 0.5, 1],
            ),
        );
      }
    }

    // Stars twinkling; a few bright ones get a cross of light.
    for (var i = 0; i < _stars.length; i++) {
      final (p, r) = _stars[i];
      final y = p.dy * skyH * 0.92;
      final tw =
          0.35 +
          0.65 * (0.5 + 0.5 * math.sin(t * (0.8 + i % 5 * 0.3) + i * 1.7));
      _p.color = const Color(0xFFFFF4D6).withValues(alpha: tw * 0.9);
      final c = Offset(p.dx * size.width, y);
      canvas.drawCircle(c, r * s * 0.7, _p);
      if (i % 11 == 0) {
        _p
          ..strokeWidth = 0.8
          ..color = const Color(0xFFFFF4D6).withValues(alpha: tw * 0.4);
        final l = 4 * s * tw;
        canvas.drawLine(c - Offset(l, 0), c + Offset(l, 0), _p);
        canvas.drawLine(c - Offset(0, l), c + Offset(0, l), _p);
      }
    }

    // A shooting star every few seconds, from a different place each time.
    const every = 6.5;
    final shot = (t % every) / every;
    if (shot < 0.12) {
      final a = shot / 0.12;
      final n = (t ~/ every);
      final start = Offset(
        size.width * (0.1 + 0.6 * ((n * 0.37) % 1)),
        skyH * (0.08 + 0.25 * ((n * 0.61) % 1)),
      );
      final dir = Offset(1, 0.38) * (120 * s);
      final head = start + dir * a;
      final tail = start + dir * math.max(0, a - 0.35);
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.6 * s
          ..shader = ui.Gradient.linear(tail, head, [
            const Color(0x00FFF4D6),
            Color.fromRGBO(255, 244, 214, 1 - a),
          ]),
      );
      canvas.drawCircle(
        head,
        2.4 * s,
        Paint()..color = Color.fromRGBO(255, 250, 230, (1 - a) * 0.9),
      );
    }

    // The moon: a smooth crescent with a soft halo, brighter when boosted.
    final mc = Offset(size.width * 0.84, math.min(skyH * 0.42, 46 * s));
    final mr = 15 * s;
    final glow = snapshot.boosted ? 0.5 : 0.28;
    canvas.drawCircle(
      mc,
      mr * 3.2,
      Paint()
        ..shader = ui.Gradient.radial(mc, mr * 3.2, [
          _warm.withValues(alpha: glow),
          _warm.withValues(alpha: 0),
        ]),
    );
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: mc, radius: mr)),
      Path()..addOval(
        Rect.fromCircle(
          center: mc + Offset(mr * 0.45, -mr * 0.3),
          radius: mr * 0.86,
        ),
      ),
    );
    canvas.drawPath(
      moon,
      Paint()
        ..shader = ui.Gradient.linear(
          mc - Offset(mr, mr),
          mc + Offset(mr, mr),
          [const Color(0xFFFFF1C4), _gold],
        ),
    );

    // Night birds drifting across now and then.
    const flock = 23.0;
    final fp = (t % flock) / flock;
    if (fp < 0.45) {
      final bx = -30 * s + (size.width + 60 * s) * (fp / 0.45);
      for (var k = 0; k < 3; k++) {
        final o = Offset(
          bx - k * 11 * s,
          skyH * 0.3 + k * 6 * s + math.sin(t + k) * 3 * s,
        );
        final flap = math.sin(t * 9 + k) * 3 * s;
        final wing = Path()
          ..moveTo(o.dx - 5 * s, o.dy - flap)
          ..quadraticBezierTo(o.dx - 2 * s, o.dy - 1.5 * s, o.dx, o.dy)
          ..quadraticBezierTo(
            o.dx + 2 * s,
            o.dy - 1.5 * s,
            o.dx + 5 * s,
            o.dy - flap,
          );
        canvas.drawPath(
          wing,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * s
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xCC0F0C2E),
        );
      }
    }

    // Clouds at two depths, drifting slowly.
    final a = art;
    if (a != null) {
      for (var k = 0; k < 5; k++) {
        final far = k < 3;
        final w = (far ? 70 : 110) * s * (1 + (k % 2) * 0.3);
        final speed = (far ? 3.0 : 6.0) * s;
        final x =
            ((t * speed + k * size.width * 0.47) % (size.width + w * 2)) - w;
        final y = skyH * (far ? 0.18 + k * 0.16 : 0.55 + (k - 3) * 0.22);
        _sprite(
          canvas,
          a,
          'cloud',
          Offset(x + w / 2, y),
          scale: w / 40,
          alpha: far ? 0.32 : 0.55,
        );
      }
    }
  }

  // ============================================================= plots
  void _plots(Canvas canvas, double t) {
    final next = TownWorld.nextPlot(g);
    for (var i = 0; i < TownWorld.plots.length; i++) {
      if (g.looms[i].owned) continue;
      final p = TownWorld.plotCenter(i);
      final rect = Rect.fromCenter(center: p, width: 26, height: 13);
      canvas.drawOval(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(p, 13, [
            const Color(0xFF4A3F6E),
            const Color(0xFF3A315C),
          ]),
      );
      final ready = i == next && snapshot.affordableNext;
      final pulse = ready ? 0.5 + 0.5 * math.sin(t * 4) : 0.0;
      canvas.drawOval(
        rect.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ready ? 1.1 : 0.7
          ..color = (ready ? _gold : const Color(0xFF8B7FC0)).withValues(
            alpha: ready ? 0.55 + 0.45 * pulse : 0.6,
          ),
      );
    }
  }

  // =========================================================== objects
  void _objects(Canvas canvas, TownArt a, double t) {
    final items = <_Item>[];
    void add(Offset at, void Function(Canvas) draw, [double depth = 0]) =>
        items.add(_Item(at.dy + depth, draw));

    // Cottages, trees and garden bits.
    for (var k = 0; k < TownWorld.houses.length; k++) {
      final h = _at(TownWorld.houses[k].$1);
      // More windows light up as the town grows, flickering like candles.
      final lit =
          ((k * 5) % TownWorld.houses.length) / TownWorld.houses.length <
          snapshot.litFraction;
      add(h, (c) {
        _sprite(c, a, 'house${k % 4}', h);
        if (!lit) return;
        final d = a.sprites['house${k % 4}']!.def;
        for (var w = 0; w < d.windows.length; w++) {
          final s = d.windows[w];
          final f = _flicker(t, k * 7 + w);
          _glow(c, a, h + Offset(s.dx, s.dy), s.r * 1.5, _warm, 0.45 * f);
        }
      });
    }
    for (var k = 0; k < TownWorld.trees.length; k++) {
      final p = _at(TownWorld.trees[k]);
      final name = k % 3 == 2 ? 'pine' : 'tree${k % 2}';
      // A gentle sway in the night breeze.
      final sway = math.sin(t * 0.9 + k * 1.3) * 0.025;
      add(p, (c) => _sprite(c, a, name, p, skew: sway));
    }
    for (var k = 0; k < TownWorld.gardens.length; k++) {
      final p = _at(TownWorld.gardens[k]);
      add(
        p + const Offset(-7, 2),
        (c) => _sprite(c, a, 'bush', p + const Offset(-7, 2)),
      );
      if (g.globalUpgrades > 0) {
        final lamp = p + const Offset(4, -1);
        add(lamp, (c) {
          _sprite(c, a, 'lamp', lamp);
          _glow(
            c,
            a,
            lamp + const Offset(0, -16),
            10,
            _warm,
            0.6 * _flicker(t, 40 + k),
          );
        });
      }
      if (k.isEven) {
        add(
          p + const Offset(6, 4),
          (c) => _sprite(c, a, 'flowerbed', p + const Offset(6, 4), scale: 0.6),
        );
      }
    }
    final well = TownWorld.tileCenter(3, 3);
    add(well, (c) {
      _sprite(c, a, 'well', well);
      _glow(
        c,
        a,
        well + const Offset(0, -4),
        18,
        _dreamBlue,
        0.35 + 0.12 * math.sin(t * 1.7),
      );
      // The water's surface shimmers with dreams.
      for (var k = 0; k < 3; k++) {
        final ph = (t * 0.5 + k / 3) % 1.0;
        c.drawOval(
          Rect.fromCenter(
            center: well + const Offset(0, -2),
            width: 6 + ph * 18,
            height: 2.5 + ph * 7,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = _dreamBlue.withValues(alpha: (1 - ph) * 0.7),
        );
      }
    });

    // The cat: naps on a different roof every so often, tail swishing.
    final catHouse = (t ~/ 25) % TownWorld.houses.length;
    final roofTop = a.sprites['house${catHouse % 4}']!.def.top?.dy ?? -30;
    // On the near slope of the roof, just below the ridge.
    final roof = _at(TownWorld.houses[catHouse].$1) + Offset(5, roofTop + 6);
    add(_at(TownWorld.houses[catHouse].$1), (c) {
      _sprite(c, a, 'cat', roof);
      final sw = math.sin(t * 2.2) * 2;
      c.drawPath(
        Path()
          ..moveTo(roof.dx - 3, roof.dy - 1.5)
          ..quadraticBezierTo(
            roof.dx - 6,
            roof.dy - 2,
            roof.dx - 6 + sw * 0.4,
            roof.dy - 5 + sw.abs() * 0.3,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.1
          ..color = const Color(0xFF3B3463),
      );
    }, 0.5);

    // Workshops and everything at them.
    for (var i = 0; i < TownWorld.plots.length; i++) {
      final l = g.looms[i];
      final p = TownWorld.plotCenter(i);
      if (!l.owned) {
        final sign = p + const Offset(6, 3);
        final ready = i == TownWorld.nextPlot(g) && snapshot.affordableNext;
        add(sign, (c) {
          _sprite(c, a, 'sign', sign);
          if (ready) _pin(c, p + const Offset(0, -10), t, _gold);
        });
        continue;
      }
      final build = _fx(FxKind.build, i, t);
      final grow = _fx(FxKind.grow, i, t);
      final tier = TownWorld.tier(l.level);
      final rise = build != null
          ? (build / 1.1).clamp(0.0, 1.0)
          : (grow != null ? (grow / 0.8).clamp(0.0, 1.0) : 1.0);
      final working = l.hasHelper || l.running;
      final name = TownWorld.workshopSprite(i, l.level);
      final def = a.sprites[name]!.def;
      if (grow != null && rise < 1 && tier > 0) {
        // The old building shrinks away as the new one springs up.
        final old = 'shop${i}_t${tier - 1}';
        add(
          p,
          (c) => _sprite(
            c,
            a,
            old,
            p,
            sx: 1 - rise * 0.3,
            sy: 1 - rise,
            alpha: 1 - rise,
          ),
          -0.01,
        );
      }
      add(p, (c) {
        final (sx, sy, hop) = _bounce(i, t, rise);
        // Light spilling from the door onto the step.
        if (rise >= 1) {
          _glow(c, a, p + const Offset(-6, 3), 8, _warm, working ? 0.28 : 0.12);
        }
        if (sy > 0.02) {
          _sprite(c, a, name, p + Offset(0, hop), sx: sx, sy: sy);
          if (rise >= 1) {
            // Windows glow, brighter while the loom works.
            final tint = Color.lerp(
              _warm,
              Color(g.townDef.looms[i].color),
              0.35,
            )!;
            for (var w = 0; w < def.windows.length; w++) {
              final s = def.windows[w];
              final f = _flicker(t, i * 13 + w);
              _glow(
                c,
                a,
                p + Offset(s.dx, s.dy + hop),
                s.r * 1.4,
                tint,
                (working ? 0.42 : 0.22) * f,
              );
            }
          }
          final wheel = def.wheel;
          if (wheel != null && rise >= 1) {
            final speed = !working ? 0.4 : (snapshot.boosted ? 7.0 : 3.5);
            _wheel(
              c,
              p + Offset(wheel.dx, wheel.dy + hop),
              wheel.r,
              t * speed + i,
              Color(g.townDef.looms[i].color),
            );
          }
        }
        if ((build != null && build < 1.6) || (grow != null && grow < 1.1)) {
          final fade = build != null
              ? (1.6 - build).clamp(0.0, 0.4) / 0.4
              : (1.1 - grow!).clamp(0.0, 0.3) / 0.3;
          _sprite(c, a, 'scaffold', p + const Offset(0, 1), alpha: fade);
        }
        if (rise < 1) return;
        final top = Offset(p.dx, p.dy + (def.top?.dy ?? -def.ay) + hop);
        if (!working) {
          _pin(c, top, t, _warm);
        } else {
          _progress(c, top, i, t);
        }
      });
      if (l.upgrades >= 1) {
        add(
          p + const Offset(-16, 5),
          (c) => _sprite(c, a, 'lanterns', p + const Offset(-16, 5)),
        );
      }
      if (l.upgrades >= 2) {
        add(
          p + const Offset(12, 8),
          (c) => _sprite(c, a, 'flowerbed', p + const Offset(12, 8)),
        );
      }
      if (l.upgrades >= 3) {
        add(p + const Offset(17, 2), (c) {
          _sprite(
            c,
            a,
            'banner',
            p + const Offset(17, 2),
            skew: math.sin(t * 2 + i) * 0.04,
          );
        });
      }
      if (l.hasHelper && rise >= 1) {
        // The helper works by the door: bobbing busily, dropping in when hired.
        final h = _fx(FxKind.helper, i, t);
        final drop = h == null
            ? 0.0
            : -22 * math.pow(1 - (h / 0.5).clamp(0.0, 1.0), 2);
        final at = p + const Offset(-9, 9);
        add(
          at,
          (c) => _person(
            c,
            a,
            'worker${i}_f',
            at + Offset(0, drop.toDouble()),
            t * 2.2 + i,
            false,
            1.4,
          ),
        );
      }
    }

    // Dream carriers: to the workshop for a dream, then off to the well.
    final speed = snapshot.boosted ? 1.1 : 0.6;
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
        final color = w.along < loop.atShop
            ? null
            : (w.along < loop.atWell ? Color(g.townDef.looms[i].color) : _warm);
        final pos = w.pos + Offset(((k * 5) % 7 - 3).toDouble(), 0);
        final step = t * speed * 9 + k;
        add(pos, (c) {
          _person(
            c,
            a,
            'worker${i}_${w.front ? 'f' : 'b'}',
            pos,
            step,
            w.flip,
            1,
          );
          if (color != null) {
            _orb(c, a, pos + Offset(0, -15 - _bob(step) * 1.2), t + k, color);
          }
        });
      }
    }

    // Sleepwalkers wander the paths, more as the town grows.
    for (var k = 0; k < TownWorld.sleepwalkers(g); k++) {
      final sp = 0.2 + (k % 3) * 0.04;
      final w = TownWorld.walk(TownWorld.ring, t, sp, k / 10 + 0.05);
      final pos = w.pos + Offset(k.isEven ? 3 : -3, 2);
      final step = t * sp * 9 + k * 0.7;
      add(pos, (c) {
        _person(
          c,
          a,
          'walker${k % 3}_${w.front ? 'f' : 'b'}',
          pos,
          step,
          w.flip,
          1,
        );
        // Zzz drifting up from a sleepwalker's head.
        final z = (t * 0.45 + k * 0.31) % 1.0;
        if (k.isEven) _zzz(c, pos + Offset(3 + z * 5, -15 - z * 10), z);
      });
    }

    switch (g.town) {
      case Towns.harbour:
        // Boats bob at their moorings; the lighthouse turns its beam.
        for (var k = 0; k < Harbour.moorings.length; k++) {
          final m = Harbour.moorings[k];
          final pos =
              m +
              Offset(math.sin(t * 0.3 + k) * 3, math.sin(t * 1.3 + k) * 0.8);
          add(pos, (c) {
            c.save();
            c.translate(pos.dx, pos.dy);
            c.rotate(math.sin(t * 1.1 + k * 2) * 0.06);
            _sprite(c, a, 'boat', Offset.zero, flip: k.isOdd);
            c.restore();
            _glow(
              c,
              a,
              pos + const Offset(0, -16.4),
              5,
              _warm,
              0.7 * _flicker(t, 60 + k),
            );
          });
        }
        const lh = Offset(-90, -14);
        add(lh, (c) {
          _sprite(c, a, 'lighthouse', lh);
          _beam(c, a, lh + const Offset(0, -50), t);
        }, -200);
      case Towns.isles:
        // Kites tug on their strings in the island wind.
        for (var k = 0; k < 3; k++) {
          // Flown from the island's edges, clear of the rooftops.
          const anchors = [(c: 6, r: 1), (c: 1, r: 6), (c: 2, r: -1)];
          final anchor =
              TownWorld.tileCenter(anchors[k].c, anchors[k].r) +
              const Offset(0, 2);
          final kite =
              anchor +
              Offset(
                14 + math.sin(t * 0.9 + k) * 5,
                -38 - k * 6 + math.sin(t * 1.3 + k) * 3,
              );
          add(anchor, (c) => _kite(c, anchor, kite, t + k, k));
        }
      default:
        // Sheep graze in the meadow at the front.
        for (var k = 0; k < 3; k++) {
          final base =
              TownWorld.tileCenter(6 + k, 5 - k * 2) + const Offset(4, 2);
          final sway = math.sin(t * 0.25 + k * 2);
          final pos = base + Offset(sway * 8, 0);
          final graze = math.sin(t * 1.5 + k) > 0.6;
          add(
            pos,
            (c) => _sprite(
              c,
              a,
              'sheep',
              pos + Offset(0, graze ? 0.6 : 0),
              flip: math.cos(t * 0.25 + k * 2) < 0,
            ),
          );
        }
    }

    items.sort((x, y) => x.depth.compareTo(y.depth));
    for (final it in items) {
      it.draw(canvas);
    }
  }

  Offset _at(Tile t) => TownWorld.tileCenter(t.c, t.r);

  /// Draws a baked sprite with its anchor at [at].
  void _sprite(
    Canvas c,
    TownArt a,
    String name,
    Offset at, {
    double sx = 1,
    double sy = 1,
    double scale = 1,
    double skew = 0,
    bool flip = false,
    double alpha = 1,
  }) {
    final b = a.sprites[name]!;
    final d = b.def;
    _img.color = Color.fromRGBO(0, 0, 0, alpha.clamp(0.0, 1.0));
    final plain = sx == 1 && sy == 1 && scale == 1 && skew == 0 && !flip;
    if (plain) {
      c.drawImageRect(
        a.image,
        b.src,
        Rect.fromLTWH(at.dx - d.ax, at.dy - d.ay, d.w, d.h),
        _img,
      );
    } else {
      c.save();
      c.translate(at.dx, at.dy);
      if (skew != 0) c.skew(skew, 0);
      c.scale((flip ? -sx : sx) * scale, sy * scale);
      c.drawImageRect(
        a.image,
        b.src,
        Rect.fromLTWH(-d.ax, -d.ay, d.w, d.h),
        _img,
      );
      c.restore();
    }
    _img.color = const Color(0xFF000000);
  }

  static double _bob(double step) => (math.sin(step * math.pi)).abs();

  /// A townsperson: legs swing as they walk, the body bobs and squashes.
  void _person(
    Canvas c,
    TownArt a,
    String name,
    Offset at,
    double step,
    bool flip,
    double busy,
  ) {
    final swing = math.sin(step * math.pi) * 1.6 * busy;
    final lift = _bob(step) * 1.1;
    // Townsfolk are drawn a little smaller than their sprite so the
    // buildings feel grand next to them.
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(0.72);
    _p
      ..color = const Color(0xFF2F2858)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 7, height: 2.4),
      Paint()..color = const Color(0x40120C33),
    );
    for (final side in [-1.0, 1.0]) {
      final hip = Offset(side * 1.4, -3.2 - lift);
      final foot = Offset(side * 1.4 + swing * side, -0.6);
      c.drawLine(hip, foot, _p);
    }
    _sprite(
      c,
      a,
      name,
      Offset(0, -1.2 - lift),
      sy: 1 - lift * 0.03,
      sx: 1 + lift * 0.02,
      flip: flip,
    );
    c.restore();
  }

  /// The Harbour sea: its level follows the tide, waves roll in, and the
  /// moon draws a shimmering path across it.
  void _sea(Canvas c, Rect view, double t) {
    final tide = snapshot.tide;
    final sea = Path()..moveTo(view.left - 4, view.bottom + 4);
    for (var x = view.left - 4; x <= view.right + 4; x += 3) {
      sea.lineTo(x, Harbour.waterline(x, tide, t));
    }
    sea
      ..lineTo(view.right + 4, view.bottom + 4)
      ..close();
    c.drawPath(
      sea,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 10),
          const Offset(0, 60),
          [const Color(0xFF3E6FAF), const Color(0xFF1E3570)],
        ),
    );
    // Foam along the shore.
    final foam = Path()
      ..moveTo(view.left - 4, Harbour.waterline(view.left - 4, tide, t));
    for (var x = view.left - 4; x <= view.right + 4; x += 3) {
      foam.lineTo(x, Harbour.waterline(x, tide, t));
    }
    c.drawPath(
      foam,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(
          alpha: 0.55 + 0.2 * math.sin(t * 1.6),
        ),
    );
    // Wave glints drifting toward the shore.
    final glint = Paint()
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 18; k++) {
      final side = k.isEven ? -1.0 : 1.0;
      final x = side * (60 + (k * 17) % 50) + math.sin(t * 0.4 + k) * 4;
      final y =
          Harbour.waterline(x, tide, t) + 4 + (k * 7) % 14 + ((t * 2 + k) % 3);
      glint.color = const Color(0xFFBFD8FF)
          .withValues(alpha: 0.25 + 0.3 * math.sin(t * 2 + k).abs());
      c.drawLine(Offset(x - 2.5, y), Offset(x + 2.5, y), glint);
    }
    // High tide: the water sparkles gold while the bonus can be caught.
    if (tide >= Towns.highTideThreshold) {
      for (var k = 0; k < 10; k++) {
        final side = k.isEven ? -1.0 : 1.0;
        final x = side * (64 + (k * 13) % 40);
        final y = Harbour.waterline(x, tide, t) + 6 + (k * 5) % 10;
        _sparkle(
          c,
          Offset(x, y),
          1.2,
          _gold.withValues(alpha: 0.5 + 0.5 * math.sin(t * 4 + k)),
        );
      }
    }
  }

  /// The lighthouse beam sweeping slowly round.
  void _beam(Canvas c, TownArt a, Offset at, double t) {
    final ang = math.sin(t * 0.5) * 0.9;
    final len = 90.0;
    final dir = Offset(math.cos(ang), math.sin(ang) * 0.35);
    final side = Offset(-dir.dy, dir.dx) * 9;
    final beam = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx + dir.dx * len + side.dx, at.dy + dir.dy * len + side.dy)
      ..lineTo(at.dx + dir.dx * len - side.dx, at.dy + dir.dy * len - side.dy)
      ..close();
    c.drawPath(
      beam,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(at, at + dir * len, [
          _warm.withValues(alpha: 0.35),
          _warm.withValues(alpha: 0),
        ]),
    );
    _glow(c, a, at, 9, _warm, 0.8);
  }

  /// Little islets bobbing in the sky around the Floating Isles.
  void _islets(Canvas c, TownArt a, Rect view, double t) {
    for (final (k, x, y, sc) in const [
      (0, -92.0, 34.0, 0.8),
      (1, 88.0, 26.0, 0.65),
      (2, -60.0, 58.0, 0.5),
      (3, 70.0, 60.0, 0.55),
    ]) {
      _sprite(
        c,
        a,
        'islet',
        Offset(x, y + math.sin(t * 0.6 + k * 1.7) * 2.5),
        scale: sc,
      );
    }
  }

  /// A kite on a string, dancing in the island wind.
  void _kite(Canvas c, Offset anchor, Offset kite, double t, int k) {
    final colors = [const Color(0xFFFFB3A8), const Color(0xFF8EC5FF), _gold];
    final col = colors[k % colors.length];
    final mid =
        Offset.lerp(anchor, kite, 0.5)! + Offset(4, 4 + math.sin(t) * 2);
    c.drawPath(
      Path()
        ..moveTo(anchor.dx, anchor.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, kite.dx, kite.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.35
        ..color = Colors.white.withValues(alpha: 0.6),
    );
    c.save();
    c.translate(kite.dx, kite.dy);
    c.rotate(math.sin(t * 1.7) * 0.25);
    c.drawPath(
      Path()
        ..moveTo(0, -4.5)
        ..lineTo(3.2, -0.5)
        ..lineTo(0, 3.5)
        ..lineTo(-3.2, -0.5)
        ..close(),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -4.5),
          const Offset(0, 3.5),
          [_tint(col, 0.4), col],
        ),
    );
    final tail = Path()..moveTo(0, 3.5);
    for (var j = 1; j <= 4; j++) {
      tail.lineTo(math.sin(t * 3 + j) * 1.8, 3.5 + j * 2.4);
    }
    c.drawPath(
      tail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = Colors.white70,
    );
    c.restore();
  }

  double? _fx(FxKind kind, int loom, double t) {
    for (final f in snapshot.fx) {
      if (f.kind == kind && f.loom == loom && f.aliveAt(t)) {
        return math.max(0, t - f.start);
      }
    }
    return null;
  }

  /// Scale and hop for a workshop: springs up when built, jumps on level
  /// ups and taps, and breathes gently while it works.
  (double, double, double) _bounce(int loom, double t, double rise) {
    if (rise < 1) {
      final e = _elastic(rise);
      return (0.7 + 0.3 * e, e, 0);
    }
    for (final f in snapshot.fx) {
      if (f.loom != loom || !f.aliveAt(t)) continue;
      final age = t - f.start;
      final (len, height) = switch (f.kind) {
        FxKind.levelUp => (0.32, 3.0),
        FxKind.milestone => (0.5, 6.0),
        FxKind.tap => (0.22, 2.0),
        FxKind.upgrade => (0.4, 3.0),
        _ => (0.0, 0.0),
      };
      if (len > 0 && age >= 0 && age < len) {
        final u = age / len;
        final squash = math.sin(math.pi * u);
        return (
          1 + squash * 0.05,
          1 - squash * 0.04 + (u > 0.5 ? 0 : squash * 0.08),
          -height * squash,
        );
      }
    }
    final l = g.looms[loom];
    if (l.hasHelper || l.running) {
      final b = math.sin(t * 3 + loom) * 0.008;
      return (1 - b, 1 + b, 0);
    }
    return (1, 1, 0);
  }

  static double _elastic(double x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    return math.pow(2, -10 * x) *
            math.sin((x * 10 - 0.75) * (2 * math.pi / 3)) +
        1;
  }

  /// The loom wheel on the workshop's side wall, turning as it weaves.
  void _wheel(Canvas c, Offset at, double r, double angle, Color color) {
    // The right wall runs up and to the right: wheel lies in that plane.
    const u = Offset(0.89, -0.45);
    const v = Offset(0, 1);
    Offset pt(double a, double rr) =>
        at + u * (math.cos(a) * rr) + v * (math.sin(a) * rr);
    final rim = Path();
    for (var k = 0; k <= 24; k++) {
      final p = pt(k / 24 * math.pi * 2, r);
      k == 0 ? rim.moveTo(p.dx, p.dy) : rim.lineTo(p.dx, p.dy);
    }
    c.drawPath(rim, Paint()..color = const Color(0xFF5A3E3A));
    c.drawPath(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = const Color(0xFFC79A6A),
    );
    final spoke = Paint()
      ..strokeWidth = 0.5
      ..color = _tint(color, 0.3);
    for (var k = 0; k < 4; k++) {
      final a = angle + k * math.pi / 4;
      c.drawLine(pt(a, r * 0.85), pt(a + math.pi, r * 0.85), spoke);
    }
    c.drawCircle(at, 0.7, Paint()..color = _gold);
  }

  /// A bobbing marker: "tap me" over idle workshops, "build here" on plots.
  void _pin(Canvas c, Offset at, double t, Color color) {
    final bob = math.sin(t * 4.5) * 1.6;
    final tip = at + Offset(0, -2 + bob);
    final head = tip + const Offset(0, -6);
    c.drawCircle(
      head,
      7,
      Paint()
        ..shader = ui.Gradient.radial(head, 7, [
          color.withValues(alpha: 0.45),
          color.withValues(alpha: 0),
        ]),
    );
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        head.dx - 4.2,
        head.dy + 2,
        head.dx - 3.4,
        head.dy - 0.5,
      )
      ..arcToPoint(
        head + const Offset(3.4, -0.5),
        radius: const Radius.circular(3.5),
      )
      ..quadraticBezierTo(head.dx + 4.2, head.dy + 2, tip.dx, tip.dy)
      ..close();
    c.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(head - const Offset(0, 4), tip, [
          _tint(color, 0.45),
          color,
        ]),
    );
    c.drawCircle(
      head + const Offset(0, -0.6),
      1.3,
      Paint()..color = Colors.white,
    );
  }

  /// The cycle bar over a working loom: a glowing pill. Very fast looms
  /// shimmer instead.
  void _progress(Canvas c, Offset at, int i, double t) {
    final r = Rect.fromCenter(
      center: at + const Offset(0, -5),
      width: 16,
      height: 3.2,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r.inflate(0.7), const Radius.circular(2.4)),
      Paint()..color = const Color(0xCC1A1433),
    );
    final cycle = TownWorld.progress(g, i);
    final fast = g.looms[i].level >= Balance.milestoneLevels[2];
    final fill = fast ? 1.0 : cycle;
    final color = Color(g.townDef.looms[i].color);
    if (fill > 0) {
      final f = Rect.fromLTWH(r.left, r.top, r.width * fill, r.height);
      c.drawRRect(
        RRect.fromRectAndRadius(f, const Radius.circular(1.6)),
        Paint()
          ..shader = ui.Gradient.linear(f.topLeft, f.bottomLeft, [
            _tint(color, 0.45),
            color,
          ]),
      );
    }
    if (fast) {
      final sx = r.left + (t * 24) % r.width;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(sx - 2, r.top, 4, r.height).intersect(r),
          const Radius.circular(1.6),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
  }

  /// A dream being carried, bobbing over the carrier's head.
  void _orb(Canvas c, TownArt a, Offset at, double t, Color color) {
    _glow(c, a, at, 7, color, 0.5);
    c.drawCircle(
      at,
      2.1,
      Paint()
        ..shader = ui.Gradient.radial(at - const Offset(0.7, 0.7), 2.4, [
          Colors.white,
          color,
        ]),
    );
  }

  void _zzz(Canvas c, Offset at, double age) {
    if (age > 0.85) return;
    final a = math.sin(age / 0.85 * math.pi);
    final size = 2.5 + age * 2.5;
    final z = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx + size, at.dy)
      ..lineTo(at.dx, at.dy + size)
      ..lineTo(at.dx + size, at.dy + size);
    c.drawPath(
      z,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFDCD6FF).withValues(alpha: a * 0.85),
    );
  }

  // ============================================================ lights
  final Paint _add = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.medium;

  /// Adds a soft light of [radius] world units, tinted [color].
  void _glow(
    Canvas c,
    TownArt a,
    Offset at,
    double radius,
    Color color,
    double strength,
  ) {
    final b = a.sprites['glow']!;
    _add.colorFilter = ColorFilter.mode(
      color.withValues(alpha: strength.clamp(0.0, 1.0)),
      BlendMode.modulate,
    );
    c.drawImageRect(
      a.image,
      b.src,
      Rect.fromCircle(center: at, radius: radius),
      _add,
    );
  }

  void _lights(Canvas canvas, TownArt a, double t, Rect view) {
    // Moths round the lamps.
    if (g.globalUpgrades > 0) {
      for (var k = 0; k < TownWorld.gardens.length; k++) {
        final p = _at(TownWorld.gardens[k]) + const Offset(4, -1);
        // Moths circling the lamp.
        for (var m = 0; m < 2; m++) {
          final ang = t * (2.4 + m) + k * 2 + m * 3;
          final mp =
              p + Offset(math.cos(ang) * 4.5, -16 + math.sin(ang * 1.3) * 2.6);
          canvas.drawCircle(mp, 0.6, Paint()..color = const Color(0xFFF4EEDC));
        }
      }
    }
    // Fireflies drifting over the meadow and paths.
    for (var k = 0; k < 22; k++) {
      final seed = k * 12.9898;
      final x =
          view.left +
          (((math.sin(seed) * 43758.5) % 1).abs() * view.width +
                  math.sin(t * 0.3 + k) * 14) %
              view.width;
      final y =
          -50 +
          ((math.cos(seed) * 9631.7) % 1).abs() * 100 +
          math.sin(t * 0.5 + k * 1.3) * 7;
      final on = 0.5 + 0.5 * math.sin(t * 2 + k * 1.9);
      final at = Offset(x, y);
      _glow(canvas, a, at, 5, const Color(0xFFE8FF9A), 0.2 + 0.6 * on);
      canvas.drawCircle(
        at,
        0.55,
        Paint()
          ..color = const Color(0xFFF6FFD0).withValues(alpha: 0.4 + 0.6 * on),
      );
    }
  }

  /// Candle-like flicker, 0.75 to 1, different for every [seed].
  static double _flicker(double t, int seed) {
    final n =
        math.sin(t * 7.3 + seed * 2.1) * 0.5 + math.sin(t * 13.1 + seed) * 0.3;
    return 0.85 + 0.12 * n.clamp(-1.0, 1.0);
  }

  // =========================================================== effects
  void _effects(Canvas canvas, double t, Rect view) {
    final p = Paint();
    if (g.town == Towns.isles) {
      // Wind streaks sweeping across; stronger with more helpers.
      final helpers = g.looms.where((l) => l.hasHelper).length;
      for (var k = 0; k < 6 + helpers; k++) {
        final ph = (t * 0.25 + k * 0.173) % 1.0;
        final y = -60 + ((k * 37) % 110).toDouble();
        final x = view.left - 30 + ph * (view.width + 60);
        final a = math.sin(ph * math.pi) * 0.45;
        canvas.drawPath(
          Path()
            ..moveTo(x - 18, y)
            ..quadraticBezierTo(x - 6, y - 3, x, y)
            ..quadraticBezierTo(x + 4, y + 2.5, x + 2, y + 4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: a),
        );
      }
    }
    if (g.town == Towns.harbour) {
      // Gulls wheeling over the water.
      for (var k = 0; k < 4; k++) {
        final ang = t * (0.35 + k * 0.05) + k * 1.6;
        final cx = (k.isEven ? -70.0 : 72.0);
        final o = Offset(
          cx + math.cos(ang) * 22,
          -10 + k * 6 + math.sin(ang) * 8,
        );
        final flap = math.sin(t * 7 + k) * 1.6;
        canvas.drawPath(
          Path()
            ..moveTo(o.dx - 3.5, o.dy - flap)
            ..quadraticBezierTo(o.dx - 1.5, o.dy - 1.2, o.dx, o.dy)
            ..quadraticBezierTo(
              o.dx + 1.5,
              o.dy - 1.2,
              o.dx + 3.5,
              o.dy - flap,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: 0.85),
        );
      }
    }
    // Dream puffs from working workshops' chimneys.
    for (var i = 0; i < TownWorld.plots.length; i++) {
      final l = g.looms[i];
      if (!l.owned || !(l.running || l.hasHelper)) continue;
      final base = TownWorld.plotCenter(i);
      final tier = TownWorld.tier(l.level);
      if (tier == 0) continue;
      final from = base + Offset(tier >= 2 ? 12 : 7.5, tier >= 2 ? -40 : -36);
      final color = Color(g.townDef.looms[i].color);
      for (var k = 0; k < 4; k++) {
        final age = (t * 0.5 + k / 4 + i * 0.21) % 1.0;
        final pos =
            from + Offset(age * 7 + math.sin(age * 6 + k) * 1.5, -age * 18);
        p.color = Color.lerp(
          color,
          Colors.white,
          0.4,
        )!.withValues(alpha: (1 - age) * 0.5);
        canvas.drawCircle(pos, 1.2 + age * 3.2, p);
      }
    }

    // Dreams float from the sleeping cottages to the workshops, trailing
    // sparkles.
    final owned = [
      for (var i = 0; i < TownWorld.plots.length; i++)
        if (g.looms[i].owned) i,
    ];
    if (owned.isNotEmpty) {
      final perHouse = owned.length >= 5 ? 2 : 1;
      for (var k = 0; k < TownWorld.houses.length * perHouse; k++) {
        final hk = k % TownWorld.houses.length;
        final target = owned[(k * 3) % owned.length];
        final from = _at(TownWorld.houses[hk].$1) + const Offset(0, -30);
        final to = TownWorld.plotCenter(target) + const Offset(0, -34);
        final mid = Offset(
          (from.dx + to.dx) / 2,
          math.min(from.dy, to.dy) - 28,
        );
        final color = Color(g.townDef.looms[target].color);
        final age0 = (t * 0.2 + k * 0.29) % 1.0;
        for (var j = 0; j < 5; j++) {
          final age = age0 - j * 0.025;
          if (age < 0) break;
          final u = 1 - age;
          final pos = from * (u * u) + mid * (2 * u * age) + to * (age * age);
          final fade = math.sin(age * math.pi) * (1 - j / 5);
          if (j == 0) {
            p.color = color.withValues(alpha: fade * 0.35);
            canvas.drawCircle(pos, 3.2, p);
            p.color = Colors.white.withValues(alpha: fade * 0.95);
            canvas.drawCircle(pos, 1.1, p);
          } else {
            p.color = color.withValues(alpha: fade * 0.6);
            canvas.drawCircle(pos, 0.8 - j * 0.1, p);
          }
        }
      }
    }

    // Dream bubbles rise from the cottages, wobble, and pop.
    for (var k = 0; k < TownWorld.houses.length; k++) {
      final age = (t * 0.16 + k * 0.37) % 1.0;
      final base =
          _at(TownWorld.houses[k].$1) + Offset(-6 + (k % 3) * 4.0, -26);
      final pos = base + Offset(math.sin(age * 9 + k) * 2.5, -age * 32);
      if (age < 0.8) {
        final r = 1.2 + age * 2.4;
        final a = math.min(1.0, age * 6) * 0.8;
        canvas.drawCircle(
          pos,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = const Color(0xFFCFE9FF).withValues(alpha: a),
        );
        canvas.drawCircle(
          pos - Offset(r * 0.35, r * 0.35),
          r * 0.22,
          Paint()..color = Colors.white.withValues(alpha: a * 0.8),
        );
      } else {
        // Pop: a burst of tiny sparkles.
        final pa = (age - 0.8) / 0.2;
        final top = base + Offset(math.sin(0.8 * 9 + k) * 2.5, -0.8 * 32);
        for (var j = 0; j < 6; j++) {
          final ang = j / 6 * math.pi * 2 + k;
          final sp =
              top + Offset(math.cos(ang), math.sin(ang)) * (4.5 + pa * 5);
          p.color = const Color(0xFFE6F3FF).withValues(alpha: 1 - pa);
          canvas.drawCircle(sp, 0.6, p);
        }
      }
    }

    // Golden sparkles rising everywhere while boosted.
    if (snapshot.boosted) {
      for (var k = 0; k < 28; k++) {
        final age = (t * 0.35 + k / 28) % 1.0;
        final x =
            view.left + ((k * 0.618) % 1.0) * view.width + math.sin(t + k) * 4;
        final y = view.bottom - age * view.height;
        _sparkle(
          canvas,
          Offset(x, y),
          1.4,
          _gold.withValues(alpha: math.sin(age * math.pi) * 0.9),
        );
      }
    }

    // Celebrations for builds, milestones, hires and upgrades.
    for (final f in snapshot.fx) {
      if (!f.aliveAt(t)) continue;
      final age = t - f.start;
      final base = TownWorld.plotCenter(f.loom);
      final color = Color(g.townDef.looms[f.loom].color);
      switch (f.kind) {
        case FxKind.build:
          if (age < 1.2) _dust(canvas, base, age);
          _burst(
            canvas,
            base + const Offset(0, -26),
            age - 0.9,
            36,
            color,
            f.loom,
          );
          _ring(canvas, base, age - 0.9, _gold);
        case FxKind.grow:
          if (age < 0.9) _dust(canvas, base, age);
        case FxKind.milestone:
          _burst(canvas, base + const Offset(0, -30), age, 40, color, f.loom);
          _ring(canvas, base + const Offset(0, -2), age, _gold);
          _ring(canvas, base + const Offset(0, -2), age - 0.2, color);
        case FxKind.levelUp:
          _burst(canvas, base + const Offset(0, -24), age, 10, color, f.loom);
        case FxKind.helper:
          _burst(
            canvas,
            base + const Offset(-9, 2),
            age - 0.45,
            16,
            _warm,
            f.loom,
          );
        case FxKind.upgrade:
          _burst(canvas, base + const Offset(0, -8), age, 22, _gold, f.loom);
          _ring(canvas, base, age, color);
        case FxKind.tap:
          _ring(canvas, base + const Offset(0, -2), age * 2.5, _warm);
      }
    }
  }

  void _sparkle(Canvas c, Offset at, double r, Color color) {
    final path = Path()
      ..moveTo(at.dx, at.dy - r * 2)
      ..quadraticBezierTo(at.dx, at.dy, at.dx + r * 2, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + r * 2)
      ..quadraticBezierTo(at.dx, at.dy, at.dx - r * 2, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - r * 2)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  void _burst(Canvas c, Offset at, double age, int n, Color color, int seed) {
    if (age < 0 || age > 1.2) return;
    final fade = (1 - age / 1.2).clamp(0.0, 1.0);
    for (var k = 0; k < n; k++) {
      final a = (k / n) * math.pi * 2 + seed;
      final sp = 20 + ((k * 7919 + seed * 31) % 23);
      final pos = Offset(
        at.dx + math.cos(a) * sp * age,
        at.dy + math.sin(a) * sp * age * 0.7 - 22 * age + 34 * age * age,
      );
      final col = (k % 3 == 0 ? _gold : (k % 3 == 1 ? color : Colors.white))
          .withValues(alpha: fade);
      if (k % 4 == 0) {
        _sparkle(c, pos, 1.3, col);
      } else {
        // Confetti: little ribbons turning as they fall.
        c.save();
        c.translate(pos.dx, pos.dy);
        c.rotate(age * 9 + k);
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 2.2,
              height: 1.1 * math.cos(age * 12 + k).abs() + 0.3,
            ),
            const Radius.circular(0.4),
          ),
          Paint()..color = col,
        );
        c.restore();
      }
    }
  }

  void _ring(Canvas c, Offset at, double age, Color color) {
    if (age < 0 || age > 1) return;
    final r = 4 + Curves.easeOut.transform(age) * 26;
    c.drawOval(
      Rect.fromCenter(center: at, width: r * 2, height: r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * (1 - age) + 0.3
        ..color = color.withValues(alpha: (1 - age) * 0.85),
    );
  }

  void _dust(Canvas c, Offset at, double age) {
    final p = Paint();
    for (var k = 0; k < 10; k++) {
      final ph = (age * 1.4 + k / 10) % 1.0;
      final side = k.isEven ? -1 : 1;
      final pos = Offset(
        at.dx + side * (9 + ph * 12) + (k % 3),
        at.dy + 4 - ph * 7,
      );
      p.color = const Color(0xFFD9CFF0).withValues(alpha: (1 - ph) * 0.55);
      c.drawCircle(pos, 1.2 + ph * 3, p);
    }
  }

  /// Test seam: forget the cached ground image.
  @visibleForTesting
  static void resetGround() => _Ground.reset();

  @override
  bool shouldRepaint(TownPainter old) =>
      old.snapshot != snapshot || old.art != art || old.dpr != dpr;
}

Color _tint(Color c, double t) => Color.lerp(c, Colors.white, t)!;

class _Item {
  _Item(this.depth, this.draw);

  final double depth;
  final void Function(Canvas) draw;
}

/// The hills, meadow and cobbled paths: they never move, so they are drawn
/// once per screen size into an image.
abstract final class _Ground {
  static ui.Image? _image;
  static (Size, double, int)? _key;

  static ui.Image image(Size size, double dpr, TownCamera cam, int town) {
    final key = (size, dpr, town);
    final img = _image;
    if (img != null && _key == key) return img;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(dpr);
    c.scale(cam.scale);
    c.translate(-cam.left, -cam.top);
    _paint(c, Rect.fromLTWH(cam.left, cam.top, cam.viewW, cam.viewH), town);
    final pic = rec.endRecording();
    final out = pic.toImageSync(
      math.max(1, (size.width * dpr).ceil()),
      math.max(1, (size.height * dpr).ceil()),
    );
    pic.dispose();
    _image?.dispose();
    _image = out;
    _key = key;
    return out;
  }

  static void _paint(Canvas c, Rect view, int town) {
    // Far hills, then near hills, as smooth silhouettes with a misty glow.
    Path hill(double base, double Function(double) h) {
      final p = Path()..moveTo(view.left - 4, base + 30);
      for (var x = view.left - 4; x <= view.right + 4; x += 2) {
        p.lineTo(x, base - h(x));
      }
      p
        ..lineTo(view.right + 4, base + 30)
        ..close();
      return p;
    }

    if (town == Towns.isles) {
      _farIslands(c, view);
    } else {
      c.drawPath(
        hill(-74, (x) => 12 + 7 * math.sin(x / 31) + 4 * math.sin(x / 13 + 1)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -96),
            const Offset(0, -60),
            [const Color(0xFF2A2366), const Color(0xFF1C1A4C)],
          ),
      );
      // Far-off windows twinkling on the hills.
      for (var x = (view.left / 29).floor() * 29.0; x < view.right; x += 29) {
        final y =
            -74 - (12 + 7 * math.sin(x / 31) + 4 * math.sin(x / 13 + 1)) * 0.5;
        c.drawCircle(
          Offset(x, y),
          2.2,
          Paint()
            ..shader = ui.Gradient.radial(Offset(x, y), 2.2, [
              _warm.withValues(alpha: 0.7),
              _warm.withValues(alpha: 0),
            ]),
        );
        c.drawCircle(Offset(x, y), 0.45, Paint()..color = _warm);
      }
      c.drawRect(
        Rect.fromLTRB(view.left, -78, view.right, -62),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -78),
            const Offset(0, -62),
            [const Color(0x00B8A8FF), const Color(0x30B8A8FF)],
          ),
      );
      c.drawPath(
        hill(-66, (x) => 7 + 5 * math.sin(x / 23 + 2) + 2 * math.sin(x / 9)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -80),
            const Offset(0, -50),
            [const Color(0xFF2E4370), const Color(0xFF243660)],
          ),
      );
    }

    // The Isles float: everything below is clipped to the island, with
    // its rocky underside hanging beneath.
    if (town == Towns.isles) {
      final under = _islandUnderside(view);
      c.drawPath(
        under,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 0),
            const Offset(0, 90),
            [const Color(0xFF7B6A9E), const Color(0xFF2E2758)],
          ),
      );
      c.save();
      c.clipPath(_island(view));
    }

    // The meadow: lighter toward the well, as if lit by it.
    final meadow = Rect.fromLTRB(view.left, -64, view.right, view.bottom + 2);
    c.drawRect(
      meadow,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, -4),
          150,
          [
            const Color(0xFF3C5F86),
            const Color(0xFF2D4A74),
            const Color(0xFF243B63),
          ],
          const [0, 0.55, 1],
        ),
    );
    final r = math.Random(5);
    // Soft patches of darker and lighter grass.
    for (var k = 0; k < 40; k++) {
      final o = Offset(
        view.left + r.nextDouble() * view.width,
        -60 + r.nextDouble() * (view.bottom + 60),
      );
      c.drawOval(
        Rect.fromCenter(
          center: o,
          width: 20 + r.nextDouble() * 30,
          height: 8 + r.nextDouble() * 10,
        ),
        Paint()
          ..color =
              (k.isEven ? const Color(0xFF1E3358) : const Color(0xFF4A73A0))
                  .withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    // Garden patches.
    for (final t in TownWorld.gardens) {
      final p = TownWorld.tileCenter(t.c, t.r);
      c.drawPath(_diamond(p, 0.8), Paint()..color = const Color(0xFF41709A));
    }

    // Paths: an edge, then the cobbled surface on top so they join up.
    final edge = Paint()..color = const Color(0xFF2A2550);
    final stone = Paint()
      ..shader = ui.Gradient.linear(const Offset(0, -40), const Offset(0, 50), [
        const Color(0xFF8C80BE),
        const Color(0xFF6C61A0),
      ]);
    final pathTiles = <Tile>[
      for (var col = 0; col <= 6; col++)
        for (var row = 0; row <= 6; row++)
          if (TownWorld.isPath(col, row)) (c: col, r: row),
    ];
    for (final t in pathTiles) {
      c.drawPath(
        _diamond(TownWorld.tileCenter(t.c, t.r) + const Offset(0, 1.2), 0.86),
        edge,
      );
    }
    for (final t in pathTiles) {
      c.drawPath(_diamond(TownWorld.tileCenter(t.c, t.r), 0.8), stone);
    }
    // Connect neighbouring path tiles with a bridge so the road is smooth.
    for (final t in pathTiles) {
      for (final (dc, dr) in const [(1, 0), (0, 1)]) {
        if (!TownWorld.isPath(t.c + dc, t.r + dr)) continue;
        final a = TownWorld.tileCenter(t.c, t.r);
        final b = TownWorld.tileCenter(t.c + dc, t.r + dr);
        c.drawPath(_diamond(Offset.lerp(a, b, 0.5)!, 0.62), stone);
      }
    }
    // Cobbles.
    final cob = Paint()..color = const Color(0x30FFFFFF);
    final cobDark = Paint()..color = const Color(0x22000000);
    for (final t in pathTiles) {
      final p = TownWorld.tileCenter(t.c, t.r);
      for (var k = 0; k < 6; k++) {
        final o =
            p + Offset((r.nextDouble() - 0.5) * 18, (r.nextDouble() - 0.5) * 8);
        c.drawOval(
          Rect.fromCenter(center: o, width: 3.2, height: 1.6),
          k.isEven ? cob : cobDark,
        );
      }
    }
    // The plaza round the well.
    final well = TownWorld.tileCenter(3, 3);
    c.drawOval(
      Rect.fromCenter(center: well + const Offset(0, 1), width: 64, height: 32),
      edge,
    );
    c.drawOval(
      Rect.fromCenter(center: well, width: 62, height: 30),
      Paint()
        ..shader = ui.Gradient.radial(well, 32, [
          const Color(0xFFB1A6DE),
          const Color(0xFF8277B6),
        ]),
    );
    for (final k in [46.0, 30.0]) {
      c.drawOval(
        Rect.fromCenter(center: well, width: k, height: k / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x40FFFFFF),
      );
    }

    // Grass tufts and tiny flowers scattered over the meadow.
    for (var k = 0; k < 110; k++) {
      final o = Offset(
        view.left + r.nextDouble() * view.width,
        -58 + r.nextDouble() * (view.bottom + 58),
      );
      final tile = _tileAt(o);
      if (TownWorld.isPath(tile.c, tile.r) ||
          TownWorld.isPlaza(tile.c, tile.r)) {
        continue;
      }
      if (k % 5 == 0) {
        c.drawCircle(
          o,
          0.7,
          Paint()
            ..color = [
              const Color(0xFFFFB6D5),
              _warm,
              const Color(0xFFBFD8FF),
            ][k % 3],
        );
      } else {
        final tuft = Paint()
          ..color = const Color(0xFF5B8BB5).withValues(alpha: 0.3)
          ..strokeWidth = 0.6
          ..strokeCap = StrokeCap.round;
        c.drawLine(o, o + const Offset(-1, -2.2), tuft);
        c.drawLine(o, o + const Offset(0.2, -2.8), tuft);
        c.drawLine(o, o + const Offset(1.2, -2), tuft);
      }
    }
    if (town == Towns.isles) {
      c.restore();
      // A soft grassy lip along the island's edge.
      c.drawPath(
        _islandEdge(view),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF6FB49A),
      );
    }
    if (town == Towns.harbour) {
      // The beach along the harbour front; the sea is drawn live on top.
      final sand = Path()..moveTo(view.left - 4, view.bottom + 4);
      for (var x = view.left - 4; x <= view.right + 4; x += 4) {
        sand.lineTo(x, Harbour.shore(x) - 7);
      }
      sand
        ..lineTo(view.right + 4, view.bottom + 4)
        ..close();
      c.drawPath(
        sand,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 0),
            const Offset(0, 60),
            [const Color(0xFFD9C3A0), const Color(0xFFB59C86)],
          ),
      );
    }
  }

  /// Lower edge of the floating island: a rounded V under the town.
  static double _edgeY(double x) =>
      56 * (1 - x.abs() / 118) + 2 * math.sin(x / 9);

  static Path _island(Rect view) {
    final p = Path()..moveTo(view.left - 4, view.top - 4);
    p.lineTo(view.right + 4, view.top - 4);
    for (var x = view.right + 4; x >= view.left - 4; x -= 3) {
      p.lineTo(x, _edgeY(x));
    }
    return p..close();
  }

  static Path _islandEdge(Rect view) {
    final p = Path()..moveTo(view.left - 4, _edgeY(view.left - 4));
    for (var x = view.left - 4; x <= view.right + 4; x += 3) {
      p.lineTo(x, _edgeY(x));
    }
    return p;
  }

  static Path _islandUnderside(Rect view) {
    final p = Path()..moveTo(view.left - 4, _edgeY(view.left - 4));
    for (var x = view.left - 4; x <= view.right + 4; x += 3) {
      p.lineTo(x, _edgeY(x));
    }
    for (var x = view.right + 4; x >= view.left - 4; x -= 5) {
      final depth = 16 + 14 * (1 - x.abs() / 118) + 5 * math.sin(x / 7);
      p.lineTo(x, _edgeY(x) + depth);
    }
    return p..close();
  }

  static void _farIslands(Canvas c, Rect view) {
    for (final (x, y, w) in const [
      (-80.0, -84.0, 46.0),
      (-20.0, -92.0, 30.0),
      (40.0, -86.0, 54.0),
      (95.0, -80.0, 34.0),
    ]) {
      final rock = Path()
        ..moveTo(x - w / 2, y)
        ..quadraticBezierTo(x, y + w * 0.55, x + w / 2, y)
        ..close();
      c.drawPath(rock, Paint()..color = const Color(0xFF2A2463));
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.18),
        Paint()..color = const Color(0xFF34507A),
      );
      c.drawCircle(
        Offset(x + w * 0.15, y - 1.5),
        1.4,
        Paint()
          ..shader = ui.Gradient.radial(Offset(x + w * 0.15, y - 1.5), 3, [
            _warm,
            _warm.withValues(alpha: 0),
          ]),
      );
    }
    // A bank of soft cloud under the far islands.
    c.drawRect(
      Rect.fromLTRB(view.left, -78, view.right, -60),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -80),
          const Offset(0, -60),
          [const Color(0x00C8BEFF), const Color(0x40C8BEFF)],
        ),
    );
  }

  static Tile _tileAt(Offset w) {
    // Inverse of tileCenter.
    final a = w.dx / 16;
    final b = w.dy / 8 + 6;
    return (c: ((a + b) / 2).round(), r: ((b - a) / 2).round());
  }

  static Path _diamond(Offset p, double k) {
    final hw = TownWorld.tileW / 2 * k;
    final hh = TownWorld.tileH / 2 * k;
    return Path()
      ..moveTo(p.dx, p.dy - hh)
      ..lineTo(p.dx + hw, p.dy)
      ..lineTo(p.dx, p.dy + hh)
      ..lineTo(p.dx - hw, p.dy)
      ..close();
  }

  /// Test seam: forget the cached ground.
  @visibleForTesting
  static void reset() {
    _image?.dispose();
    _image = null;
    _key = null;
  }
}

/// Where the Harbour's sea meets the land: the front corners of the map.
abstract final class Harbour {
  /// Shoreline height at world x, at a middling tide.
  static double shore(double x) => 68 - x.abs() / 2;

  /// The sea rises with the tide: up to about 4 world units at high tide.
  static double waterline(double x, double tide, double t) =>
      shore(x) - (tide - 1.2) * 6 + math.sin(x / 7 + t * 1.6) * 0.8;

  /// Boats' moorings, in the water on either side.
  static const List<Offset> moorings = [Offset(-86, 46), Offset(84, 44)];
}
