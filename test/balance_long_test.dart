import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/long_sim.dart';

/// Runs the simulator's free and short players for a month and checks the
/// long-run pacing (DECISIONS.md, "1.9 round 2"). tool/simulate.dart runs
/// all seven players.
void main() {
  late LongSimResult free;
  late LongSimResult short;

  setUpAll(() {
    free = LongSimulator(PlayerProfile.free).run();
    short = LongSimulator(PlayerProfile.short).run();
  });

  test('a player who pays nothing gets everything at a good pace', () {
    expect(Pacing.freeFailures(free), isEmpty);
  });

  test('somebody with little time is behind, but not far', () {
    final speed = Pacing.speed(short, free, from: 15, to: 30);
    expect(speed, inInclusiveRange(0.35, 0.9));
    expect(short.s.growth.level, greaterThanOrEqualTo(25));
  });

  test('every place and town opens within the month', () {
    for (final id in ['library', 'gate', 'venue_museum']) {
      expect(GrowthRules.isBuilt(free.s, id), isTrue, reason: id);
    }
    expect(Engine.unlockedTowns(free.s), [0, 1, 2]);
    expect(Engine.unlockedTowns(short.s), contains(1));
  });

  test('gems are rare: about ten to twenty a day for nothing (1.9.1)', () {
    expect(free.s.growth.builders, greaterThanOrEqualTo(3));
    final week = free.days.take(7).fold(0, (a, d) => a + d.gems);
    expect(week / 7, inInclusiveRange(8, 25));
  });

  test('there is still plenty to do after 30 days', () {
    for (final r in [free, short]) {
      final s = r.s;
      final why = r.profile.name;
      expect(s.growth.level, lessThan(55), reason: why);
      expect(
        r.days[13].s.skills.length,
        lessThan(MoonTree.nodes.length),
        reason: why,
      );
      expect(
        s.claimedAchievements.length,
        lessThan(Balance.achievements.length * 0.9),
        reason: why,
      );
      expect(
        r.days[6].s.collection.length,
        lessThan(Collections.allDreams.length),
        reason: why,
      );
    }
  });
}
