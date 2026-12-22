import 'dart:math' as math;

import '../../core/clock.dart';

/// What a falling thing is.
enum RunThing { nightmare, mote }

/// One falling thing. Instances are pooled: [alive] marks the ones in use.
class RunObject {
  RunThing kind = RunThing.mote;
  double x = 0;
  double y = 0;
  double vx = 0;

  /// Animation phase, so the puffs don't wobble in step.
  double phase = 0;
  bool alive = false;
}

enum RunEventKind { mote, hit, dodge, comboUp, over }

/// Something the screen reacts to (particles, shake, sounds). Read
/// [NightmareRun.events] after each [NightmareRun.step].
class RunEvent {
  const RunEvent(this.kind, this.x, this.y, {this.value = 0});
  final RunEventKind kind;
  final double x;
  final double y;

  /// Points earned, or the new multiplier for [RunEventKind.comboUp].
  final int value;
}

/// Nightmare Run: the sleepwalking dreamer (Luma carries the lantern)
/// glides along a dreamy lane, steered left and right. Storm-puff
/// nightmares fall and must be dodged; dream motes are collected. The
/// speed rises; three hearts. Pure logic: no Flutter, an injected random
/// source and time passed in, so every run is reproducible.
///
/// World units: the lane is 1 wide and [aspect] tall (y grows downwards).
class NightmareRun {
  NightmareRun({
    required this.random,
    this.duration = defaultDuration,
    this.aspect = 1.8,
    this.reducedMotion = false,
  }) {
    for (var i = 0; i < poolSize; i++) {
      _pool.add(RunObject());
    }
  }

  static const double defaultDuration = 50;
  static const int maxHearts = 3;
  static const int poolSize = 40;

  /// Player and thing sizes (radii), in lane widths.
  static const double playerRadius = 0.06;
  static const double nightmareRadius = 0.065;
  static const double moteRadius = 0.035;

  /// Collisions are a little kind: a nightmare must really overlap.
  static const double hitForgiveness = 0.75;

  /// Motes are pulled in from a little further.
  static const double moteReach = 1.5;

  /// Seconds of safety after a hit.
  static const double invulnerableSeconds = 1.3;

  /// Points.
  static const int motePoints = 10;
  static const int dodgePoints = 5;
  static const int heartBonus = 50;

  /// Motes in a row (no hit) for each step of the multiplier, up to
  /// [maxMultiplier].
  static const int comboStep = 5;
  static const int maxMultiplier = 5;

  final RandomSource random;
  final double duration;
  double aspect;
  final bool reducedMotion;

  final List<RunObject> _pool = [];

  double time = 0;
  int hearts = maxHearts;
  int score = 0;
  int combo = 0;
  int bestCombo = 0;
  int motes = 0;
  int dodged = 0;
  int hits = 0;
  bool over = false;

  /// Whether the run ended by time (not by losing every heart).
  bool survived = false;

  /// Player position: [x] eases towards [targetX].
  double x = 0.5;
  double targetX = 0.5;
  double invulnerable = 0;

  double _nextNightmare = 1.2;
  double _nextMote = 0.4;

  final List<RunEvent> events = [];

  /// Things in use (the pool's live part).
  Iterable<RunObject> get objects => _pool.where((o) => o.alive);
  List<RunObject> get pool => _pool;

  double get playerY => aspect * 0.82;

  /// 1 at the start, rising to about 2.4 at the end.
  double get speedFactor => 1 + 1.4 * (time / duration).clamp(0.0, 1.0);

  /// Lane widths a second that things fall.
  double get fallSpeed => 0.42 * speedFactor * (reducedMotion ? 0.7 : 1);

  int get multiplier => math.min(maxMultiplier, 1 + combo ~/ comboStep).toInt();

  double get progress => (time / duration).clamp(0.0, 1.0);

  /// Steers towards [laneX] (0 = left edge, 1 = right edge).
  void steer(double laneX) {
    targetX = laneX.clamp(playerRadius, 1 - playerRadius);
  }

  /// Moves the player by [dx] lane widths (a drag).
  void nudge(double dx) => steer(targetX + dx);

  double _rand() => random.nextDouble();

  RunObject? _spawn(RunThing kind, double atX) {
    for (final o in _pool) {
      if (o.alive) continue;
      o
        ..alive = true
        ..kind = kind
        ..x = atX
        ..y = -0.1
        ..vx = 0
        ..phase = _rand() * math.pi * 2;
      return o;
    }
    return null;
  }

  void _spawnNightmare() {
    final nx = 0.08 + _rand() * 0.84;
    final o = _spawn(RunThing.nightmare, nx);
    // After the first stretch some nightmares drift sideways.
    if (o != null && time > 15 && _rand() < 0.4) {
      o.vx = (_rand() - 0.5) * 0.25 * speedFactor;
    }
  }

  void _spawnMote() {
    // Keep motes clear of a nightmare that just appeared.
    var mx = 0.08 + _rand() * 0.84;
    for (final o in _pool) {
      if (o.alive && o.kind == RunThing.nightmare && o.y < 0.15) {
        if ((o.x - mx).abs() < 0.15) mx = (mx + 0.4) % 0.84 + 0.08;
      }
    }
    _spawn(RunThing.mote, mx);
  }

  /// Advances the run by [dt] seconds.
  void step(double dt) {
    if (over || dt <= 0) return;
    // Long frames (a stall) are split so nothing tunnels through.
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
    invulnerable = math.max(0, invulnerable - dt);

    // The player eases towards the finger.
    final ease = 1 - math.exp(-dt * 18);
    x += (targetX - x) * ease;

    _nextNightmare -= dt;
    if (_nextNightmare <= 0) {
      _spawnNightmare();
      // From one every 1.0 s down to one every 0.4 s.
      final gap = 1.0 - 0.6 * progress;
      _nextNightmare = gap * (0.8 + _rand() * 0.4);
    }
    _nextMote -= dt;
    if (_nextMote <= 0) {
      _spawnMote();
      _nextMote = 0.75 + _rand() * 0.3;
    }

    final fall = fallSpeed;
    final py = playerY;
    for (final o in _pool) {
      if (!o.alive) continue;
      final prevY = o.y;
      o.y += fall * dt * (o.kind == RunThing.mote ? 0.85 : 1);
      if (o.vx != 0) {
        o.x += o.vx * dt;
        if (o.x < 0.06 || o.x > 0.94) {
          o.vx = -o.vx;
          o.x = o.x.clamp(0.06, 0.94);
        }
      }
      final dx = o.x - x;
      final dy = o.y - py;
      final d2 = dx * dx + dy * dy;
      if (o.kind == RunThing.mote) {
        final reach = (playerRadius + moteRadius) * moteReach;
        if (d2 < reach * reach) {
          o.alive = false;
          motes++;
          combo++;
          bestCombo = math.max(bestCombo, combo);
          final m = multiplier;
          final pts = motePoints * m;
          score += pts;
          events.add(RunEvent(RunEventKind.mote, o.x, o.y, value: pts));
          // The multiplier went up with this mote.
          if (combo % comboStep == 0 && combo ~/ comboStep < maxMultiplier) {
            events.add(
              RunEvent(RunEventKind.comboUp, x, py, value: multiplier),
            );
          }
        }
      } else {
        final reach = (playerRadius + nightmareRadius) * hitForgiveness;
        if (invulnerable <= 0 && d2 < reach * reach) {
          o.alive = false;
          _hit(o);
          if (over) return;
          continue;
        }
        // Passed the dreamer without touching: a dodge.
        if (prevY <= py + nightmareRadius && o.y > py + nightmareRadius) {
          dodged++;
          score += dodgePoints;
          events.add(RunEvent(RunEventKind.dodge, o.x, py, value: dodgePoints));
        }
      }
      if (o.y > aspect + 0.15) o.alive = false;
    }

    if (time >= duration) {
      survived = true;
      _end();
    }
  }

  void _hit(RunObject o) {
    hearts--;
    hits++;
    combo = 0;
    invulnerable = invulnerableSeconds;
    events.add(RunEvent(RunEventKind.hit, o.x, o.y));
    if (hearts <= 0) _end();
  }

  void _end({bool early = false}) {
    if (over) return;
    over = true;
    // Hearts kept to the end are worth a bonus (not when leaving early).
    if (!early) score += hearts * heartBonus;
    events.add(RunEvent(RunEventKind.over, x, playerY, value: score));
  }

  /// Ends the run now (the player left early); the score so far counts,
  /// without the hearts bonus.
  void endNow() => _end(early: true);
}
