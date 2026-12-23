// 1.6: what ties the four places together: missions set on the islands,
// island achievements, and Dawns that never run into the cap.
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  GameState on(Set<IslandId> visited, {GameState? from}) {
    final g = from ?? gameWithLooms(level: 10);
    return g.copyWith(
      lastDawnMs: t0.millisecondsSinceEpoch,
      islands: g.islands.copyWith(boatRepaired: true, visited: visited),
    );
  }

  /// Every station has its keeper, every loom its helper.
  GameState fullHouse() {
    final g = gameWithLooms(level: 10);
    return g.copyWith(
      looms: [for (final l in g.looms) l.copyWith(level: 10, hasHelper: true)],
      stations: {
        ...g.stations,
        StationId.well: g.well.copyWith(keeper: true, keeperLevel: 1),
        StationId.post: g.post.copyWith(keeper: true, keeperLevel: 1),
      },
    );
  }

  group('missions on the islands', () {
    test('none before the first island', () {
      for (var d = 0; d < 40; d++) {
        final s = Engine.refreshMissions(on({}), DateTime(2027, 3, 1 + d, 9));
        for (final m in [...s.missions.daily, ...s.missions.weekly]) {
          expect(MissionRules.template(m.templateId)!.place, isNull);
        }
      }
    });

    test('one a day and one a week, each island in turn', () {
      final all = on({...IslandId.values});
      final days = <IslandId>{};
      final weeks = <IslandId>{};
      for (var d = 0; d < 28; d++) {
        final s = Engine.refreshMissions(all, DateTime(2027, 3, 1 + d, 9));
        final b = s.missions;
        expect(b.daily, hasLength(MissionPool.dailyCount));
        expect(b.weekly, hasLength(MissionPool.weeklyCount));
        List<IslandId> places(List<Mission> l) => [
          for (final m in l) ?MissionRules.template(m.templateId)!.place,
        ];
        expect(places(b.daily), hasLength(1));
        expect(places(b.weekly), hasLength(1));
        days.addAll(places(b.daily));
        weeks.addAll(places(b.weekly));
      }
      expect(days, {...IslandId.values});
      expect(weeks, {...IslandId.values});
    });

    test('only islands the player has been to', () {
      final sea = on({IslandId.sleepsea});
      for (var d = 0; d < 20; d++) {
        final s = Engine.refreshMissions(sea, DateTime(2027, 3, 1 + d, 9));
        for (final m in [...s.missions.daily, ...s.missions.weekly]) {
          expect(
            MissionRules.template(m.templateId)!.place,
            anyOf(isNull, IslandId.sleepsea),
          );
        }
      }
    });

    test('each counts, and pays when it is done', () {
      for (final t in [
        ...MissionPool.dailyIslands,
        ...MissionPool.weeklyIslands,
      ]) {
        var g = on({...IslandId.values});
        g = g.copyWith(
          missions: g.missions.copyWith(
            daily: [Mission(templateId: t.id, target: t.target)],
          ),
        );
        final n = t.target.round();
        final i = g.islands;
        g = MissionRules.update(
          g.copyWith(
            islands: switch (t.metric) {
              MissionMetric.seaDives => i.copyWith(
                sea: i.sea.copyWith(dives: n),
              ),
              MissionMetric.seaTrips => i.copyWith(
                sea: i.sea.copyWith(tripsDone: n),
              ),
              MissionMetric.starHarvests => i.copyWith(
                garden: i.garden.copyWith(harvests: n),
              ),
              MissionMetric.starsMisted => i.copyWith(
                garden: i.garden.copyWith(mists: n),
              ),
              MissionMetric.gardenVisitors => i.copyWith(
                garden: i.garden.copyWith(moths: n),
              ),
              MissionMetric.caravansSent => i.copyWith(
                dunes: i.dunes.copyWith(handTrips: n),
              ),
              MissionMetric.loadsSold => i.copyWith(
                dunes: i.dunes.copyWith(loads: n),
              ),
              MissionMetric.stormFinds => i.copyWith(
                dunes: i.dunes.copyWith(finds: n),
              ),
              _ => throw StateError(t.id),
            },
          ),
        );
        expect(g.missions.daily.single.done, isTrue, reason: t.id);
        final paid = Engine.claimMission(g, weekly: false, index: 0);
        expect(paid.stars, greaterThan(g.stars), reason: t.id);
      }
    });
  });

  group('missions that can be done (QA, 1.5 playtest)', () {
    test('no spinning by hand once every station has its keeper', () {
      final full = on({}, from: fullHouse());
      expect(MissionRules.handWork(full), isFalse);
      for (var d = 0; d < 60; d++) {
        final s = Engine.refreshMissions(full, DateTime(2027, 3, 1 + d, 9));
        for (final m in [...s.missions.daily, ...s.missions.weekly]) {
          expect(m.templateId, isNot(anyOf('d_taps', 'w_taps')));
        }
      }
    });

    test('one already set makes way for another, a finished one stays', () {
      final now = t0.add(const Duration(hours: 1));
      GameState board(GameState g, double progress) =>
          Engine.refreshMissions(g, t0).copyWith(
            missions: Engine.refreshMissions(g, t0).missions.copyWith(
              daily: [
                const Mission(templateId: 'd_chest', target: 1),
                Mission(templateId: 'd_taps', target: 100, progress: progress),
              ],
              weekly: const [Mission(templateId: 'w_taps', target: 1500)],
            ),
          );
      // Something is left to spin: nothing changes.
      final busy = board(on({}), 40);
      expect(MissionRules.refresh(busy, now), same(busy));
      final s = MissionRules.refresh(board(on({}, from: fullHouse()), 40), now);
      expect(s.missions.daily.first.templateId, 'd_chest');
      expect(s.missions.daily.last.templateId, isNot('d_taps'));
      expect(s.missions.daily.last.done, isFalse);
      expect(s.missions.weekly.single.templateId, isNot('w_taps'));
      final done = board(on({}, from: fullHouse()), 100);
      expect(
        MissionRules.refresh(done, now).missions.daily.last.templateId,
        'd_taps',
      );
    });

    test('in a long night no Dawns, hires or a thousand levels', () {
      final g = on({}, from: fullHouse()).copyWith(dawnCount: 100);
      for (var w = 0; w < 26; w++) {
        final now = DateTime(2027, 3, 15 + 7 * w, 9);
        final s = Engine.refreshMissions(
          g.copyWith(
            lastDawnMs: now
                .subtract(const Duration(days: 4))
                .millisecondsSinceEpoch,
          ),
          now,
        );
        expect(s.missions.weekly, hasLength(MissionPool.weeklyCount));
        for (final m in s.missions.weekly) {
          expect(
            m.templateId,
            isNot(anyOf('w_dawns', 'w_helpers', 'w_levels', 'w_taps')),
          );
        }
      }
    });

    test('five of the six weekly missions open the whole chest', () {
      var g = on({});
      g = g.copyWith(
        missions: g.missions.copyWith(
          weekly: [
            for (var i = 0; i < MissionPool.weeklyCount; i++)
              Mission(templateId: 'w_chests', target: 5, claimed: i < 5),
          ],
        ),
      );
      expect(MissionRules.chestStepsEarned(g), MissionPool.weeklyChest.length);
    });
  });

  group('island achievements', () {
    final islandOnes = [
      for (final a in Balance.achievements)
        if (AchievementRules.island(a.kind) != null) a,
    ];

    test('listed only once the player was there', () {
      final g = on({});
      expect(islandOnes, isNotEmpty);
      expect(
        AchievementRules.shownCount(g),
        Balance.achievements.length - islandOnes.length,
      );
      final sea = on({IslandId.sleepsea});
      for (final a in islandOnes) {
        expect(
          AchievementRules.shows(sea, a),
          AchievementRules.island(a.kind) == IslandId.sleepsea,
        );
      }
      expect(
        AchievementRules.shownCount(on({...IslandId.values})),
        Balance.achievements.length,
      );
    });

    test('the first island pays one at once', () {
      final a = Balance.achievements.firstWhere((a) => a.id == 'islands_1');
      expect(Engine.achievementComplete(on({}), a), isFalse);
      expect(Engine.achievementComplete(on({IslandId.sleepsea}), a), isTrue);
    });
  });

  group('festivals on the islands', () {
    test('each place in turn, every two weeks', () {
      expect(
        [for (var n = 0; n < 8; n++) GameEvents.edition(n).host],
        [
          null,
          IslandId.stargarden,
          IslandId.sleepsea,
          IslandId.dunes,
          null,
          IslandId.stargarden,
          IslandId.sleepsea,
          IslandId.dunes,
        ],
      );
    });

    test('an edition begun before 1.6 is still known', () {
      final old = GameEvents.byId('lantern_r2')!;
      expect(old.name, 'Lantern Festival');
      expect(old.startMs, GameEvents.edition(2).startMs);
      expect(GameEvents.byId('star_r3')!.name, 'Star Shower');
      // Its days over, the next festival starts from scratch.
      final e = GameEvents.edition(4);
      final s = Engine.tick(
        on({}).copyWith(
          event: EventProgress(id: 'lantern_r2', lastMs: old.startMs),
        ),
        1,
        DateTime.fromMillisecondsSinceEpoch(e.startMs + 1000),
        const FixedRandomSource(0.5),
      );
      expect(s.event!.id, e.id);
    });

    test('a goal also pays the island that holds it, if it is known', () {
      for (var n = 0; n < 4; n++) {
        final e = GameEvents.edition(n);
        GameState reach(Set<IslandId> visited) {
          final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 60000);
          final fresh = Engine.tick(
            on(visited).copyWith(lastSeenMs: e.startMs),
            1,
            now,
            const FixedRandomSource(0.5),
          );
          return Engine.tick(
            fresh.copyWith(
              event: fresh.event!.copyWith(earned: e.goals.first.target),
            ),
            1,
            now.add(const Duration(seconds: 1)),
            const FixedRandomSource(0.5),
          );
        }

        double money(GameState s) => switch (e.host) {
          IslandId.sleepsea => s.islands.sea.lifetimeGlow,
          IslandId.stargarden => s.islands.garden.lifetimeDust,
          IslandId.dunes => s.islands.dunes.lifetimeSand,
          null => 0,
        };
        final away = reach({});
        expect(away.event!.goalsReached, 1);
        expect(money(away), 0, reason: e.name);
        expect(EventRules.hostGift(away, e), 0);
        final there = reach({...IslandId.values});
        expect(there.event!.goalsReached, 1);
        if (e.host != null) {
          expect(money(there), greaterThanOrEqualTo(20), reason: e.name);
        }
      }
    });
  });

  group('moonstones late in the game', () {
    const d = Balance.moonstoneDivisor;
    const soft = Balance.moonstoneSoftCap;

    test('as before up to the soft cap, then slower, never falling', () {
      expect(Economy.totalMoonstonesFor(d * 1e24), closeTo(1e12, 1));
      expect(Economy.totalMoonstonesFor(d * soft * soft), closeTo(soft, 1));
      var last = 0;
      for (var e = 0; e < 120; e++) {
        final n = Economy.totalMoonstonesFor(d * (1 << 20) * _pow10(e));
        expect(n, greaterThanOrEqualTo(last));
        expect(n, lessThanOrEqualTo(Balance.maxMoonstones));
        last = n;
      }
      expect(last, Balance.maxMoonstones);
    });

    test('what is needed for the next ones is the other way round', () {
      for (final n in [10.0, 1e6, 1e12, 5e14, 2e15, 1e17, 4e18]) {
        final need = Economy.earnedForMoonstones(n);
        expect(Economy.totalMoonstonesFor(need) / n, closeTo(1, 1e-9));
      }
    });
  });
}

double _pow10(int e) {
  var v = 1.0;
  for (var i = 0; i < e; i++) {
    v *= 10;
  }
  return v;
}
