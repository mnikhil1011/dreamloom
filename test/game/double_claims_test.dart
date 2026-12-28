import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Every reward in the game can be collected once. A second claim must
/// return the identical state.
void main() {
  test('a mission, daily or weekly', () {
    for (final weekly in [false, true]) {
      final s = freshGame().copyWith(
        missions: const MissionBoard(
          day: 1,
          week: 1,
          daily: [Mission(templateId: 'd_taps', target: 1, progress: 1)],
          weekly: [Mission(templateId: 'w_taps', target: 1, progress: 1)],
        ),
      );
      final once = Engine.claimMission(s, weekly: weekly, index: 0);
      expect(once.stars + once.shards, greaterThan(s.stars + s.shards));
      final twice = Engine.claimMission(once, weekly: weekly, index: 0);
      expect(identical(twice, once), isTrue);
    }
  });

  test('an achievement', () {
    final s = freshGame();
    final once = Engine.claimAchievement(s, 'own_flying');
    expect(once.stars + once.shards, greaterThan(s.stars + s.shards));
    expect(
      identical(Engine.claimAchievement(once, 'own_flying'), once),
      isTrue,
    );
  });

  test('a commission', () {
    final s = gameWithLooms(level: 10).copyWith(
      commissions: const [
        Commission(
          seq: 3,
          town: 0,
          loom: 1,
          kind: CommissionKind.produce,
          target: 5,
          durationMs: 600000,
          reward: Reward(shards: 4, cards: 2),
          acceptedMs: 1,
          progress: 5,
        ),
      ],
    );
    final once = Engine.claimCommission(s, 0, t0);
    expect(once.shards, s.shards + 4);
    expect(identical(Engine.claimCommission(once, 0, t0), once), isTrue);
  });

  test('event goals, however often the event ticks', () {
    final e = GameEvents.lanternFestival;
    final start = DateTime.fromMillisecondsSinceEpoch(e.startMs);
    var s = EventRules.tick(
      freshGame(at: start).copyWith(lastSeenMs: e.startMs),
      0.1,
      start,
    );
    s = s.copyWith(event: s.event!.copyWith(earned: e.goals[2].target));
    s = EventRules.tick(s, 0.1, start.add(const Duration(seconds: 1)));
    expect(s.stats.eventGoals, 3);
    final stars = s.stars;
    for (var i = 2; i < 10; i++) {
      s = EventRules.tick(s, 0.1, start.add(Duration(seconds: i)));
    }
    expect(s.stats.eventGoals, 3);
    expect(s.stars, stars);
    // Settling after the end, twice, pays nothing more.
    final end = DateTime.fromMillisecondsSinceEpoch(e.endMs + 1000);
    final settled = EventRules.tick(s, 0.1, end);
    expect(identical(EventRules.tick(settled, 0.1, end), settled), isTrue);
  });

  test('the chest, the jar and a purchase token', () {
    final s = freshGame().copyWith(jarStars: 30);
    final chest = Engine.claimChest(s, t0);
    expect(identical(Engine.claimChest(chest, t0), chest), isTrue);
    final jar = Engine.grantPurchase(s, DreamJar.productId, 'tok', t0);
    expect(jar.stars, s.stars + 30);
    expect(
      identical(Engine.grantPurchase(jar, DreamJar.productId, 'tok', t0), jar),
      isTrue,
    );
  });

  test('a lucid moment and a nightmare', () {
    final now = t0;
    final s = freshGame().copyWith(
      lucid: LucidState(nextMs: ms(now) + 99999, visibleUntilMs: ms(now) + 5),
      nightmareLeft: 5,
    );
    final lucid = Engine.tapLucid(s, now);
    expect(lucid.stats.lucidCaught, 1);
    expect(identical(Engine.tapLucid(lucid, now), lucid), isTrue);
    final n = Engine.tapNightmare(s, now).state;
    expect(Engine.tapNightmare(n, now).reward, 0);
    expect(identical(Engine.tapNightmare(n, now).state, n), isTrue);
  });

  test('random seeds do not matter for claims', () {
    // Claims take no randomness: the same claim twice from the same
    // state gives the same state.
    final s = Engine.tick(
      gameWithLooms(level: 5, helpers: true),
      1,
      t0,
      const FixedRandomSource(0.3),
    );
    expect(
      Engine.claimChest(s, t0).toJson(),
      Engine.claimChest(s, t0).toJson(),
    );
  });
}
