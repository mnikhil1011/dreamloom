import 'package:dreamloom/config/collections.dart';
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
  final t0 = DateTime.utc(2027, 1, 12, 12);
  GameState fresh() => GameState.initial(t0.millisecondsSinceEpoch);
  Set<String> branch(SkillBranch b) => {
    for (final n in MoonTree.nodes)
      if (n.branch == b) n.id,
  };

  group('events come round', () {
    test('Thursday to Sunday every week, the themes taking turns', () {
      for (var n = -8; n < 120; n++) {
        final e = GameEvents.edition(n);
        final from = DateTime.fromMillisecondsSinceEpoch(e.startMs);
        final to = DateTime.fromMillisecondsSinceEpoch(e.endMs);
        expect((from.weekday, from.hour), (DateTime.thursday, 0));
        expect((to.weekday, to.hour), (DateTime.monday, 0));
        expect(to.difference(from).inHours, closeTo(96, 1));
        expect(
          e.name,
          GameEvents
              .themes[GameEvents.order[(n - 1) % GameEvents.order.length]]!
              .name,
        );
        expect(GameEvents.activeAt(e.startMs), same(e));
        expect(GameEvents.activeAt(e.endMs - 1), same(e));
        expect(GameEvents.activeAt(e.endMs), isNull);
        expect(GameEvents.activeAt(e.startMs - 1), isNull);
        expect(GameEvents.byId(e.id), same(e));
      }
    });

    test('ids are unique, and those of old saves are still known', () {
      final ids = {for (var n = -1; n < 200; n++) GameEvents.edition(n).id};
      expect(ids.length, 201);
      for (final id in ['lantern_2027', 'star_r-1', 'star_2027-02-05']) {
        final e = GameEvents.byId(id)!;
        expect(e.endMs - e.startMs, 3 * day);
      }
    });

    test('there is always a next event, at most a week off', () {
      for (var h = 0; h < 24 * 400; h += 5) {
        final now = DateTime(2026, 12, 28, h).millisecondsSinceEpoch;
        final next = GameEvents.nextAfter(now);
        expect(next.startMs, greaterThan(now));
        expect(next.startMs - now, lessThanOrEqualTo(7 * day + 3600000));
      }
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
        'star_theme_2027-02-05',
        'moon_2027-02-05',
        'star_2027-02-30',
        'star_2027-02-06',
        'star_2027-02-05_t1',
        'star_2027-02-04_t9',
        'star_2027-2-5',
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
        moonRanks: {'income': 3, 'dawn': 1},
      );
      expect(GameState.fromJson(s.toJson()).moonRanks, s.moonRanks);
      final bad = s.toJson()
        ..['moonRanks'] = {'income': -4, 'nope': 3, 'dawn': 'x', 'lucid': 2};
      expect(GameState.fromJson(bad).moonRanks, {'lucid': 2});
      expect(
        GameState.fromJson(s.toJson()..['moonRanks'] = 7).moonRanks,
        isEmpty,
      );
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
