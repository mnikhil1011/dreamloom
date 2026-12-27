import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/homecoming.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/homecoming_state.dart';
import 'engine.dart';
import 'seeded.dart';

/// The way home after three days away (1.9): see [Homecoming].
abstract final class HomecomingRules {
  /// Back after [away]. Long enough, and a dream was kept for them.
  static GameState back(GameState s, Duration away, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone || away < Homecoming.awayFor) {
      return s;
    }
    final today = localDayIndex(now);
    final h = s.homecoming;
    // A clock set far ahead and back again brings no second one.
    if (h.waiting ||
        h.startDay >= 0 && today - h.startDay < Homecoming.againAfterDays) {
      return s;
    }
    return s.copyWith(
      // Missions still under way go on where they were: a day not played is
      // no day lost.
      homecoming: h.under
          ? h.copyWith(startDay: today, waiting: true)
          : HomecomingState(startDay: today, waiting: true, taken: 0),
    );
  }

  static int _seed(GameState s, int n) =>
      Seeded.hash(Seeded.hash(s.installMs & 0x7FFFFFFF, 1909), n);

  /// Opens the dream that was kept: its gift, the glow and the first
  /// mission.
  static GameState open(GameState s, DateTime now) {
    final h = s.homecoming;
    if (!h.waiting) return s;
    final next = s.copyWith(
      homecoming: h.copyWith(waiting: false, glow: Homecoming.glowSeconds),
    );
    return tick(
      Rewards.grant(next, Homecoming.kept, _seed(s, h.startDay)),
      now,
    );
  }

  /// [earned] dreamlight came in during [dt] seconds of play: once more
  /// while the glow lasts. Time away never uses it up.
  static GameState glow(GameState s, double earned, double dt) {
    final left = s.homecoming.glow;
    if (left <= 0) return s;
    final part = math.min(1.0, left / dt);
    return Engine.addEarnings(
      s.copyWith(
        homecoming: s.homecoming.copyWith(glow: math.max(0, left - dt)),
      ),
      earned * part * (Homecoming.glowFactor - 1),
    );
  }

  /// What the glow makes of the town's income while it lasts.
  static double glowNow(GameState s) =>
      s.homecoming.glow > 0 ? Homecoming.glowFactor : 1;

  /// Seconds until [light] more has come in at [rate], glow included.
  static double secondsFor(GameState s, double light, double rate) {
    final lit = s.homecoming.glow;
    final fast = rate * glowNow(s);
    final wait = light / fast;
    return wait <= lit ? wait : lit + (light - lit * fast) / rate;
  }

  /// Sets the next mission, once its day has come.
  static GameState tick(GameState s, DateTime now) {
    final today = localDayIndex(now);
    final kept = s.homecoming;
    // Days noted while the phone's clock was ahead count from today.
    if (kept.startDay > today || kept.day > today) {
      s = s.copyWith(
        homecoming: kept.copyWith(
          startDay: math.min(kept.startDay, today),
          day: math.min(kept.day, today),
        ),
      );
    }
    final h = s.homecoming;
    if (!h.under || h.step >= 0) return s;
    if (today <= h.day) return s;
    var step = h.taken;
    var def = Homecoming.steps[step];
    if (!_fits(s, def)) {
      step = HomecomingState.any;
      def = Homecoming.any;
    }
    final from = MissionRules.metric(s, def.metric);
    return s.copyWith(
      homecoming: h.copyWith(
        step: step,
        baseline: from,
        target: def.metric == MissionMetric.earned
            ? MissionRules.targetFor(
                s,
                MissionTemplate(
                  'home',
                  def.metric,
                  def.target,
                  const Reward(),
                  text: def.text,
                ),
              )
            : def.target,
      ),
    );
  }

  static bool _fits(GameState s, HomeStep d) => switch (d.go) {
    HomeGo.board => UnlockRules.isOpen(s, 'board'),
    HomeGo.upgrades => MissionRules.levelsLeft(s) >= d.target * 2,
    HomeGo.missions => s.missions.daily.any((m) => !m.claimed),
    HomeGo.town => true,
  };

  /// The mission set, or null while the next is for tomorrow.
  static HomeStep? mission(GameState s) {
    final h = s.homecoming;
    if (!h.under || h.step < 0) return null;
    return h.step == HomecomingState.any
        ? Homecoming.any
        : Homecoming.steps[h.step];
  }

  /// How far it is, 0 to the target.
  static double have(GameState s) {
    final d = mission(s);
    if (d == null) return 0;
    final h = s.homecoming;
    return (MissionRules.metric(s, d.metric) - h.baseline)
        .clamp(0.0, h.target)
        .toDouble();
  }

  static bool ready(GameState s) =>
      mission(s) != null && have(s) >= s.homecoming.target;

  /// Whether the mission set is the last, which pays one of three.
  static bool last(GameState s) => s.homecoming.taken == Homecoming.length - 1;

  /// Takes the reward of a mission that is done; on the last, number [pick]
  /// of the choice.
  static GameState take(GameState s, DateTime now, {int? pick}) {
    if (!ready(s)) return s;
    final h = s.homecoming;
    final Reward reward;
    if (last(s)) {
      if (pick == null || pick < 0 || pick >= Homecoming.choice.length) {
        return s;
      }
      reward = Homecoming.choice[pick];
    } else {
      reward = Homecoming.rewards[h.taken];
    }
    return Rewards.grant(
      s.copyWith(
        homecoming: h.copyWith(
          taken: h.taken + 1,
          step: -1,
          baseline: 0,
          target: 0,
          day: math.max(h.day, localDayIndex(now)),
        ),
      ),
      reward,
      _seed(s, h.startDay * 10 + h.taken),
    );
  }
}
