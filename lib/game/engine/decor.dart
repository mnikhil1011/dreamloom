import 'dart:math' as math;

import '../../config/decor.dart';
import '../../config/roster.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'growth.dart';
import 'offers.dart';

/// Decorations: how many of a kind stand, and the next one.
abstract final class DecorRules {
  static int count(GameState s, BuildGroup group) =>
      s.growth.decor[group.name] ?? 0;

  static int all(GameState s) =>
      s.growth.decor.values.fold(0, (sum, n) => sum + n);

  /// What all of them do for the town.
  static double multiplier(GameState s) => 1 + Decor.share * all(s);

  /// The next piece of [group]; null when all stand.
  static DecorDef? next(GameState s, BuildGroup group) {
    final n = count(s, group);
    return n >= Decor.most ? null : Decor.pieces[n];
  }

  static int opensAt(GameState s, BuildGroup group) =>
      Decor.opensAt(group, count(s, group));

  static bool open(GameState s, BuildGroup group) =>
      next(s, group) != null && GrowthRules.level(s) >= opensAt(s, group);

  static const _today = 'decor';

  /// Today's went up already.
  static bool rests(GameState s, DateTime now) =>
      OfferRules.usedToday(s, now, _today) > 0;

  static double? cost(GameState s, BuildGroup group) => open(s, group)
      ? clampValue(
          math.max(
            100.0,
            Economy.potentialIncome(s, boosted: false) * Decor.priceSeconds,
          ),
        ).roundToDouble()
      : null;

  /// The kind with the fewest, among those with a building that stands and
  /// a piece that is [open]; null when there is none.
  static BuildGroup? fewest(GameState s, {bool any = false}) {
    BuildGroup? best;
    for (final b in BuildGroup.values) {
      if (any ? next(s, b) == null : !open(s, b)) continue;
      if (!Roster.all.any((d) => d.tab == b && GrowthRules.isBuilt(s, d.id))) {
        continue;
      }
      if (best == null || count(s, b) < count(s, best)) best = b;
    }
    return best;
  }

  /// Where today's could go up right now, for the dots on the menus.
  static BuildGroup? ready(GameState s, DateTime now) {
    if (rests(s, now)) return null;
    final b = fewest(s);
    return b != null && cost(s, b)! <= s.dreamlight ? b : null;
  }

  static GameState add(GameState s, BuildGroup group, DateTime now) {
    final price = cost(s, group);
    if (price == null || price > s.dreamlight || rests(s, now)) return s;
    return raise(
      OfferRules.stamp(GrowthRules.pay(s, price), now, _today),
      group,
    );
  }

  /// One more of [group] stands, whatever its price or level.
  static GameState raise(GameState s, BuildGroup group) =>
      next(s, group) == null
      ? s
      : GrowthRules.addLevels(
          s.copyWith(
            growth: s.growth.copyWith(
              decor: Map.unmodifiable({
                ...s.growth.decor,
                group.name: count(s, group) + 1,
              }),
            ),
          ),
          Decor.townLevels,
        );
}
