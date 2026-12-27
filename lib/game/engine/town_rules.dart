import 'dart:math' as math;

import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../model/game_state.dart';
import 'perks.dart';

/// Town unlocks and the two town twists (Harbour tides, Isle winds).
abstract final class TownRules {
  /// Whether [town] is open: the Moon Gate stands and the Town Level is
  /// high enough. A town the player has lived in stays open.
  static bool isUnlocked(GameState s, int town) {
    if (town < 0 || town >= Towns.all.length) return false;
    return town == Towns.village ||
        s.town == town ||
        s.stats.townBestOwned.elementAtOrNull(town) != null &&
            s.stats.townBestOwned[town] > 0 ||
        s.unlocked.contains('gate') && s.growth.level >= Towns.all[town].level;
  }

  /// Indexes of every town the player can go to.
  static List<int> unlocked(GameState s) => [
    for (var t = 0; t < Towns.all.length; t++)
      if (isUnlocked(s, t)) t,
  ];

  // ---------------------------------------------------------------- tides

  static const double _mid = (Towns.tideMax + Towns.tideMin) / 2;
  static const double _amp = (Towns.tideMax - Towns.tideMin) / 2;
  static int get _periodMs => (Towns.tidePeriodSeconds * 1000).round();

  /// Position in the tide cycle, 0 to 1.
  static double tidePhase(int nowMs) =>
      (nowMs % _periodMs + _periodMs) % _periodMs / _periodMs;

  /// The tide multiplier at [nowMs] (Harbour City only).
  static double tideAt(int nowMs) =>
      _mid + _amp * math.sin(2 * math.pi * tidePhase(nowMs));

  /// Which tide [nowMs] falls in (for once-per-tide bonuses).
  static int tideNumber(int nowMs) => nowMs ~/ _periodMs;

  /// Integral of the tide multiplier over [seconds] from [startMs], in
  /// multiplier-seconds (exact, so offline time is paid what it was worth).
  static double tideIntegral(int startMs, double seconds) {
    if (seconds <= 0) return 0;
    final p = Towns.tidePeriodSeconds;
    final a = tidePhase(startMs) * p;
    final b = a + seconds;
    final w = 2 * math.pi / p;
    return _mid * seconds - _amp / w * (math.cos(w * b) - math.cos(w * a));
  }

  /// Income multiplier from the town's twist at [nowMs] (tides only).
  static double timeMultiplier(GameState s, int nowMs) =>
      switch (s.townDef.twist) {
        TownTwist.tides => tideAt(nowMs),
        TownTwist.hearth => Towns.hearthIncome,
        TownTwist.winds => 1,
      };

  /// Whether the high-tide bonus can be collected now.
  static bool highTideAvailable(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    return s.townDef.twist == TownTwist.tides &&
        s.tutorialStep >= GameState.tutorialDone &&
        tideAt(ms) >= Towns.highTideThreshold &&
        s.highTideCycle != tideNumber(ms);
  }

  /// Seconds of income the high-tide bonus pays.
  static double highTideSeconds(GameState s) =>
      Towns.highTideRewardSeconds * Perks.value(s, PerkEffect.highTideMult);

  // ---------------------------------------------------------------- winds

  /// Isles: each neighbouring loom with a helper adds the wind bonus.
  static double windMultiplier(GameState s, int index) {
    if (s.townDef.twist != TownTwist.winds) return 1;
    final bonus =
        Towns.windNeighbourBonus + Perks.value(s, PerkEffect.windBonusAdd);
    var helpers = 0;
    if (index > 0 && s.looms[index - 1].hasHelper) helpers++;
    if (index < s.looms.length - 1 && s.looms[index + 1].hasHelper) {
      helpers++;
    }
    return 1 + bonus * helpers;
  }
}
