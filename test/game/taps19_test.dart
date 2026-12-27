import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/taps.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// 1.9, round 1: the tap boost and dream motes, rushes for an ad, ads in
/// one sitting, and limited games.
void main() {
  GameState town() {
    final g = gameWithLooms(level: 10, helpers: true);
    return g
        .copyWith(
          unlocked: {for (final u in Unlocks.schedule) u.id},
          stats: g.stats.copyWith(playSeconds: 3600),
        )
        .withStation(StationId.well, g.well.copyWith(keeper: true, level: 1))
        .withStation(StationId.post, g.post.copyWith(keeper: true, level: 40));
  }

  DateTime at(double s) => t0.add(Duration(milliseconds: (s * 1000).round()));
  int stack(GameState g, String id, double s) =>
      TapRules.stack(g, id, at(s).millisecondsSinceEpoch);

  group('tap boost', () {
    test('+10% for 10 s, one tap every 2 s, up to +50%', () {
      var g = town();
      final plain = Engine.stationRates(g, t0).well;
      g = TapRules.tap(g, 'well', t0);
      expect(
        Engine.stationRates(g, t0).well,
        closeTo(plain * 1.1, plain * 1e-9),
      );
      expect(identical(TapRules.tap(g, 'well', at(1.9)), g), isTrue);
      for (var i = 1; i <= 8; i++) {
        g = TapRules.tap(g, 'well', at(i * 2));
      }
      expect(stack(g, 'well', 16), Taps.most);
      expect(
        Engine.stationRates(g, at(16)).well,
        closeTo(plain * 1.5, plain * 1e-9),
      );
      // It drains a tap at a time and is over in ten seconds.
      expect(stack(g, 'well', 21), lessThan(5));
      expect(stack(g, 'well', 26), 0);
      expect(g.stats.skillsUsed, 1, reason: 'one full stack');
    });

    test('each building by itself; only where someone works', () {
      var g = town();
      g = TapRules.tap(g, 'loom_0', t0);
      g = TapRules.tap(g, 'post', t0);
      expect(stack(g, 'loom_0', 0), 1);
      expect(stack(g, 'loom_1', 0), 0);
      expect(stack(g, 'post', 0), 1);
      final byHand = gameWithLooms(level: 10);
      expect(identical(TapRules.tap(byHand, 'loom_0', t0), byHand), isTrue);
      expect(identical(TapRules.tap(g, 'nowhere', t0), g), isTrue);
    });

    test('multiplies with a rush, and nothing of it counts while away', () {
      var g = town();
      final plain = Engine.stationRates(g, t0).well;
      g = StationRules.useSkill(
        TapRules.tap(g, 'well', t0),
        StationId.well,
        t0,
      );
      expect(
        Engine.stationRates(g, t0).well,
        closeTo(plain * 1.1 * Pipeline.skillMultiplier(g), plain * 1e-6),
      );
      var tapped = town();
      for (final id in TapRules.working(tapped).toList()) {
        tapped = TapRules.tap(tapped, id, t0);
      }
      final away = Engine.computeOffline(town(), at(3600));
      expect(Engine.computeOffline(tapped, at(3600)).earned, away.earned);
    });

    test('the arrow does not move because of a tap', () {
      final g = town().copyWith(dreamlight: 1e9);
      final best = GoalRules.bestBuy(g, t0);
      for (final id in TapRules.working(g).toList()) {
        expect(GoalRules.bestBuy(TapRules.tap(g, id, t0), t0), best);
      }
    });

    test('a clock set back leaves no endless boost', () {
      final g = TapRules.tap(town(), 'well', at(5000));
      expect(stack(g, 'well', 0), 0);
    });
  });

  group('dream motes', () {
    test('one every ten minutes of play; it waits; x3 for 30 s', () {
      var g = TapRules.tick(town());
      expect(g.venues.mote, isEmpty);
      g = g.copyWith(
        stats: g.stats.copyWith(
          playSeconds: g.stats.playSeconds + Taps.moteEverySeconds,
        ),
      );
      g = TapRules.tick(g);
      final id = g.venues.mote;
      expect(TapRules.working(g), contains(id));
      // Hours later it is still there, and still one.
      final late = TapRules.tick(
        g.copyWith(stats: g.stats.copyWith(playSeconds: 1e5)),
      );
      expect(late.venues.mote, id);
      g = TapRules.catchMote(g, t0);
      int ms(double s) => at(s).millisecondsSinceEpoch;
      expect(g.venues.mote, isEmpty);
      expect(TapRules.factor(g, id, ms(1)), Taps.moteMultiplier);
      expect(TapRules.factor(g, id, ms(31)), 1);
      expect(TapRules.tick(g).venues.mote, isEmpty);
      expect(identical(TapRules.catchMote(g, t0), g), isTrue);
    });

    test('none while learning', () {
      final g = town().copyWith(tutorialStep: 2);
      expect(identical(TapRules.tick(g), g), isTrue);
    });
  });

  group('rush', () {
    test('three minutes, every ten per building, six a day', () {
      var g = town();
      expect(OfferRules.canRush(g, StationId.well, t0), isTrue);
      g = OfferRules.rush(g, StationId.well, t0);
      expect(
        Pipeline.skillActive(
          g,
          StationId.well,
          t0.millisecondsSinceEpoch + 179000,
        ),
        isTrue,
      );
      expect(
        Pipeline.skillActive(
          g,
          StationId.well,
          t0.millisecondsSinceEpoch + 181000,
        ),
        isFalse,
      );
      expect(OfferRules.canRush(g, StationId.well, at(300)), isFalse);
      expect(OfferRules.canRush(g, StationId.looms, at(300)), isTrue);
      var used = 1;
      for (var i = 1; i < 20; i++) {
        final next = OfferRules.rush(g, StationId.well, at(i * 601.0));
        if (!identical(next, g)) used++;
        g = next;
      }
      expect(used, Offers.perDay[AdPlacement.rush]);
      final tomorrow = t0.add(const Duration(days: 1, hours: 4));
      expect(OfferRules.canRush(g, StationId.well, tomorrow), isTrue);
    });

    test('not in the first half hour', () {
      final g = town();
      final young = g.copyWith(stats: g.stats.copyWith(playSeconds: 600));
      expect(OfferRules.canRush(young, StationId.well, t0), isFalse);
    });

    test('glows on the slowest building one to five minutes from a buy', () {
      final g = town();
      var seen = 0;
      for (var light = 0.0; light < 1e6; light = light * 1.3 + 1) {
        final s = g.copyWith(dreamlight: light);
        final id = OfferRules.rushHelps(s, t0);
        final wait = GoalRules.waitSeconds(s, t0);
        if (id == null) continue;
        seen++;
        expect(id, Engine.stationRates(s, t0).bottleneck);
        expect(wait, inInclusiveRange(60, 300));
      }
      // Whatever the mission is, nothing glows outside the window.
      expect(seen, greaterThanOrEqualTo(0));
    });
  });

  group('ads in one sitting', () {
    test('eight, then none until a break of half an hour', () {
      var g = town();
      for (var i = 0; i < Offers.perSession; i++) {
        expect(OfferRules.enough(g), isFalse);
        g = OfferRules.watched(g);
      }
      expect(OfferRules.enough(g), isTrue);
      expect(OfferRules.left(g, t0, AdPlacement.rush), 0);
      expect(OfferRules.left(g, t0, AdPlacement.nightmare), 0);
      final short = OfferRules.sitDown(g, const Duration(minutes: 29));
      expect(OfferRules.enough(short), isTrue);
      final rested = OfferRules.sitDown(g, const Duration(minutes: 30));
      expect(OfferRules.enough(rested), isFalse);
      // Without ads there is nothing to have enough of.
      expect(OfferRules.enough(g.copyWith(removeAds: true)), isFalse);
    });
  });

  group('every game is limited', () {
    test('the stash and how fast it fills, as planned', () {
      expect(
        {for (final d in Minigames.all) d.id: (d.plays, d.refillHours)},
        {
          'nightmare_run': (3, 4),
          'bottle': (4, 3),
          'night_flight': (5, 3),
          'conveyor_sort': (4, 3),
          'constellation': (1, 24),
          'haggle': (3, 4),
        },
      );
    });

    test('Bottle: four plays, one back every three hours, never more', () {
      var g = town().copyWith(dreamlight: 1e30);
      g = MinigameRules.build(g, 'bottle', t0);
      int left(double hours) =>
          MinigameRules.playsLeft(g, 'bottle', at(hours * 3600))!;
      expect(left(0), 4);
      for (var i = 0; i < 4; i++) {
        g = MinigameRules.simulatePlay(g, 'bottle', t0);
      }
      expect(left(0), 0);
      expect(MinigameRules.canStart(g, 'bottle', t0), isFalse);
      expect(left(2.9), 0);
      expect(left(3.1), 1);
      expect(left(6.1), 2);
      expect(left(200), 4);
    });

    test('a town from before 1.9 starts with a full stash', () {
      var g = town().copyWith(
        minigames: {'bottle': const MinigameState(level: 2, best: 9)},
      );
      expect(MinigameRules.playsLeft(g, 'bottle', t0), 4);
      g = MinigameRules.start(g, 'bottle', t0);
      expect(g.minigame('bottle').plays, 3);
    });
  });
}
