import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/config/stargarden.dart';

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA round 11: the 30 days of 1.5 content, played from start to end.
void main() {
  DateTime at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

  /// Plays [e] from [from] for [seconds], tapping and buying what it can.
  GameState visit(GameState s, EventDef e, int from, int seconds) {
    for (var k = 0; k < seconds; k++) {
      final now = at(from + k * 1000);
      s = EventRules.tick(s, 1, now);
      for (var i = 0; i < e.looms.length; i++) {
        s = EventRules.tapLoom(s, i, now);
        s = EventRules.hireHelper(s, i, now);
        s = EventRules.buyLevels(s, i, 1, now);
      }
    }
    return s;
  }

  group('a whole event', () {
    for (final n in [0, 1]) {
      final e = GameEvents.edition(n);
      test('${e.name}: every goal in reach with 3 short visits a day', () {
        var s = quietGame(now: at(e.startMs));
        for (var t = e.startMs; t < e.endMs; t += 8 * 3600 * 1000) {
          s = visit(s, e, t, 300);
          // As if the app was closed in between.
          s = GameState.fromJson(s.toJson());
        }
        expect(s.event!.goalsReached, e.goals.length);
        expect(s.stats.eventGoals, e.goals.length);
      });
    }

    test('time away counts up to the cap, and never past the end', () {
      final e = GameEvents.edition(1);
      final s = visit(quietGame(now: at(e.startMs)), e, e.startMs, 300);
      final p = s.event!;
      final rate = EventRules.automatedRate(e, p) * Balance.eventOfflineShare;
      expect(rate, greaterThan(0));
      double after(int ms) =>
          EventRules.tick(s, 1, at(ms)).event!.earned - p.earned;
      const hour = 3600 * 1000;
      expect(after(p.lastMs + 2 * hour), closeTo(rate * 7200, rate));
      final cap = rate * e.offlineCapHours * 3600;
      expect(after(p.lastMs + 20 * hour), closeTo(cap, rate));

      // Left an hour before the end: one hour, however late the return.
      final late = s.copyWith(event: p.copyWith(lastMs: e.endMs - hour));
      final settled = EventRules.tick(late, 1, at(e.endMs + 48 * hour));
      expect(settled.event!.earned - p.earned, closeTo(rate * 3600, rate));
      final again = EventRules.tick(settled, 1, at(e.endMs + 72 * hour));
      expect(again, same(settled));
    });

    test('an unfinished event is paid when the next one has begun', () {
      final e = GameEvents.edition(1), next = GameEvents.edition(2);
      final s = visit(quietGame(now: at(e.startMs)), e, e.startMs, 60);
      final k = s.event!.goalsReached;
      final short = s.event!.copyWith(
        earned: e.goals[k].target,
        lastMs: e.endMs - 1000,
      );
      final out = EventRules.tick(
        s.copyWith(event: short),
        1,
        at(next.startMs + 1000),
      );
      expect(out.event!.id, next.id);
      expect(out.event!.goalsReached, 0);
      expect(out.event!.earned, 0);
      expect(out.stats.eventGoals, greaterThan(s.stats.eventGoals));
    });
  });

  group('the weekly chest', () {
    final monday = DateTime(2027, 3, 8, 12);
    GameState allDone(GameState s) => s.copyWith(
      missions: s.missions.copyWith(
        weekly: [
          for (final m in s.missions.weekly) m.copyWith(progress: m.target),
        ],
      ),
    );

    test('five missions open five steps, once, in any claiming order', () {
      var s = allDone(Engine.refreshMissions(quietGame(now: monday), monday));
      for (final i in [4, 0, 3, 1, 2]) {
        s = MissionRules.claim(s, weekly: true, index: i);
        expect(MissionRules.chestStepsReady(s), 1);
        s = MissionRules.openChestStep(s);
        expect(MissionRules.openChestStep(s), same(s));
        s = GameState.fromJson(s.toJson());
      }
      expect(s.stats.weeklyChests, 1);
      expect(s.missions.chestSteps, MissionPool.weeklyChest.length);
    });

    test('starts over on Monday, not on any other day', () {
      var s = allDone(Engine.refreshMissions(quietGame(now: monday), monday));
      s = MissionRules.claim(s, weekly: true, index: 0);
      s = MissionRules.openChestStep(s);
      for (var d = 1; d < 7; d++) {
        s = Engine.refreshMissions(s, DateTime(2027, 3, 8 + d, 23, 59));
        expect(s.missions.chestSteps, 1, reason: 'day $d');
      }
      s = Engine.refreshMissions(s, DateTime(2027, 3, 15, 0, 1));
      expect(s.missions.chestSteps, 0);
      expect(MissionRules.chestStepsReady(s), 0);
    });
  });

  group('achievements', () {
    final all = Balance.achievements;

    test('ids and texts are unique, and tiers only go up', () {
      expect({for (final a in all) a.id}.length, all.length);
      final texts = <String>{};
      for (final a in all) {
        expect(texts.add(AchievementRules.describe(a)), isTrue, reason: a.id);
      }
      final last = <String, double>{};
      for (final a in all) {
        expect(a.target, greaterThan(0), reason: a.id);
        expect(a.stars + a.shards, greaterThan(0), reason: a.id);
        // A ladder's ids are its name and a number.
        final ladder = a.id.replaceFirst(RegExp(r'_\d+$'), '');
        if (ladder == a.id) continue;
        expect(a.target, greaterThan(last[ladder] ?? 0), reason: a.id);
        last[ladder] = a.target;
      }
    });

    test('none asks for more than the game holds', () {
      final cards = Towns.allLooms.length;
      final extra = MoonTree.nodes
          .where((n) => n.perk.effect == PerkEffect.cardMaxLevelAdd)
          .fold<double>(0, (a, n) => a + n.perk.value);
      final most = <AchievementKind, num>{
        AchievementKind.rareDreams: Collections.allDreams.length,
        AchievementKind.setsComplete: Collections.sets.length,
        AchievementKind.skillNodes: MoonTree.nodes.length,
        AchievementKind.researchDone: Research.all.length,
        AchievementKind.companionLevels:
            Companions.all.length * Companions.maxLevel,
        AchievementKind.cardLevels: cards * (Cards.maxLevel.last + extra),
        AchievementKind.helpersOfRarity: cards,
        AchievementKind.townLoomsOwned: Balance.looms.length,
        AchievementKind.townsUnlocked: Towns.all.length,
        AchievementKind.islandsSeen: IslandId.values.length,
        AchievementKind.sunkenDreams: Sleepsea.dreams.length,
        AchievementKind.starKinds: Stargarden.kindCount,
        AchievementKind.constellations: Stargarden.sky.length,
        AchievementKind.starLooms: Stargarden.starLoomMax,
        AchievementKind.oases: Dunes.oases.length,
      };
      for (final a in all) {
        final m = most[a.kind];
        if (m != null) expect(a.target, lessThanOrEqualTo(m), reason: a.id);
      }
      // And the last tier of a collection is all of it.
      for (final k in [
        AchievementKind.rareDreams,
        AchievementKind.setsComplete,
        AchievementKind.skillNodes,
      ]) {
        final top = all.where((a) => a.kind == k).map((a) => a.target);
        expect(top.reduce(math.max), most[k], reason: k.name);
      }
    });
  });

  test('all 54 rare dreams turn up, the late sets after the early ones', () {
    final rng = DartRandomSource(7);
    var s = quietGame().copyWith(collection: const {}, rareNextAt: 1);
    var drops = 0;
    while (s.collection.length < Collections.allDreams.length) {
      final before = s.collection;
      s = RareDreams.tick(s.copyWith(rareMeter: s.rareNextAt + 1), rng);
      if (++drops > 3000) fail('only ${s.collection.length} after $drops');
      if (!RareDreams.lateOpen(quietGame().copyWith(collection: before))) {
        final early = {for (final d in Collections.earlyDreams) d.id};
        expect(early.containsAll(s.collection), isTrue);
      }
    }
    expect(Perks.completedSets(s).length, Collections.sets.length);
  });
}
