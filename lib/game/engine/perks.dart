import 'dart:math' as math;

import '../../config/collections.dart';
import '../../config/companions.dart';
import '../../config/town_ranks.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../model/game_state.dart';
import 'moon_tree.dart';

/// Combines the perks of owned Moon Tree nodes, completed rare-dream
/// sets, finished research and active companions. Multiplier effects multiply (1 when none); the rest add (0).
abstract final class Perks {
  static const Set<PerkEffect> _multipliers = {
    PerkEffect.incomeMult,
    PerkEffect.townIncomeMult,
    PerkEffect.manualMult,
    PerkEffect.offlineMult,
    PerkEffect.helperCostMult,
    PerkEffect.lucidFrequency,
    PerkEffect.nightmareRewardMult,
    PerkEffect.nightmareFrequency,
    PerkEffect.boostDurationMult,
    PerkEffect.commissionRewardMult,
    PerkEffect.rareDropMult,
    PerkEffect.buildTimeMult,
    PerkEffect.buildCostMult,
    PerkEffect.levelCostMult,
    PerkEffect.lookCostMult,
    PerkEffect.levelShardMult,
    PerkEffect.highTideMult,
    PerkEffect.wellRateMult,
    PerkEffect.carrierLoadMult,
    PerkEffect.loomSpinMult,
    PerkEffect.skillCooldownMult,
    PerkEffect.skillDurationMult,
    PerkEffect.stockCapMult,
    PerkEffect.lanternRechargeMult,
    PerkEffect.bottleYieldMult,
    PerkEffect.runRewardMult,
    PerkEffect.wardSecondsMult,
    PerkEffect.essenceMult,
  };

  static bool isMultiplier(PerkEffect e) => _multipliers.contains(e);

  /// Every active perk: owned skill nodes, completed sets, then finished
  /// Library research.
  static List<Perk> active(GameState s) => _cache(s).perks;

  /// Combined value of [effect]. For per-town effects pass the town as
  /// [param]; perks with another param are ignored.
  static double value(GameState s, PerkEffect effect, {int? param}) {
    final c = _cache(s);
    if (param == null) {
      return c.totals[effect] ?? (isMultiplier(effect) ? 1.0 : 0.0);
    }
    var v = isMultiplier(effect) ? 1.0 : 0.0;
    for (final p in c.perks) {
      if (p.effect != effect || p.param != param) continue;
      v = isMultiplier(effect) ? v * p.value : v + p.value;
    }
    return v;
  }

  /// Seconds between auto-buys, or null without the perk.
  static double? autoBuySeconds(GameState s) {
    double? best;
    for (final p in active(s)) {
      if (p.effect != PerkEffect.autoBuySeconds) continue;
      best = best == null ? p.value : math.min(best, p.value);
    }
    return best;
  }

  /// Sets whose six dreams have all been found.
  static List<DreamSet> completedSets(GameState s) => [
    for (final set in Collections.sets)
      if (set.dreams.every((d) => s.collection.contains(d.id))) set,
  ];

  static final Expando<_PerkCache> _bySkills = Expando('perks');

  static _PerkCache _cache(GameState s) {
    final hit = _bySkills[s.skills];
    if (hit != null &&
        identical(hit.collection, s.collection) &&
        identical(hit.research, s.research.done) &&
        identical(hit.companions, s.companions) &&
        identical(hit.moonRanks, s.moonRanks) &&
        hit.townRank == TownRanks.rank(s.growth.level)) {
      return hit;
    }
    final perks = <Perk>[
      for (final id in s.skills)
        if (MoonTree.byId[id] case final node?) node.perk,
      for (final set in completedSets(s)) set.bonus,
      for (final id in s.research.done)
        if (Research.byId[id] case final r?) r.perk,
      for (final id in s.companions.active)
        ...Companions.perksAt(id, s.companions.levelOf(id)),
      ...SkillRules.rankPerks(s),
      ...TownRanks.perks(TownRanks.rank(s.growth.level)),
    ];
    final totals = <PerkEffect, double>{};
    for (final p in perks) {
      final mult = isMultiplier(p.effect);
      final prev = totals[p.effect] ?? (mult ? 1.0 : 0.0);
      totals[p.effect] = mult ? prev * p.value : prev + p.value;
    }
    final cache = _PerkCache(
      s.collection,
      s.research.done,
      s.companions,
      s.moonRanks,
      TownRanks.rank(s.growth.level),
      perks,
      totals,
    );
    _bySkills[s.skills] = cache;
    return cache;
  }
}

class _PerkCache {
  _PerkCache(
    this.collection,
    this.research,
    this.companions,
    this.moonRanks,
    this.townRank,
    this.perks,
    this.totals,
  );

  final Set<String> collection;
  final Set<String> research;
  final CompanionsState companions;
  final Map<String, int> moonRanks;
  final int townRank;
  final List<Perk> perks;
  final Map<PerkEffect, double> totals;
}
