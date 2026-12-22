import 'dart:math' as math;

import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

GameState _board(GameState s, {List<Mission>? daily, List<Mission>? weekly}) =>
    s.copyWith(
      missions: MissionBoard(
        day: localDayIndex(t0),
        week: MissionRules.weekOf(localDayIndex(t0)),
        daily: daily ?? const [],
        weekly: weekly ?? const [],
      ),
    );

void main() {
  group('missions', () {
    final base = gameWithLooms(level: 10);

    test('3 daily and 5 weekly, the same for everyone on a day', () {
      final a = Engine.refreshMissions(base, t0);
      final other = gameWithLooms(level: 3).copyWith(installMs: 5);
      final b = Engine.refreshMissions(other, t0);
      expect(a.missions.daily.length, MissionPool.dailyCount);
      expect(a.missions.weekly.length, MissionPool.weeklyCount);
      expect(
        a.missions.daily.map((m) => m.templateId),
        b.missions.daily.map((m) => m.templateId),
      );
      expect(a.missions.daily.map((m) => m.templateId).toSet().length, 3);
      expect(a.missions.weekly.map((m) => m.templateId).toSet().length, 5);
      expect(a.missions.day, localDayIndex(t0));
      // Same day: nothing changes.
      final later = t0.add(const Duration(hours: 3));
      expect(identical(MissionRules.refresh(a, later), a), isTrue);
    });

    test('a new mission is never already done (or free) when it is set', () {
      // Mid-night at midnight: big looms, every loom owned, a big night.
      final strong = gameWithLooms(level: 300).copyWith(
        runEarned: 1e15,
        stats: base.stats.copyWith(bestRunEarned: 1e15),
      );
      for (var d = 0; d < 120; d++) {
        final day = DateTime(2027, 3, 1 + d, 0, 0, 1);
        final s = Engine.refreshMissions(strong, day);
        expect(s.missions.daily.length, MissionPool.dailyCount);
        expect(s.missions.weekly.length, MissionPool.weeklyCount);
        for (final m in [...s.missions.daily, ...s.missions.weekly]) {
          expect(m.target, greaterThanOrEqualTo(1), reason: m.templateId);
          expect(m.done, isFalse, reason: '${m.templateId} on $day');
        }
      }
    });

    test('a value mission already reached asks for the next step', () {
      final strong = gameWithLooms(level: 120).copyWith(runEarned: 3e9);
      // Everyone gets the same templates on a day; only targets differ.
      for (var d = 0; d < 60; d++) {
        final day = DateTime(2027, 3, 1 + d, 0, 0, 1);
        final a = Engine.refreshMissions(strong, day).missions;
        final b = Engine.refreshMissions(base, day).missions;
        String ids(List<Mission> l) => l.map((m) => m.templateId).join();
        expect(ids(a.daily), ids(b.daily));
        expect(ids(a.weekly), ids(b.weekly));
        for (final m in [...a.daily, ...a.weekly]) {
          switch (m.templateId) {
            case 'd_level50' || 'w_level200':
              expect(m.target, 200, reason: m.templateId); // next milestone
            case 'd_night':
              expect(m.target, 5e9);
          }
        }
      }
      // Every loom owned: "own 5 looms" can't go higher, so it is swapped.
      final t = MissionRules.template('d_owned')!;
      expect(t.target, lessThan(8));
    });

    test('a new day replaces the dailies but keeps the week', () {
      final a = Engine.refreshMissions(base, t0);
      final tomorrow = DateTime(2027, 3, 11, 0, 0, 1);
      final b = MissionRules.refresh(a, tomorrow);
      expect(b.missions.day, a.missions.day + 1);
      expect(b.missions.week, a.missions.week);
      expect(identical(b.missions.weekly, a.missions.weekly), isTrue);
      // Different days generally draw different sets.
      final days = {
        for (var d = 0; d < 7; d++)
          MissionRules.refresh(
            a,
            DateTime(2027, 3, 11 + d, 9),
          ).missions.daily.map((m) => m.templateId).join(','),
      };
      expect(days.length, greaterThan(1));
    });

    test('weeks start on Monday', () {
      final sunday = localDayIndex(DateTime(2027, 3, 14, 12));
      final monday = localDayIndex(DateTime(2027, 3, 15, 12));
      expect(MissionRules.weekOf(monday), MissionRules.weekOf(sunday) + 1);
      expect(
        MissionRules.weekOf(localDayIndex(DateTime(2027, 3, 21, 23))),
        MissionRules.weekOf(monday),
      );
      final a = Engine.refreshMissions(base, DateTime(2027, 3, 14, 23, 59));
      final b = MissionRules.refresh(a, DateTime(2027, 3, 15, 0, 1));
      expect(b.missions.week, a.missions.week + 1);
      expect(b.missions.weekly, isNot(same(a.missions.weekly)));
    });

    test('a clock moved back keeps the current missions', () {
      final a = Engine.refreshMissions(base, t0);
      final back = t0.subtract(const Duration(days: 9));
      expect(identical(MissionRules.refresh(a, back), a), isTrue);
    });

    test('counters count from when the mission was set', () {
      final s = _board(
        base.copyWith(stats: base.stats.copyWith(levelsBought: 500)),
        daily: [
          const Mission(templateId: 'd_levels', target: 75, baseline: 500),
        ],
      );
      expect(identical(MissionRules.update(s), s), isTrue);
      final bought = s.copyWith(stats: s.stats.copyWith(levelsBought: 540));
      final u = MissionRules.update(bought);
      expect(u.missions.daily.single.progress, 40);
      expect(u.missions.daily.single.done, isFalse);
      expect(
        identical(Engine.claimMission(u, weekly: false, index: 0), u),
        isTrue,
      );
      final done = MissionRules.update(
        bought.copyWith(stats: s.stats.copyWith(levelsBought: 600)),
      );
      expect(done.missions.daily.single.done, isTrue);
    });

    test('values are latched, so a Dawn never undoes them', () {
      final s = _board(
        gameWithLooms(level: 60),
        daily: [const Mission(templateId: 'd_level50', target: 50)],
      );
      final u = MissionRules.update(s);
      expect(u.missions.daily.single.done, isTrue);
      final reset = u.copyWith(looms: freshGame().looms);
      final again = MissionRules.update(reset);
      expect(again.missions.daily.single.done, isTrue);
    });

    test('claiming pays once; bad indexes are refused', () {
      final s = _board(
        base.copyWith(stars: 0),
        daily: [
          const Mission(
            templateId: 'd_upgrades',
            target: 2,
            progress: 2,
            seed: 4,
          ),
        ],
        weekly: [
          const Mission(templateId: 'w_dawns', target: 3, progress: 3, seed: 5),
        ],
      );
      final c = Engine.claimMission(s, weekly: false, index: 0);
      expect(c.stars, 5);
      expect(c.shards, 3);
      expect(c.stats.missionsDone, 1);
      expect(c.cards.values.fold<int>(0, (a, x) => a + x.level + x.copies), 1);
      expect(c.missions.daily.single.claimed, isTrue);
      expect(
        identical(Engine.claimMission(c, weekly: false, index: 0), c),
        isTrue,
      );
      expect(
        identical(Engine.claimMission(c, weekly: false, index: 1), c),
        isTrue,
      );
      expect(
        identical(Engine.claimMission(c, weekly: true, index: -1), c),
        isTrue,
      );
      final w = Engine.claimMission(c, weekly: true, index: 0);
      expect(w.stars, 25);
      expect(w.stats.missionsDone, 1); // weeklies don't count as dailies
      expect(w.cards.values.any((x) => x.rarity == Rarity.epic.index), isTrue);
    });

    test('Card sense adds a card to card rewards only', () {
      final s = base.copyWith(skills: {'help_sense'});
      const withCard = Mission(templateId: 'd_levels', target: 1);
      const noCard = Mission(templateId: 'd_taps', target: 1);
      expect(MissionRules.reward(s, withCard).cards, 2);
      expect(MissionRules.reward(s, noCard).cards, 0);
      expect(
        MissionRules.reward(s, const Mission(templateId: '?', target: 1)),
        Reward.none,
      );
    });

    test('night-earned targets follow the best night, rounded', () {
      final t = MissionRules.template('d_night')!;
      expect(MissionRules.targetFor(base, t), MissionPool.nightEarnedMin);
      final big = base.copyWith(
        stats: base.stats.copyWith(bestRunEarned: 7.3e12),
      );
      expect(MissionRules.targetFor(big, t), 2e12); // 3.65e12 -> 2e12
      final huge = base.copyWith(
        stats: base.stats.copyWith(bestRunEarned: 1e300),
      );
      expect(MissionRules.targetFor(huge, t).isFinite, isTrue);
      expect(
        MissionRules.describe(
          const Mission(templateId: 'd_night', target: 2e12),
        ),
        contains('dreamlight'),
      );
      expect(
        MissionRules.describe(
          const Mission(templateId: 'd_levels', target: 75),
        ),
        'Buy 75 loom levels',
      );
      expect(
        MissionRules.describe(const Mission(templateId: 'gone', target: 1)),
        '',
      );
    });

    test('night-earned targets stay right above 1e19 (no int overflow)', () {
      final t = MissionRules.template('d_night')!;
      for (var e = 7; e <= 300; e++) {
        for (final m in [1.0, 3.0, 7.0]) {
          final best = m * math.pow(10.0, e);
          final s = base.copyWith(
            stats: base.stats.copyWith(bestRunEarned: best),
          );
          final want = best * MissionPool.nightEarnedShare;
          final got = MissionRules.targetFor(s, t);
          expect(got, greaterThan(want / 5.01), reason: '$best');
          expect(got, lessThanOrEqualTo(want * 1.0001), reason: '$best');
        }
      }
    });

    test('every metric reads the game', () {
      for (final m in MissionMetric.values) {
        expect(MissionRules.metric(base, m), greaterThanOrEqualTo(0));
      }
      expect(MissionRules.metric(base, MissionMetric.anyLoomLevel), 10);
      expect(MissionRules.metric(base, MissionMetric.loomsOwned), 8);
      expect(MissionRules.isCounter(MissionMetric.taps), isTrue);
      expect(MissionRules.isCounter(MissionMetric.nightEarned), isFalse);
    });

    test('ticks keep missions fresh and moving', () {
      var s = Engine.tick(base, 0.1, t0, const FixedRandomSource(0.5));
      expect(s.missions.day, localDayIndex(t0));
      s = Engine.tapLoom(s, 0, t0);
      s = Engine.tick(s, 0.1, t0, const FixedRandomSource(0.5));
      final taps = s.missions.daily.where((m) => m.templateId == 'd_taps');
      for (final m in taps) {
        expect(m.progress, 1);
      }
      // A missions save from the far future (clock went back) is kept.
      final future = s.copyWith(
        missions: s.missions.copyWith(day: s.missions.day + 10),
      );
      expect(
        Engine.tick(future, 0.1, t0, const FixedRandomSource(0.5)).missions.day,
        s.missions.day + 10,
      );
    });

    test('template data', () {
      final ids = [
        ...MissionPool.daily,
        ...MissionPool.weekly,
      ].map((t) => t.id);
      expect(ids.toSet().length, ids.length);
      expect(
        MissionPool.daily.length,
        greaterThanOrEqualTo(MissionPool.dailyCount),
      );
      expect(
        MissionPool.weekly.length,
        greaterThanOrEqualTo(MissionPool.weeklyCount),
      );
    });
  });

  group('commissions', () {
    final base = gameWithLooms(level: 10, helpers: true);
    final now = t0;
    DateTime after(double minutes) =>
        now.add(Duration(milliseconds: (minutes * 60000).round()));

    GameState offered() {
      var s = CommissionRules.tick(base, now);
      expect(s.commissions, isEmpty);
      expect(s.commissionNextMs, ms(after(Commissions.firstArrivalMinutes)));
      s = CommissionRules.tick(s, after(Commissions.firstArrivalMinutes));
      expect(s.commissions.length, 1);
      return s;
    }

    test('the first offer arrives after 2 minutes; one slot', () {
      final s = offered();
      final c = s.commissions.single;
      expect(c.seq, 1);
      expect(c.accepted, isFalse);
      expect(c.town, 0);
      expect(c.loom, greaterThanOrEqualTo(4)); // top half of owned looms
      expect(c.reward.shards, Commissions.shardsBase);
      expect(c.reward.cards, Commissions.cards);
      expect(s.commissionSeq, 1);
      // Slot full: nothing more arrives.
      final later = CommissionRules.tick(s, after(60));
      expect(later.commissions.length, 1);
      expect(
        Commissions.cardOdds.fold<double>(0, (a, b) => a + b),
        closeTo(1, 1e-9),
      );
    });

    test('accepting keeps the offered loom when more looms were bought', () {
      // Offered while only the first two looms were owned.
      final early = base.copyWith(
        looms: [
          for (var i = 0; i < 8; i++)
            LoomState(level: i < 2 ? 10 : 0, hasHelper: i < 2),
        ],
      );
      for (var seq = 1; seq <= 20; seq++) {
        final offer = CommissionRules.generate(early, seq)!;
        final s = early.copyWith(
          commissions: [offer],
          looms: base.looms, // then every loom was bought
        );
        final c = Engine.acceptCommission(s, 0, now).commissions.single;
        expect(c.loom, offer.loom, reason: 'seq $seq');
        expect(c.kind, offer.kind, reason: 'seq $seq');
        expect(c.accepted, isTrue);
      }
      // An offer whose loom is no longer owned (a Dawn reset the town)
      // is re-aimed at an owned one.
      final offer = CommissionRules.generate(base, 2)!;
      final reset = freshGame().copyWith(commissions: [offer]);
      final c = Engine.acceptCommission(reset, 0, now).commissions.single;
      expect(reset.looms[c.loom].owned, isTrue);
    });

    test('generation is deterministic and needs a loom', () {
      expect(
        CommissionRules.generate(base, 4),
        CommissionRules.generate(base, 4),
      );
      final none = base.copyWith(
        looms: freshGame().looms.map((_) => const LoomState()).toList(),
      );
      expect(CommissionRules.generate(none, 1), isNull);
      final kinds = {
        for (var i = 1; i < 30; i++) CommissionRules.generate(base, i)!.kind,
      };
      expect(kinds, CommissionKind.values.toSet());
      // Every third pays stars.
      expect(
        CommissionRules.generate(base, 3)!.reward.stars,
        Commissions.stars,
      );
      expect(CommissionRules.generate(base, 4)!.reward.stars, 0);
      // Shards grow with Dawns, up to the cap.
      final vet = base.copyWith(dawnCount: 10000);
      expect(
        CommissionRules.generate(vet, 1)!.reward.shards,
        Commissions.shardsMax,
      );
    });

    test('accepting keeps the offered loom and kind after new looms', () {
      // QA review: accept() re-generated the offer from the current board,
      // so after buying a new loom an offer for Flying dreams could turn
      // into a commission for another loom when accepted.
      final early = base.copyWith(
        looms: [
          for (var i = 0; i < base.looms.length; i++)
            i < 2 ? base.looms[i] : const LoomState(),
        ],
      );
      for (var seq = 1; seq <= 12; seq++) {
        final offer = CommissionRules.generate(early, seq)!;
        final later = early.copyWith(commissions: [offer], looms: base.looms);
        final c = Engine.acceptCommission(later, 0, now).commissions.single;
        expect(c.accepted, isTrue);
        expect(c.loom, offer.loom, reason: 'seq $seq');
        expect(c.kind, offer.kind, reason: 'seq $seq');
      }
    });

    test('accept, produce, claim', () {
      var s = offered();
      // Find a produce commission by trying seeds.
      var seq = 1;
      while (CommissionRules.generate(s, seq)!.kind != CommissionKind.produce) {
        seq++;
      }
      s = s.copyWith(commissions: [CommissionRules.generate(s, seq)!]);
      s = Engine.acceptCommission(s, 0, now);
      final c = s.commissions.single;
      expect(c.accepted, isTrue);
      expect(identical(Engine.acceptCommission(s, 0, now), s), isTrue);
      expect(identical(Engine.acceptCommission(s, 3, now), s), isTrue);
      expect(
        CommissionRules.timeLeft(c, now),
        Duration(milliseconds: c.durationMs),
      );
      expect(
        CommissionRules.timeLeft(CommissionRules.generate(s, 1)!, now),
        Duration.zero,
      );
      // Not done: can't claim.
      expect(identical(Engine.claimCommission(s, 0, now), s), isTrue);
      final perLoom = List<double>.filled(8, 0)..[c.loom] = c.target;
      final done = CommissionRules.addProduced(s, perLoom);
      expect(done.commissions.single.done, isTrue);
      final paid = Engine.claimCommission(done, 0, after(1));
      expect(paid.commissions, isEmpty);
      expect(paid.stats.commissionsDone, 1);
      expect(paid.shards, c.reward.shards);
      final id = Towns.all[Towns.village].looms[c.loom].id;
      expect(paid.cards.keys, [id]); // cards go to the commission's own loom
      expect(paid.commissionNextMs, ms(after(1 + Commissions.arrivalMinutes)));
    });

    test('ticking play counts production on the right loom only', () {
      var seq = 1;
      while (CommissionRules.generate(base, seq)!.kind !=
          CommissionKind.produce) {
        seq++;
      }
      var s = base.copyWith(
        commissions: [CommissionRules.generate(base, seq)!],
        commissionNextMs: ms(after(999)),
      );
      s = Engine.acceptCommission(s, 0, now);
      final loom = s.commissions.single.loom;
      final cycle = Economy.milestoneEffect(
        Economy.loomDef(s, loom),
        s.looms[loom].level,
      ).cycle;
      final looms = List.of(s.looms)
        ..[loom] = s.looms[loom].copyWith(progress: cycle - 0.05);
      s = s.copyWith(looms: looms);
      final t = Engine.tick(s, 0.1, now, const FixedRandomSource(0.5));
      expect(
        t.commissions.single.progress,
        closeTo(Economy.payoutPerCycle(s, loom, boosted: false), 1e-6),
      );
      expect(t.commissions.single.progress, greaterThan(0));
      // Production elsewhere doesn't count.
      final other = CommissionRules.addProduced(
        s,
        List<double>.filled(8, 100)..[loom] = 0,
      );
      expect(identical(other, s), isTrue);
    });

    test('reach-level commissions follow the loom level', () {
      var seq = 1;
      while (CommissionRules.generate(base, seq)!.kind !=
          CommissionKind.reachLevel) {
        seq++;
      }
      var s = base.copyWith(
        commissions: [CommissionRules.generate(base, seq)!],
        commissionNextMs: ms(after(999)),
      );
      s = Engine.acceptCommission(s, 0, now);
      final c = s.commissions.single;
      expect(c.progress, 10);
      expect(c.target, greaterThanOrEqualTo(10 + Commissions.reachMinLevels));
      final looms = List.of(s.looms)
        ..[c.loom] = s.looms[c.loom].copyWith(level: c.target.round());
      final t = CommissionRules.tick(s.copyWith(looms: looms), after(1));
      expect(t.commissions.single.done, isTrue);
      // Done commissions don't expire.
      final late = CommissionRules.tick(t, after(500));
      expect(late.commissions.single.done, isTrue);
    });

    test('an accepted commission that runs out is dropped', () {
      var s = offered();
      s = Engine.acceptCommission(s, 0, now);
      final c = s.commissions.single;
      final over = DateTime.fromMillisecondsSinceEpoch(c.deadlineMs);
      final t = CommissionRules.tick(s, over);
      expect(t.commissions, isEmpty);
      expect(
        t.commissionNextMs,
        c.deadlineMs + Commissions.arrivalMinutes * 60000,
      );
    });

    test('declining frees the slot after a cooldown', () {
      final s = offered();
      final d = Engine.declineCommission(s, 0, after(3));
      expect(d.commissions, isEmpty);
      expect(
        d.commissionNextMs,
        ms(after(3 + Commissions.declineCooldownMinutes)),
      );
      expect(identical(Engine.declineCommission(d, 0, now), d), isTrue);
    });

    test('a clock jump back repairs the schedule', () {
      final s = base.copyWith(commissionNextMs: ms(now) + 1000 * 3600 * 1000);
      final t = CommissionRules.tick(s, now);
      expect(t.commissionNextMs, ms(after(Commissions.arrivalMinutes)));
    });

    test('more slots with perks; patrons pay more', () {
      final s = base.copyWith(skills: {'help_desk', 'help_patron'});
      expect(CommissionRules.slots(s), 2);
      final c = CommissionRules.generate(s, 3)!;
      expect(c.reward.shards, (Commissions.shardsBase * 1.5).round());
      expect(c.reward.stars, (Commissions.stars * 1.5).round());
    });

    test('Dawn drops commissions from other towns', () {
      final s = offered().copyWith(totalEarned: 1e30);
      final accepted = Engine.acceptCommission(s, 0, now);
      final d = Engine.dawn(accepted, now);
      expect(d.commissions.length, lessThanOrEqualTo(1));
    });
  });
}
