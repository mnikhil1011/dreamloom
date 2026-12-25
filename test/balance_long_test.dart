import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/long_sim.dart';

/// Runs tool/long_sim.dart's 90-day active and casual players once and
/// checks the long-run pacing targets from DECISIONS.md ("Content depth").
GameState day30(LongSimResult r) => r.days[29].s;

/// Card level-ups come every day; they alone don't make a day new.
bool newThings(DayRow d) => d.sessions.any(
  (x) => x.unlocks.any((u) => u != 'card level' && u != 'keeper'),
);

void main() {
  late LongSimResult active;
  late LongSimResult casual;
  late Duration took;

  setUpAll(() {
    final sw = Stopwatch()..start();
    active = LongSimulator(PlayerProfile.active).run(days: 90);
    casual = LongSimulator(PlayerProfile.casual).run(days: 90);
    took = sw.elapsed;
  });

  // A guard against a pathological slowdown, not a benchmark: shared CI
  // machines and a parallel test run make wall-clock time noisy.
  test('both 90-day runs finish in under nine minutes', () {
    expect(took, lessThan(const Duration(minutes: 9)));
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

  // 1.3: the first night is 60-120 minutes of play, so a casual player
  // (three 7-minute sessions a day, 2 h offline cap) gets there on day 3.
  test('the first Dawn: day one (active), by day three (casual)', () {
    expect(active.firstDay['first dawn'], 1);
    expect(casual.firstDay['first dawn'], inInclusiveRange(2, 3));
  });

  test('every district opens in the first days', () {
    expect(active.firstDay['all districts'], 1);
    expect(casual.firstDay['all districts'], lessThanOrEqualTo(4));
  });

  test('the active player hatches a companion and researches', () {
    expect(active.firstDay['first companion'], lessThanOrEqualTo(3));
    expect(active.firstDay['5 research'], lessThanOrEqualTo(3));
    expect(casual.firstDay['5 research'], lessThanOrEqualTo(7));
  });

  test('nothing runs away: moonstones stay far below the cap', () {
    for (final r in [active, casual]) {
      expect(
        day30(r).moonstones,
        lessThan(Balance.maxMoonstones / 100),
        reason: r.profile.name,
      );
      // Dawns keep coming in the last week, but slowly.
      final week = day30(r).dawnCount - r.days[22].s.dawnCount;
      expect(week, inInclusiveRange(1, 60), reason: r.profile.name);
    }
  });

  test('a casual player finishes the Lantern Festival without paying', () {
    expect(casual.firstDay['event done'], isNotNull);
    expect(active.firstDay['event done'], isNotNull);
  });

  test('there is still plenty to do after 30 days', () {
    for (final r in [active, casual]) {
      final s = day30(r);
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
    final a = day30(active);
    final c = day30(casual);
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
      // Under half of the tree after day one, still unfinished after two
      // weeks.
      expect(
        r.days.first.s.skills.length,
        lessThan(nodes * 0.5),
        reason: r.profile.name,
      );
      expect(
        r.days[13].s.skills.length,
        lessThan(nodes),
        reason: r.profile.name,
      );
    }
  });

  // ------------------------------------------- 1.5: 30 days of new things

  test('through day 30, never more than two days with nothing new', () {
    for (final r in [active, casual]) {
      var quiet = 0;
      for (final d in r.days.take(30)) {
        quiet = newThings(d) ? 0 : quiet + 1;
        expect(
          quiet,
          lessThanOrEqualTo(2),
          reason: '${r.profile.name} day ${d.day}',
        );
      }
    }
  });

  test('through day 90, every week reaches a new goal', () {
    // Goals: skills, ranks, dream sets, achievements, event goals.
    const goals = {
      'skill',
      'moonlit rank',
      'dawn rank',
      'set',
      'achievement',
      'event goal',
      'town',
    };
    for (final r in [active, casual]) {
      for (var from = 0; from + 7 <= r.days.length; from++) {
        expect(
          r.days
              .skip(from)
              .take(7)
              .any((d) => d.sessions.any((x) => x.unlocks.any(goals.contains))),
          isTrue,
          reason: '${r.profile.name} days ${from + 1}-${from + 7}',
        );
      }
    }
  });

  test('shards never sit above 1,000 for more than a week', () {
    for (final r in [active, casual]) {
      var rich = 0;
      for (final d in r.days) {
        rich = d.s.shards > 1000 ? rich + 1 : 0;
        expect(
          rich,
          lessThanOrEqualTo(7),
          reason: '${r.profile.name} day ${d.day}: ${d.s.shards}',
        );
      }
    }
  });

  test('an event lasts past its first day, and can be finished', () {
    final start = DateTime.utc(2027, 1, 15);
    final first = start.difference(DateTime.utc(2027)).inDays;
    for (final r in [active, casual]) {
      final dayOne = r.days[first].s.event!;
      final after = r.days[first + 3].s.event!;
      expect(dayOne.goalsReached, lessThan(10), reason: r.profile.name);
      expect(after.goalsReached, 10, reason: r.profile.name);
    }
  });

  test('there is still something to do after 90 days', () {
    for (final r in [active, casual]) {
      expect(
        r.s.claimedAchievements.length,
        lessThan(Balance.achievements.length * 0.95),
      );
    }
  });
}
