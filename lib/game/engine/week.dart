import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/events.dart';
import '../../config/week.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/week_state.dart';
import 'engine.dart';
import 'launch.dart';
import 'offers.dart';
import 'seeded.dart';

/// The Dream Rush, the Lantern Wheel and what the week's events leave
/// behind: badges, tickets and harder tiers (2.0).
abstract final class WeekRules {
  static GameState _with(GameState s, WeekState w) => s.copyWith(week: w);

  /// What is on today for this player. Opening Night has the days to itself.
  static DayPlan? plan(GameState s, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return null;
    if (EventRules.active(now, s) != null) return DayPlan.main;
    return Week.planOf(now);
  }

  static int _seed(GameState s, int a, int b) =>
      Seeded.hash(s.installMs & 0x7FFFFFFF, a, b);

  static WeekState addTickets(WeekState w, int n) =>
      w.copyWith(tickets: math.min(Week.mostTickets, w.tickets + n));

  // --------------------------------------------------------- Dream Rush

  /// The rush's six tasks, or none when it isn't on.
  static List<RushTask> tasks(GameState s, DateTime now) =>
      plan(s, now) == DayPlan.rush && s.week.monday == GameEvents.mondayOf(now)
      ? s.week.tasks
      : const [];

  static double have(GameState s, RushTask t) => t.done
      ? t.target
      : (MissionRules.metric(s, Week.taskById[t.id]!.metric) - t.baseline)
            .clamp(0.0, t.target)
            .toDouble();

  static GameState tick(GameState s, DateTime now) {
    final next = _drops(s, now);
    if (plan(next, now) != DayPlan.rush) return next;
    final monday = GameEvents.mondayOf(now);
    final w = next.week;
    if (w.monday != monday) {
      // A clock set back a little brings no rush twice; one that ran far
      // ahead and was put right doesn't end them for good.
      if (monday < w.monday && w.monday - monday <= 14) return next;
      return _with(
        next,
        w.copyWith(monday: monday, tasks: _draw(next, monday)),
      );
    }
    return _finish(next);
  }

  static List<RushTask> _draw(GameState s, int monday) {
    // The last three can always be done, so they fill what is left.
    final sure = Week.tasks.length - 3;
    final order = [
      ...Seeded.pick(sure, sure, _seed(s, 2001, monday)),
      for (var i = sure; i < Week.tasks.length; i++) i,
    ];
    final out = <RushTask>[];
    final most = Week.rush.length;
    for (final i in order) {
      // One task that only asks to play is always among them.
      if (i < sure && out.length >= most - 1) continue;
      if (out.length >= most) break;
      final t = Week.tasks[i];
      final target = MissionRules.targetFor(s, t);
      if (!MissionRules.fits(s, t, target) ||
          t.metric == MissionMetric.commissionsDone &&
              !UnlockRules.isOpen(s, 'board')) {
        continue;
      }
      out.add(
        RushTask(
          id: t.id,
          baseline: MissionRules.metric(s, t.metric),
          target: target,
        ),
      );
    }
    return List.unmodifiable(out);
  }

  static GameState _finish(GameState s) {
    var next = s;
    for (var i = 0; i < s.week.tasks.length; i++) {
      final t = next.week.tasks[i];
      if (t.done || have(next, t) < t.target) continue;
      final w = next.week;
      final n = w.tasksDone;
      next = _with(
        next,
        addTickets(
          w.copyWith(
            tasks: List.unmodifiable([
              for (final (j, u) in w.tasks.indexed) j == i ? u.finished() : u,
            ]),
          ),
          1,
        ),
      );
      next = Rewards.grant(next, Week.rush[n], _seed(s, w.monday, n));
      next = PassRules.add(next, Week.passTask);
    }
    return next;
  }

  // ------------------------------------------------------ Lantern Wheel

  static bool freeSpin(GameState s, DateTime now) =>
      plan(s, now) == DayPlan.wheel && localDayIndex(now) > s.week.freeDay;

  static bool canSpin(GameState s, DateTime now) =>
      plan(s, now) == DayPlan.wheel && (s.week.tickets > 0 || freeSpin(s, now));

  /// The field the next spin lands on.
  static int next(GameState s) {
    if (s.week.sinceBig >= Week.sureAt - 1) return Week.wheel.length - 1;
    final all = Week.wheel.fold(0, (n, f) => n + f.weight);
    var at = Seeded.below(all, _seed(s, 2002, s.week.spins));
    for (final (i, f) in Week.wheel.indexed) {
      if ((at -= f.weight) < 0) return i;
    }
    return 0;
  }

  /// Spins once: for free, or for a ticket.
  static GameState spin(GameState s, DateTime now) {
    if (!canSpin(s, now)) return s;
    final free = freeSpin(s, now);
    return _land(
      _with(
        s,
        free
            ? s.week.copyWith(freeDay: localDayIndex(now))
            : s.week.copyWith(tickets: s.week.tickets - 1),
      ),
      now,
    );
  }

  static bool canAdSpin(GameState s, DateTime now) =>
      plan(s, now) == DayPlan.wheel &&
      OfferRules.left(s, now, AdPlacement.wheelSpin) > 0;

  /// One more for an ad. It was watched, so it is paid even when Wednesday
  /// ended meanwhile.
  static GameState adSpin(GameState s, DateTime now) =>
      _land(OfferRules.count(s, now, AdPlacement.wheelSpin), now);

  static GameState _land(GameState s, DateTime now) {
    final i = next(s);
    final f = Week.wheel[i];
    final w = s.week;
    var after = _with(
      s,
      w.copyWith(
        spins: w.spins + 1,
        sinceBig: i == Week.wheel.length - 1 ? 0 : w.sinceBig + 1,
      ),
    );
    if (f.minutes > 0) {
      after = OfferRules.give(after, {'minutes': f.minutes.toDouble()}, now);
    }
    return Rewards.grant(after, f.reward, _seed(s, 2003, w.spins));
  }

  // --------------------------------------------------------- main event

  /// A goal of [e] was reached, the [n]th: a ticket, points for the Night
  /// Pass, perhaps a badge, and with gold a harder one next time.
  static GameState goal(GameState s, EventDef e, int n) {
    var w = addTickets(s.week, 1);
    final badge = Week.badgeAt.indexOf(n);
    final theme = GameEvents.themeOf(e.id);
    if (badge >= 0 && GameEvents.themes.containsKey(theme)) {
      final value = 4 * e.tier + badge;
      if (value > (w.badges[theme] ?? -1)) {
        w = w.copyWith(badges: Map.unmodifiable({...w.badges, theme: value}));
      }
      if (badge >= EventBadge.gold.index) {
        if (Week.prizes.containsKey(e.prize) && !w.prizes.contains(e.prize)) {
          w = w.copyWith(prizes: Set.unmodifiable({...w.prizes, e.prize}));
        }
        final tier = math.min(GameEvents.topTier, e.tier + 1);
        if (tier > (w.tiers[theme] ?? 0)) {
          w = w.copyWith(tiers: Map.unmodifiable({...w.tiers, theme: tier}));
        }
      }
    }
    return PassRules.add(_with(s, w), Week.passGoal);
  }

  /// The best badge of [theme] and its tier, or null.
  static (EventBadge, int)? badge(GameState s, String theme) {
    final v = s.week.badges[theme];
    return v == null ? null : (EventBadge.values[v % 4], v ~/ 4);
  }

  /// Things done in the town that count towards the event.
  static int _deeds(GameState s) =>
      s.stats.levelsBought +
      s.stats.stationLevels +
      5 * s.stats.missionsDone +
      5 * s.stats.commissionsDone +
      3 * PassRules.deeds(s);

  /// Playing the town brings some of the running event's currency.
  static GameState _drops(GameState s, DateTime now) {
    final n = _deeds(s);
    final seen = s.week.deeds;
    if (n == seen) return s;
    final next = _with(s, s.week.copyWith(deeds: n));
    // A hundred levels at one tap are not a hundred deeds.
    return seen < 0 || n < seen
        ? next
        : EventRules.drop(next, math.min(10, n - seen), now);
  }
}
