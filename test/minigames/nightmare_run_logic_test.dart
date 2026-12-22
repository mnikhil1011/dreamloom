import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/ui/minigames/minigame_session.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays a whole run at 60 fps with [brain] steering each frame.
NightmareRun play(
  int seed,
  void Function(NightmareRun) brain, {
  bool reduced = false,
}) {
  final run = NightmareRun(
    random: DartRandomSource(seed),
    reducedMotion: reduced,
  );
  while (!run.over) {
    brain(run);
    run.step(1 / 60);
    run.events.clear();
  }
  return run;
}

/// Never moves.
void idle(NightmareRun r) {}

/// Looks ahead: picks the lane position with the most motes and no
/// nightmares coming down on it.
void skilled(NightmareRun r) {
  var best = r.x;
  var bestScore = double.negativeInfinity;
  for (var c = 0.06; c <= 0.94; c += 0.02) {
    var v = -(c - r.x).abs() * 0.3;
    final lo = (c < r.x ? c : r.x) - 0.12;
    final hi = (c < r.x ? r.x : c) + 0.12;
    for (final o in r.objects) {
      final ahead = r.playerY - o.y;
      if (ahead < -0.12 || ahead > 1.0) continue;
      if (o.kind == RunThing.nightmare) {
        // Anything on the way there, or where we end up, is danger.
        if (ahead < 0.35 && o.x > lo && o.x < hi) v -= 40;
        if ((o.x - c).abs() < 0.14) v -= 12 / (0.15 + ahead.clamp(0, 1));
      } else if ((o.x - c).abs() < 0.07 && ahead > 0) {
        v += 2 / (0.2 + ahead);
      }
    }
    if (v > bestScore) {
      bestScore = v;
      best = c;
    }
  }
  r.steer(best);
}

void main() {
  group('Nightmare Run logic', () {
    test('the same seed gives the same run', () {
      final a = play(3, skilled);
      final b = play(3, skilled);
      expect(a.score, b.score);
      expect(a.hits, b.hits);
      expect(a.motes, b.motes);
    });

    test('a nightmare on the player costs a heart and the combo', () {
      final run = NightmareRun(random: const FixedRandomSource(0.99));
      run.combo = 7;
      final o = run.pool.first
        ..alive = true
        ..kind = RunThing.nightmare
        ..x = run.x
        ..y = run.playerY - 0.02;
      run.step(1 / 60);
      expect(o.alive, isFalse);
      expect(run.hearts, NightmareRun.maxHearts - 1);
      expect(run.combo, 0);
      expect(run.invulnerable, greaterThan(1));
      expect(run.events.map((e) => e.kind), contains(RunEventKind.hit));
    });

    test('a hit is followed by a moment of safety', () {
      final run = NightmareRun(random: const FixedRandomSource(0.99));
      for (var k = 0; k < 2; k++) {
        run.pool[k]
          ..alive = true
          ..kind = RunThing.nightmare
          ..x = run.x
          ..y = run.playerY - 0.01 * k;
      }
      run.step(1 / 60);
      expect(run.hearts, NightmareRun.maxHearts - 1);
    });

    test('a nightmare beside the player is dodged and scores', () {
      final run = NightmareRun(random: const FixedRandomSource(0.99));
      run.pool.first
        ..alive = true
        ..kind = RunThing.nightmare
        ..x = 0.9
        ..y = run.playerY;
      for (var i = 0; i < 30; i++) {
        run.step(1 / 60);
      }
      expect(run.hearts, NightmareRun.maxHearts);
      expect(run.dodged, 1);
      expect(run.score, NightmareRun.dodgePoints);
    });

    test('motes are collected, build a combo and raise the multiplier', () {
      final run = NightmareRun(random: const FixedRandomSource(0.99));
      for (var k = 0; k < 6; k++) {
        run.pool[k]
          ..alive = true
          ..kind = RunThing.mote
          ..x = run.x
          ..y = run.playerY;
        run.step(1 / 60);
      }
      expect(run.motes, 6);
      expect(run.combo, 6);
      expect(run.multiplier, 2);
      // Four at x1, then the fifth raises it: 4x10 + 2x20.
      expect(run.score, 4 * 10 + 2 * 20);
      expect(run.events.where((e) => e.kind == RunEventKind.comboUp).length, 1);
    });

    test('three hits end the run; surviving pays a heart bonus', () {
      final lost = play(5, (r) {
        // Walk into everything.
        final n = r.objects
            .where((o) => o.kind == RunThing.nightmare)
            .fold<RunObject?>(null, (a, o) => a == null || o.y > a.y ? o : a);
        if (n != null) r.steer(n.x);
      });
      expect(lost.hearts, 0);
      expect(lost.survived, isFalse);
      expect(lost.time, lessThan(NightmareRun.defaultDuration));

      final kept = play(5, skilled);
      expect(kept.survived, isTrue);
      expect(kept.time, closeTo(NightmareRun.defaultDuration, 0.05));
    });

    test('the speed ramps up over the run', () {
      final run = NightmareRun(random: DartRandomSource(1));
      final start = run.fallSpeed;
      run.time = NightmareRun.defaultDuration * 0.9;
      expect(run.fallSpeed, greaterThan(start * 2));
    });

    test('reduced motion is slower', () {
      final a = NightmareRun(random: DartRandomSource(1));
      final b = NightmareRun(random: DartRandomSource(1), reducedMotion: true);
      expect(b.fallSpeed, lessThan(a.fallSpeed));
    });

    test('a long stall is split, so nothing passes through the player', () {
      final run = NightmareRun(random: const FixedRandomSource(0.99));
      run.pool.first
        ..alive = true
        ..kind = RunThing.nightmare
        ..x = run.x
        ..y = run.playerY - 0.1;
      run.step(5);
      expect(run.hearts, NightmareRun.maxHearts - 1);
    });

    test('leaving early keeps the score but not the hearts bonus', () {
      final run = NightmareRun(random: DartRandomSource(1))..score = 120;
      run.endNow();
      expect(run.over, isTrue);
      expect(run.score, 120);
      run.step(1);
      expect(run.score, 120);
    });

    test('the pool never grows', () {
      final run = play(9, idle);
      expect(run.pool.length, NightmareRun.poolSize);
    });

    test('steering stays inside the lane', () {
      final run = NightmareRun(random: DartRandomSource(1));
      run.steer(-3);
      expect(run.targetX, NightmareRun.playerRadius);
      run.nudge(10);
      expect(run.targetX, 1 - NightmareRun.playerRadius);
    });

    test('scores land in the engine tiers: idle bronze, skilled gold', () {
      const kind = MinigameKind.nightmareRun;
      final def = Minigames.byId[kind.id]!;
      var idleTotal = 0;
      var skilledTotal = 0;
      for (var seed = 1; seed <= 6; seed++) {
        final i = play(seed, idle);
        final s = play(seed, skilled);
        idleTotal += i.score;
        skilledTotal += s.score;
        expect(s.score, greaterThan(i.score), reason: 'seed $seed');
      }
      final idleAvg = idleTotal / 6;
      final skilledAvg = skilledTotal / 6;
      expect(idleAvg, lessThan(def.thresholds[1]));
      expect(skilledAvg, greaterThanOrEqualTo(def.thresholds[2]));
    });
  });

  group('score to tier', () {
    test('Nightmare Run maps scores as the engine pays them', () {
      const k = MinigameKind.nightmareRun;
      expect(belowBronze(k, 99), isTrue);
      expect(belowBronze(k, 100), isFalse);
      expect(tierForScore(k, 0).name, 'bronze');
      expect(tierForScore(k, 399).name, 'bronze');
      expect(tierForScore(k, 400).name, 'silver');
      expect(tierForScore(k, 899).name, 'silver');
      expect(tierForScore(k, 900).name, 'gold');
    });

    test('Bottle the Nightmare maps catches as the engine pays them', () {
      const k = MinigameKind.bottle;
      expect(belowBronze(k, 2), isTrue);
      expect(tierForScore(k, 3).name, 'bronze');
      expect(tierForScore(k, 6).name, 'silver');
      expect(tierForScore(k, 9).name, 'gold');
    });
  });
}
