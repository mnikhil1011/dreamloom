import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/ui/minigames/bottle_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays a whole game at 60 fps; [brain] may tap each frame.
BottleGame playBottle(int seed, void Function(BottleGame) brain) {
  final g = BottleGame(random: DartRandomSource(seed));
  while (!g.over) {
    brain(g);
    g.step(1 / 60);
    g.events.clear();
  }
  return g;
}

/// Taps every nightmare the moment its ring is snug.
void onBeat(BottleGame g) {
  for (final d in g.drifters.toList()) {
    if (d.state != DrifterState.drifting) continue;
    final r = g.ringOf(d);
    if (r <= 1.05 && r >= BottleGame.perfectLow) g.tap(d.x, d.y);
  }
}

/// Taps everything as soon as it appears.
void hasty(BottleGame g) {
  for (final d in g.drifters.toList()) {
    if (d.state == DrifterState.drifting && d.age > 0.45) g.tap(d.x, d.y);
  }
}

Drifter place(
  BottleGame g, {
  double ring = 1.0,
  MistKind kind = MistKind.puff,
}) {
  // The age at which the ring is [ring] body radii.
  final t =
      (BottleGame.ringStart - ring) /
      (BottleGame.ringStart - BottleGame.ringEnd);
  return g.pool.first
    ..alive = true
    ..state = DrifterState.drifting
    ..kind = kind
    ..x = 0.5
    ..y = 0.6
    ..vx = 0
    ..vy = 0
    ..age = t * g.beat;
}

void main() {
  group('Bottle the Nightmare logic', () {
    test('the same seed gives the same game', () {
      expect(playBottle(4, onBeat).score, playBottle(4, onBeat).score);
    });

    test('a tap as the ring closes bottles the nightmare', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      final d = place(g, ring: 1.0);
      expect(g.tap(0.5, 0.6), CatchGrade.perfect);
      expect(d.state, DrifterState.caught);
      expect(g.caught, 1);
      expect(g.jar[MistKind.puff], 1);
      expect(g.events.single.kind, BottleEventKind.caught);
    });

    test('a little off the beat is still good', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      place(g, ring: 1.25);
      expect(g.tap(0.5, 0.6), CatchGrade.good);
      expect(g.perfects, 0);
    });

    test('too early or too late startles it away', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      final d = place(g, ring: 2.0);
      expect(g.tap(0.5, 0.6), CatchGrade.early);
      expect(d.state, DrifterState.fleeing);
      expect(g.caught, 0);
      expect(g.misses, 1);
      final g2 = BottleGame(random: const FixedRandomSource(0.5));
      place(g2, ring: 0.6);
      expect(g2.tap(0.5, 0.6), CatchGrade.late);
    });

    test('a tap far from any nightmare does nothing', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      place(g);
      expect(g.tap(0.05, 0.05), CatchGrade.none);
      expect(g.misses, 0);
    });

    test('three of a kind brew a tamed nightmare (a bonus point)', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      for (var i = 0; i < 3; i++) {
        place(g, kind: MistKind.wisp);
        g.tap(0.5, 0.6);
        g.pool.first.alive = false;
      }
      expect(g.trios, 1);
      expect(g.score, 4);
      expect(g.events.where((e) => e.kind == BottleEventKind.trio).length, 1);
    });

    test('a nightmare left alone slips away', () {
      final g = BottleGame(random: const FixedRandomSource(0.5));
      final d = place(g);
      d.age = BottleGame.patience - 0.01;
      g.step(0.05);
      expect(d.state, DrifterState.fleeing);
      expect(g.escaped, 1);
    });

    test('a caught nightmare flies into the jar and frees its slot', () {
      final g = BottleGame(random: const FixedRandomSource(0.99));
      final d = place(g);
      g.tap(0.5, 0.6);
      final (x0, _) = g.flightPos(d);
      expect(x0, closeTo(0.5, 1e-9));
      for (var i = 0; i < 40; i++) {
        g.step(1 / 60);
      }
      expect(d.alive, isFalse);
    });

    test('the game lasts its 30 seconds; the pool never grows', () {
      final g = playBottle(2, (_) {});
      expect(g.time, closeTo(BottleGame.defaultDuration, 0.05));
      expect(g.pool.length, BottleGame.poolSize);
    });

    test('reduced motion slows the beat and the drift', () {
      final a = BottleGame(random: DartRandomSource(1));
      final b = BottleGame(random: DartRandomSource(1), reducedMotion: true);
      expect(b.beat, greaterThan(a.beat));
    });

    test('timing matters: on the beat earns gold, hasty taps do not', () {
      final def = Minigames.byId['bottle']!;
      for (var seed = 1; seed <= 5; seed++) {
        final good = playBottle(seed, onBeat);
        final bad = playBottle(seed, hasty);
        expect(good.score, greaterThanOrEqualTo(def.thresholds[2]));
        expect(bad.score, lessThan(def.thresholds[0]));
      }
    });
  });
}
