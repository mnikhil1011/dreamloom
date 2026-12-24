import 'package:dreamloom/config/balance.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the config against typos: these are the launch values from
/// SPEC.md "Content and balance".
void main() {
  test('eight looms with the spec table values', () {
    const expected = [
      // base, output, cycle, growth
      [5, 1, 1, 1.07],
      [75, 50, 3, 1.15],
      [900, 450, 6, 1.14],
      [11000, 3800, 12, 1.13],
      [130000, 45000, 25, 1.12],
      [1.6e6, 520000, 60, 1.11],
      [19e6, 6.2e6, 180, 1.10],
      [230e6, 75e6, 600, 1.09],
    ];
    expect(Balance.looms.length, 8);
    for (var i = 0; i < 8; i++) {
      final d = Balance.looms[i];
      expect(
        [d.baseCost, d.output, d.cycleSeconds, d.growth],
        expected[i],
        reason: d.name,
      );
    }
  });

  test('helper cost is 200x base (18x for the guided first hire, 1.4)', () {
    const helperCosts = [90, 15000, 180000, 2.2e6, 26e6, 320e6, 3.8e9, 46e9];
    for (var i = 0; i < 8; i++) {
      expect(Balance.looms[i].helperCost, helperCosts[i]);
    }
  });

  test('loom ids, icons and colours are unique', () {
    final ids = Balance.looms.map((l) => l.id).toSet();
    final icons = Balance.looms.map((l) => l.icon).toSet();
    final colours = Balance.looms.map((l) => l.color).toSet();
    expect(ids.length, 8);
    expect(icons.length, 8);
    expect(colours.length, 8);
  });

  test('each later loom costs more and pays more', () {
    for (var i = 1; i < 8; i++) {
      expect(
        Balance.looms[i].baseCost,
        greaterThan(Balance.looms[i - 1].baseCost),
      );
      expect(Balance.looms[i].output, greaterThan(Balance.looms[i - 1].output));
    }
  });

  // Design change (content depth): 30 classic achievements plus tiered
  // ones, over 100 in all; later tiers pay more than 20 stars.
  test('30 classic and 100+ achievements in all, unique ids', () {
    final a = Balance.achievements;
    expect(Balance.classicAchievements.length, 30);
    expect(a.length, greaterThanOrEqualTo(100));
    expect(a.map((x) => x.id).toSet().length, a.length);
    for (final x in Balance.classicAchievements) {
      expect(x.stars, inInclusiveRange(5, 20), reason: x.id);
    }
    for (final x in a) {
      expect(x.stars, inInclusiveRange(5, 75), reason: x.id);
      expect(x.target, greaterThan(0), reason: x.id);
      expect(x.loomIndex, inInclusiveRange(0, 7), reason: x.id);
    }
  });

  test('daily chest is 5, 5, 10, 10, 15, 15, 40', () {
    expect(Balance.dailyChestStars, [5, 5, 10, 10, 15, 15, 40]);
  });

  test('invite ladder is 1, 3, 5, 10, 25 friends', () {
    expect(Balance.inviteLadder.map((t) => t.friends), [1, 3, 5, 10, 25]);
  });

  test('star packs match the product table', () {
    expect(Balance.starPacks, {
      'stars_20': 20,
      'stars_80': 80,
      'stars_300': 300,
      'stars_1100': 1100,
      'stars_3000': 3000,
    });
  });

  test('upgrade and offline lists have the right lengths', () {
    // 1.3: the first upgrade is cheaper (the tutorial asks for it).
    expect(Balance.loomUpgradeCostFactors, [300, 250000, 25e6]);
    expect(Balance.globalUpgradeLevels, [100, 200]);
    expect(Balance.globalUpgradeCosts.length, 2);
    expect(Balance.offlineCapUpgradeCosts.length, 4);
    // 1.4: the looms' first milestone is their second look, at level 10.
    expect(Balance.milestoneLevels, [10, 25, 50, 100, 200, 300, 400]);
  });
}
