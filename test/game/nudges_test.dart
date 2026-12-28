import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/nudges.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  GameState town({bool storage = true, bool tries = true, bool events = true}) {
    final g = gameWithLooms(level: 10, helpers: true);
    return g
        .copyWith(
          settings: g.settings.copyWith(
            notifyStorage: storage,
            notifyTries: tries,
            notifyEvents: events,
          ),
        )
        .withStation(StationId.well, g.well.copyWith(level: 5, keeper: true))
        .withStation(StationId.post, g.post.copyWith(level: 5, keeper: true));
  }

  GameState noTries(GameState g, DateTime now) => g.copyWith(
    minigames: {
      for (final d in Minigames.shipped)
        d.id: g
            .minigame(d.id)
            .copyWith(
              plays: 0,
              rechargeMs: now
                  .add(const Duration(minutes: 90))
                  .millisecondsSinceEpoch,
            ),
    },
  );

  test('nothing is planned unless the player said yes', () {
    final now = DateTime(2027, 3, 10, 9);
    final g = noTries(town(storage: false, tries: false, events: false), now);
    expect(Nudges.plan(g, now), isEmpty);
    expect(Nudges.plan(gameWithLooms(level: 10, helpers: true), now), isEmpty);
  });

  test('with news from friends switched on, the phone keeps a place free', () {
    final now = DateTime(2027, 3, 10, 9);
    int most(GameState g) {
      final days = <int, int>{};
      for (final n in Nudges.plan(g, now)) {
        days[n.at.day] = (days[n.at.day] ?? 0) + 1;
      }
      return days.values.fold(0, (a, b) => a > b ? a : b);
    }

    // The night jar is full 8 hours from now; the tries come back later
    // that day.
    final g = noTries(town(events: false), now.add(const Duration(hours: 10)));
    expect(most(g), 2);
    expect(
      most(g.copyWith(settings: g.settings.copyWith(notifyFriends: true))),
      1,
    );
  });

  test('the league: six hours before its end, or before the night', () {
    // Ends at 18:00: at noon. At 05:30 (India): the evening before, since
    // the morning is too late. At 11:00: that morning. At 09:00: too short.
    expect(
      Nudges.leagueAt(DateTime(2027, 3, 14, 18)),
      DateTime(2027, 3, 14, 12),
    );
    expect(
      Nudges.leagueAt(DateTime(2027, 3, 15, 5, 30)),
      DateTime(2027, 3, 14, 21),
    );
    expect(
      Nudges.leagueAt(DateTime(2027, 3, 15, 11)),
      DateTime(2027, 3, 15, 8),
    );
    expect(
      Nudges.leagueAt(DateTime(2027, 3, 15, 9)),
      DateTime(2027, 3, 14, 21),
    );
    for (var m = 0; m < 24 * 60; m += 15) {
      final end = DateTime(2027, 3, 15, 0, m);
      final at = Nudges.leagueAt(end);
      expect(at.hour, inInclusiveRange(8, 21), reason: '$end');
      expect(at.isBefore(end), isTrue);
    }
  });

  test('the league reminder: only when wanted, one of the two a day', () {
    final now = DateTime(2027, 3, 14, 9);
    final end = DateTime(2027, 3, 14, 18);
    final g = town();
    expect(
      Nudges.plan(g, now, leagueEnds: end).map((n) => n.kind),
      isNot(contains(NudgeKind.league)),
    );
    final yes = g.copyWith(settings: g.settings.copyWith(notifyFriends: true));
    final plan = Nudges.plan(yes, now, leagueEnds: end);
    final n = plan.firstWhere((n) => n.kind == NudgeKind.league);
    expect(n.at, DateTime(2027, 3, 14, 12));
    expect(n.until, end);
    expect(n.body, contains('18:00'));
    expect(plan.where((o) => o.at.day == 14), hasLength(1));
    // Playing this late, they know; and a league that is over is over.
    for (final late in [13, 19]) {
      expect(
        Nudges.plan(
          yes,
          DateTime(2027, 3, 14, late),
          leagueEnds: end,
        ).map((n) => n.kind),
        isNot(contains(NudgeKind.league)),
      );
    }
  });

  test('storage: when the keepers stop, and only with keepers', () {
    final now = DateTime(2027, 3, 10, 9);
    final g = town(tries: false, events: false);
    final plan = Nudges.plan(g, now);
    expect(plan.single.kind, NudgeKind.storage);
    expect(
      plan.single.at,
      now.add(Duration(seconds: Economy.offlineCapSeconds(g).round())),
    );
    final alone = gameWithLooms(level: 10);
    expect(
      Nudges.plan(
        alone.copyWith(settings: alone.settings.copyWith(notifyStorage: true)),
        now,
      ),
      isEmpty,
    );
  });

  test('never at night and never more than two a day, from any hour', () {
    for (var h = 0; h < 24 * 8; h++) {
      // Through the start of the Lantern Festival too.
      final now = DateTime(2027, 1, 10, h, 17);
      var g = noTries(town(), now);
      // Two were already shown today.
      for (final shown in [0, 1, 2]) {
        g = g.copyWith(
          nudgeTimes: [
            for (var i = 0; i < shown; i++)
              DateTime(
                now.year,
                now.month,
                now.day,
              ).add(Duration(minutes: i)).millisecondsSinceEpoch,
          ],
        );
        final plan = Nudges.plan(g, now);
        final perDay = <int, int>{
          if (shown > 0) now.day: now.hour == 0 && now.minute == 0 ? 0 : shown,
        };
        for (final n in plan) {
          expect(n.at.isAfter(now), isTrue);
          expect(n.at.hour, inInclusiveRange(8, 21), reason: '$now ${n.at}');
          perDay[n.at.day] = (perDay[n.at.day] ?? 0) + 1;
        }
        expect(perDay.values.every((n) => n <= 2), isTrue, reason: '$now');
      }
    }
  });

  test('an event start inside a week is announced', () {
    final start = DateTime.fromMillisecondsSinceEpoch(
      GameEvents.edition(2).startMs,
    );
    final g = town(storage: false, tries: false);
    List<Nudge> events(DateTime at) => Nudges.plan(g, at);
    expect(
      events(start.subtract(const Duration(days: 2))).single.title,
      contains('Lantern Festival'),
    );
  });

  test('a festival with goals left says when it is nearly over', () {
    final e = GameEvents.edition(1);
    final end = DateTime.fromMillisecondsSinceEpoch(e.endMs);
    final at = end.subtract(const Duration(days: 1, hours: 12));
    final g = town(storage: false, tries: false);
    GameState within(int goals) => g.copyWith(
      event: EventProgress(
        id: e.id,
        lastMs: at.millisecondsSinceEpoch,
        goalsReached: goals,
      ),
    );
    final n = Nudges.plan(
      within(2),
      at,
    ).singleWhere((n) => n.kind == NudgeKind.event);
    expect(n.title, 'Star Shower ends soon');
    expect(n.at, Nudges.leagueAt(end));
    expect(n.until, end);
    // Nothing left there, never joined, or playing that late already.
    for (final (s, t) in [
      (within(e.goals.length), at),
      (g, at),
      (within(2), end.subtract(const Duration(minutes: 30))),
    ]) {
      expect(
        Nudges.plan(s, t).map((n) => n.title),
        isNot(contains('Star Shower ends soon')),
      );
    }
  });

  test('a special night is told on its evening, once', () {
    final g = town(
      storage: false,
      tries: false,
    ).copyWith(installMs: DateTime(2027).millisecondsSinceEpoch);
    List<Nudge> nights(GameState s, DateTime at) => [
      for (final n in Nudges.plan(s, at))
        if (n.kind == NudgeKind.night) n,
    ];
    final n = nights(g, DateTime(2027, 6, 15, 9)).single;
    expect(n.title, 'Full Moon Night');
    expect(n.at.hour, 19);
    expect(n.at.month, 6);
    expect(n.at.day, inInclusiveRange(18, 19));
    expect(n.until!.isAfter(n.at), isTrue);
    // Too far off, already seen, or not wanted.
    expect(nights(g, DateTime(2027, 6, 8, 9)), isEmpty);
    expect(nights(g, n.at.add(const Duration(minutes: 5))), isEmpty);
    expect(nights(town(events: false), DateTime(2027, 6, 15, 9)), isEmpty);
    // The festival of that date goes before the moon.
    expect(nights(g, DateTime(2027, 2, 4, 9)).single.title, 'Lunar New Year');
  });

  test('shown times are kept two days, planned ones replaced', () {
    final now = DateTime(2027, 3, 10, 12);
    int at(Duration d) => now.add(d).millisecondsSinceEpoch;
    final g = town().copyWith(
      nudgeTimes: [
        at(const Duration(days: -3)),
        at(const Duration(hours: -2)),
        at(const Duration(hours: 2)),
      ],
    );
    expect(Nudges.remember(g, now), [at(const Duration(hours: -2))]);
  });
}
