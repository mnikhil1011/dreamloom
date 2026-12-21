import 'dart:math' as math;

import '../../config/balance.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';

/// Pure formulas from SPEC.md "Formulas". No state changes happen here.
abstract final class Economy {
  /// cost(n) = b * g^n
  static double levelCost(LoomDef def, int owned) =>
      clampCost(def.baseCost * math.pow(def.growth, owned));

  /// cost(n, k) = b * g^n * (g^k - 1) / (g - 1)
  static double bulkCost(LoomDef def, int owned, int count) {
    if (count <= 0) return 0;
    final g = def.growth;
    return clampCost(
      def.baseCost * math.pow(g, owned) * (math.pow(g, count) - 1) / (g - 1),
    );
  }

  /// k_max = floor(log_g(c (g - 1) / (b g^n) + 1)), corrected for rounding.
  static int maxAffordable(LoomDef def, int owned, double cash) {
    if (cash.isNaN || cash <= 0) return 0;
    cash = math.min(cash, Balance.valueCap);
    final g = def.growth;
    final first = def.baseCost * math.pow(g, owned);
    if (!first.isFinite || first > cash) return 0;
    final raw = math.log(cash * (g - 1) / first + 1) / math.log(g);
    if (!raw.isFinite) return 0;
    var k = raw.floor();
    // Floating point can land one off either way; nudge to the exact answer.
    while (k > 0 && bulkCost(def, owned, k) > cash) {
      k--;
    }
    while (bulkCost(def, owned, k + 1) <= cash) {
      k++;
    }
    return k;
  }

  /// Costs above the value cap are treated as unaffordable (infinite).
  static double clampCost(num value) =>
      (value.isNaN || value > Balance.valueCap)
      ? double.infinity
      : value.toDouble();

  /// Cycle time and output multiplier after milestones for [level].
  /// Each milestone halves the cycle down to the floor; once at the floor,
  /// each further milestone doubles output instead.
  static ({double cycle, double multiplier}) milestoneEffect(
    LoomDef def,
    int level,
  ) {
    var cycle = def.cycleSeconds;
    var multiplier = 1.0;
    for (final m in Balance.milestoneLevels) {
      if (level < m) break;
      if (cycle > Balance.minCycleSeconds) {
        cycle = math.max(cycle / 2, Balance.minCycleSeconds);
      } else {
        multiplier *= Balance.milestoneOutputMultiplier;
      }
    }
    return (cycle: cycle, multiplier: multiplier);
  }

  /// The next milestone level above [level], or null after the last one.
  static int? nextMilestone(int level) {
    for (final m in Balance.milestoneLevels) {
      if (level < m) return m;
    }
    return null;
  }

  /// The milestone at or below [level] (0 if none yet).
  static int previousMilestone(int level) {
    var prev = 0;
    for (final m in Balance.milestoneLevels) {
      if (level >= m) prev = m;
    }
    return prev;
  }

  static double helperCost(LoomDef def) => def.helperCost;

  static double loomUpgradeCost(LoomDef def, int upgradeIndex) =>
      def.baseCost * Balance.loomUpgradeCostFactors[upgradeIndex];

  /// Multipliers that apply to every loom.
  static double globalMultiplier(GameState s, {required bool boosted}) {
    var m = 1 + Balance.moonstoneBonus * s.moonstones;
    m *= math.pow(Balance.globalUpgradeMultiplier, s.globalUpgrades);
    if (s.goldenLoom) m *= Balance.goldenLoomMultiplier;
    m *= inviteMultiplier(s.invite.friendsRewarded);
    if (boosted) m *= Balance.boostMultiplier;
    return m;
  }

  /// Permanent income multiplier from the invite ladder.
  static double inviteMultiplier(int friendsRewarded) {
    var m = 1.0;
    for (final tier in Balance.inviteLadder) {
      if (friendsRewarded >= tier.friends) m *= tier.incomeMultiplier;
    }
    return m;
  }

  /// Dreamlight paid by one completed cycle of loom [index].
  static double payoutPerCycle(
    GameState s,
    int index, {
    required bool boosted,
  }) {
    final def = Balance.looms[index];
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final effect = milestoneEffect(def, loom.level);
    final upgrades = math.pow(Balance.loomUpgradeMultiplier, loom.upgrades);
    return def.output *
        loom.level *
        effect.multiplier *
        upgrades *
        globalMultiplier(s, boosted: boosted);
  }

  /// rate = o * L * M * U * (1 + 0.02 S) * B / t  (plus golden loom, invite
  /// and global upgrades), in dreamlight per second.
  static double loomRate(GameState s, int index, {required bool boosted}) {
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final cycle = milestoneEffect(Balance.looms[index], loom.level).cycle;
    return payoutPerCycle(s, index, boosted: boosted) / cycle;
  }

  /// Income per second of looms that run on their own (have a helper).
  static double automatedIncome(GameState s, {required bool boosted}) {
    var total = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (s.looms[i].hasHelper) total += loomRate(s, i, boosted: boosted);
    }
    return total;
  }

  /// Income per second if every owned loom ran non-stop. Used to size
  /// rewards (nightmares, time warps, ad bonuses) so they stay useful
  /// before the first helper is hired.
  static double potentialIncome(GameState s, {required bool boosted}) {
    var total = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      total += loomRate(s, i, boosted: boosted);
    }
    return total;
  }

  /// S_total = floor(sqrt(E / 10^9)).
  static int totalMoonstonesFor(double totalEarned) {
    if (totalEarned <= 0) return 0;
    return math.sqrt(totalEarned / Balance.moonstoneDivisor).floor();
  }

  /// Moonstones a Dawn would add now.
  static int dawnGain(GameState s) =>
      math.max(0, totalMoonstonesFor(s.totalEarned) - s.moonstones);

  static bool canDawn(GameState s) => dawnGain(s) >= Balance.dawnMinGain;

  /// Offline cap in seconds for the player's cap level.
  static double offlineCapSeconds(GameState s) =>
      (Balance.offlineBaseCapHours +
          Balance.offlineCapStepHours * s.offlineCapLevel) *
      3600;

  /// Display string helper so widgets don't format directly.
  static String format(double v, GameState s) => formatNumber(
    v,
    style: s.settings.scientific ? NumberStyle.scientific : NumberStyle.letters,
  );
}
