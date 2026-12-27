import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const _day = Duration.millisecondsPerDay;

/// A game [days] after install with [dawns] Dawns, ready for another.
GameState _veteran({double level = 1, double days = 0, int town = 0}) {
  final s = freshGame();
  return s.copyWith(
    town: town,
    lastSeenMs: s.installMs + (days * _day).round(),
    growth: s.growth.copyWith(town: level),
    unlocked: {...s.unlocked, 'gate'},
  );
}

void main() {
  group('town data', () {
    test('three towns of eight looms, unique loom ids', () {
      expect(Towns.all.length, 3);
      for (final t in Towns.all) {
        expect(t.looms.length, 8, reason: t.id);
      }
      final ids = Towns.allLooms.map((l) => l.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(Towns.all.first.looms, same(Balance.looms));
    });

    test('loom lookups by id', () {
      expect(Towns.townOfLoom('flying'), 0);
      expect(Towns.townOfLoom('harbour_gull'), 1);
      expect(Towns.townOfLoom('isles_picnic'), 2);
      expect(Towns.townOfLoom('nope'), -1);
      expect(Towns.loomById['harbour_port']!.helperName, 'Atlas');
    });
  });

  group('unlocks', () {
    test('the Village is always open; bad indexes never are', () {
      expect(TownRules.unlocked(freshGame()), [0]);
      expect(TownRules.isUnlocked(freshGame(), -1), false);
      expect(TownRules.isUnlocked(freshGame(), 3), false);
    });

    test('Harbour opens at its Town Level, the Isles later', () {
      final [_, harbour, isles] = Towns.all;
      expect(isles.level, greaterThan(harbour.level));
      expect(TownRules.unlocked(_veteran(level: harbour.level - 0.1)), [0]);
      expect(TownRules.unlocked(_veteran(level: harbour.level * 1.0)), [0, 1]);
      expect(TownRules.unlocked(_veteran(level: isles.level * 1.0)), [0, 1, 2]);
      // Not without the Moon Gate that leads there.
      final shut = _veteran(level: 60).copyWith(unlocked: const {});
      expect(TownRules.unlocked(shut), [0]);
    });

    test('moving is free, both ways, and takes nothing along', () {
      final home = _veteran(level: 60)
          .withLoom(0, const LoomState(level: 40, hasHelper: true))
          .copyWith(dreamlight: 77);
      final away = Engine.moveTown(home, 1);
      expect(away.town, 1);
      expect(away.looms, home.looms);
      expect(away.dreamlight, 77);
      expect(away.growth, home.growth);
      expect(Engine.moveTown(away, 0).town, 0);
      final young = _veteran(level: 5);
      expect(identical(Engine.moveTown(young, 1), young), isTrue);
      expect(identical(Engine.moveTown(home, 7), home), isTrue);
    });
  });

  group('Harbour tides', () {
    final periodMs = (Towns.tidePeriodSeconds * 1000).round();

    test('the tide swings between 0.7 and 1.5 every 10 minutes', () {
      var lo = 10.0;
      var hi = 0.0;
      for (var ms = 0; ms < periodMs; ms += 1000) {
        final t = TownRules.tideAt(ms);
        lo = math.min(lo, t);
        hi = math.max(hi, t);
      }
      expect(lo, closeTo(Towns.tideMin, 1e-3));
      expect(hi, closeTo(Towns.tideMax, 1e-3));
      expect(TownRules.tideAt(0), closeTo(1.1, 1e-9));
      expect(TownRules.tideAt(periodMs ~/ 4), closeTo(1.5, 1e-9));
      expect(TownRules.tideAt(123456), TownRules.tideAt(123456 + periodMs));
    });

    test('phase and tide number', () {
      expect(TownRules.tidePhase(periodMs ~/ 2), closeTo(0.5, 1e-12));
      expect(TownRules.tidePhase(-periodMs ~/ 4), closeTo(0.75, 1e-12));
      expect(TownRules.tideNumber(periodMs * 3 + 5), 3);
    });

    test('the tide integral matches a fine numeric sum', () {
      const start = 1800000123456;
      for (final secs in [0.5, 7.0, 300.0, 600.0, 1234.5, 7200.0]) {
        var sum = 0.0;
        const steps = 20000;
        final h = secs / steps;
        for (var k = 0; k < steps; k++) {
          sum += TownRules.tideAt(start + ((k + 0.5) * h * 1000).round()) * h;
        }
        expect(
          TownRules.tideIntegral(start, secs),
          closeTo(sum, secs * 1e-4),
          reason: '$secs s',
        );
      }
      expect(TownRules.tideIntegral(start, 0), 0);
      expect(TownRules.tideIntegral(start, -3), 0);
      // A whole number of tides averages 1.1.
      expect(
        TownRules.tideIntegral(start, 3 * 600),
        closeTo(3 * 600 * 1.1, 1e-6),
      );
    });

    test('only Harbour has tides; the Village is always a little warm', () {
      final v = freshGame();
      expect(TownRules.timeMultiplier(v, 150000), Towns.hearthIncome);
      expect(Engine.tide(v, t0), Towns.hearthIncome);
      final h = v.copyWith(town: Towns.harbour);
      expect(Engine.tide(h, t0), TownRules.tideAt(ms(t0)));
    });

    test('tides scale ticked income', () {
      final base = gameWithLooms(level: 1, helpers: true);
      final h = withTown(base.copyWith(town: Towns.harbour));
      // At a high-tide moment.
      final high = DateTime.fromMillisecondsSinceEpoch(
        (ms(t0) ~/ periodMs) * periodMs + periodMs ~/ 4,
      );
      final rng = const FixedRandomSource(0.5);
      final a = Engine.tick(h, 1, high, rng);
      final perSecond = Economy.automatedIncome(h, boosted: false);
      expect(
        a.dreamlight,
        closeTo(perSecond * TownRules.tideAt(ms(high)), perSecond * 1e-9),
      );
    });

    test('high tide bonus: once per tide, only at high water', () {
      final h = gameWithLooms(level: 5, helpers: true).copyWith(town: 1);
      final cycleStart = (ms(t0) ~/ periodMs + 1) * periodMs;
      final low = DateTime.fromMillisecondsSinceEpoch(
        cycleStart + periodMs * 3 ~/ 4,
      );
      final high = DateTime.fromMillisecondsSinceEpoch(
        cycleStart + periodMs ~/ 4,
      );
      expect(Engine.highTideAvailable(h, low), isFalse);
      expect(identical(Engine.collectHighTide(h, low), h), isTrue);
      expect(Engine.highTideAvailable(h, high), isTrue);
      final got = Engine.collectHighTide(h, high);
      expect(
        got.dreamlight - h.dreamlight,
        closeTo(
          Engine.rewardIncome(h, high) * Towns.highTideRewardSeconds,
          1e-6,
        ),
      );
      expect(got.stats.highTides, 1);
      expect(Engine.highTideAvailable(got, high), isFalse);
      // The next tide brings a new one.
      final next = high.add(Duration(milliseconds: periodMs));
      expect(Engine.highTideAvailable(got, next), isTrue);
      // Not in other towns, not during the tutorial.
      expect(Engine.highTideAvailable(h.copyWith(town: 0), high), isFalse);
      expect(
        Engine.highTideAvailable(h.copyWith(tutorialStep: 2), high),
        false,
      );
    });

    test('Tide reader triples the high tide bonus', () {
      final h = freshGame().copyWith(skills: {'dawn_tide'});
      expect(TownRules.highTideSeconds(h), Towns.highTideRewardSeconds * 3);
    });
  });

  group('Isle winds', () {
    GameState isles({required List<bool> helpers, Set<String>? skills}) =>
        gameWithLooms(level: 10).copyWith(
          town: Towns.isles,
          skills: skills,
          looms: [for (final h in helpers) LoomState(level: 10, hasHelper: h)],
        );

    test('each neighbouring helper adds 6%', () {
      final s = isles(
        helpers: [true, false, true, true, false, false, false, true],
      );
      expect(TownRules.windMultiplier(s, 0), 1);
      expect(TownRules.windMultiplier(s, 1), 1.12);
      expect(TownRules.windMultiplier(s, 2), 1.06);
      expect(TownRules.windMultiplier(s, 4), 1.06);
      expect(TownRules.windMultiplier(s, 6), 1.06);
      expect(TownRules.windMultiplier(s, 7), 1);
    });

    test('Trade winds lifts more; other towns have no wind', () {
      final s = isles(
        helpers: [true, false, true, false, false, false, false, false],
        skills: {'dawn_winds'},
      );
      expect(TownRules.windMultiplier(s, 1), closeTo(1.22, 1e-9));
      expect(TownRules.windMultiplier(s.copyWith(town: 0), 1), 1);
    });

    test('winds show up in the payout', () {
      final s = isles(
        helpers: [true, true, false, false, false, false, false, false],
      );
      final calm = s.withLoom(0, const LoomState(level: 10));
      expect(
        Economy.payoutPerCycle(s, 1, boosted: false),
        closeTo(Economy.payoutPerCycle(calm, 1, boosted: false) * 1.06, 1e-6),
      );
    });
  });
}
