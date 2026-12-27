import 'package:dreamloom/config/homecoming.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/homecoming_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// The way home after three days away.
void main() {
  const days3 = Duration(days: 3);
  DateTime day(int n) => t0.add(Duration(days: n));

  GameState town() => gameWithLooms(level: 10, helpers: true)
      .withStation(
        StationId.well,
        gameWithLooms().well.copyWith(level: 5, keeper: true),
      )
      .withStation(
        StationId.post,
        gameWithLooms().post.copyWith(level: 5, keeper: true),
      );
  GameState home([GameState? s]) =>
      HomecomingRules.open(HomecomingRules.back(s ?? town(), days3, t0), t0);

  /// The mission set is done, whatever it is.
  GameState done(GameState s) => s.copyWith(
    homecoming: s.homecoming.copyWith(baseline: -s.homecoming.target),
  );

  group('who gets it', () {
    test('three days away, not an hour less', () {
      final s = town();
      expect(
        HomecomingRules.back(s, days3 - const Duration(minutes: 1), t0),
        same(s),
      );
      expect(HomecomingRules.back(s, days3, t0).homecoming.waiting, isTrue);
    });

    test('not while the first steps are learned', () {
      final s = GameState.initial(0);
      expect(HomecomingRules.back(s, days3, t0), same(s));
    });

    test('staying away again and again does not pay', () {
      var s = home();
      expect(HomecomingRules.back(s, days3, day(13)), same(s));
      // A clock set back is no way round it.
      expect(HomecomingRules.back(s, days3, day(-20)), same(s));
      s = HomecomingRules.back(s, days3, day(14));
      expect(s.homecoming.waiting, isTrue);
      expect(s.homecoming.taken, 0);
      // One still unopened stays one.
      expect(HomecomingRules.back(s, days3, day(40)), same(s));
    });
  });

  test('a visit every four days still gets to the last reward', () {
    var s = town();
    var paid = 0;
    for (var d = 0; d <= 24 && paid < Homecoming.length; d += 4) {
      s = HomecomingRules.back(s, const Duration(days: 4), day(d));
      s = HomecomingRules.tick(HomecomingRules.open(s, day(d)), day(d));
      expect(s.homecoming.taken, paid, reason: 'day $d');
      expect(HomecomingRules.mission(s), isNotNull, reason: 'day $d');
      s = HomecomingRules.take(done(s), day(d), pick: paid == 4 ? 0 : null);
      paid++;
    }
    expect(paid, Homecoming.length);
    expect(s.homecoming.taken, Homecoming.length);
  });

  test('a clock set back: the next mission still comes tomorrow', () {
    var s = HomecomingRules.back(town(), days3, day(400));
    s = HomecomingRules.open(s, day(400));
    s = HomecomingRules.take(done(s), day(400));
    // Set right again: a day's wait, not four hundred, and no free one.
    s = HomecomingRules.tick(s, day(0));
    expect(HomecomingRules.mission(s), isNull);
    s = HomecomingRules.tick(s, day(1));
    expect(HomecomingRules.mission(s), isNotNull);
    // And the next way home is two weeks off, as ever.
    expect(HomecomingRules.back(s, days3, day(13)).homecoming.waiting, isFalse);
    expect(HomecomingRules.back(s, days3, day(14)).homecoming.waiting, isTrue);
  });

  test('the kept dream pays once', () {
    final s = town();
    final h = home(s);
    expect(h.stars, s.stars + Homecoming.kept.stars);
    expect(h.shards, s.shards + Homecoming.kept.shards);
    expect(h.homecoming.glow, Homecoming.glowSeconds);
    expect(HomecomingRules.open(h, t0), same(h));
  });

  group('the glow', () {
    test('twice the dreamlight, for half an hour of play', () {
      var plain = home().copyWith(
        lastSeenMs: t0.millisecondsSinceEpoch,
        homecoming: const HomecomingState(),
      );
      var lit = plain.copyWith(
        homecoming: const HomecomingState(glow: Homecoming.glowSeconds),
      );
      final a = plain.totalEarned;
      for (var i = 1; i <= 600; i++) {
        final now = t0.add(Duration(milliseconds: 100 * i));
        plain = Engine.tick(plain, 0.1, now, const FixedRandomSource(0.5));
        lit = Engine.tick(lit, 0.1, now, const FixedRandomSource(0.5));
      }
      expect(plain.totalEarned, greaterThan(a));
      expect(
        lit.totalEarned - a,
        closeTo((plain.totalEarned - a) * 2, (plain.totalEarned - a) * 1e-6),
      );
      expect(lit.homecoming.glow, closeTo(Homecoming.glowSeconds - 60, 1e-6));
    });

    test('ends in the middle of a tick without paying too much', () {
      final s = town().copyWith(homecoming: const HomecomingState(glow: 0.25));
      final next = HomecomingRules.glow(s, 100, 1);
      expect(next.dreamlight - s.dreamlight, closeTo(25, 1e-6));
      expect(next.homecoming.glow, 0);
      expect(HomecomingRules.glow(next, 100, 1), same(next));
    });

    test('waits while the player is away', () {
      final s = home().copyWith(lastSeenMs: t0.millisecondsSinceEpoch);
      final report = Engine.computeOffline(s, day(1));
      final back = Engine.applyOffline(s, report, day(1));
      expect(back.homecoming.glow, Homecoming.glowSeconds);
      final other = Engine.computeOffline(
        s.copyWith(homecoming: const HomecomingState()),
        day(1),
      );
      expect(report.earned, other.earned);
    });
  });

  group('five missions', () {
    test('one a day, whichever days they are, then one of three', () {
      var s = home();
      var at = 0;
      for (var n = 0; n < Homecoming.length; n++) {
        expect(HomecomingRules.mission(s), isNotNull, reason: 'mission $n');
        expect(HomecomingRules.take(s, day(at)), same(s), reason: 'not done');
        s = done(s);
        expect(HomecomingRules.ready(s), isTrue);
        final last = n == Homecoming.length - 1;
        expect(HomecomingRules.last(s), last);
        if (last) {
          // It wants an answer.
          expect(HomecomingRules.take(s, day(at)), same(s));
          expect(HomecomingRules.take(s, day(at), pick: 3), same(s));
        }
        final before = s;
        s = HomecomingRules.take(s, day(at), pick: last ? 1 : null);
        expect(s.homecoming.taken, n + 1);
        if (last) {
          expect(s.shards, before.shards + Homecoming.choice[1].shards);
        }
        // The next is for another day, however long that takes.
        expect(HomecomingRules.mission(HomecomingRules.tick(s, day(at))), null);
        at += n + 1;
        s = HomecomingRules.tick(s, day(at));
      }
      expect(s.homecoming.under, isFalse);
      expect(HomecomingRules.mission(s), isNull);
      expect(HomecomingRules.tick(s, day(90)), same(s));
    });

    test('what cannot be done here is replaced', () {
      // Nothing left to buy: dreamlight can always be earned.
      final s = home();
      final full = s.copyWith(
        homecoming: s.homecoming.copyWith(taken: 2, step: -1, day: 0),
        unlocked: const {},
      );
      final next = HomecomingRules.tick(full, t0);
      expect(next.homecoming.step, HomecomingState.any);
      expect(HomecomingRules.mission(next), same(Homecoming.any));
      expect(next.homecoming.target, greaterThanOrEqualTo(1000));
    });

    test('counts from when it was set', () {
      final s = town();
      final had = s.copyWith(stats: s.stats.copyWith(levelsBought: 500));
      var h = home(had);
      expect(HomecomingRules.have(h), 0);
      h = h.copyWith(stats: h.stats.copyWith(levelsBought: 504));
      expect(HomecomingRules.have(h), 4);
      expect(HomecomingRules.ready(h), isFalse);
      h = h.copyWith(stats: h.stats.copyWith(levelsBought: 590));
      expect(HomecomingRules.have(h), 10);
      expect(HomecomingRules.ready(h), isTrue);
    });
  });

  test('a broken save gives no endless glow and no broken mission', () {
    final h = HomecomingState.fromJson(const {
      'glow': 1e12,
      'taken': 77,
      'step': 40,
      'target': -3,
    });
    expect(h.glow, Homecoming.glowSeconds);
    expect(h.taken, Homecoming.length);
    expect(h.step, -1);
    expect(HomecomingState.fromJson(const {}).under, isFalse);
  });

  test('there is a reward for every mission', () {
    expect(Homecoming.steps, hasLength(Homecoming.length));
    expect(Homecoming.rewards, hasLength(Homecoming.length - 1));
    expect(Homecoming.choice, hasLength(3));
  });
}
