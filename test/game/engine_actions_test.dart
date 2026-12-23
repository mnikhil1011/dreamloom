import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final flying = Balance.looms[0];

  group('buying levels', () {
    test('x1 buys one level at cost(n)', () {
      final s = gameWithOneLoom(0, level: 3, dreamlight: 100);
      final after = Engine.buyLevels(s, 0, BuyMode.x1, t0);
      expect(after.looms[0].level, 4);
      expect(
        after.dreamlight,
        closeTo(100 - Economy.levelCost(flying, 3), 1e-9),
      );
    });

    test('x10 and x100 need the full amount', () {
      final cost10 = Economy.bulkCost(flying, 1, 10);
      final poor = gameWithOneLoom(0, level: 1, dreamlight: cost10 - 0.01);
      expect(
        identical(Engine.buyLevels(poor, 0, BuyMode.x10, t0), poor),
        isTrue,
      );
      expect(Engine.canBuy(poor, 0, BuyMode.x10), isFalse);
      final rich = poor.copyWith(dreamlight: cost10);
      final after = Engine.buyLevels(rich, 0, BuyMode.x10, t0);
      expect(after.looms[0].level, 11);
      expect(after.dreamlight, closeTo(0, 1e-6));

      final cost100 = Economy.bulkCost(flying, 1, 100);
      final r100 = poor.copyWith(dreamlight: cost100);
      expect(Engine.buyLevels(r100, 0, BuyMode.x100, t0).looms[0].level, 101);
    });

    test('Max buys as many as affordable, at least showing one', () {
      final s = gameWithOneLoom(0, level: 1, dreamlight: 1000);
      final k = Economy.maxAffordable(flying, 1, 1000);
      expect(Engine.levelsFor(s, 0, BuyMode.max), k);
      final after = Engine.buyLevels(s, 0, BuyMode.max, t0);
      expect(after.looms[0].level, 1 + k);
      expect(after.dreamlight, greaterThanOrEqualTo(0));
      expect(Engine.canBuy(after, 0, BuyMode.x1), isFalse);

      final broke = gameWithOneLoom(0, level: 1);
      expect(Engine.levelsFor(broke, 0, BuyMode.max), 1);
      expect(
        identical(Engine.buyLevels(broke, 0, BuyMode.max, t0), broke),
        isTrue,
      );
    });

    test('buying the first level unlocks a loom at its base cost', () {
      final s = gameWithOneLoom(0, level: 1, dreamlight: 75);
      final after = Engine.buyLevels(s, 1, BuyMode.x1, t0);
      expect(after.looms[1].level, 1);
      expect(after.dreamlight, 0);
    });

    test('dreamlight never goes negative', () {
      var s = gameWithOneLoom(0, level: 1, dreamlight: 1e6);
      for (var i = 0; i < 50; i++) {
        s = Engine.buyLevels(s, 0, BuyMode.max, t0);
        expect(s.dreamlight, greaterThanOrEqualTo(0));
      }
    });

    test('costFor matches bulkCost', () {
      final s = gameWithOneLoom(2, level: 7, dreamlight: 1e9);
      expect(
        Engine.costFor(s, 2, BuyMode.x10),
        Economy.bulkCost(Balance.looms[2], 7, 10),
      );
    });
  });

  group('helpers', () {
    test('cost their loom helper cost and make the loom run', () {
      final s = gameWithOneLoom(
        0,
        level: 1,
        dreamlight: Balance.looms[0].helperCost,
      );
      expect(Engine.canHire(s, 0), isTrue);
      final after = Engine.hireHelper(s, 0, t0);
      expect(after.looms[0].hasHelper, isTrue);
      expect(after.dreamlight, 0);
    });

    test('cannot hire twice, for a locked loom, or without cash', () {
      final hired = gameWithOneLoom(0, level: 1, helper: true, dreamlight: 1e9);
      expect(identical(Engine.hireHelper(hired, 0, t0), hired), isTrue);
      final locked = gameWithOneLoom(0, level: 1, dreamlight: 1e9);
      expect(identical(Engine.hireHelper(locked, 1, t0), locked), isTrue);
      final poor = gameWithOneLoom(
        0,
        level: 1,
        dreamlight: Balance.looms[0].helperCost - 1,
      );
      expect(identical(Engine.hireHelper(poor, 0, t0), poor), isTrue);
    });
  });

  group('loom upgrades', () {
    test('three per loom at 300x, 250,000x and 25,000,000x base', () {
      var s = gameWithOneLoom(0, level: 1, dreamlight: 1e12);
      final costs = <double>[];
      for (var i = 0; i < 3; i++) {
        costs.add(Engine.loomUpgradeCost(s, 0)!);
        s = Engine.buyLoomUpgrade(s, 0, t0);
      }
      expect(costs, [1500, 1250000, 125e6]);
      expect(s.looms[0].upgrades, 3);
      expect(s.stats.upgradesBought, 3);
      expect(Engine.loomUpgradeCost(s, 0), isNull);
      expect(identical(Engine.buyLoomUpgrade(s, 0, t0), s), isTrue);
    });

    test('each upgrade triples output', () {
      final s = gameWithOneLoom(0, level: 10, dreamlight: 1e12);
      final before = Economy.loomRate(s, 0, boosted: false);
      final after = Engine.buyLoomUpgrade(s, 0, t0);
      expect(Economy.loomRate(after, 0, boosted: false), before * 3);
    });

    test('need the loom owned and enough cash', () {
      final s = gameWithOneLoom(0, level: 1, dreamlight: 1e12);
      expect(Engine.canBuyLoomUpgrade(s, 1), isFalse);
      final poor = gameWithOneLoom(0, level: 1, dreamlight: 1499);
      expect(Engine.canBuyLoomUpgrade(poor, 0), isFalse);
    });
  });

  group('global upgrades (replaced by research)', () {
    test('none can be bought any more', () {
      final s = gameWithLooms(level: 200, dreamlight: 1e25);
      expect(Engine.globalUpgradeUnlocked(s), isFalse);
      expect(Engine.globalUpgradeCost(s), isNull);
      expect(identical(Engine.buyGlobalUpgrade(s), s), isTrue);
    });

    test('a migrated save keeps its upgrades until Dawn', () {
      final s = gameWithLooms(level: 100, dreamlight: 1e25);
      final kept = s.copyWith(globalUpgrades: 1);
      expect(
        Economy.potentialIncome(kept, boosted: false),
        closeTo(
          Economy.potentialIncome(s, boosted: false) * 3,
          Economy.potentialIncome(s, boosted: false) * 1e-9,
        ),
      );
    });
  });

  group('offline cap upgrades', () {
    test('four upgrades take the cap from 2 h to 10 h', () {
      var s = freshGame().copyWith(dreamlight: 1e15);
      for (var i = 0; i < 4; i++) {
        s = Engine.buyOfflineCapUpgrade(s);
      }
      expect(s.offlineCapLevel, 4);
      expect(Economy.offlineCapSeconds(s), 10 * 3600);
      expect(Engine.offlineCapUpgradeCost(s), isNull);
      expect(identical(Engine.buyOfflineCapUpgrade(s), s), isTrue);
    });

    test('need cash', () {
      final s = freshGame();
      expect(identical(Engine.buyOfflineCapUpgrade(s), s), isTrue);
    });
  });
}
