import 'dart:math' as math;

import '../../config/events.dart';
import '../../config/minigames.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'engine.dart';
import 'sleepsea.dart';
import 'dunes.dart';
import 'stargarden.dart';
import '../../core/i18n.dart';

enum NudgeKind { storage, tries, event }

/// One notification to show at [at] while the game is closed.
class Nudge {
  const Nudge(this.kind, this.at, this.title, this.body);

  final NudgeKind kind;
  final DateTime at;
  final String title;
  final String body;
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

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The plan when the player leaves at [now] (local time).
  static List<Nudge> plan(GameState s, DateTime now) {
    final st = s.settings;
    final wanted = <Nudge>[];
    void want(NudgeKind k, DateTime at, String title, String body) {
      final when = outOfNight(
        at.isBefore(now.add(soonest)) ? now.add(soonest) : at,
      );
      if (when.isAfter(now.add(horizon))) return;
      wanted.add(Nudge(k, when, title, body));
    }

    // Most useful first: that order decides who gets a day's two places.
    if (st.notifyEvents) {
      final e = GameEvents.nextAfter(now.millisecondsSinceEpoch);
      if (e != null) {
        want(
          NudgeKind.event,
          DateTime.fromMillisecondsSinceEpoch(e.startMs),
          tr('{0} is starting', [e.name]),
          tr('Three days of {0} and rewards. Come and see!', [e.currency]),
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
          'Your keepers’ storage is full',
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
        if (!def.limited) continue;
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
