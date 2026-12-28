import 'package:dreamloom/config/balance.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the config against typos: these are the launch values from
/// SPEC.md "Content and balance".
void main() {
  test('each loom makes and costs more than the one before', () {
    const rates = [1, 3, 10, 60, 1.5e3, 3e4, 1e6, 1e9];
    expect(Balance.looms.length, 8);
    for (var i = 0; i < 8; i++) {
      final d = Balance.looms[i];
      expect(d.output / d.cycleSeconds, closeTo(rates[i], rates[i] * 1e-9));
      expect(d.growth, 1.15);
      if (i == 0) continue;
      final before = Balance.looms[i - 1];
      expect(d.baseCost, greaterThan(before.baseCost));
      expect(d.helperCost, greaterThan(before.helperCost), reason: d.name);
      expect(d.townLevel, greaterThan(before.townLevel));
    }
  });

  test('30 classic and 100+ achievements in all, unique ids', () {
    final a = Balance.achievements;
    expect(Balance.classicAchievements.length, 30);
    expect(a.length, greaterThanOrEqualTo(100));
    expect(a.map((x) => x.id).toSet().length, a.length);
    for (final x in Balance.classicAchievements) {
      expect(x.stars, inInclusiveRange(0, 1), reason: x.id);
    }
    for (final x in a) {
      expect(x.stars, inInclusiveRange(0, 3), reason: x.id);
      // Every one gives something.
      expect(x.stars + x.shards, greaterThan(0), reason: x.id);
      expect(x.target, greaterThan(0), reason: x.id);
      expect(x.loomIndex, inInclusiveRange(0, 7), reason: x.id);
    }
  });

  test('daily chest gems come on the seventh day', () {
    expect(Balance.dailyChestStars, [0, 0, 0, 0, 0, 0, 10]);
  });

  test('invite ladder is 1, 3, 5, 10, 25 friends', () {
    expect(Balance.inviteLadder.map((t) => t.friends), [1, 3, 5, 10, 25]);
  });

  test('gem packs match the product table', () {
    expect(Balance.starPacks, {
      'gems_60': 60,
      'gems_140': 140,
      'gems_400': 400,
      'gems_900': 900,
      'gems_2000': 2000,
      'gems_4500': 4500,
    });
  });
}
