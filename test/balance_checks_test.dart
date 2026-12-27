import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/simulator.dart';
import 'helpers/fixtures.dart' show withTown;

/// Balance checks beyond the spec's simulator targets: the long game, slow
/// players, the shape of the cost curves and the number cap.
void main() {
  final t0 = DateTime(2027, 3, 10, 12);

  group('long game (15 nights)', () {
    final r = Simulator().run(dawns: 15, maxHours: 200);

    test('all 15 Dawns are reached', () {
      expect(r.dawnTimes.length, 15, reason: r.log.join('\n'));
    });

    test('later nights stay short but never trivial', () {
      for (final night in r.dawnTimes.skip(5)) {
        // 1.3: keepers, research and town buildings stay through Dawn
        // and the well and Post start fitted to the looms, so later
        // nights of non-stop play run quicker than before (was 15-60
        // min; about 7-18 min then, 4-11 with 1.8's places).
        // One quick night now and then is a treat; most are longer.
        expect(night, inInclusiveRange(210, 60 * 60));
      }
      final later = r.dawnTimes.skip(5).toList();
      final mean = later.reduce((a, b) => a + b) / later.length;
      expect(mean, greaterThan(7 * 60), reason: '$later');
    });

    // 1.4: tier-ups double a station, so a night that crosses a tier
    // level runs quicker than its neighbours, and 1.8's missions hurry the
    // second along. One quick night must not make the next look slow, so
    // each is held against the longer of the two before it.
    test('no night is more than 30% longer than those before', () {
      final n = r.dawnTimes;
      expect(n[2], lessThan(n[0] * 0.5), reason: 'night 3');
      for (var i = 3; i < n.length; i++) {
        final before = math.max(n[i - 1], n[i - 2]);
        expect(
          n[i],
          lessThanOrEqualTo(math.max(before * 1.3, before + 240)),
          reason: 'night ${i + 1}',
        );
      }
      expect(n[1], lessThan(n[0]), reason: 'night 2');
    });

    test('there is always something to buy', () {
      expect(r.maxGapSeconds, lessThanOrEqualTo(15 * 60));
    });
  });

  group('different players', () {
    test('a slow tapper (every 8 s) still reaches Dawn within 2 hours', () {
      final r = Simulator(tapIntervalSeconds: 8).run(dawns: 1);
      expect(r.dawnTimes.single, lessThanOrEqualTo(120 * 60));
      expect(r.firstHelperAt, lessThanOrEqualTo(20 * 60));
    });

    test('a very fast tapper does not finish the night too quickly', () {
      final r = Simulator(tapIntervalSeconds: 0.5).run(dawns: 1);
      expect(r.dawnTimes.single, greaterThanOrEqualTo(27 * 60));
    });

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
        closeTo(perSecond * 8 * 3600 * Balance.offlineShare, 1e-4),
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
        for (var level = 0; level < 500; level += 7) {
          final c = Economy.levelCost(def, level);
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
              LoomState(
                level: 1 + rng.nextInt(450),
                hasHelper: rng.nextBool(),
                upgrades: rng.nextInt(4),
              ),
            );
          }
        }
        final before = Economy.potentialIncome(s, boosted: false);
        final i = rng.nextInt(Balance.looms.length);
        final actions = <GameState>[
          Engine.buyLevels(s, i, BuyMode.x1, t0),
          Engine.buyLevels(s, i, BuyMode.x10, t0),
          Engine.hireHelper(s, i, t0),
          Engine.buyLoomUpgrade(s, i, t0),
          Engine.buyGlobalUpgrade(s),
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
        s = s.withLoom(
          i,
          const LoomState(level: 5000, hasHelper: true, upgrades: 3),
        );
      }
      final rng = const FixedRandomSource(0.5);
      var now = t0;
      for (var k = 0; k < 50; k++) {
        now = now.add(const Duration(seconds: 10));
        s = Engine.tick(s, 10, now, rng);
      }
      for (final v in [s.dreamlight, s.totalEarned, s.runEarned]) {
        expect(v.isFinite, isTrue);
        expect(v, lessThanOrEqualTo(Balance.valueCap));
      }
      final text = formatNumber(s.dreamlight);
      expect(text, isNot(contains('Infinity')));
      expect(text, isNot(contains('NaN')));
      expect(text.length, lessThanOrEqualTo(8));
      final report = Engine.computeOffline(s, now.add(const Duration(days: 3)));
      expect(report.earned.isFinite, isTrue);
      expect(Economy.dawnGain(s), greaterThanOrEqualTo(0));
    });

    test('moonstones saturate at the top instead of wrapping negative', () {
      final huge = GameState.initial(t0.millisecondsSinceEpoch)
          .copyWith(totalEarned: Balance.valueCap);
      final once = Engine.dawn(huge, t0);
      expect(once.moonstones, greaterThan(0));
      final again = Engine.dawn(
        once.copyWith(totalEarned: Balance.valueCap),
        t0,
      );
      expect(again.moonstones, greaterThanOrEqualTo(once.moonstones));
      expect(Economy.globalMultiplier(again, boosted: true).isFinite, isTrue);
    });
  });
}
