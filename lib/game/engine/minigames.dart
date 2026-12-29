import 'dart:math' as math;

import '../../config/companions.dart';
import '../../config/content.dart';
import '../../config/minigames.dart';
import '../../config/moon_tree.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'growth.dart';
import 'perks.dart';
import 'pipeline.dart';
import 'rewards.dart';
import 'seeded.dart';

/// What finishing a play paid, for the result screen.
class MinigameResult {
  const MinigameResult(this.state, this.tier, {this.dreamlight = 0});

  final GameState state;

  /// Null when nothing was paid (no play in progress).
  final MinigameTier? tier;
  final double dreamlight;
}

/// Minigame buildings: building and upgrading them, plays (a
/// few held at a time, each coming back over real time), and paying a
/// play exactly once. The games themselves are UI.
abstract final class MinigameRules {
  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  static BuildingDef plotOf(MinigameDef def) =>
      Roster.byId[Roster.gameId(def.id)]!;

  /// Whether [def]'s building stands or can be built.
  static bool available(GameState s, MinigameDef def) =>
      def.shipped && GrowthRules.stage(s, plotOf(def)) != BuildingStage.locked;

  /// Plays held at most at the building's level.
  static int maxPlays(GameState s, MinigameDef def) {
    final level = math.max(1, s.minigame(def.id).level);
    final n = def.plays + def.extraPlaysPerLevel * (level - 1);
    return math.min(n, def.maxPlays ?? n);
  }

  /// Milliseconds for one play to come back.
  static int _rechargeMs(MinigameDef def) =>
      (def.refillHours * 3600000).round();

  /// Cost to build (level 0) or upgrade the building; null at max.
  static double? buildCost(GameState s, MinigameDef def) {
    final level = s.minigame(def.id).level;
    if (level >= Minigames.maxLevel) return null;
    final plot = plotOf(def);
    return level <= 0
        ? GrowthRules.buildCost(s, plot)
        : plot.cost / 2 * math.pow(Minigames.levelCostGrowth, level - 1);
  }

  /// Sends a builder to [id]'s plot, or makes it one level better.
  static GameState build(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null || !available(s, def)) return s;
    final st = refresh(s, def, now).minigame(id);
    if (!st.built) return GrowthRules.build(s, plotOf(def), now);
    final cost = buildCost(s, def);
    if (cost == null || cost > s.dreamlight) return s;
    var next = st.copyWith(level: st.level + 1);
    final max = maxPlays(
      s.copyWith(minigames: {...s.minigames, id: next}),
      def,
    );
    next = next.copyWith(
      plays: math.min(max, st.plays + def.extraPlaysPerLevel),
      held: true,
    );
    return GrowthRules.pay(
      s,
      cost,
    ).copyWith(minigames: Map.unmodifiable({...s.minigames, id: next}));
  }

  /// The builders are done: it opens with all its plays.
  static GameState open(GameState s, MinigameDef def) => s.copyWith(
    minigames: Map.unmodifiable({
      ...s.minigames,
      def.id: s
          .minigame(def.id)
          .copyWith(level: 1, plays: def.plays, rechargeMs: 0, held: true),
    }),
  );

  /// Recharges plays that came due (limited games). Same state when none.
  static GameState refresh(GameState s, MinigameDef def, DateTime now) {
    final st = s.minigame(def.id);
    final max = maxPlays(s, def);
    if (!st.built) return s;
    final ms = _ms(now);
    final step = _rechargeMs(def);
    var plays = math.min(st.plays, max);
    var at = st.rechargeMs;
    if (plays >= max) {
      at = 0;
    } else if (at == 0 || !st.held) {
      // Never waited, or it had no limit before 1.9: it starts full.
      plays = max;
      at = 0;
    } else if (at - ms > step) {
      // The clock moved back: start a fresh wait.
      at = ms + step;
    } else {
      while (at <= ms && plays < max) {
        plays++;
        at += step;
      }
      if (plays >= max) at = 0;
    }
    if (plays == st.plays && at == st.rechargeMs && st.held) return s;
    return s.copyWith(
      minigames: Map.unmodifiable({
        ...s.minigames,
        def.id: st.copyWith(plays: plays, rechargeMs: at, held: true),
      }),
    );
  }

  /// Every limited game's recharge (the Engine tick calls this).
  static GameState tick(GameState s, DateTime now) {
    var next = s;
    for (final def in Minigames.shipped) {
      next = refresh(next, def, now);
    }
    return next;
  }

  /// One extra play of a limited game (an offer's reward). It comes on top
  /// of the recharge, which goes on as it was.
  static GameState addPlay(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null || !s.minigame(id).built) return s;
    final next = refresh(s, def, now);
    final st = next.minigame(id);
    return next.copyWith(
      minigames: Map.unmodifiable({
        ...next.minigames,
        id: st.copyWith(plays: st.plays + 1),
      }),
    );
  }

  /// Plays left now (null: no such game).
  static int? playsLeft(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null) return null;
    return refresh(s, def, now).minigame(id).plays;
  }

  /// When the next play is back; null while there is one.
  static DateTime? readyAt(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null) return null;
    final st = refresh(s, def, now).minigame(id);
    return st.plays > 0 || st.rechargeMs == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(st.rechargeMs);
  }

  /// Whether a play started at [startedMs] is still open at [ms].
  static bool _open(int startedMs, int ms) =>
      startedMs > 0 &&
      ms >= startedMs &&
      ms - startedMs <= Minigames.playTimeoutMinutes * 60000;

  /// A play in progress (e.g. the app was killed during one): finish it
  /// with [finish].
  static bool inProgress(GameState s, String id, DateTime now) =>
      _open(s.minigame(id).startedMs, _ms(now));

  static bool canStart(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null || !available(s, def)) return false;
    final st = refresh(s, def, now).minigame(id);
    if (!st.built || inProgress(s, id, now)) return false;
    return st.plays > 0;
  }

  /// Uses a play (refused with none left, or while a
  /// play is in progress). A forgotten play past the timeout is forfeit.
  static GameState start(GameState s, String id, DateTime now) {
    if (!canStart(s, id, now)) return s;
    final def = Minigames.byId[id]!;
    final next = refresh(s, def, now);
    final st = next.minigame(id);
    final ms = _ms(now);
    final step = _rechargeMs(def);
    return next.copyWith(
      minigames: Map.unmodifiable({
        ...next.minigames,
        id: st.copyWith(
          startedMs: ms,
          runScore: 0,
          plays: st.plays - 1,
          rechargeMs: st.rechargeMs == 0 ? ms + step : st.rechargeMs,
        ),
      }),
    );
  }

  /// Saves the score of the play in progress so far (it only goes up). A
  /// play left open when the app was killed is finished with it.
  static GameState checkpoint(
    GameState s,
    String id,
    double score,
    DateTime now,
  ) {
    final st = s.minigame(id);
    if (!_open(st.startedMs, _ms(now))) return s;
    if (!score.isFinite || score <= st.runScore) return s;
    return s.copyWith(
      minigames: Map.unmodifiable({
        ...s.minigames,
        id: st.copyWith(runScore: score),
      }),
    );
  }

  /// The tier a score earns.
  static MinigameTier tierFor(MinigameDef def, double score) {
    if (score >= def.thresholds[2]) return MinigameTier.gold;
    if (score >= def.thresholds[1]) return MinigameTier.silver;
    return MinigameTier.bronze;
  }

  /// Ends the play in progress with [score] and pays its tier, exactly
  /// once: a second finish, or one with no play started, pays nothing.
  static MinigameResult finish(
    GameState s,
    String id,
    double score,
    DateTime now,
  ) {
    final def = Minigames.byId[id];
    if (def == null) return MinigameResult(s, null);
    final st = s.minigame(id);
    final ms = _ms(now);
    if (!_open(st.startedMs, ms)) {
      if (st.startedMs == 0) return MinigameResult(s, null);
      // Timed out (or a clock moved back): the play is forfeit.
      return MinigameResult(
        s.copyWith(
          minigames: Map.unmodifiable({
            ...s.minigames,
            id: st.copyWith(startedMs: 0, runScore: 0),
          }),
        ),
        null,
      );
    }
    final clean = score.isFinite && score > 0 ? score : 0.0;
    final tier = tierFor(def, clean);
    final partial = clean < def.thresholds[0];
    var next = s.copyWith(
      minigames: Map.unmodifiable({
        ...s.minigames,
        id: st.copyWith(
          startedMs: 0,
          runScore: 0,
          best: math.max(st.best, clean),
        ),
      }),
    );
    final paid = _pay(next, def, def.rewards[tier.index], st, now, partial);
    return MinigameResult(paid.$1, tier, dreamlight: paid.$2);
  }

  /// What the building's level and the companions make of a reward.
  static double _multiplier(GameState s, MinigameDef def, MinigameState st) {
    final m = 1 + Minigames.levelRewardBonus * (math.max(1, st.level) - 1);
    return switch (def.id) {
      'nightmare_run' => m * Perks.value(s, PerkEffect.runRewardMult),
      'bottle' => m * Perks.value(s, PerkEffect.bottleYieldMult),
      _ => m,
    };
  }

  /// The chance (0 to 1) that a play paid with [r] brings a rare dream.
  static double rareChance(GameState s, MinigameDef def, MinigameReward r) =>
      math.min(1, r.rareChance * _multiplier(s, def, s.minigame(def.id)));

  static (GameState, double) _pay(
    GameState s,
    MinigameDef def,
    MinigameReward r,
    MinigameState st,
    DateTime now,
    bool partial,
  ) {
    final ms = _ms(now);
    var m = _multiplier(s, def, st);
    if (partial) m *= 0.5;
    var next = s;
    final income = Economy.potentialIncome(s, boosted: ms < s.boostEndMs);
    final light = clampValue(income * r.incomeSeconds * m);
    if (light > 0) {
      next = next.copyWith(
        dreamlight: clampValue(next.dreamlight + light),
        totalEarned: clampValue(next.totalEarned + light),
      );
    }
    final seed = Seeded.hash(st.startedMs ~/ 1000, def.id.hashCode, 17);
    next = Rewards.grant(
      next,
      Reward(
        shards: (r.shards * m).round(),
        stars: (r.stars * m).round(),
        cards: r.cards,
        cardRarity: r.cardRarity,
      ),
      seed,
    );
    if (r.essence > 0) {
      next = addEssence(next, r.essence * m);
    }
    if (r.tamed > 0) {
      final wake = ms + (Companions.hatchHours * 3600000).round();
      final nook = [
        ...next.companions.nook,
        for (var i = 0; i < r.tamed; i++) wake,
      ];
      next = next.copyWith(
        companions: next.companions.copyWith(
          nook: List.unmodifiable(nook.take(Companions.nookSize)),
        ),
      );
      // A full Nook: the extra tamed nightmares become essence instead of
      // getting away.
      final overflow = nook.length - Companions.nookSize;
      if (overflow > 0) {
        next = addEssence(next, overflow * Companions.duplicateEssence * 1.0);
      }
    }
    if (r.boostMinutes > 0) {
      // A tamed nightmare powers the slowest station for a while.
      final slow = Pipeline.rates(next).bottleneck;
      final st = next.station(slow);
      final end =
          math.max(ms, st.boostEndMs) + (r.boostMinutes * 60000).round();
      next = next.withStation(slow, st.copyWith(boostEndMs: end));
    }
    if (r.rareChance > 0 && Seeded.unit(seed, 3) < r.rareChance * m) {
      // Due on the next tick.
      next = next.copyWith(
        rareMeter: math.max(next.rareMeter, next.rareNextAt),
      );
    }
    return (next, light);
  }

  /// Adds nightmare essence (Halo Drift's bonus included).
  static GameState addEssence(GameState s, double amount) {
    if (!amount.isFinite || amount <= 0) return s;
    final v = amount * Perks.value(s, PerkEffect.essenceMult);
    return s.copyWith(
      companions: s.companions.copyWith(
        essence: math.min(1e12, s.companions.essence + v),
      ),
    );
  }

  /// Average reward of one play at [scoreShare] of gold (the simulator's
  /// player), as a state change.
  static GameState simulatePlay(
    GameState s,
    String id,
    DateTime now, {
    double scoreShare = Minigames.simScoreShare,
  }) {
    final def = Minigames.byId[id];
    if (def == null) return s;
    final started = start(s, id, now);
    if (identical(started, s)) return s;
    return finish(
      started,
      id,
      def.thresholds[2] * scoreShare + 1e-9,
      now,
    ).state;
  }

  /// Stations a station boost can land on (for the UI's label).
  static StationId boostTarget(GameState s) => Pipeline.rates(s).bottleneck;
}
