import 'dart:math' as math;

import '../../config/tuning.dart';
import '../../config/balance.dart';
import '../../config/social.dart';
import '../../config/moon_tree.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'dunes.dart';
import 'helper_cards.dart';
import 'lucid_moments.dart';
import 'perks.dart';
import 'sleepsea.dart';
import 'stargarden.dart';
import 'pipeline.dart';
import 'town_rules.dart';
import 'social.dart';
import 'diary.dart';
import 'venues.dart';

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
    m *= inviteMultiplier(s.friendsWhoCount);
    m *= Perks.value(s, PerkEffect.incomeMult);
    m *= Perks.value(s, PerkEffect.townIncomeMult, param: s.town);
    m *= SeaRules.townBonus(s) * GardenRules.townBonus(s);
    m *=
        DunesRules.townBonus(s) *
        VenueRules.music(s) *
        VenueRules.keepsakes(s) *
        DiaryRules.bonus(s);
    if (boosted) m *= Balance.boostMultiplier;
    return m * Tuning.income.value;
  }

  /// Multipliers that change with time: Harbour tides and a running lucid
  /// moment. Applied by the ticker and by offline time, not by the
  /// per-cycle figures shown on loom cards.
  static double timeMultiplier(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    return TownRules.timeMultiplier(s, ms) *
        LucidMoments.multiplierAt(s, ms) *
        VenueRules.hurryAt(s, ms);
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

  /// Dreams (in base value, before the global multipliers) one cycle of
  /// loom [index] spins out of moonlight.
  static double basePerCycle(GameState s, int index) {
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
          Perks.value(s, PerkEffect.loomSpinMult),
    );
  }

  /// Loom [index]'s spinning capacity in base value per second: the most
  /// moonlight it can turn into dreams.
  static double loomCapacity(GameState s, int index) {
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final cycle = milestoneEffect(loomDef(s, index), loom.level).cycle;
    return basePerCycle(s, index) / cycle;
  }

  /// Dreamlight one completed cycle of loom [index] is worth once
  /// delivered.
  static double payoutPerCycle(
    GameState s,
    int index, {
    required bool boosted,
  }) => clampValue(
    basePerCycle(s, index) * globalMultiplier(s, boosted: boosted),
  );

  /// rate = o * L * M * U * (1 + 0.02 S) * B / t  (plus golden loom, invite
  /// and global upgrades), in dreamlight per second: what the loom earns
  /// when the well and the Post keep up with it.
  static double loomRate(GameState s, int index, {required bool boosted}) {
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final cycle = milestoneEffect(loomDef(s, index), loom.level).cycle;
    return payoutPerCycle(s, index, boosted: boosted) / cycle;
  }

  /// Income per second of the stations that run on their own (keepers):
  /// the pipeline's steady state, limited by its slowest step.
  static double automatedIncome(GameState s, {required bool boosted}) =>
      clampValue(
        Pipeline.flow(s, automatedOnly: true) *
            globalMultiplier(s, boosted: boosted),
      );

  /// Income per second if every station ran non-stop (as if every keeper
  /// were hired). Used to size rewards (nightmares, time warps, ad
  /// bonuses) so they stay useful before keepers are hired.
  static double potentialIncome(GameState s, {required bool boosted}) =>
      clampValue(
        Pipeline.flow(s, automatedOnly: false) *
            globalMultiplier(s, boosted: boosted),
      );

  /// S_total = floor(sqrt(E / divisor)), and slower past
  /// [Balance.moonstoneSoftCap].
  static int totalMoonstonesFor(double totalEarned) {
    if (totalEarned <= 0) return 0;
    // Capped so a runaway save can never overflow an int (and stall Dawn).
    var v = math.sqrt(totalEarned / Balance.moonstoneDivisor);
    const soft = Balance.moonstoneSoftCap;
    if (v > soft) {
      v = soft * math.pow(v / soft, Balance.moonstoneSoftPower);
    }
    return math.min(v, Balance.maxMoonstones).floor();
  }

  /// What must be earned in total for [stones] moonstones: the other way
  /// round.
  static double earnedForMoonstones(double stones) {
    const soft = Balance.moonstoneSoftCap;
    final v = stones <= soft
        ? stones
        : soft * math.pow(stones / soft, 1 / Balance.moonstoneSoftPower);
    return clampValue(v * v * Balance.moonstoneDivisor);
  }

  /// Moonstones a Dawn would add now. The Dawn chorus perk counts
  /// lifetime earnings as if they were larger.
  static int dawnGain(GameState s) => math.max(
    0,
    totalMoonstonesFor(
          clampValue(
            s.totalEarned *
                Perks.value(s, PerkEffect.moonstoneYieldMult) *
                Tuning.moonstones.value,
          ),
        ) -
        moonstonesFromDawns(s),
  );

  /// Lifetime earnings (totalEarned) at which the next Dawn opens: what
  /// [dawnGain] counts, the other way round.
  static double earnedForDawn(GameState s) =>
      earnedForMoonstones(
        (moonstonesFromDawns(s) + Balance.dawnMinGain).toDouble(),
      ) /
      (Perks.value(s, PerkEffect.moonstoneYieldMult) * Tuning.moonstones.value);

  /// The player's moonstones without the Dawn blessings' extra ones, which
  /// a Dawn must not take back.
  static int moonstonesFromDawns(GameState s) =>
      math.max(0, s.moonstones - s.offers.blessed);

  static bool canDawn(GameState s) => dawnGain(s) >= Balance.dawnMinGain;

  /// How long helpers earn while the player is away, for everyone.
  static double offlineCapSeconds(GameState s) => Balance.offlineHours * 3600;

  /// The share of the playing income that comes in while away: always
  /// clearly less than playing.
  static double offlineShare(GameState s) {
    final help =
        Perks.value(s, PerkEffect.offlineMult) *
        VenueRules.away(s) *
        (1 + Balance.offlineLevelBonus * s.offlineCapLevel) *
        (1 + Social.clanAway(s.social.clanLevel));
    const room = Balance.offlineShareMax - Balance.offlineShare;
    return Balance.offlineShareMax - room / math.max(1.0, help);
  }

  /// Display string helper so widgets don't format directly.
  static String format(double v, GameState s) => formatNumber(
    v,
    style: s.settings.scientific ? NumberStyle.scientific : NumberStyle.letters,
  );
}
