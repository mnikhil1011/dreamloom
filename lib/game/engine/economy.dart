import 'dart:math' as math;

import '../../config/landmarks.dart';
import '../../config/tuning.dart';
import '../../config/balance.dart';
import '../../config/social.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../config/moon_tree.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'bedtime.dart';
import 'dunes.dart';
import 'decor.dart';
import 'helper_cards.dart';
import 'landmarks.dart';
import 'lucid_moments.dart';
import 'perks.dart';
import 'sleepsea.dart';
import 'stargarden.dart';
import 'trade.dart';
import 'pipeline.dart';
import 'town_rules.dart';
import 'social.dart';
import 'diary.dart';
import 'venues.dart';

/// Pure formulas from SPEC.md "Formulas". No state changes happen here.
abstract final class Economy {
  // A town loom (LoomDef.townLevel > 0) is bought as a building, then
  // grows level by level to Balance.maxLevel; every hundred levels its
  // price climbs at its own pace, and a level that brings a new look costs
  // more. A festival's looms keep the old, endless curve cost(n) = b g^n.

  /// Levels until (and without) the one that brings the next look.
  static int levelsToLook(int level) {
    for (final l in Tiers.levels) {
      if (l > level) return l - level - 1;
    }
    return 0;
  }

  /// Levels from [level] up to its next doubling; one before it where a
  /// builder has to put it up.
  static int levelsToStar(int level) {
    final look = math.max(1, levelsToLook(level));
    final star = nextMilestone(level);
    return star == null ? look : math.min(look, star - level);
  }

  /// Whether the next level of something at [level] is a new look.
  static bool lookNext(int level) =>
      level > 0 && level < Balance.maxLevel && levelsToLook(level) == 0;

  /// The price of the next level of a town loom at [level] >= 1, before
  /// looks.
  static double _townStep(LoomDef def, int level) {
    var v = def.baseCost;
    var from = 1;
    for (var t = 0; t < 3; t++) {
      final to = (t + 1) * 100;
      final g = def.growth + Balance.tierGrowth[t];
      if (level <= to) return v * math.pow(g, level - from);
      v *= math.pow(g, to - from);
      from = to;
    }
    return v;
  }

  static double levelCost(LoomDef def, int owned) {
    if (def.townLevel <= 0) {
      return clampCost(def.baseCost * math.pow(def.growth, owned));
    }
    if (owned <= 0) return def.buildCost;
    if (owned >= Balance.maxLevel) return double.infinity;
    return clampCost(
      _townStep(def, owned) * (Balance.lookCost[owned + 1] ?? 1),
    );
  }

  /// What [count] levels cost. A town loom never goes past its next look
  /// in one purchase: those levels cost infinity here.
  static double bulkCost(LoomDef def, int owned, int count) {
    if (count <= 0) return 0;
    if (def.townLevel <= 0) {
      final g = def.growth;
      return clampCost(
        def.baseCost * math.pow(g, owned) * (math.pow(g, count) - 1) / (g - 1),
      );
    }
    if (count == 1) return levelCost(def, owned);
    if (owned <= 0 || count > levelsToLook(owned)) return double.infinity;
    // No look between here and there, so no change of pace either.
    final first = _townStep(def, owned);
    final g = _townStep(def, owned + 1) / first;
    return clampCost(first * (math.pow(g, count) - 1) / (g - 1));
  }

  /// How many levels [cash] buys (a town loom: up to its next look).
  static int maxAffordable(LoomDef def, int owned, double cash) {
    if (cash.isNaN || cash <= 0) return 0;
    cash = math.min(cash, Balance.valueCap);
    final town = def.townLevel > 0;
    if (town && (owned <= 0 || lookNext(owned))) {
      return levelCost(def, owned) <= cash ? 1 : 0;
    }
    final room = town ? levelsToLook(owned) : 1 << 30;
    if (room <= 0) return 0;
    final first = town ? _townStep(def, owned) : levelCost(def, owned);
    if (!first.isFinite || first > cash) return 0;
    final g = town ? _townStep(def, owned + 1) / first : def.growth;
    final raw = math.log(cash * (g - 1) / first + 1) / math.log(g);
    if (!raw.isFinite) return 0;
    var k = math.min(room, raw.floor());
    // Floating point can land one off either way; nudge to the exact answer.
    while (k > 0 && bulkCost(def, owned, k) > cash) {
      k--;
    }
    while (k < room && bulkCost(def, owned, k + 1) <= cash) {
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
    final steps = def.townLevel > 0
        ? Balance.milestoneLevels
        : Balance.eventMilestones;
    for (final m in steps) {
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
  static LoomDef loomDef(GameState s, int index) {
    final def = s.townDef.looms[index];
    final l = s.looms[index];
    return l.rank == 0
        ? def
        : Landmarks.reborn(def, l.rank, math.max(1, l.since));
  }

  /// Helper cost for loom [index] in the current town, after perks.
  static double helperCostFor(GameState s, int index) =>
      loomDef(s, index).helperCost * Perks.value(s, PerkEffect.helperCostMult);

  /// Income bonus of each moonstone (0.05 plus perks).
  static double moonstoneBonus(GameState s) =>
      Balance.moonstoneBonus + Perks.value(s, PerkEffect.moonstoneBonusAdd);

  /// What a town building's levels add to everything the town makes: the
  /// ones that make no light themselves (Homes, Fun, Helpers).
  static double supportMultiplier(GameState s) {
    var m = 1.0;
    void add(int level) {
      if (level > 1) m += Stations.supportIncome * (level - 1);
    }

    for (final id in supportStations) {
      add(s.station(id).level);
    }
    for (final v in Venues.all) {
      add(s.venues.venue(v.id).level);
    }
    return m + Stations.supportIncome * LandmarkRules.supportLevels(s);
  }

  /// Multipliers that apply to every loom.
  static double globalMultiplier(GameState s, {required bool boosted}) {
    var m = 1 + moonstoneBonus(s) * s.moonstones;
    m *= supportMultiplier(s);
    if (s.goldenLoom) m *= Balance.goldenLoomMultiplier;
    m *= inviteMultiplier(s.friendsWhoCount);
    m *= Perks.value(s, PerkEffect.incomeMult);
    m *= Perks.value(s, PerkEffect.townIncomeMult, param: s.town);
    m *=
        SeaRules.townBonus(s) *
        GardenRules.townBonus(s) *
        TradeRules.townBonus(s);
    m *=
        DunesRules.townBonus(s) *
        VenueRules.music(s) *
        LandmarkRules.multiplier(s) *
        DecorRules.multiplier(s) *
        VenueRules.keepsakes(s) *
        VenueRules.archive(s) *
        DiaryRules.bonus(s) *
        BedtimeRules.income(s);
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
    return clampValue(
      def.output *
          loom.level *
          effect.multiplier *
          loomMultiplier(s, index) *
          Perks.value(s, PerkEffect.loomSpinMult),
    );
  }

  /// Loom [index]'s spinning capacity in base value per second: the most
  /// moonlight it can turn into dreams.
  static double loomCapacity(GameState s, int index) {
    final loom = s.looms[index];
    final old = loom.legacy > 0
        ? loom.legacy *
              loomMultiplier(s, index) *
              Perks.value(s, PerkEffect.loomSpinMult)
        : 0.0;
    if (!loom.owned) return old;
    final cycle = milestoneEffect(loomDef(s, index), loom.level).cycle;
    return basePerCycle(s, index) / cycle + old;
  }

  /// What loom [index] spins a second by itself, before cards and perks:
  /// what a landmark keeps of it.
  static double ownCapacity(GameState s, int index) {
    final loom = s.looms[index];
    if (!loom.owned) return 0;
    final def = loomDef(s, index);
    final e = milestoneEffect(def, loom.level);
    return clampValue(def.output * loom.level * e.multiplier / e.cycle);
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
            globalMultiplier(s, boosted: boosted) *
            Pipeline.valueFactor(s, 0),
      );

  /// How long helpers earn while the player is away, for everyone.
  static double offlineCapSeconds(GameState s) => Balance.offlineHours * 3600;

  /// The share of the playing income that comes in while away: always
  /// clearly less than playing.
  static double offlineShare(GameState s) {
    final help =
        Perks.value(s, PerkEffect.offlineMult) *
        VenueRules.away(s) *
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
