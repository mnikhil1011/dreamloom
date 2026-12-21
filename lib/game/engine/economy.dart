import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/moon_tree.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'helper_cards.dart';
import 'lucid_moments.dart';
import 'perks.dart';
import 'town_rules.dart';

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

  /// The definition of loom [index] in the current night's town.
  static LoomDef loomDef(GameState s, int index) => s.townDef.looms[index];

  /// Helper cost for loom [index] in the current town, after perks.
  static double helperCostFor(GameState s, int index) =>
      loomDef(s, index).helperCost * Perks.value(s, PerkEffect.helperCostMult);

  /// Income bonus of each moonstone (0.10 plus perks).
  static double moonstoneBonus(GameState s) =>
      Balance.moonstoneBonus + Perks.value(s, PerkEffect.moonstoneBonusAdd);

  static double loomUpgradeCost(LoomDef def, int upgradeIndex) =>
      def.baseCost * Balance.loomUpgradeCostFactors[upgradeIndex];

  /// Multipliers that apply to every loom.
  static double globalMultiplier(GameState s, {required bool boosted}) {
    var m = 1 + moonstoneBonus(s) * s.moonstones;
    m *= math.pow(Balance.globalUpgradeMultiplier, s.globalUpgrades);
    if (s.goldenLoom) m *= Balance.goldenLoomMultiplier;
    m *= inviteMultiplier(s.invite.friendsRewarded);
    m *= Perks.value(s, PerkEffect.incomeMult);
    m *= Perks.value(s, PerkEffect.townIncomeMult, param: s.town);
    if (boosted) m *= Balance.boostMultiplier;
    return m;
  }

  /// Multipliers that change with time: Harbour tides and a running lucid
  /// moment. Applied by the ticker and by offline time, not by the
  /// per-cycle figures shown on loom cards.
  static double timeMultiplier(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    return TownRules.timeMultiplier(s, ms) * LucidMoments.multiplierAt(s, ms);
  }

  /// Multipliers specific to loom [index]: its helper card level, Isle
  /// winds and the hand-spin perk for looms without a helper.
  static double loomMultiplier(GameState s, int index) {
    final loom = s.looms[index];
    var m = HelperCards.multiplier(s, loomDef(s, index).id);
    m *= TownRules.windMultiplier(s, index);
    if (!loom.hasHelper) m *= Perks.value(s, PerkEffect.manualMult);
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
    final def = loomDef(s, index);
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final effect = milestoneEffect(def, loom.level);
    final upgrades = math.pow(Balance.loomUpgradeMultiplier, loom.upgrades);
    return clampValue(
      def.output *
          loom.level *
          effect.multiplier *
          upgrades *
          loomMultiplier(s, index) *
          globalMultiplier(s, boosted: boosted),
    );
  }

  /// rate = o * L * M * U * (1 + 0.02 S) * B / t  (plus golden loom, invite
  /// and global upgrades), in dreamlight per second.
  static double loomRate(GameState s, int index, {required bool boosted}) {
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final cycle = milestoneEffect(loomDef(s, index), loom.level).cycle;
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

  /// S_total = floor(sqrt(E / divisor)).
  static int totalMoonstonesFor(double totalEarned) {
    if (totalEarned <= 0) return 0;
    return math.sqrt(totalEarned / Balance.moonstoneDivisor).floor();
  }

  /// Moonstones a Dawn would add now. The Dawn chorus perk counts
  /// lifetime earnings as if they were larger.
  static int dawnGain(GameState s) => math.max(
    0,
    totalMoonstonesFor(
          clampValue(
            s.totalEarned * Perks.value(s, PerkEffect.moonstoneYieldMult),
          ),
        ) -
        s.moonstones,
  );

  static bool canDawn(GameState s) => dawnGain(s) >= Balance.dawnMinGain;

  /// Offline cap in seconds for the player's cap level.
  static double offlineCapSeconds(GameState s) =>
      (Balance.offlineBaseCapHours +
          Balance.offlineCapStepHours * s.offlineCapLevel +
          Perks.value(s, PerkEffect.offlineCapHours)) *
      3600;

  /// Display string helper so widgets don't format directly.
  static String format(double v, GameState s) => formatNumber(
    v,
    style: s.settings.scientific ? NumberStyle.scientific : NumberStyle.letters,
  );
}
