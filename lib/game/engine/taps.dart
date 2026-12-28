import 'dart:math' as math;

import '../model/venues_state.dart';
import '../../config/stations.dart';
import '../../config/taps.dart';
import '../model/game_state.dart';
import 'engine.dart';
import 'seeded.dart';

/// Tapping a building at work, and the dream motes over them. Buildings
/// go by their map id: `well`, `post`, `loom_3`.
abstract final class TapRules {
  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  static GameState _with(GameState s, String id, TapBoost b) => s.copyWith(
    venues: s.venues.copyWith(
      boosts: Map.unmodifiable({...s.venues.boosts, id: b}),
    ),
  );

  /// The buildings someone works in, in the order of the flow.
  static Iterable<String> working(GameState s) sync* {
    if (s.well.keeper) yield 'well';
    for (var i = 0; i < s.looms.length; i++) {
      if (s.looms[i].owned && s.looms[i].hasHelper) yield 'loom_$i';
    }
    if (s.post.keeper && Pipeline.postOpen(s)) yield 'post';
  }

  static bool isWorking(GameState s, String id) => working(s).contains(id);

  static int lifeMs(GameState s) =>
      (Taps.seconds * 1000 * VenueRules.tea(s)).round();

  /// Taps still at work at [id]: 0 to [Taps.most].
  static int stack(GameState s, String id, int ms) {
    final b = s.venues.boosts[id];
    if (b == null) return 0;
    final life = lifeMs(s);
    var n = 0;
    for (final t in b.taps) {
      if (ms >= t && ms - t < life) n++;
    }
    return n;
  }

  static bool moteActive(GameState s, String id, int ms) {
    final left = (s.venues.boosts[id]?.moteMs ?? 0) - ms;
    return left > 0 && left <= Taps.moteSeconds * 1000;
  }

  /// How much faster [id] runs now.
  static double factor(GameState s, String id, int ms) =>
      s.venues.boosts.isEmpty
      ? 1
      : (1 + Taps.bonus * stack(s, id, ms)) *
            (moteActive(s, id, ms) ? Taps.moteMultiplier : 1);

  static String idOf(StationId? id, int? loom) =>
      loom != null ? 'loom_$loom' : id!.name;

  /// A tap on [id]. The same state when nobody works there or it came too
  /// soon after the last.
  static GameState tap(GameState s, String id, DateTime now) {
    if (!isWorking(s, id)) return s;
    final ms = _ms(now);
    final b = s.venues.boosts[id] ?? const TapBoost();
    if (b.taps.isNotEmpty && (ms - b.taps.last).abs() < Taps.gapMs) return s;
    final life = lifeMs(s);
    // At the top just now, or kept there since the last tap.
    final before = b.taps.isEmpty ? 0 : stack(s, id, b.taps.last);
    final live = [
      for (final t in b.taps)
        if (ms >= t && ms - t < life) t,
      ms,
    ];
    final next = _with(
      s,
      id,
      b.copyWith(
        taps: List.unmodifiable(
          live.skip(math.max(0, live.length - Taps.most)),
        ),
      ),
    );
    return next.copyWith(
      venues: next.venues.copyWith(cheers: next.venues.cheers + 1),
      stats: before < Taps.most && stack(next, id, ms) == Taps.most
          ? _spedUp(next.stats)
          : null,
    );
  }

  static Stats _spedUp(Stats s) => s.copyWith(skillsUsed: s.skillsUsed + 1);

  /// Whether the mote floating now is a drop of dreamlight. Sure from the
  /// moment it comes, so it can look like one.
  static bool moteIsLight(GameState s) =>
      Seeded.unit(s.installMs ~/ 1000, s.venues.nextMote.round(), 78) <
      Taps.moteLightShare;

  /// What such a drop brings.
  static double moteLight(GameState s, DateTime now) =>
      math.max(1, Engine.rewardIncome(s, now)) * Taps.moteLightSeconds;

  /// Catches the mote, wherever it floats.
  static GameState catchMote(GameState s, DateTime now) {
    final id = s.venues.mote;
    if (id.isEmpty) return s;
    if (moteIsLight(s)) {
      final paid = Engine.addEarnings(s, moteLight(s, now));
      return paid.copyWith(
        venues: paid.venues.copyWith(
          mote: '',
          nextMote: s.stats.playSeconds + Taps.moteEverySeconds,
        ),
        stats: _spedUp(paid.stats),
      );
    }
    final b = s.venues.boosts[id] ?? const TapBoost();
    final next = _with(
      s,
      id,
      b.copyWith(moteMs: _ms(now) + (Taps.moteSeconds * 1000).round()),
    );
    return next.copyWith(
      venues: next.venues.copyWith(
        mote: '',
        nextMote: s.stats.playSeconds + Taps.moteEverySeconds,
      ),
      stats: _spedUp(next.stats),
    );
  }

  /// Sends the next mote. It waits for its tap; one over a building nobody
  /// works in any more moves on.
  static GameState tick(GameState s) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    final v = s.venues;
    final play = s.stats.playSeconds;
    if (v.mote.isNotEmpty) {
      return isWorking(s, v.mote)
          ? s
          : s.copyWith(
              venues: v.copyWith(mote: '', nextMote: play),
            );
    }
    if (v.nextMote <= 0 || v.nextMote > play + Taps.moteEverySeconds) {
      return s.copyWith(
        venues: v.copyWith(nextMote: play + Taps.moteEverySeconds),
      );
    }
    if (play < v.nextMote) return s;
    final at = working(s).toList();
    if (at.isEmpty) return s;
    return s.copyWith(
      venues: v.copyWith(
        mote: at[Seeded.below(at.length, s.installMs ~/ 1000, play ~/ 60, 77)],
      ),
    );
  }

  /// Nothing tapped: how the town runs by itself.
  static GameState still(GameState s) => s.venues.boosts.isEmpty
      ? s
      : s.copyWith(venues: s.venues.copyWith(boosts: const {}));
}
