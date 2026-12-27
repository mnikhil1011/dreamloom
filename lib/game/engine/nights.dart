import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/nights.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/nights_state.dart';
import 'engine.dart';
import 'offers.dart';
import 'seeded.dart';

/// Special nights: which one it is, the lights to catch over the town and
/// the treats they fill. Lights come only while the game is open; one that
/// is there waits, so nothing is ever missed.
abstract final class NightRules {
  /// The first evening is the town's own, like for the other extras.
  static bool open(GameState s, DateTime now) =>
      s.tutorialStep >= GameState.tutorialDone && FirstDays.extras(s, now);

  /// The night on the stage, or null.
  static NightRun? running(GameState s, DateTime now) =>
      open(s, now) ? Nights.at(now) : null;

  /// How much faster the rare dreams' meter fills (online only).
  static double rareDreams(GameState s, DateTime now) =>
      _moon(s, now) == NightKind.fullMoon ? Nights.rareDreams : 1;

  /// How much sooner the next nightmare comes (online only).
  static double nightmares(GameState s, DateTime now) =>
      _moon(s, now) == NightKind.newMoon ? Nights.nightmares : 1;

  static NightKind? _moon(GameState s, DateTime now) =>
      open(s, now) ? Nights.moonAt(now)?.def.kind : null;

  /// The treats' day: a moon's night is one, a festival has new ones every
  /// day.
  static (String, int) _day(NightRun run, DateTime now) {
    final index = run.def.kind == NightKind.festival
        ? localDayIndex(now)
        : localDayIndex(run.start);
    return ('${run.id}:$index', index);
  }

  /// The counts of the night at [now]; fresh ones on a new day.
  static NightsState of(GameState s, NightRun run, DateTime now) {
    final (day, index) = _day(run, now);
    final n = s.nights;
    if (n.day == day || index < n.dayIndex) return n;
    return NightsState(
      day: day,
      dayIndex: index,
      keepsakes: n.keepsakes,
      // The first light is there soon.
      nextAt: s.stats.playSeconds + 3,
    );
  }

  static GameState tick(GameState s, DateTime now) {
    final run = running(s, now);
    if (run == null) return s;
    final n = of(s, run, now);
    return identical(n, s.nights) ? s : s.copyWith(nights: n);
  }

  /// The night's counts, or null when there is none, or when the clock was
  /// set back to a night before the one last played.
  static NightsState? _live(GameState s, NightRun? run, DateTime now) {
    if (run == null) return null;
    final n = of(s, run, now);
    return n.day == _day(run, now).$1 ? n : null;
  }

  static int most(NightRun run) => Nights.treats(run.def).last.at;

  /// Lights in the air to be tapped now.
  static int lights(GameState s, DateTime now) {
    final run = running(s, now);
    final n = _live(s, run, now);
    if (n == null) return 0;
    final left = most(run!) - n.caught;
    if (left <= 0) return 0;
    if (n.shower > 0) return math.min(left, n.shower);
    return s.stats.playSeconds >= n.nextAt ? 1 : 0;
  }

  /// Catches one light. Same state when none is there.
  static GameState catchLight(GameState s, DateTime now) {
    if (lights(s, now) == 0) return s;
    final n = _live(s, running(s, now), now)!;
    final roll = Seeded.unit(s.installMs & 0x7FFFFFFF, n.dayIndex, n.caught);
    return s.copyWith(
      nights: n.copyWith(
        caught: n.caught + 1,
        shower: math.max(0, n.shower - 1),
        nextAt: n.shower > 0
            ? null
            : s.stats.playSeconds +
                  Nights.lightMin +
                  roll * (Nights.lightMax - Nights.lightMin),
      ),
    );
  }

  /// The next treat, and whether it can be taken; null when all are.
  static (NightTreat, bool)? next(GameState s, DateTime now) {
    final run = running(s, now);
    final n = _live(s, run, now);
    if (n == null) return null;
    final list = Nights.treats(run!.def);
    if (n.taken >= list.length) return null;
    final t = list[n.taken];
    return (t, n.caught >= t.at);
  }

  static GameState _give(GameState s, Map<String, double> gift, DateTime now) {
    final hours = gift['boost'] ?? 0;
    final next = OfferRules.give(s, gift, now);
    return hours > 0 ? Engine.addBoost(next, now, hours) : next;
  }

  /// Takes the next treat. The last one leaves a keepsake.
  static GameState take(GameState s, DateTime now) {
    final t = next(s, now);
    if (t == null || !t.$2) return s;
    final run = running(s, now)!;
    final n = _live(s, run, now)!;
    final last = n.taken + 1 == Nights.treats(run.def).length;
    return _give(
      s.copyWith(
        nights: n.copyWith(
          taken: n.taken + 1,
          keepsakes: last ? Set.unmodifiable({...n.keepsakes, run.id}) : null,
        ),
      ),
      t.$1.gift,
      now,
    );
  }

  // ----------------------------------------------------------------- ads

  /// A shower of lights: only while there are some left to catch.
  static bool canShower(GameState s, DateTime now) {
    final run = running(s, now);
    return _room(s, run, now) &&
        OfferRules.left(s, now, AdPlacement.nightShower) > 0;
  }

  static bool _room(GameState s, NightRun? run, DateTime now) {
    final n = _live(s, run, now);
    return n != null && n.shower == 0 && n.caught < most(run!);
  }

  /// The ad was watched: the lights come. When the night ended meanwhile,
  /// some dreamlight comes instead, as nobody watches an ad for nothing.
  static GameState shower(GameState s, DateTime now) {
    final next = OfferRules.count(s, now, AdPlacement.nightShower);
    if (!_room(s, running(s, now), now)) {
      return OfferRules.give(next, Nights.instead, now);
    }
    final n = _live(next, running(next, now), now)!;
    return next.copyWith(nights: n.copyWith(shower: Nights.shower));
  }

  /// The last treat once more, once all are taken.
  static bool canTwice(GameState s, DateTime now) {
    final run = running(s, now);
    final n = _live(s, run, now);
    return n != null &&
        !n.twice &&
        n.taken == Nights.treats(run!.def).length &&
        OfferRules.left(s, now, AdPlacement.nightTreat) > 0;
  }

  /// Pays the last treat of [def] again. The ad was watched, so it is paid
  /// even when the night ended meanwhile.
  static GameState twice(GameState s, NightDef def, DateTime now) {
    final next = OfferRules.count(s, now, AdPlacement.nightTreat);
    final n = _live(next, running(next, now), now);
    return _give(
      n == null ? next : next.copyWith(nights: n.copyWith(twice: true)),
      Nights.treats(def).last.gift,
      now,
    );
  }
}
