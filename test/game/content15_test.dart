import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/dawn_ranks.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// The 30 days of 1.5: repeating events, Moonlit ranks, Dawn ranks and the
/// towns' own dream sets.
void main() {
  const day = Duration.millisecondsPerDay;
  final t0 = DateTime.utc(2027, 1, 10, 12);
  GameState fresh() => GameState.initial(t0.millisecondsSinceEpoch);
  Set<String> branch(SkillBranch b) => {
    for (final n in MoonTree.nodes)
      if (n.branch == b) n.id,
  };

  group('events come round', () {
    test('three days every two weeks, the themes taking turns', () {
      final first = GameEvents.lanternFestival;
      for (var n = -1; n < 60; n++) {
        final e = GameEvents.edition(n);
        expect(e.startMs, first.startMs + n * 14 * day);
        expect(e.endMs - e.startMs, 3 * day);
        expect(
          e.name,
          n < 0
              ? 'Star Shower'
              : [
                  'Lantern Festival',
                  'Star Shower',
                  'Pearl Regatta',
                  'Caravan Fair',
                ][n % 4],
        );
        expect(GameEvents.activeAt(e.startMs), same(e));
        expect(GameEvents.activeAt(e.endMs - 1), same(e));
        expect(GameEvents.activeAt(e.endMs), isNull);
        expect(GameEvents.activeAt(e.startMs - 1), isNull);
        expect(GameEvents.byId(e.id), same(e));
      }
    });

    test('ids are unique, and the first festival keeps its old one', () {
      final ids = {for (var n = -1; n < 200; n++) GameEvents.edition(n).id};
      expect(ids.length, 201);
      expect(GameEvents.edition(0).id, 'lantern_2027');
    });

    test('there is always a next event, at most two weeks off', () {
      for (var d = 0; d < 400; d++) {
        final now = GameEvents.lanternFestival.startMs + d * day;
        final next = GameEvents.nextAfter(now)!;
        expect(next.startMs, greaterThan(now));
        expect(next.startMs - now, lessThanOrEqualTo(14 * day));
      }
      // Before the first one, the first one is next.
      expect(GameEvents.nextAfter(0), same(GameEvents.edition(-1)));
    });

    test('made-up ids from a broken save are refused', () {
      for (final id in [
        '',
        'star_theme',
        'star_r0',
        'lantern_r0',
        'lantern_r1',
        'star_r2',
        'star_r-3',
        'star_r99999',
      ]) {
        expect(GameEvents.byId(id), isNull, reason: id);
      }
    });

    test('joining the next edition starts it from scratch', () {
      final a = GameEvents.edition(1);
      final b = GameEvents.edition(3);
      DateTime at(EventDef e) =>
          DateTime.fromMillisecondsSinceEpoch(e.startMs + 1000);
      var s = Engine.tick(fresh(), 1, at(a), const FixedRandomSource(0.5));
      s = s.copyWith(event: EventRules.progressIn(s, a) ?? s.event);
      s = Engine.tick(s, 1, at(b), const FixedRandomSource(0.5));
      expect(s.event?.id ?? b.id, b.id);
      expect(s.event?.goalsReached ?? 0, 0);
    });
  });

  group('Moonlit ranks', () {
    test('open when the branch is full, and cost more each time', () {
      const b = SkillBranch.income;
      final all = branch(b);
      var s = fresh().copyWith(
        dawnCount: 1,
        shards: 1000,
        skills: all.difference({all.last}),
      );
      expect(SkillRules.canRankUp(s, b), isFalse);
      expect(Engine.rankUpBranch(s, b), same(s));
      s = s.copyWith(skills: all);
      final income = Perks.value(s, PerkEffect.incomeMult);
      final one = Engine.rankUpBranch(s, b);
      expect(one.shards, 1000 - MoonTree.rankCost);
      expect(
        Perks.value(one, PerkEffect.incomeMult),
        closeTo(income * 1.02, 1e-9),
      );
      final two = Engine.rankUpBranch(one, b);
      expect(one.shards - two.shards, MoonTree.rankCost + 25);
      expect(
        Perks.value(two, PerkEffect.incomeMult),
        closeTo(income * 1.04, 1e-9),
      );
    });

    test('every branch has ranks that raise something', () {
      for (final b in SkillBranch.values) {
        final s = fresh().copyWith(
          dawnCount: 1,
          shards: 999,
          skills: branch(b),
        );
        final next = Engine.rankUpBranch(s, b);
        expect(SkillRules.rankOf(next, b), 1);
        for (final e in MoonTree.rankPerks[b]!.$1) {
          expect(Perks.value(next, e), greaterThan(Perks.value(s, e)));
        }
      }
    });

    test('are saved, survive a Dawn, and bad data is dropped', () {
      final s = fresh().copyWith(
        dawnCount: 1,
        totalEarned: 1e12,
        runEarned: 1e12,
        moonRanks: {'income': 3, 'dawn': 1},
      );
      expect(GameState.fromJson(s.toJson()).moonRanks, s.moonRanks);
      expect(Engine.dawn(s, t0).moonRanks, s.moonRanks);
      final bad = s.toJson()
        ..['moonRanks'] = {'income': -4, 'nope': 3, 'dawn': 'x', 'lucid': 2};
      expect(GameState.fromJson(bad).moonRanks, {'lucid': 2});
      expect(
        GameState.fromJson(s.toJson()..['moonRanks'] = 7).moonRanks,
        isEmpty,
      );
    });
  });

  group('Dawn ranks', () {
    test('one every ten Dawns, for good', () {
      expect(DawnRanks.rank(9), 0);
      expect(DawnRanks.rank(10), 1);
      final a = fresh().copyWith(dawnCount: 9);
      final b = a.copyWith(dawnCount: 10);
      expect(
        Perks.value(b, PerkEffect.incomeMult) /
            Perks.value(a, PerkEffect.incomeMult),
        closeTo(1.03, 1e-9),
      );
      final c = a.copyWith(dawnCount: 50);
      expect(
        Perks.value(c, PerkEffect.offlineMult) /
            Perks.value(a, PerkEffect.offlineMult),
        closeTo(1.05, 1e-9),
      );
    });

    test('every rank has a name of its own', () {
      final names = {for (var r = 0; r < 60; r++) DawnRanks.name(r)};
      expect(names.length, 60);
    });
  });

  group('the towns\' dream sets', () {
    test('drop only after the first six sets are complete', () {
      final early = {for (final d in Collections.earlyDreams) d.id};
      expect(RareDreams.lateOpen(fresh()), isFalse);
      expect(
        RareDreams.lateOpen(
          fresh().copyWith(collection: early.difference({early.first})),
        ),
        isFalse,
      );
      expect(RareDreams.lateOpen(fresh().copyWith(collection: early)), isTrue);
    });

    test('each pays off in its own town', () {
      for (final set in Collections.sets.where((s) => s.late)) {
        final s = fresh().copyWith(
          collection: {for (final d in set.dreams) d.id},
        );
        expect(
          Perks.value(s, PerkEffect.townIncomeMult, param: set.bonus.param),
          1.5,
        );
      }
    });
  });

  group('the long chest streak', () {
    test('counts past 7 and goes on after a gap (1.6)', () {
      var s = fresh();
      var now = DateTime(2027, 2, 1, 9);
      for (var i = 0; i < 16; i++) {
        s = Engine.claimChest(s, now);
        now = DateTime(now.year, now.month, now.day + 1, 9);
      }
      expect(s.stats.chestRun, 16);
      now = DateTime(now.year, now.month, now.day + 6, 9);
      s = Engine.claimChest(s, now);
      expect(s.stats.chestRun, 17);
      expect(s.stats.bestChestRun, 17);
    });
  });
}
