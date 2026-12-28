import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  const hour = Duration(hours: 1);

  group('boost', () {
    test('adds an hour and stacks up to four', () {
      var s = freshGame().copyWith(stars: 1000);
      s = Engine.buyBoostWithStars(s, t0);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 1));
      expect(s.stars, 1000 - Balance.boostStarCost);
      for (var i = 0; i < 3; i++) {
        s = Engine.buyBoostWithStars(s, t0);
      }
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 4));
      expect(Engine.canAddBoost(s, t0), isFalse);
      final full = Engine.buyBoostWithStars(s, t0);
      expect(identical(full, s), isTrue, reason: 'no stars spent at the cap');
    });

    test('for ads and gems it stops at 4 h, a gift counts in full', () {
      var s = freshGame();
      s = Engine.addBoost(s, t0, 3);
      s = Engine.addBoost(s, t0, 4, most: Engine.boostCap);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 4));
      s = Engine.addBoost(s, t0, 12);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 16));
      // And nothing small ever shortens it.
      s = Engine.addBoost(s, t0, 1, most: Engine.boostCap);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 16));
    });

    test('an expired boost starts again from now', () {
      var s = freshGame().copyWith(boostEndMs: ms(t0) - 5000);
      s = Engine.addBoost(s, t0, 4);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 4));
    });

    test('not enough stars', () {
      final s = freshGame().copyWith(stars: 29);
      expect(identical(Engine.buyBoostWithStars(s, t0), s), isTrue);
    });

    test('isBoosted follows the end time', () {
      final s = Engine.addBoost(freshGame(), t0, 1);
      expect(Engine.isBoosted(s, t0), isTrue);
      expect(Engine.isBoosted(s, t0.add(hour)), isFalse);
      expect(Engine.boostRemaining(s, t0.add(hour * 2)), Duration.zero);
    });
  });

  group('dreamlight for gems', () {
    test('a bag gives hours of income for its price', () {
      final s = gameWithOneLoom(0, level: 1, helper: true).copyWith(stars: 500);
      for (var i = 0; i < LightRules.bags.length; i++) {
        final one = LightRules.buyBag(s, i, t0);
        expect(
          one.dreamlight - s.dreamlight,
          closeTo(LightRules.bags[i] * 3600 * grown, 1e-6),
        );
        expect(one.stars, 500 - LightRules.bagGems(i));
        // Bigger bags are never dearer by the hour.
        if (i > 0) {
          expect(
            LightRules.bagGems(i) / LightRules.bags[i],
            lessThanOrEqualTo(
              LightRules.bagGems(i - 1) / LightRules.bags[i - 1],
            ),
          );
        }
      }
    });

    test('refused without enough gems', () {
      final s = gameWithOneLoom(0, level: 1).copyWith(stars: 0);
      expect(identical(LightRules.buyBag(s, 0, t0), s), isTrue);
      expect(identical(LightRules.fill(s, 1e6, t0), s), isTrue);
    });

    test('fills up exactly what is missing, and nothing when enough', () {
      final s = gameWithOneLoom(
        0,
        level: 1,
        helper: true,
      ).copyWith(stars: 500, dreamlight: 100);
      for (final cost in [101.0, 5000.0, 123456.7]) {
        final n = LightRules.fill(s, cost, t0);
        expect(n.dreamlight, greaterThanOrEqualTo(cost));
        expect(n.dreamlight, closeTo(cost, cost * 1e-6));
        expect(s.stars - n.stars, LightRules.fillGems(s, cost - 100, t0));
        expect(s.stars - n.stars, greaterThan(0));
      }
      expect(identical(LightRules.fill(s, 90, t0), s), isTrue);
    });
  });

  group('daily chest', () {
    final day = const Duration(days: 1);

    test('7-day streak gives 3, 3, 4, 4, 5, 5, 16', () {
      var s = freshGame();
      final got = <int>[];
      for (var i = 0; i < 7; i++) {
        final now = t0.add(day * i);
        final status = Engine.chestStatus(s, now);
        expect(status.available, isTrue);
        expect(status.day, i + 1);
        final before = s.stars;
        s = Engine.claimChest(s, now);
        got.add(s.stars - before);
      }
      expect(got, [3, 3, 4, 4, 5, 5, 16]);
      expect(s.stats.bestChestStreak, 7);
    });

    test('after day 7 the streak starts again at day 1', () {
      var s = freshGame();
      for (var i = 0; i < 7; i++) {
        s = Engine.claimChest(s, t0.add(day * i));
      }
      expect(Engine.chestStatus(s, t0.add(day * 7)).day, 1);
    });

    test('only once per day', () {
      var s = Engine.claimChest(freshGame(), t0);
      final later = t0.add(const Duration(hours: 3));
      expect(Engine.chestStatus(s, later).available, isFalse);
      final again = Engine.claimChest(s, later);
      expect(identical(again, s), isTrue);
      s = again;
    });

    test('missed days only make it wait (1.6)', () {
      var s = freshGame();
      s = Engine.claimChest(s, t0);
      s = Engine.claimChest(s, t0.add(day));
      for (final gap in [3, 9, 60]) {
        final status = Engine.chestStatus(s, t0.add(day * gap));
        expect(status.available, isTrue);
        expect((status.day, status.waited), (3, true));
        expect(status.stars, 4);
      }
      expect(Engine.chestStatus(s, t0.add(day * 2)).waited, isFalse);
    });

    test('a clock moved backwards gives no chest', () {
      var s = Engine.claimChest(freshGame(), t0);
      expect(Engine.chestStatus(s, t0.subtract(day * 3)).available, isFalse);
    });

    test('works across a month boundary', () {
      final end = DateTime(2027, 1, 31, 23, 30);
      var s = Engine.claimChest(freshGame(at: end), end);
      final next = DateTime(2027, 2, 1, 0, 10);
      expect(Engine.chestStatus(s, next).day, 2);
    });
  });

  group('starter pack', () {
    test('offered for 72 hours from the second day', () {
      final s = Engine.skipTutorial(
        GameState.initial(ms(t0.subtract(const Duration(days: 1)))),
        t0,
      );
      expect(Engine.starterPackOffered(s, t0), isTrue);
      expect(
        Engine.starterPackOffered(s, t0.add(const Duration(hours: 71))),
        isTrue,
      );
      expect(
        Engine.starterPackOffered(s, t0.add(const Duration(hours: 72))),
        isFalse,
      );
    });

    test('not offered before the tutorial or after buying', () {
      final s = GameState.initial(ms(t0));
      expect(Engine.starterPackOffered(s, t0), isFalse);
      final bought = freshGame().copyWith(starterPackBought: true);
      expect(Engine.starterPackOffered(bought, t0), isFalse);
    });

    test('the deadline is not moved by a second tutorial finish', () {
      final s = freshGame();
      final again = Engine.skipTutorial(s, t0.add(hour * 50));
      expect(again.starterPackDeadlineMs, s.starterPackDeadlineMs);
    });
  });

  group('free stars from ads', () {
    test('5 gems per ad, 3 a day, resets the next day', () {
      var s = freshGame();
      for (var i = 0; i < 3; i++) {
        expect(Engine.freeStarAdsLeft(s, t0), 3 - i);
        s = Engine.grantFreeStars(s, t0);
      }
      expect(s.stars, 15);
      expect(Engine.freeStarAdsLeft(s, t0), 0);
      expect(identical(Engine.grantFreeStars(s, t0), s), isTrue);
      final tomorrow = t0.add(const Duration(days: 1));
      expect(Engine.freeStarAdsLeft(s, tomorrow), 3);
      expect(Engine.grantFreeStars(s, tomorrow).stars, 20);
    });
  });

  group('nightmare taps', () {
    GameState withNightmare({int count = 1}) =>
        gameWithOneLoom(0, level: 1, helper: true).copyWith(
          nightmareLeft: 10,
          nightmareCount: count,
          // Settled in: past the tutorial and the first half hour.
          tutorialStep: GameState.tutorialDone,
          stats: const Stats(playSeconds: 3600),
        );

    test('no ad offer in the tutorial or the first half hour', () {
      final s = withNightmare(count: 5);
      expect(
        Engine.tapNightmare(
          s.copyWith(stats: const Stats(playSeconds: 1799)),
          t0,
        ).offerAd,
        isFalse,
      );
      expect(
        Engine.tapNightmare(s.copyWith(tutorialStep: 3), t0).offerAd,
        isFalse,
      );
      expect(Engine.tapNightmare(s, t0).offerAd, isTrue);
    });

    test('tapping gives 30 seconds of income and clears it', () {
      final r = Engine.tapNightmare(withNightmare(), t0);
      expect(r.reward, closeTo(30 * grown, 1e-9));
      expect(r.state.dreamlight, r.reward);
      expect(r.state.nightmareVisible, isFalse);
      expect(r.state.stats.nightmaresChased, 1);
    });

    test('nothing happens without a visible nightmare', () {
      final s = gameWithOneLoom(0, level: 1);
      final r = Engine.tapNightmare(s, t0);
      expect(identical(r.state, s), isTrue);
      expect(r.reward, 0);
    });

    test('a chased nightmare offers its bonus, 3 a day', () {
      var s = withNightmare();
      for (var i = 0; i < 3; i++) {
        final r = Engine.tapNightmare(s.copyWith(nightmareLeft: 5), t0);
        expect(r.offerAd, isTrue);
        s = OfferRules.take(r.state, r.state.offers.open.single, t0);
      }
      expect(s.nightmareAdsToday, 3);
      expect(
        Engine.tapNightmare(s.copyWith(nightmareLeft: 5), t0).offerAd,
        isFalse,
      );
    });

    test('the nightmare bonus gives 10 minutes of income', () {
      final s = Engine.tapNightmare(withNightmare(), t0).state;
      final after = OfferRules.take(s, s.offers.open.single, t0);
      expect(after.dreamlight, closeTo(630 * grown, 1e-6));
    });

    test('rewards use the boost when active', () {
      final s = Engine.addBoost(withNightmare(), t0, 1);
      expect(Engine.tapNightmare(s, t0).reward, closeTo(60 * grown, 1e-9));
    });

    test('rewards count manual looms too', () {
      final s = gameWithOneLoom(1, level: 3).copyWith(nightmareLeft: 5);
      expect(Engine.tapNightmare(s, t0).reward, closeTo(9 * 30 * grown, 1e-9));
    });
  });

  _adDayClockTests();

  test('rollAdDay keeps counters on the same day', () {
    final s = Engine.grantFreeStars(freshGame(), t0);
    expect(identical(Engine.rollAdDay(s, t0), s), isTrue);
    expect(localDayIndex(t0), s.adDay);
  });
}

void _adDayClockTests() {
  test('a clock or time zone moved back a day does not refill ad limits', () {
    var s = freshGame();
    for (var i = 0; i < Balance.freeStarAdsPerDay; i++) {
      s = Engine.grantFreeStars(s, t0);
    }
    expect(Engine.freeStarAdsLeft(s, t0), 0);
    final yesterday = t0.subtract(const Duration(days: 1));
    expect(Engine.freeStarAdsLeft(s, yesterday), 0);
    expect(identical(Engine.grantFreeStars(s, yesterday), s), isTrue);
    // Back to today (or to a real tomorrow) works as before.
    expect(Engine.freeStarAdsLeft(s, t0), 0);
    final tomorrow = t0.add(const Duration(days: 1));
    expect(Engine.freeStarAdsLeft(s, tomorrow), Balance.freeStarAdsPerDay);
  });
}
