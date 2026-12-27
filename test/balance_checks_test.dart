import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fixtures.dart' show home, withTown;

/// Balance checks beyond the spec's simulator targets: the long game, slow
/// players, the shape of the cost curves and the number cap.
void main() {
  final t0 = DateTime(2027, 3, 10, 12);

  group('different players', () {
    test('a player who plays 10 minutes, then sleeps 8 hours, comes back '
        'to something worth having', () {
      // Ten minutes of play by the simulator's rules, then time away.
      var s = Engine.skipTutorial(
        GameState.initial(t0.millisecondsSinceEpoch),
        t0,
      );
      // By ten minutes the Well-keeper (~3 min), a loom helper (~5 min)
      // and the Postmaster (~8 min) are at work.
      s = withTown(
        s
            .withLoom(0, const LoomState(level: 12, hasHelper: true))
            .withLoom(1, const LoomState(level: 5)),
      );
      final away = t0.add(const Duration(hours: 8));
      final report = Engine.computeOffline(s, away);
      final perSecond = Economy.automatedIncome(s, boosted: false);
      // The whole night counts (1.8)...
      expect(report.creditedSeconds, 8 * 3600);
      expect(
        report.earned,
        closeTo(perSecond * 8 * 3600 * Balance.offlineShare * home, 1e-4),
      );
      // ...and it buys several levels of the loom that earned it.
      final levels = Economy.maxAffordable(
        Balance.looms[0],
        s.looms[0].level,
        report.earned,
      );
      expect(levels, greaterThanOrEqualTo(5));
    });
  });

  group('curves', () {
    test('every loom costs more than the one before, helpers too', () {
      for (var i = 1; i < Balance.looms.length; i++) {
        expect(
          Balance.looms[i].baseCost,
          greaterThan(Balance.looms[i - 1].baseCost),
        );
        expect(
          Economy.helperCost(Balance.looms[i]),
          greaterThan(Economy.helperCost(Balance.looms[i - 1])),
        );
      }
    });

    test('each new loom pays more per second than the one before', () {
      for (var i = 1; i < Balance.looms.length; i++) {
        final a = Balance.looms[i - 1];
        final b = Balance.looms[i];
        expect(
          b.output / b.cycleSeconds,
          greaterThan(a.output / a.cycleSeconds),
          reason: b.name,
        );
      }
    });

    test('level costs rise every level and never shrink', () {
      for (final def in Balance.looms) {
        var last = 0.0;
        for (var level = 1; level < Balance.maxLevel; level++) {
          // Without the extra price of a new look.
          final c =
              Economy.levelCost(def, level) /
              (Balance.lookCost[level + 1] ?? 1);
          expect(c, greaterThan(last), reason: '${def.name} $level');
          last = c;
        }
      }
    });

    test('buying anything never lowers income', () {
      final rng = math.Random(7);
      for (var trial = 0; trial < 200; trial++) {
        var s = GameState.initial(t0.millisecondsSinceEpoch)
            .copyWith(dreamlight: Balance.valueCap);
        for (var i = 0; i < Balance.looms.length; i++) {
          if (rng.nextBool()) {
            s = s.withLoom(
              i,
              LoomState(level: 1 + rng.nextInt(450), hasHelper: rng.nextBool()),
            );
          }
        }
        final before = Economy.potentialIncome(s, boosted: false);
        final i = rng.nextInt(Balance.looms.length);
        final actions = <GameState>[
          Engine.buyLevels(s, i, BuyMode.x1, t0),
          Engine.buyLevels(s, i, BuyMode.x10, t0),
          Engine.hireHelper(s, i, t0),
          GrowthRules.withLevel(s, 'well'),
          GrowthRules.raise(s, 'venue_theater'),
        ];
        for (final after in actions) {
          expect(
            Economy.potentialIncome(after, boosted: false),
            greaterThanOrEqualTo(before * (1 - 1e-12)),
          );
        }
      }
    });
  });

  group('the number cap', () {
    test('a maxed-out town keeps finite numbers and readable text', () {
      var s = GameState.initial(t0.millisecondsSinceEpoch).copyWith(
        dreamlight: Balance.valueCap * 0.99,
        moonstones: 1000000,
        boostEndMs: t0.add(const Duration(hours: 1)).millisecondsSinceEpoch,
      );
      for (var i = 0; i < Balance.looms.length; i++) {
        s = s.withLoom(i, const LoomState(level: 5000, hasHelper: true));
      }
      final rng = const FixedRandomSource(0.5);
      var now = t0;
      for (var k = 0; k < 50; k++) {
        now = now.add(const Duration(seconds: 10));
        s = Engine.tick(s, 10, now, rng);
      }
      for (final v in [s.dreamlight, s.totalEarned]) {
        expect(v.isFinite, isTrue);
        expect(v, lessThanOrEqualTo(Balance.valueCap));
      }
      final text = formatNumber(s.dreamlight);
      expect(text, isNot(contains('Infinity')));
      expect(text, isNot(contains('NaN')));
      expect(text.length, lessThanOrEqualTo(8));
      final report = Engine.computeOffline(s, now.add(const Duration(days: 3)));
      expect(report.earned.isFinite, isTrue);
    });
  });
}
