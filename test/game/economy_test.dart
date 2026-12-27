import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final flying = Balance.looms[0];
  final sweet = Balance.looms[1];

  group('levelCost: cost(n) = b * g^n', () {
    test('the first level is the price of the building', () {
      for (final def in Balance.looms) {
        expect(Economy.levelCost(def, 0), def.buildCost);
        expect(Economy.levelCost(def, 1), def.baseCost);
      }
    });

    test('matches the formula for many levels', () {
      for (final def in Balance.looms) {
        for (final n in [1, 5, 23, 25, 80, 98]) {
          expect(
            Economy.levelCost(def, n),
            closeTo(
              def.baseCost * math.pow(def.growth, n - 1),
              1e-6 * Economy.levelCost(def, n),
            ),
          );
        }
      }
    });

    test('each level costs 7% to 15% more than the last', () {
      for (final def in Balance.looms) {
        final ratio = Economy.levelCost(def, 11) / Economy.levelCost(def, 10);
        expect(ratio, inInclusiveRange(1.07, 1.15 + 1e-9));
      }
    });

    test('costs beyond the value cap are unaffordable', () {
      expect(Economy.levelCost(flying, 100000), double.infinity);
    });
  });

  group('bulkCost: b g^n (g^k - 1)/(g - 1)', () {
    test('equals the sum of single level costs', () {
      for (final def in Balance.looms) {
        for (final n in [1, 26, 110]) {
          for (final k in [1, 3, 8]) {
            var sum = 0.0;
            for (var i = 0; i < k; i++) {
              sum += Economy.levelCost(def, n + i);
            }
            expect(Economy.bulkCost(def, n, k), closeTo(sum, sum * 1e-9));
          }
        }
      }
    });

    test('zero or negative count costs nothing', () {
      expect(Economy.bulkCost(flying, 5, 0), 0);
      expect(Economy.bulkCost(flying, 5, -3), 0);
    });
  });

  group('maxAffordable', () {
    test('is the largest k with bulkCost <= cash', () {
      final rng = math.Random(7);
      for (var trial = 0; trial < 500; trial++) {
        final def = Balance.looms[rng.nextInt(Balance.looms.length)];
        final owned = rng.nextInt(300);
        final cash = def.baseCost * math.pow(10, rng.nextDouble() * 30);
        final k = Economy.maxAffordable(def, owned, cash);
        expect(Economy.bulkCost(def, owned, k), lessThanOrEqualTo(cash));
        expect(Economy.bulkCost(def, owned, k + 1), greaterThan(cash));
      }
    });

    test('exact cash buys exactly that many', () {
      final cash = Economy.bulkCost(sweet, 51, 37);
      expect(Economy.maxAffordable(sweet, 51, cash), 37);
    });

    test('zero, negative and NaN cash buy nothing', () {
      expect(Economy.maxAffordable(flying, 0, 0), 0);
      expect(Economy.maxAffordable(flying, 0, -10), 0);
      expect(Economy.maxAffordable(flying, 0, double.nan), 0);
      expect(Economy.maxAffordable(flying, 0, 4.99), 0);
    });

    test('infinite cash is treated as the cap and terminates', () {
      // Up to the next look, which a builder makes.
      expect(Economy.maxAffordable(flying, 0, double.infinity), 1);
      expect(Economy.maxAffordable(flying, 101, double.infinity), 98);
      expect(Economy.maxAffordable(flying, 300, double.infinity), 0);
    });
  });

  group('milestones', () {
    test('no effect below 10', () {
      final e = Economy.milestoneEffect(sweet, 9);
      expect(e.cycle, sweet.cycleSeconds);
      expect(e.multiplier, 1);
    });

    test('each milestone halves the cycle, at the floor it doubles output', () {
      for (final def in Balance.looms) {
        var before = def.cycleSeconds;
        var times = 1.0;
        for (final m in Balance.milestoneLevels) {
          expect(Economy.milestoneEffect(def, m - 1).cycle, before);
          final e = Economy.milestoneEffect(def, m);
          final was = times / before;
          expect(e.multiplier / e.cycle, greaterThan(was * 1.05));
          expect(e.multiplier / e.cycle, lessThanOrEqualTo(was * 2 + 1e-9));
          expect(e.cycle, greaterThanOrEqualTo(Balance.minCycleSeconds));
          before = e.cycle;
          times = e.multiplier;
        }
        expect(before, Balance.minCycleSeconds);
        expect(Economy.milestoneEffect(def, 10000).multiplier, times);
      }
    });

    test('the loom milestones include every new look (Tiers)', () {
      for (final l in Tiers.levels.skip(1)) {
        expect(Balance.milestoneLevels, contains(l));
      }
    });

    test('the cycle never drops below the floor', () {
      for (final def in Balance.looms) {
        for (final level in [0, 10, 25, 50, 100, 200, 300, 400, 999]) {
          expect(
            Economy.milestoneEffect(def, level).cycle,
            greaterThanOrEqualTo(Balance.minCycleSeconds),
          );
        }
      }
    });

    test('next and previous milestone', () {
      expect(Economy.nextMilestone(0), 10);
      expect(Economy.nextMilestone(10), 25);
      expect(Economy.nextMilestone(299), 300);
      expect(Economy.nextMilestone(300), isNull);
      expect(Economy.previousMilestone(0), 0);
      expect(Economy.previousMilestone(30), 25);
      expect(Economy.previousMilestone(450), 300);
    });
  });

  group('income per second', () {
    test('rate = o * L / t for a plain loom', () {
      final s = gameWithOneLoom(1, level: 9);
      expect(
        Economy.loomRate(s, 1, boosted: false),
        closeTo(9 * 9 / 3 * grown, 1e-9),
      );
    });

    test('locked looms earn nothing', () {
      final s = gameWithOneLoom(1, level: 10);
      expect(Economy.loomRate(s, 0, boosted: false), 0);
      expect(Economy.payoutPerCycle(s, 0, boosted: false), 0);
    });

    test('every multiplier combines', () {
      // level 100 flying: cycle 0.25, milestones 10-100;
      // 5 moonstones; boost x2; golden x2;
      // 3 friends rewarded x1.25.
      final base = gameWithOneLoom(0, level: 100);
      final s = base
          .withLoom(0, base.looms[0].copyWith())
          .copyWith(
            moonstones: 5,
            goldenLoom: true,
            invite: const InviteState(friendsRewarded: 3),
          );
      final expected =
          100 *
          Economy.milestoneEffect(Balance.looms[0], 100).multiplier *
          grown *
          (1 + Balance.moonstoneBonus * 5) *
          2 *
          2 *
          1.25 /
          0.25;
      expect(Economy.loomRate(s, 0, boosted: true), closeTo(expected, 1e-6));
      expect(
        Economy.loomRate(s, 0, boosted: false),
        closeTo(expected / 2, 1e-6),
      );
    });

    test('automated income only counts looms with helpers', () {
      final s = gameWithLooms(level: 10);
      expect(Economy.automatedIncome(s, boosted: false), 0);
      // The Well-keeper and Postmaster too: no keeper, no flow.
      final withOne = withTown(
        s.withLoom(2, s.looms[2].copyWith(hasHelper: true)),
      );
      expect(
        Economy.automatedIncome(withOne, boosted: false),
        closeTo(Economy.loomRate(withOne, 2, boosted: false), 1e-9),
      );
      expect(
        Economy.potentialIncome(withOne, boosted: false),
        greaterThan(Economy.automatedIncome(withOne, boosted: false)),
      );
    });

    test('invite multiplier stacks the ladder tiers', () {
      expect(Economy.inviteMultiplier(0), 1);
      expect(Economy.inviteMultiplier(2), 1);
      expect(Economy.inviteMultiplier(3), 1.25);
      expect(Economy.inviteMultiplier(10), closeTo(1.25 * 1.5, 1e-12));
      expect(Economy.inviteMultiplier(50), closeTo(1.25 * 1.5, 1e-12));
    });
  });

  group('moonstones', () {});

  test('8 hours away for everyone, always clearly less than playing', () {
    final s = freshGame();
    expect(Economy.offlineCapSeconds(s), 8 * 3600);
    expect(Economy.offlineShare(s), closeTo(Balance.offlineShare, 1e-9));
    // Everything that helps, as high as it goes and beyond.
    final all = s.copyWith(
      dawnCount: 5000,
      skills: {for (final n in MoonTree.nodes) n.id},
      venues: s.venues.withVenue(
        Venues.clock.id,
        const VenueState(level: 1000),
      ),
    );
    expect(Economy.offlineCapSeconds(all), 8 * 3600);
    expect(Economy.offlineShare(all), greaterThan(Economy.offlineShare(s)));
    expect(Economy.offlineShare(all), lessThan(Balance.offlineShareMax));
  });

  test('format respects the scientific setting', () {
    final s = freshGame();
    expect(Economy.format(12345, s), '12.3K');
    final sci = s.copyWith(settings: s.settings.copyWith(scientific: true));
    expect(Economy.format(12345, sci), '1.23e4');
  });

  test('GameState.initial owns only the first loom', () {
    final s = GameState.initial(0);
    expect(s.looms.length, Balance.looms.length);
    expect(s.looms.first.level, 1);
    expect(s.looms.skip(1).every((l) => !l.owned), isTrue);
  });
}
