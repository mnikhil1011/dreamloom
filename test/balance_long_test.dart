import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/long_sim.dart';

/// Runs tool/long_sim.dart's 30-day active and casual players once and
/// checks the long-run pacing targets from DECISIONS.md ("Content depth").
void main() {
  late LongSimResult active;
  late LongSimResult casual;
  late Duration took;

  setUpAll(() {
    final sw = Stopwatch()..start();
    active = LongSimulator(PlayerProfile.active).run(days: 30);
    casual = LongSimulator(PlayerProfile.casual).run(days: 30);
    took = sw.elapsed;
  });

  // A guard against a pathological slowdown, not a benchmark: shared CI
  // machines and a parallel test run make wall-clock time noisy.
  test('both 30-day runs finish in under three minutes', () {
    expect(took, lessThan(const Duration(minutes: 3)));
  });

  // At most one session in two weeks with nothing new. Exactly zero is
  // sensitive to timing (a slightly faster start moves an unlock across a
  // session boundary), and one late-evening lull is not a pacing problem.
  test('almost every session in the first two weeks unlocks something', () {
    for (final r in [active, casual]) {
      final dull = r.dullSessions(14);
      expect(
        dull.length,
        lessThanOrEqualTo(1),
        reason:
            '${r.profile.name}: ${dull.map((x) => 'day ${x.day} at ${x.hour}h').join(', ')}',
      );
    }
  });

  test('Harbour City opens on days 2-4 (active) and 4-7 (casual)', () {
    expect(active.firstDay['harbour'], inInclusiveRange(2, 4));
    expect(casual.firstDay['harbour'], inInclusiveRange(4, 7));
  });

  test('the Floating Isles open within the first two weeks', () {
    expect(active.firstDay['isles'], inInclusiveRange(4, 14));
    expect(casual.firstDay['isles'], inInclusiveRange(5, 14));
    expect(
      active.firstDay['isles'],
      lessThanOrEqualTo(casual.firstDay['isles']!),
    );
  });

  test('the first Dawn happens on day one for both players', () {
    expect(active.firstDay['first dawn'], 1);
    expect(casual.firstDay['first dawn'], 1);
  });

  test('a casual player finishes the Lantern Festival without paying', () {
    expect(casual.firstDay['event done'], isNotNull);
    expect(active.firstDay['event done'], isNotNull);
    // The festival runs on days 15-17 of the run (installed 1 Jan 2027).
    expect(casual.firstDay['event done'], inInclusiveRange(15, 18));
  });

  test('there is still plenty to do after 30 days', () {
    for (final r in [active, casual]) {
      final s = r.s;
      final why = r.profile.name;
      expect(s.skills.length, lessThan(MoonTree.nodes.length), reason: why);
      expect(
        s.claimedAchievements.length,
        lessThan(Balance.achievements.length * 0.9),
        reason: why,
      );
      expect(
        s.cards.keys.where((id) => !HelperCards.isMaxed(s, id)),
        isNotEmpty,
        reason: why,
      );
      expect(HelperCards.helpersOfRarity(s, 3), lessThan(24), reason: why);
    }
  });

  test('the casual player is behind the active one, but not far', () {
    final a = active.s;
    final c = casual.s;
    expect(c.dawnCount, lessThan(a.dawnCount));
    expect(c.dawnCount, greaterThan(a.dawnCount * 0.4));
    expect(c.skills.length, lessThanOrEqualTo(a.skills.length));
    expect(c.stats.shardsEarned, lessThan(a.stats.shardsEarned));
  });

  test('rare dream collecting lasts weeks', () {
    for (final r in [active, casual]) {
      expect(
        r.days[6].s.collection.length,
        lessThan(Collections.allDreams.length),
      );
      expect(r.firstDay['first set'], greaterThanOrEqualTo(3));
    }
  });

  test('the Moon Tree takes weeks to grow', () {
    for (final r in [active, casual]) {
      final nodes = MoonTree.nodes.length;
      // Under 40% of the tree after day one, still unfinished after two
      // weeks.
      expect(
        r.days.first.s.skills.length,
        lessThan(nodes * 0.4),
        reason: r.profile.name,
      );
      expect(
        r.days[13].s.skills.length,
        lessThan(nodes),
        reason: r.profile.name,
      );
    }
  });
}
