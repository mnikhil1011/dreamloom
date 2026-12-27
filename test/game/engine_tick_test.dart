import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  const rng = FixedRandomSource(0.5);

  group('manual looms', () {
    test('a loom without a helper does nothing until tapped', () {
      final s = gameWithOneLoom(0, level: 1);
      final after = Engine.tick(s, 5, t0, rng);
      expect(after.dreamlight, 0);
    });

    test('a tap runs exactly one cycle', () {
      var s = gameWithOneLoom(1, level: 2); // 3 s cycle, 9 x 2 per cycle
      s = Engine.tapLoom(s, 1, t0);
      expect(s.looms[1].running, isTrue);
      s = Engine.tick(s, 2.9, t0, rng);
      expect(s.porch, 0);
      s = Engine.tick(s, 0.2, t0, rng);
      expect(s.porch, 18, reason: 'the dreams wait on the porch');
      expect(s.dreamlight, 0, reason: 'nothing pays until the Post');
      expect(s.looms[1].running, isFalse);
      s = Engine.tick(s, 10, t0, rng);
      expect(s.porch, 18, reason: 'no second cycle without a tap');
      // One hand-sent delivery round takes them to town.
      s = Engine.tapPost(s, t0);
      s = Engine.tick(s, 4.1, t0, rng);
      expect(s.dreamlight, closeTo(18 * grown * home, 1e-9));
      expect(s.porch, 0);
    });

    test('tapping a running loom queues the next spin (up to 3)', () {
      var s = Engine.tapLoom(gameWithOneLoom(1, level: 1), 1, t0);
      s = Engine.tick(s, 1, t0, rng);
      final progress = s.looms[1].progress;
      var again = s;
      for (var i = 0; i < 5; i++) {
        again = Engine.tapLoom(again, 1, t0);
      }
      // Not restarted; three taps saved and counted, the rest refused.
      expect(again.looms[1].progress, progress);
      expect(again.looms[1].queued, StationState.maxQueue);
      expect(again.stats.taps, s.stats.taps + StationState.maxQueue);
    });

    test('queued spins run one after another and none is lost', () {
      var s = gameWithOneLoom(0, level: 1);
      final woven = s.stats.woven;
      for (var i = 0; i < 4; i++) {
        s = Engine.tapLoom(s, 0, t0);
      }
      expect(s.looms[0].queued, 3);
      for (var i = 0; i < 60; i++) {
        s = Engine.tick(s, 0.1, t0, rng);
      }
      expect(s.looms[0].queued, 0);
      expect(s.looms[0].running, isFalse);
      expect(s.stats.woven - woven, closeTo(4, 1e-9));
    });

    test('the well and the Post queue taps too', () {
      var s = withTown(gameWithOneLoom(0, level: 1)).copyWith(porch: 50);
      final draws = s.stats.wellDraws;
      for (var i = 0; i < 4; i++) {
        s = Engine.tapWell(s, t0);
        s = Engine.tapPost(s, t0);
      }
      expect(s.well.queued, 3);
      expect(s.post.queued, 3);
      for (var i = 0; i < 300; i++) {
        s = Engine.tick(s, 0.1, t0, rng);
      }
      expect(s.well.queued, 0);
      expect(s.post.queued, 0);
      expect(s.stats.wellDraws - draws, 4);
    });

    test('tapping a locked loom or a helper loom does nothing', () {
      final s = gameWithOneLoom(1, level: 1);
      expect(identical(Engine.tapLoom(s, 0, t0), s), isTrue);
      final h = gameWithOneLoom(1, level: 1, helper: true);
      expect(identical(Engine.tapLoom(h, 1, t0), h), isTrue);
    });

    test('taps are counted', () {
      var s = gameWithOneLoom(0, level: 1);
      s = Engine.tapLoom(s, 0, t0);
      expect(s.stats.taps, 1);
    });
  });

  group('helper looms', () {
    test('run on their own at the full rate', () {
      var s = gameWithOneLoom(1, level: 3, helper: true); // 27 per 3 s
      for (var i = 0; i < 300; i++) {
        s = Engine.tick(s, 0.1, t0, rng);
      }
      expect(s.dreamlight, closeTo(270 * grown * home, 1e-6));
    });

    test('flow steadily through one long tick', () {
      var s = gameWithOneLoom(0, level: 1, helper: true); // 1 per 1 s
      s = Engine.tick(s, 3.5, t0, rng);
      expect(s.dreamlight, closeTo(3.5 * grown * home, 1e-9));
      expect(s.looms[0].progress, closeTo(0.5, 1e-9));
      s = Engine.tick(s, 0.5, t0, rng);
      expect(s.dreamlight, closeTo(4 * grown * home, 1e-9));
    });

    test('fast looms below the floor earn the exact rate', () {
      var s = gameWithOneLoom(0, level: 400, helper: true);
      final rate = Economy.loomRate(s, 0, boosted: false);
      for (var i = 0; i < 100; i++) {
        s = Engine.tick(s, 0.1, t0, rng);
      }
      expect(s.dreamlight, closeTo(rate * 10 * home, rate * 0.3));
    });

    test('boost doubles earnings only while active', () {
      final base = gameWithOneLoom(0, level: 1, helper: true);
      final boosted = Engine.addBoost(base, t0, 1);
      final a = Engine.tick(base, 1, t0, rng);
      final b = Engine.tick(boosted, 1, t0, rng);
      expect(b.dreamlight, a.dreamlight * 2);
      final later = t0.add(const Duration(hours: 2));
      final c = Engine.tick(boosted, 1, later, rng);
      expect(c.dreamlight, a.dreamlight);
    });
  });

  group('tick bookkeeping', () {
    test('earnings add to dreamlight, and the total', () {
      var s = gameWithOneLoom(
        0,
        level: 1,
        helper: true,
      ).copyWith(totalEarned: 100);
      s = Engine.tick(s, 2, t0, rng);
      expect(s.dreamlight, closeTo(2 * grown * home, 1e-9));
      expect(s.totalEarned, closeTo(100 + 2 * grown * home, 1e-9));
    });

    test('updates last-seen time', () {
      final s = gameWithOneLoom(0, level: 1);
      final later = t0.add(const Duration(seconds: 5));
      expect(Engine.tick(s, 0.1, later, rng).lastSeenMs, ms(later));
    });

    test('zero, negative and NaN dt change nothing', () {
      final s = gameWithOneLoom(0, level: 1, helper: true);
      expect(identical(Engine.tick(s, 0, t0, rng), s), isTrue);
      expect(identical(Engine.tick(s, -1, t0, rng), s), isTrue);
      expect(identical(Engine.tick(s, double.nan, t0, rng), s), isTrue);
    });

    test('a huge dt is clamped to the max tick', () {
      final s = gameWithOneLoom(0, level: 1, helper: true);
      final after = Engine.tick(s, 1e9, t0, rng);
      expect(
        after.dreamlight,
        closeTo(Engine.maxTickSeconds * grown * home, 1e-9),
      );
    });

    test('dreamlight never exceeds the cap', () {
      final s = gameWithLooms(
        level: 400,
        helpers: true,
      ).copyWith(dreamlight: 1e300, totalEarned: 1e300, moonstones: 1000000);
      final after = Engine.tick(s, 10, t0, rng);
      expect(after.dreamlight, Balance.valueCap);
      expect(after.totalEarned, Balance.valueCap);
      expect(after.dreamlight.isFinite, isTrue);
    });

    test('addEarnings ignores NaN and negatives', () {
      final s = freshGame();
      expect(identical(Engine.addEarnings(s, double.nan), s), isTrue);
      expect(identical(Engine.addEarnings(s, -5), s), isTrue);
    });
  });

  group('nightmares', () {
    // They come from the Nightmare Edge (1.8).
    GameState open() {
      final g = freshGame();
      return g.copyWith(unlocked: {...g.unlocked, 'edge'});
    }

    test('none before the Nightmare Edge', () {
      final s = Engine.tick(freshGame(), 600, t0, rng);
      expect(s.nightmareVisible, isFalse);
      expect(s.nightmareCount, 0);
    });

    test('appear after the timer and fade after 20 s', () {
      var s = open().copyWith(nightmareTimer: 1);
      s = Engine.tick(s, 0.5, t0, rng);
      expect(s.nightmareVisible, isFalse);
      s = Engine.tick(s, 0.6, t0, rng);
      expect(s.nightmareVisible, isTrue);
      expect(s.nightmareCount, 1);
      expect(s.nightmareLeft, Balance.nightmareLifetimeSeconds);
      for (var i = 0; i < 199; i++) {
        s = Engine.tick(s, 0.1, t0, rng);
      }
      expect(s.nightmareVisible, isTrue);
      s = Engine.tick(s, 0.2, t0, rng);
      expect(s.nightmareVisible, isFalse);
    });

    test('next delay is between 90 and 180 s', () {
      expect(Engine.nextNightmareDelay(const FixedRandomSource(0)), 90);
      expect(Engine.nextNightmareDelay(const FixedRandomSource(0.5)), 135);
      expect(
        Engine.nextNightmareDelay(const FixedRandomSource(0.999999)),
        closeTo(180, 0.001),
      );
      expect(Engine.nextNightmareDelay(const FixedRandomSource(5)), 180);
    });

    test('the timer does not run while a nightmare is visible', () {
      var s = open().copyWith(nightmareTimer: 0.05);
      s = Engine.tick(s, 0.1, t0, rng);
      final timer = s.nightmareTimer;
      s = Engine.tick(s, 5, t0, rng);
      expect(s.nightmareTimer, timer);
    });

    test('no nightmares during the tutorial', () {
      var s = GameState.initial(ms(t0)).copyWith(nightmareTimer: 0.1);
      s = Engine.tick(s, 1, t0, rng);
      expect(s.nightmareVisible, isFalse);
    });

    test('a long session sees one every 90 to 180 s', () {
      // The clock stands still here, so the scripted first star (which
      // nightmares wait for) would never leave.
      var s = Engine.markHint(open(), MomentRules.firstStarHint);
      final r = DartRandomSource(3);
      for (var i = 0; i < 36000; i++) {
        s = Engine.tick(s, 0.1, t0, r);
      }
      // 3600 s: between 3600/200 and 3600/90 nightmares.
      expect(s.nightmareCount, inInclusiveRange(18, 40));
    });
  });

  test('a boost that is over stays over when the clock is set back', () {
    final hour = const Duration(hours: 1);
    var s = Engine.addBoost(gameWithLooms(level: 5), t0, 1);
    GameState at(DateTime t) =>
        Engine.tick(s, 0.1, t, const FixedRandomSource(0.5));
    s = at(t0.add(hour ~/ 2));
    expect(Engine.boostRemaining(s, t0.add(hour ~/ 2)), hour ~/ 2);
    s = at(t0.add(hour * 2));
    expect(Engine.isBoosted(s, t0.add(hour * 2)), isFalse);
    // Two days back: it was "2x 41h 22m" again, for as often as one likes.
    s = at(t0.subtract(hour * 48));
    expect(Engine.isBoosted(s, t0.subtract(hour * 48)), isFalse);
  });
}
