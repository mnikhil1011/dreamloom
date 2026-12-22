import 'dart:math' as math;

import '../../core/clock.dart';

/// The three kinds of little nightmare that drift about the Lab.
enum MistKind { wisp, puff, kitten }

enum DrifterState { drifting, caught, fleeing }

/// A drifting nightmare. Pooled: [alive] marks the ones in use.
class Drifter {
  MistKind kind = MistKind.wisp;
  DrifterState state = DrifterState.drifting;
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;

  /// Seconds since it appeared (its ring's beat counts from here).
  double age = 0;

  /// Seconds since it was caught or startled (for the fly-to-jar and
  /// flee animations).
  double since = 0;
  bool alive = false;

  /// Where it was when caught (the jar animation starts here).
  double fromX = 0;
  double fromY = 0;
}

/// How a tap went.
enum CatchGrade { perfect, good, early, late, none }

enum BottleEventKind { caught, missed, escaped, trio, over }

class BottleEvent {
  const BottleEvent(
    this.kind,
    this.x,
    this.y, {
    this.grade = CatchGrade.none,
    this.mist,
  });
  final BottleEventKind kind;
  final double x;
  final double y;
  final CatchGrade grade;
  final MistKind? mist;
}

/// Bottle the Nightmare: little nightmares drift about; a ring of light
/// around each one shrinks in time with a slow beat. Tap a nightmare as
/// its ring closes on it to bottle it in the jar. Too early or too late
/// startles it away. Every third of a kind brews a tamed nightmare (a
/// bonus point). Pure logic with an injected random source.
///
/// World units: 1 wide, [aspect] tall; the jar sits at the bottom.
class BottleGame {
  BottleGame({
    required this.random,
    this.duration = defaultDuration,
    this.aspect = 1.6,
    this.reducedMotion = false,
  }) {
    for (var i = 0; i < poolSize; i++) {
      _pool.add(Drifter());
    }
  }

  static const double defaultDuration = 30;
  static const int poolSize = 8;
  static const int maxOnScreen = 3;

  /// A nightmare's body radius, in widths.
  static const double radius = 0.075;

  /// The ring: from [ringStart] radii down to [ringEnd] over one beat.
  static const double ringStart = 2.6;
  static const double ringEnd = 0.5;

  /// Tap window, as the ring's size in body radii.
  static const double goodLow = 0.8;
  static const double goodHigh = 1.35;
  static const double perfectLow = 0.92;
  static const double perfectHigh = 1.12;

  /// A nightmare left alone slips away after this many seconds.
  static const double patience = 7.5;

  /// Seconds the bottling flight takes.
  static const double flightSeconds = 0.55;

  final RandomSource random;
  final double duration;
  double aspect;
  final bool reducedMotion;
  final List<Drifter> _pool = [];

  double time = 0;
  int caught = 0;
  int perfects = 0;
  int misses = 0;
  int escaped = 0;
  int trios = 0;
  int streak = 0;
  bool over = false;
  final Map<MistKind, int> jar = {for (final k in MistKind.values) k: 0};

  /// The last kinds bottled, oldest first (the jar's layers).
  final List<MistKind> layers = [];

  double _nextSpawn = 0.3;
  final List<BottleEvent> events = [];

  List<Drifter> get pool => _pool;
  Iterable<Drifter> get drifters => _pool.where((d) => d.alive);

  /// One beat of the ring, in seconds.
  double get beat => reducedMotion ? 2.0 : 1.55;

  /// Catches plus a bonus for each trio brewed.
  int get score => caught + trios;

  double get progress => (time / duration).clamp(0.0, 1.0);

  /// The jar's mouth (where bottled nightmares fly to).
  double get jarX => 0.5;
  double get jarY => aspect - 0.2;

  /// The ring's size around [d], in body radii (shrinking each beat).
  double ringOf(Drifter d) {
    final t = (d.age / beat) % 1.0;
    return ringStart + (ringEnd - ringStart) * t;
  }

  double _rand() => random.nextDouble();

  void _spawn() {
    for (final d in _pool) {
      if (d.alive) continue;
      final angle = _rand() * math.pi * 2;
      final speed = (0.05 + _rand() * 0.06) * (reducedMotion ? 0.6 : 1);
      d
        ..alive = true
        ..kind = MistKind.values[(_rand() * 3).floor().clamp(0, 2)]
        ..state = DrifterState.drifting
        ..x = 0.18 + _rand() * 0.64
        ..y = 0.2 + _rand() * (aspect - 0.75)
        ..vx = math.cos(angle) * speed
        ..vy = math.sin(angle) * speed
        // Start a little into the beat so the first ring is soon.
        ..age = beat * 0.25
        ..since = 0;
      return;
    }
  }

  /// A tap at ([tx], [ty]) in world units. Returns the grade.
  CatchGrade tap(double tx, double ty) {
    if (over) return CatchGrade.none;
    Drifter? best;
    var bestD = double.infinity;
    for (final d in _pool) {
      if (!d.alive || d.state != DrifterState.drifting) continue;
      final dx = d.x - tx;
      final dy = d.y - ty;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < radius * 1.9 && dist < bestD) {
        best = d;
        bestD = dist;
      }
    }
    if (best == null) return CatchGrade.none;
    final ring = ringOf(best);
    final CatchGrade grade;
    if (ring >= perfectLow && ring <= perfectHigh) {
      grade = CatchGrade.perfect;
    } else if (ring >= goodLow && ring <= goodHigh) {
      grade = CatchGrade.good;
    } else {
      grade = ring > goodHigh ? CatchGrade.early : CatchGrade.late;
    }
    if (grade == CatchGrade.perfect || grade == CatchGrade.good) {
      _catch(best, grade);
    } else {
      _startle(best, grade);
    }
    return grade;
  }

  void _catch(Drifter d, CatchGrade grade) {
    d
      ..state = DrifterState.caught
      ..since = 0
      ..fromX = d.x
      ..fromY = d.y;
    caught++;
    streak++;
    if (grade == CatchGrade.perfect) perfects++;
    jar[d.kind] = jar[d.kind]! + 1;
    layers.add(d.kind);
    events.add(
      BottleEvent(BottleEventKind.caught, d.x, d.y, grade: grade, mist: d.kind),
    );
    if (jar[d.kind]! % 3 == 0) {
      trios++;
      events.add(BottleEvent(BottleEventKind.trio, jarX, jarY, mist: d.kind));
    }
  }

  void _startle(Drifter d, CatchGrade grade) {
    misses++;
    streak = 0;
    final dx = d.x - 0.5;
    final dy = d.y - aspect / 2;
    final len = math.max(0.01, math.sqrt(dx * dx + dy * dy));
    d
      ..state = DrifterState.fleeing
      ..since = 0
      ..vx = dx / len * 0.9
      ..vy = dy / len * 0.9;
    events.add(BottleEvent(BottleEventKind.missed, d.x, d.y, grade: grade));
  }

  void step(double dt) {
    if (over || dt <= 0) return;
    var left = math.min(dt, 0.25);
    while (left > 0) {
      final h = math.min(left, 1 / 60);
      _step(h);
      left -= h;
      if (over) break;
    }
  }

  void _step(double dt) {
    time += dt;
    _nextSpawn -= dt;
    final drifting = _pool
        .where((d) => d.alive && d.state == DrifterState.drifting)
        .length;
    if (_nextSpawn <= 0 && drifting < maxOnScreen && time < duration - 1.2) {
      _spawn();
      _nextSpawn = 1.7 + _rand() * 0.9;
    }
    for (final d in _pool) {
      if (!d.alive) continue;
      d.age += dt;
      d.since += dt;
      switch (d.state) {
        case DrifterState.drifting:
          d.x += d.vx * dt;
          d.y += d.vy * dt;
          // A lazy wander, bouncing softly off the edges and the jar.
          if (d.x < 0.12 || d.x > 0.88) {
            d.vx = -d.vx;
            d.x = d.x.clamp(0.12, 0.88);
          }
          final floor = aspect - 0.55;
          if (d.y < 0.15 || d.y > floor) {
            d.vy = -d.vy;
            d.y = d.y.clamp(0.15, floor);
          }
          if (d.age > patience) {
            d
              ..state = DrifterState.fleeing
              ..since = 0
              ..vx = (d.x < 0.5 ? -1 : 1) * 0.7
              ..vy = -0.3;
            escaped++;
            streak = 0;
            events.add(BottleEvent(BottleEventKind.escaped, d.x, d.y));
          }
        case DrifterState.caught:
          if (d.since >= flightSeconds) d.alive = false;
        case DrifterState.fleeing:
          d.x += d.vx * dt;
          d.y += d.vy * dt;
          if (d.since > 1.2) d.alive = false;
      }
    }
    if (time >= duration) {
      over = true;
      events.add(BottleEvent(BottleEventKind.over, jarX, jarY));
    }
  }

  /// Where a caught nightmare is on its way to the jar ([since] seconds
  /// after the catch): an arc into the jar's mouth.
  (double, double) flightPos(Drifter d) {
    final t = (d.since / flightSeconds).clamp(0.0, 1.0);
    final e = t * t * (3 - 2 * t);
    final x = d.fromX + (jarX - d.fromX) * e;
    final y = d.fromY + (jarY - d.fromY) * e - math.sin(t * math.pi) * 0.18;
    return (x, y);
  }

  /// Ends the game now (the player left early); the catches count.
  void endNow() {
    if (over) return;
    over = true;
    events.add(BottleEvent(BottleEventKind.over, jarX, jarY));
  }
}
