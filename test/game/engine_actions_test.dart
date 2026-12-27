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
      final cost10 = Economy.bulkCost(flying, 26, 10);
      final poor = gameWithOneLoom(0, level: 26, dreamlight: cost10 - 0.01);
      expect(
        identical(Engine.buyLevels(poor, 0, BuyMode.x10, t0), poor),
        isTrue,
      );
      expect(Engine.canBuy(poor, 0, BuyMode.x10), isFalse);
      final rich = poor.copyWith(dreamlight: cost10);
      final after = Engine.buyLevels(rich, 0, BuyMode.x10, t0);
      expect(after.looms[0].level, 36);
      expect(after.dreamlight, closeTo(0, 1e-6));

      // A hundred stop at the last level before the next look.
      final r100 = poor.copyWith(dreamlight: 1e9);
      expect(Engine.buyLevels(r100, 0, BuyMode.x100, t0).looms[0].level, 49);
    });

    test('Max buys as many as affordable, at least showing one', () {
      final s = gameWithOneLoom(0, level: 1, dreamlight: 30);
      final k = Economy.maxAffordable(flying, 1, 30);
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

    test('the first level is a building: a builder puts it up', () {
      final price = Economy.levelCost(Balance.looms[1], 0);
      final s = gameWithOneLoom(0, level: 1, dreamlight: price);
      final after = Engine.buyLevels(s, 1, BuyMode.x1, t0);
      expect(after.looms[1].owned, isFalse);
      expect(after.dreamlight, 0);
      final end = after.growth.jobs.single.endMs;
      final there = GrowthRules.tick(
        after,
        DateTime.fromMillisecondsSinceEpoch(end),
      );
      expect(there.looms[1].level, 1);
    });

    test('dreamlight never goes negative', () {
      var s = gameWithOneLoom(0, level: 1, dreamlight: 1e6);
      for (var i = 0; i < 50; i++) {
        s = Engine.buyLevels(s, 0, BuyMode.max, t0);
        expect(s.dreamlight, greaterThanOrEqualTo(0));
      }
    });

    test('costFor matches bulkCost', () {
      final s = gameWithOneLoom(2, level: 26, dreamlight: 1e9);
      expect(
        Engine.costFor(s, 2, BuyMode.x10),
        Economy.bulkCost(Balance.looms[2], 26, 10),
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

  group('global upgrades (replaced by research)', () {});

  group('offline cap upgrades', () {});
}
