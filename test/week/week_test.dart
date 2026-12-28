import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/week.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/week_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Something on every day (2.0): the Dream Rush, the Lantern Wheel, and
/// what a main event leaves behind.
void main() {
  // Monday 1 March 2027.
  DateTime at(int day, [int hour = 12, int minute = 0]) =>
      DateTime(2027, 3, day, hour, minute);

  GameState town() =>
      gameWithLooms(level: 10, helpers: true, at: DateTime(2027, 2, 1));

  /// The rush's task [i] is done.
  GameState finish(GameState s, int i) => s.copyWith(
    week: s.week.copyWith(
      tasks: [
        for (final (j, t) in s.week.tasks.indexed)
          j == i
              ? RushTask(
                  id: t.id,
                  baseline: -t.target,
                  target: t.target,
                  done: t.done,
                )
              : t,
      ],
    ),
  );

  test('something is on at every hour of 2027', () {
    final s = gameWithLooms(at: DateTime(2026, 12, 1));
    for (var h = 0; h < 365 * 24; h++) {
      final now = DateTime(2027, 1, 1, h);
      final plan = WeekRules.plan(s, now);
      expect(plan, Week.planOf(now), reason: '$now');
      expect(
        EventRules.active(now, s) != null,
        plan == DayPlan.main,
        reason: '$now',
      );
    }
  });

  group('Dream Rush', () {
    test('six tasks on Monday, the same on Tuesday, over on Wednesday', () {
      final s = WeekRules.tick(town(), at(1));
      final tasks = WeekRules.tasks(s, at(1));
      expect(tasks, hasLength(Week.rush.length));
      expect(tasks.map((t) => t.id).toSet(), hasLength(Week.rush.length));
      expect(WeekRules.tasks(WeekRules.tick(s, at(2)), at(2)), same(tasks));
      expect(WeekRules.tasks(WeekRules.tick(s, at(3)), at(3)), isEmpty);
      // New ones next week.
      final next = WeekRules.tick(s, at(8));
      expect(next.week.monday, s.week.monday + 7);
      expect(next.week.tasksDone, 0);
    });

    test('each step pays at once, whichever task it was', () {
      var s = WeekRules.tick(town(), at(1));
      final shards = s.shards;
      s = WeekRules.tick(finish(s, 4), at(1));
      expect(s.week.tasksDone, 1);
      expect(s.shards, shards + Week.rush.first.shards);
      expect(s.week.tickets, 1);
      expect(WeekRules.tick(s, at(1)), same(s));
      for (var i = 0; i < Week.rush.length; i++) {
        s = finish(s, i);
      }
      s = WeekRules.tick(s, at(2));
      expect(s.week.tasksDone, Week.rush.length);
      expect(s.week.tickets, Week.rush.length);
      expect(s.stars, Week.rush.last.stars);
    });

    test('can be done by a town with nothing left to buy', () {
      final full = town();
      final s = WeekRules.tick(full.copyWith(unlocked: const {}), at(1));
      expect(s.week.tasks.map((t) => t.id), isNot(contains('rush_requests')));
    });

    test('a clock set back brings none twice, one far ahead ends none', () {
      final s = WeekRules.tick(town(), at(8));
      expect(WeekRules.tick(s, at(1)), same(s));
      expect(WeekRules.tasks(s, at(1)), isEmpty);
      final far = WeekRules.tick(town(), DateTime(2029, 1, 1, 12));
      expect(
        WeekRules.tasks(WeekRules.tick(far, at(1)), at(1)),
        hasLength(Week.rush.length),
      );
    });
  });

  group('Lantern Wheel', () {
    test('one free spin on Wednesday, then a ticket each', () {
      var s = town();
      expect(WeekRules.canSpin(s, at(2)), isFalse);
      expect(WeekRules.spin(s, at(2)), same(s));
      expect(WeekRules.freeSpin(s, at(3)), isTrue);
      s = WeekRules.spin(s, at(3));
      expect(s.week.spins, 1);
      expect(WeekRules.canSpin(s, at(3)), isFalse);
      s = s.copyWith(week: WeekRules.addTickets(s.week, 2));
      s = WeekRules.spin(s, at(3));
      expect((s.week.tickets, s.week.spins), (1, 2));
      // A ticket keeps till next week.
      expect(WeekRules.freeSpin(s, at(10)), isTrue);
      expect(WeekRules.spin(s, at(10)).week.tickets, 1);
    });

    test('one more for an ad, paid even if Wednesday ended meanwhile', () {
      final g = town();
      final s = g.copyWith(stats: g.stats.copyWith(playSeconds: 3600));
      expect(WeekRules.canAdSpin(s, at(2)), isFalse);
      expect(WeekRules.canAdSpin(s, at(3)), isTrue);
      final a = WeekRules.adSpin(s, at(3, 23, 59));
      expect(a.week.spins, 1);
      expect(WeekRules.freeSpin(a, at(3)), isTrue);
      expect(WeekRules.canAdSpin(a, at(3)), isFalse);
      expect(WeekRules.adSpin(s, at(4)).week.spins, 1);
    });

    test('the big one is sure by the tenth spin, and every field comes', () {
      var s = town().copyWith(week: const WeekState(tickets: 99));
      final hits = <int>{};
      var since = 0;
      for (var n = 0; n < 600; n++) {
        s = s.copyWith(week: s.week.copyWith(tickets: 50));
        final field = WeekRules.next(s);
        hits.add(field);
        final gems = s.stars;
        s = WeekRules.spin(s, at(3));
        since++;
        if (field == Week.wheel.length - 1) {
          expect(s.stars, greaterThanOrEqualTo(gems + 5));
          since = 0;
        }
        expect(since, lessThan(Week.sureAt));
      }
      expect(hits, hasLength(Week.wheel.length));
    });
  });

  group('main event', () {
    final e = GameEvents.edition(1);
    final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);
    GameState joined([GameState? s]) => EventRules.tick(s ?? town(), 0, now);
    GameState with_(GameState s, double earned) => EventRules.tick(
      s.copyWith(
        event: s.event!.copyWith(
          earned: earned,
          lastMs: now.millisecondsSinceEpoch,
        ),
      ),
      0,
      now.add(const Duration(milliseconds: 1)),
    );

    test('goals give tickets and badges; gold makes the next one harder', () {
      var s = with_(joined(), e.goals[2].target);
      expect(s.week.tickets, 3);
      expect(WeekRules.badge(s, 'star'), (EventBadge.bronze, 0));
      expect(s.week.tiers, isEmpty);
      s = with_(s, e.goals[6].target);
      expect(WeekRules.badge(s, 'star'), (EventBadge.gold, 0));
      expect(s.week.tiers, {'star': 1});
      // This one stays as it is; the next is harder.
      expect(EventRules.active(now, s), same(e));
      final again = GameEvents.edition(1 + GameEvents.order.length);
      final then = DateTime.fromMillisecondsSinceEpoch(again.startMs + 1000);
      final harder = EventRules.active(then, s)!;
      expect(harder.tier, 1);
      expect(harder.id, '${again.id}_t1');
      expect(
        harder.goals.last.target,
        again.goals.last.target * GameEvents.tierFactor,
      );
      s = EventRules.tick(s, 0, then);
      expect(s.event!.id, harder.id);
      expect(GameState.fromJson(s.toJson()).event!.id, harder.id);
      // A smaller badge there still counts more than gold here.
      s = EventRules.tick(
        s.copyWith(event: s.event!.copyWith(earned: harder.goals[2].target)),
        0,
        then.add(const Duration(seconds: 1)),
      );
      expect(WeekRules.badge(s, 'star'), (EventBadge.bronze, 1));
    });

    test('what is left at the end turns into dreamlight, once', () {
      var s = with_(joined(), e.goals[2].target);
      s = s.copyWith(event: s.event!.copyWith(currency: 500));
      final end = DateTime.fromMillisecondsSinceEpoch(e.endMs + 1000);
      final after = EventRules.tick(s, 0, end);
      expect(after.dreamlight, greaterThan(s.dreamlight));
      expect(after.event!.currency, 0);
      expect(EventRules.tick(after, 0, end), same(after));
    });

    test('a clock set ahead and back keeps it, and pays nothing twice', () {
      final s = with_(joined(), e.goals[2].target);
      final next = GameEvents.edition(2);
      final ahead = EventRules.tick(
        s,
        0,
        DateTime.fromMillisecondsSinceEpoch(next.startMs + 1000),
      );
      expect(ahead.event!.id, next.id);
      final back = EventRules.tick(ahead, 0, now);
      expect(back.event!.id, e.id);
      expect(back.event!.goalsReached, 3);
      expect(back.event!.earned, s.event!.earned);
      expect(back.stats.eventGoals, ahead.stats.eventGoals);
    });

    test('playing the town brings some of its currency', () {
      var s = WeekRules.tick(joined(), now);
      expect(s.event!.earned, 0);
      s = s.copyWith(
        stats: s.stats.copyWith(levelsBought: s.stats.levelsBought + 2),
      );
      final a = WeekRules.tick(s, now);
      expect(a.event!.earned, e.looms.first.output * Week.dropSeconds * 2);
      expect(WeekRules.tick(a, now), same(a));
      // A hundred at once are no hundred deeds.
      final many = WeekRules.tick(
        a.copyWith(
          stats: a.stats.copyWith(levelsBought: a.stats.levelsBought + 100),
        ),
        now,
      );
      expect(
        many.event!.earned - a.event!.earned,
        e.looms.first.output * Week.dropSeconds * 10,
      );
    });

    test('Opening Night has its days to itself, then the week takes over', () {
      final s = town();
      final own = s.copyWith(
        launch: s.launch.copyWith(openingMs: at(1).millisecondsSinceEpoch),
      );
      for (var d = 1; d < 8; d++) {
        expect(WeekRules.plan(own, at(d, 13)), DayPlan.main);
        expect(EventRules.active(at(d, 13), own)!.name, 'Opening Night');
      }
      expect(WeekRules.plan(own, at(8, 13)), DayPlan.rush);
      expect(WeekRules.plan(own, at(10, 13)), DayPlan.wheel);
    });
  });

  test('a day begins at the player’s own midnight', () {
    final e = GameEvents.edition(5);
    final start = DateTime.fromMillisecondsSinceEpoch(e.startMs);
    expect((start.hour, start.minute), (0, 0));
    expect(GameEvents.mondayOf(start), localDayIndex(start) - 3);
    expect(GameEvents.dayStart(localDayIndex(start)), start);
  });
}
