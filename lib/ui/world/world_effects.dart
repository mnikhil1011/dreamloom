import 'dart:math' as math;
import 'dart:ui' as ui;

import 'world_camera.dart';

/// A soft round light, made once and drawn many times with `drawAtlas`
/// (fireflies, sparks, dream motes).
class GlowDot {
  GlowDot._(this.image);

  static GlowDot? _shared;

  /// One shared 64² dot for every world view.
  static GlowDot get shared => _shared ??= GlowDot._(_make());

  final ui.Image image;
  ui.Rect get src => const ui.Rect.fromLTWH(0, 0, 64, 64);

  static ui.Image _make() {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawCircle(
      const ui.Offset(32, 32),
      32,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(32, 32),
          32,
          const [
            ui.Color(0xFFFFFFFF),
            ui.Color(0xCCFFFFFF),
            ui.Color(0x33FFFFFF),
            ui.Color(0x00FFFFFF),
          ],
          const [0, 0.18, 0.5, 1],
        ),
    );
    return rec.endRecording().toImageSync(64, 64);
  }
}

class _Firefly {
  _Firefly(this.home, this.phase, this.speed, this.height);
  final WorldPoint home;
  final double phase;
  final double speed;
  final double height;
}

/// Fireflies drifting over the meadow, each blinking on its own rhythm.
class Fireflies {
  Fireflies({required this.radius, this.count = 36, int seed = 7}) {
    final r = math.Random(seed);
    for (var i = 0; i < count; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble()) * radius;
      _flies.add(
        _Firefly(
          WorldPoint(math.cos(a) * d, math.sin(a) * d),
          r.nextDouble() * 100,
          0.3 + r.nextDouble() * 0.5,
          0.25 + r.nextDouble() * 1.4,
        ),
      );
    }
  }

  final double radius;
  final int count;
  final _flies = <_Firefly>[];

  /// (world position, brightness 0..1) of the first [cap] flies at [t].
  Iterable<(WorldPoint, double)> at(double t, int cap) sync* {
    for (var i = 0; i < math.min(cap, _flies.length); i++) {
      final f = _flies[i];
      final s = t * f.speed + f.phase;
      final p = WorldPoint(
        f.home.x + math.sin(s * 0.9) * 0.9 + math.sin(s * 2.3) * 0.2,
        f.home.z + math.cos(s * 0.7) * 0.9,
        f.height + math.sin(s * 1.7) * 0.25,
      );
      // Mostly on, with a slow breathe and an occasional blink-out.
      final b = 0.55 + 0.45 * math.sin(s * 2.6);
      yield (p, b * b);
    }
  }
}

class Particle {
  Particle({
    required this.pos,
    required this.vel,
    required this.life,
    required this.color,
    this.size = 10,
    this.gravity = 260,
  });

  /// Screen-space position relative to the burst's world anchor.
  ui.Offset pos;
  ui.Offset vel;
  double age = 0;
  final double life;
  final ui.Color color;
  final double size;
  final double gravity;
  late WorldPoint anchor;
}

/// Short bursts (coins, dreams, sparkles) tied to a world point, so they
/// stay put while the camera moves.
class ParticleSystem {
  ParticleSystem({int seed = 3}) : _r = math.Random(seed);

  final math.Random _r;
  final particles = <Particle>[];

  /// Spawns [count] sparks at [at], respecting [cap] live particles.
  void burst(
    WorldPoint at, {
    int count = 14,
    ui.Color color = const ui.Color(0xFFFFE7A3),
    int cap = 160,
    double speed = 220,
  }) {
    final n = math.min(count, cap - particles.length);
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (_r.nextDouble() - 0.5) * math.pi * 1.2;
      final v = speed * (0.4 + _r.nextDouble() * 0.6);
      particles.add(
        Particle(
          pos: ui.Offset.zero,
          vel: ui.Offset(math.cos(a) * v, math.sin(a) * v),
          life: 0.6 + _r.nextDouble() * 0.5,
          color: color,
          size: 7 + _r.nextDouble() * 9,
        )..anchor = at,
      );
    }
  }

  void update(double dt) {
    for (final p in particles) {
      p.age += dt;
      p.vel = ui.Offset(p.vel.dx * (1 - 1.5 * dt), p.vel.dy + p.gravity * dt);
      p.pos += p.vel * dt;
    }
    particles.removeWhere((p) => p.age >= p.life);
  }
}
