import 'dart:math' as math;

import '../../config/events.dart';
import '../../config/folk.dart';
import '../../config/islands.dart';
import '../../config/minigames.dart';
import '../../config/nights.dart';
import '../../config/roster.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'engine.dart';
import 'folk.dart';
import 'sleepsea.dart';
import 'dunes.dart';
import 'stargarden.dart';
import '../../core/i18n.dart';

/// The order is also the notification's number on the phone (NudgeBridge.kt).
enum NudgeKind {
  storage,
  tries,
  event,
  league,
  building,
  island,
  favour,
  night,
  chest,
}

/// One notification to show at [at] while the game is closed.
class Nudge {
  const Nudge(
    this.kind,
    this.at,
    this.title,
    this.body, {
    this.until,
    this.place,
  });

  final NudgeKind kind;
  final DateTime at;
  final String title;
  final String body;

  /// Not shown from this moment on, when the phone wakes too late.
  final DateTime? until;

  /// Where a tap on it leads: an island's name, or [town]. Null: wherever
  /// the player was.
  final String? place;

  static const String town = 'town';
}

/// Plans the notifications for an absence (1.5): only kinds the player
/// switched on, at most two a day, never between 22:00 and 08:00.
abstract final class Nudges {
  static const int perDay = 2;
  static const int quietFrom = 22;
  static const int quietTo = 8;

  /// Nothing sooner than this after leaving.
  static const Duration soonest = Duration(minutes: 20);

  /// Nothing later than this: a player gone longer isn't nagged.
  static const Duration horizon = Duration(days: 7);

  /// [t], or 08:00 after the night it falls in (local time).
  static DateTime outOfNight(DateTime t) {
    if (t.hour >= quietFrom) {
      return DateTime(t.year, t.month, t.day + 1, quietTo);
    }
    if (t.hour < quietTo) return DateTime(t.year, t.month, t.day, quietTo);
    return t;
  }

  /// When to say that a league ending at [end] is nearly over: six hours
  /// before; if that is at night, the morning when it leaves two hours to
  /// play, else the evening before.
  static DateTime leagueAt(DateTime end) {
    final at = end.subtract(const Duration(hours: 6));
    final morning = outOfNight(at);
    if (end.difference(morning) >= const Duration(hours: 2)) return morning;
    final day = at.hour < quietTo ? at.day - 1 : at.day;
    return DateTime(at.year, at.month, day, quietFrom - 1);
  }

  /// A festival the player has goals left in is nearly over.
  static void _ending(GameState s, DateTime now, List<Nudge> wanted) {
    final e = EventRules.active(now, s);
    final p = e == null ? null : EventRules.progressIn(s, e);
    if (p == null || p.goalsReached >= e!.goals.length) return;
    final end = DateTime.fromMillisecondsSinceEpoch(e.endMs);
    final at = leagueAt(end);
    // Whoever plays that late knows it already.
    if (at.isBefore(now.add(soonest)) || at.isAfter(now.add(horizon))) {
      return;
    }
    wanted.add(
      Nudge(
        NudgeKind.event,
        at,
        tr('{0} ends soon', [tr(e.name)]),
        'Your next reward there is waiting.',
        until: end,
      ),
    );
  }

  /// When a special night is announced: early in its evening.
  static const int nightHour = 19;

  /// When the day's chest is.
  static const int chestHour = 10;

  /// The next special night, on the evening it begins.
  static void _night(GameState s, DateTime now, List<Nudge> wanted) {
    for (final run in Nights.coming(now, days: horizon.inDays)) {
      final d = run.start;
      final at = DateTime(d.year, d.month, d.day, nightHour);
      // One hidden behind a festival, or on a first day, isn't promised.
      if (at.isBefore(now.add(soonest)) ||
          NightRules.running(s, at)?.id != run.id) {
        continue;
      }
      wanted.add(
        Nudge(NudgeKind.night, at, run.def.name, run.def.line, until: run.end),
      );
      return;
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The plan when the player leaves at [now] (local time). [leagueEnds]
  /// is given while they have points in this week's Dream League.
  static List<Nudge> plan(GameState s, DateTime now, {DateTime? leagueEnds}) {
    final st = s.settings;
    final wanted = <Nudge>[];
    void want(
      NudgeKind k,
      DateTime at,
      String title,
      String body, {
      String? place,
    }) {
      final when = outOfNight(
        at.isBefore(now.add(soonest)) ? now.add(soonest) : at,
      );
      if (when.isAfter(now.add(horizon))) return;
      wanted.add(Nudge(k, when, title, body, place: place));
    }

    // Most useful first: that order decides who gets a day's two places.
    if (st.notifyEvents) {
      // One place on the phone for events: the end of the one they are in
      // comes before the start of the next.
      _ending(s, now, wanted);
      final e = GameEvents.nextAfter(now.millisecondsSinceEpoch);
      if (wanted.isEmpty) {
        want(
          NudgeKind.event,
          // It begins at midnight; nobody is told before the morning.
          DateTime.fromMillisecondsSinceEpoch(e.startMs),
          tr('{0} is starting', [e.name]),
          tr('Four days of {0} and rewards. Come and see!', [e.currency]),
        );
      }
      _night(s, now, wanted);
    }
    if (st.notifyFriends && leagueEnds != null) {
      final end = leagueEnds.toLocal();
      final at = leagueAt(end);
      // Whoever plays that late knows it already.
      if (!at.isBefore(now.add(soonest))) {
        wanted.add(
          Nudge(
            NudgeKind.league,
            at,
            tr('The Dream League ends soon'),
            tr('The week is over at {0}. A few more points can still help.', [
              '${'${end.hour}'.padLeft(2, '0')}:${'${end.minute}'.padLeft(2, '0')}',
            ]),
            until: end,
          ),
        );
      }
    }
    if (st.notifyTown) {
      if (_building(s, now) case final j?) {
        final name = Roster.byId[j.id]?.name;
        want(
          NudgeKind.building,
          DateTime.fromMillisecondsSinceEpoch(j.endMs),
          'Luma',
          name == null
              ? 'The builders are done. Come and see!'
              : tr('The builders are done: {0}. Come and see!', [tr(name)]),
          place: Nudge.town,
        );
      }
    }
    if (st.notifyIslands) {
      if (_island(s, now) case (final at, final who, final line, final id)?) {
        want(NudgeKind.island, at, who, line, place: id.name);
      }
      if (_favour(s, now) case (final at, final f)?) {
        final home = FolkBook.of(f).home;
        want(
          NudgeKind.favour,
          at,
          FolkBook.of(f).name,
          favourLine(f),
          place: home?.name ?? Nudge.town,
        );
      }
    }
    if (st.notifyStorage) {
      final cap = Economy.offlineCapSeconds(s);
      final full = now.add(Duration(seconds: cap.round()));
      final left = s.copyWith(lastSeenMs: now.millisecondsSinceEpoch);
      if (Engine.computeOffline(left, full).earned > 0) {
        want(
          NudgeKind.storage,
          full,
          'The night jar is full',
          DunesRules.open(s)
              ? 'Collect the dreamlight, and see what the caravans brought.'
              : GardenRules.open(s)
              ? 'Collect the dreamlight, and see which stars are ripe.'
              : SeaRules.open(s)
              ? 'Collect the dreamlight, and see what the Sleepsea has for you.'
              : 'Collect the dreamlight so they can get back to work.',
        );
      }
    }
    if (st.notifyTries) {
      DateTime? ready;
      for (final def in Minigames.shipped) {
        if ((MinigameRules.playsLeft(s, def.id, now) ?? 1) > 0) continue;
        final at = MinigameRules.readyAt(s, def.id, now);
        if (at != null && (ready == null || at.isBefore(ready))) ready = at;
      }
      if (ready != null) {
        want(
          NudgeKind.tries,
          ready,
          'A new game try is ready',
          'Your companions are waiting to play.',
        );
      }
    }

    if (st.notifyChest && s.tutorialStep >= GameState.tutorialDone) {
      // Only the next one: a chest that waits already was seen.
      if (!Engine.chestStatus(s, now).available) {
        want(
          NudgeKind.chest,
          DateTime(now.year, now.month, now.day + 1, chestHour),
          'Luma',
          'There’s a new chest in town. I didn’t peek. Much.',
          place: Nudge.town,
        );
      }
    }

    // The server may send one about friends: two a day in all.
    final most = st.notifyFriends ? perDay - 1 : perDay;
    final out = <Nudge>[];
    for (final n in wanted) {
      final sent = s.nudgeTimes
          .map(DateTime.fromMillisecondsSinceEpoch)
          .where((t) => !t.isAfter(now) && _sameDay(t, n.at))
          .length;
      final planned = out.where((o) => _sameDay(o.at, n.at)).length;
      if (sent + planned < most) out.add(n);
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  /// The first work to be finished while the player is away.
  static BuildJob? _building(GameState s, DateTime now) {
    final from = now.add(soonest).millisecondsSinceEpoch;
    BuildJob? first;
    for (final j in s.growth.jobs) {
      if (j.endMs < from) continue;
      if (first == null || j.endMs < first.endMs) first = j;
    }
    return first;
  }

  /// The island where something is ready first, and its keeper's words.
  static (DateTime, String, String, IslandId)? _island(
    GameState g,
    DateTime now,
  ) {
    final from = now.add(soonest);
    (DateTime, String, String, IslandId)? best;
    void offer(DateTime at, String who, String line, IslandId id) {
      if (at.isBefore(from) || (best != null && !at.isBefore(best!.$1))) return;
      best = (at, who, line, id);
    }

    DateTime ms(int t) => DateTime.fromMillisecondsSinceEpoch(t);
    if (SeaRules.open(g)) {
      // One word when the last diver is back, not one for each.
      final ends = [for (final t in SeaRules.of(g).trips) ?t?.endMs];
      if (ends.isNotEmpty) {
        offer(
          ms(ends.reduce(math.max)),
          'Mossback',
          'The divers are home, and their nets are full of pearls.',
          IslandId.sleepsea,
        );
      }
    }
    if (GardenRules.open(g)) {
      final s = GardenRules.of(g);
      final left = [
        for (var i = 0; i < s.plots.length; i++)
          if (s.plots[i].kind != null && !GardenRules.ripe(s, i, now))
            GardenRules.left(s, i, now),
      ];
      if (left.isNotEmpty) {
        offer(
          now.add(left.reduce((a, b) => a > b ? a : b)),
          'Ondo',
          'Your wishing stars are ripe for picking!',
          IslandId.stargarden,
        );
      }
      if (s.run case final r?) {
        offer(
          ms(r.endMs),
          'Ondo',
          'I’m back, and my pockets are full of seeds!',
          IslandId.stargarden,
        );
      }
    }
    if (DunesRules.open(g)) {
      final ends = [
        for (final c in DunesRules.of(g).caravans)
          if (c.out) c.endMs,
      ];
      if (ends.isNotEmpty) {
        offer(
          ms(ends.reduce(math.max)),
          'Grain',
          'The caravans are back. Come and trade before the tea is cold.',
          IslandId.dunes,
        );
      }
    }
    return best;
  }

  /// Who next has a new favour to ask, and when.
  static (DateTime, Folk)? _favour(GameState g, DateTime now) {
    final from = now.add(soonest).millisecondsSinceEpoch;
    (int, Folk)? best;
    for (final f in Folk.values) {
      final at = FolkRules.of(g, f).restUntilMs;
      if (at < from || FolkRules.mood(g, f, at) != Mood.wants) continue;
      if (best == null || at < best.$1) best = (at, f);
    }
    return best == null
        ? null
        : (DateTime.fromMillisecondsSinceEpoch(best.$1), best.$2);
  }

  static String favourLine(Folk f) => switch (f) {
    Folk.dewey => 'I have a favour to ask. It’s by the well.',
    Folk.pell => 'There’s a letter here only you can help with.',
    Folk.mossback => 'I have a favour to ask, down by the shore.',
    Folk.ondo => 'I had an idea! I need you for it. Please?',
    Folk.grain => 'Something is missing from my list. Can you help?',
  };

  /// The times to remember: those already shown lately, plus [planned].
  static List<int> remember(
    GameState s,
    DateTime now, [
    List<Nudge> planned = const [],
  ]) {
    final ms = now.millisecondsSinceEpoch;
    const day = Duration.millisecondsPerDay;
    final shown = s.nudgeTimes.where((t) => t <= ms && t > ms - 2 * day);
    final all = [
      ...shown,
      for (final n in planned) n.at.millisecondsSinceEpoch,
    ];
    return List.unmodifiable(all.sublist(math.max(0, all.length - 12)));
  }
}
