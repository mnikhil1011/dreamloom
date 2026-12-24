import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const int _maxInt = 0x7FFFFFFFFFFFFFFF;

bool _ok(double v) => v.isFinite && v >= 0 && v <= Balance.valueCap;

/// Every node of the Moon Tree.
final Set<String> _allSkills = {for (final n in MoonTree.nodes) n.id};

void main() {
  group('costs in every town', () {
    test('rise with every level and never go negative or NaN', () {
      for (final town in Towns.all) {
        for (final def in town.looms) {
          var prev = 0.0;
          for (var n = 0; n < 6000; n += 7) {
            final c = Economy.levelCost(def, n);
            expect(c.isNaN, isFalse);
            if (c.isInfinite) break; // past the value cap: unaffordable
            expect(c, greaterThan(prev), reason: '${def.id} level $n');
            prev = c;
          }
          for (final k in [1, 10, 100, 1000]) {
            expect(
              Economy.bulkCost(def, 50, k + 1),
              greaterThan(Economy.bulkCost(def, 50, k)),
            );
          }
        }
      }
    });

    test('Max at 1e300 dreamlight buys what it can, never below 0', () {
      for (var t = 0; t < Towns.all.length; t++) {
        for (final level in [0, 1, 100, 1000, 4000, 20000]) {
          var s = gameWithLooms(
            level: level,
            dreamlight: Balance.valueCap,
          ).copyWith(town: t);
          for (var i = 0; i < 8; i++) {
            final before = s;
            s = Engine.buyLevels(s, i, BuyMode.max, t0);
            expect(_ok(s.dreamlight), isTrue, reason: 'town $t loom $i');
            expect(s.looms[i].level, greaterThanOrEqualTo(level));
            if (!identical(before, s)) {
              expect(s.dreamlight, lessThan(before.dreamlight));
            }
            for (final mode in BuyMode.values) {
              final cost = Engine.costFor(s, i, mode);
              expect(cost.isNaN, isFalse);
              expect(Engine.canBuy(s, i, mode), cost <= s.dreamlight);
            }
          }
          expect(() => encodeSave(s), returnsNormally);
        }
      }
    });
  });

  group('income at the cap', () {
    GameState maxed(int town) =>
        gameWithLooms(
          level: 400,
          helpers: true,
          upgrades: 3,
          moonstones: _maxInt,
        ).copyWith(
          town: town,
          totalEarned: Balance.valueCap,
          runEarned: Balance.valueCap,
          dreamlight: Balance.valueCap,
          globalUpgrades: 2,
          goldenLoom: true,
          skills: _allSkills,
          boostEndMs: ms(t0) + 3600000,
          lucid: LucidState(nextMs: ms(t0) + 999999, endMs: ms(t0) + 60000),
          invite: const InviteState(friendsRewarded: 50),
        );

    test('multipliers, rates and rewards stay finite', () {
      for (var t = 0; t < Towns.all.length; t++) {
        final s = maxed(t);
        expect(Economy.globalMultiplier(s, boosted: true).isFinite, isTrue);
        for (var i = 0; i < 8; i++) {
          expect(_ok(Economy.payoutPerCycle(s, i, boosted: true)), isTrue);
        }
        expect(Economy.potentialIncome(s, boosted: true).isFinite, isTrue);
        final rng = const FixedRandomSource(0.5);
        var g = Engine.tick(s, Engine.maxTickSeconds, t0, rng);
        expect(_ok(g.dreamlight) && _ok(g.totalEarned), isTrue);
        final later = t0.add(const Duration(days: 400));
        final report = Engine.computeOffline(g, later);
        expect(_ok(report.earned), isTrue);
        g = Engine.applyOffline(g, report, later, multiplier: 2);
        g = Engine.timeWarp(
          g.copyWith(stars: 1000),
          later,
          hours: 4,
          stars: 60,
        );
        g = Engine.tapNightmare(g.copyWith(nightmareLeft: 5), later).state;
        g = OfferRules.give(g, const {'minutes': 10}, later);
        expect(_ok(g.dreamlight), isTrue, reason: 'town $t');
        for (final c in g.commissions) {
          expect(c.target.isFinite && c.progress.isFinite, isTrue);
        }
        for (final m in [...g.missions.daily, ...g.missions.weekly]) {
          expect(m.target.isFinite && m.target >= 1, isTrue);
        }
        expect(() => encodeSave(g), returnsNormally);
        expect(formatNumber(g.dreamlight), isNotEmpty);
      }
    });

    test('Dawn at the cap keeps moonstones whole and positive', () {
      var s = maxed(0).copyWith(moonstones: 0);
      expect(Economy.canDawn(s), isTrue);
      s = Engine.dawn(s, t0);
      expect(s.moonstones, greaterThan(0));
      // Already at the most moonstones a whole number can count.
      final top = s.copyWith(moonstones: _maxInt, totalEarned: 1e300);
      expect(Economy.dawnGain(top), 0);
      expect(identical(Engine.dawn(top, t0), top), isTrue);
    });

    test('counters near the int limit do not wrap negative on load', () {
      final s = decodeSave(
        '{"schemaVersion":2,"stars":9223372036854775807,'
        '"stats":{"taps":9.3e18}}',
      );
      expect(s.stars, _maxInt);
      expect(s.stats.taps, greaterThan(0));
    });
  });

  group('formatting', () {
    test('every power of ten up to the cap formats', () {
      for (var e = 0; e <= 300; e++) {
        final v = double.parse('1e$e');
        expect(formatNumber(v), isNot(contains('NaN')));
        expect(
          formatNumber(v, style: NumberStyle.scientific),
          e < 3 ? isNotEmpty : '1.00e$e',
        );
      }
      expect(formatNumber(double.infinity), formatNumber(Balance.valueCap));
      expect(formatNumber(double.nan), '0');
    });
  });
}
