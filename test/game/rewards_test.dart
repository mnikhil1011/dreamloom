import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  const hour = Duration(hours: 1);

  group('boost', () {
    test('adds 4 hours and stacks up to 12', () {
      var s = freshGame().copyWith(stars: 1000);
      s = Engine.buyBoostWithStars(s, t0);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 4));
      expect(s.stars, 1000 - Balance.boostStarCost);
      s = Engine.buyBoostWithStars(s, t0);
      s = Engine.buyBoostWithStars(s, t0);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 12));
      expect(Engine.canAddBoost(s, t0), isFalse);
      final full = Engine.buyBoostWithStars(s, t0);
      expect(identical(full, s), isTrue, reason: 'no stars spent at the cap');
    });

    test('stacking stops at exactly 12 h', () {
      var s = freshGame();
      s = Engine.addBoost(s, t0, 10);
      s = Engine.addBoost(s, t0, 4);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 12));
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

  group('time warp', () {
    test('gives 1 h of income for 20 stars, 4 h for 60', () {
      final s = gameWithOneLoom(0, level: 1, helper: true).copyWith(stars: 100);
      final one = Engine.timeWarp(s, t0, hours: 1, stars: 20);
      expect(one.dreamlight, 3600);
      expect(one.stars, 80);
      final four = Engine.timeWarp(s, t0, hours: 4, stars: 60);
      expect(four.dreamlight, 4 * 3600);
      expect(four.stars, 40);
    });

    test('refused without enough stars', () {
      final s = gameWithOneLoom(0, level: 1).copyWith(stars: 19);
      expect(identical(Engine.timeWarp(s, t0, hours: 1, stars: 20), s), isTrue);
    });
  });

  group('daily chest', () {
    final day = const Duration(days: 1);

    test('7-day streak gives 5, 5, 10, 10, 15, 15, 40', () {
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
      expect(got, [5, 5, 10, 10, 15, 15, 40]);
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

    test('one missed day a week is forgiven; a second or longer is not', () {
      // A Monday, so the days below share one week.
      final mon = DateTime(2027, 3, 8, 12);
      var s = Engine.claimChest(freshGame(at: mon), mon);
      final wed = Engine.chestStatus(s, mon.add(day * 2));
      expect((wed.day, wed.graced), (2, true));
      s = Engine.claimChest(s, mon.add(day * 2));
      expect(s.chestStreak, 2);
      expect(Engine.chestStatus(s, mon.add(day * 4)).day, 1);
      // Two days missed in a row are never forgiven.
      expect(Engine.chestStatus(s, mon.add(day * 5)).day, 1);
      // The next week forgives again: kept Thu to Sun, missed Mon.
      for (final d in [3, 4, 5, 6]) {
        s = Engine.claimChest(s, mon.add(day * d));
      }
      expect(Engine.chestStatus(s, mon.add(day * 8)).day, 7);
    });

    test('missing two days restarts at day 1', () {
      var s = freshGame();
      s = Engine.claimChest(s, t0);
      s = Engine.claimChest(s, t0.add(day));
      expect(s.chestStreak, 2);
      final status = Engine.chestStatus(s, t0.add(day * 4));
      expect(status.available, isTrue);
      expect(status.day, 1);
      expect(status.stars, 5);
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
    test('offered for 72 hours after the tutorial', () {
      final s = Engine.skipTutorial(GameState.initial(ms(t0)), t0);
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
    test('3 stars per ad, 5 per day, resets the next day', () {
      var s = freshGame();
      for (var i = 0; i < 5; i++) {
        expect(Engine.freeStarAdsLeft(s, t0), 5 - i);
        s = Engine.grantFreeStars(s, t0);
      }
      expect(s.stars, 15);
      expect(Engine.freeStarAdsLeft(s, t0), 0);
      expect(identical(Engine.grantFreeStars(s, t0), s), isTrue);
      final tomorrow = t0.add(const Duration(days: 1));
      expect(Engine.freeStarAdsLeft(s, tomorrow), 5);
      expect(Engine.grantFreeStars(s, tomorrow).stars, 18);
    });
  });

  group('nightmare taps', () {
    GameState withNightmare({int count = 1}) =>
        gameWithOneLoom(0, level: 1, helper: true).copyWith(
          nightmareLeft: 10,
          nightmareCount: count,
          // Settled in: past the tutorial and the first ten minutes.
          tutorialStep: GameState.tutorialDone,
          installMs: t0
              .subtract(const Duration(hours: 1))
              .millisecondsSinceEpoch,
        );

    test('no ad offer in the tutorial or the first ten minutes (1.4)', () {
      final s = withNightmare(count: 5);
      expect(
        Engine.tapNightmare(
          s.copyWith(installMs: t0.millisecondsSinceEpoch),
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
      expect(r.reward, 30);
      expect(r.state.dreamlight, 30);
      expect(r.state.nightmareVisible, isFalse);
      expect(r.state.stats.nightmaresChased, 1);
      expect(r.offerAd, isFalse);
    });

    test('nothing happens without a visible nightmare', () {
      final s = gameWithOneLoom(0, level: 1);
      final r = Engine.tapNightmare(s, t0);
      expect(identical(r.state, s), isTrue);
      expect(r.reward, 0);
    });

    test('every 5th nightmare offers an ad, 3 per day', () {
      expect(Engine.tapNightmare(withNightmare(count: 4), t0).offerAd, isFalse);
      expect(Engine.tapNightmare(withNightmare(count: 5), t0).offerAd, isTrue);
      expect(Engine.tapNightmare(withNightmare(count: 10), t0).offerAd, isTrue);
      var s = withNightmare(count: 5);
      for (var i = 0; i < 3; i++) {
        s = Engine.grantNightmareAd(s, t0);
      }
      expect(s.nightmareAdsToday, 3);
      expect(identical(Engine.grantNightmareAd(s, t0), s), isTrue);
      expect(
        Engine.tapNightmare(s.copyWith(nightmareLeft: 5), t0).offerAd,
        isFalse,
      );
    });

    test('the nightmare ad gives 10 minutes of income', () {
      final s = withNightmare(count: 5);
      final after = Engine.grantNightmareAd(s, t0);
      expect(after.dreamlight, 600);
    });

    test('rewards use the boost when active', () {
      final s = Engine.addBoost(withNightmare(), t0, 1);
      expect(Engine.tapNightmare(s, t0).reward, 60);
    });

    test('rewards count manual looms too', () {
      final s = gameWithOneLoom(1, level: 3).copyWith(nightmareLeft: 5);
      expect(Engine.tapNightmare(s, t0).reward, closeTo(50 * 30, 1e-9));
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
