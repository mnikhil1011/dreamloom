import 'dart:math' as math;

import '../../config/companions.dart';
import '../../config/content.dart';
import '../../config/minigames.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'perks.dart';
import 'pipeline.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'unlocks.dart';

/// What finishing a play paid, for the result screen.
class MinigameResult {
  const MinigameResult(this.state, this.tier, {this.dreamlight = 0});

  final GameState state;

  /// Null when nothing was paid (no play in progress).
  final MinigameTier? tier;
  final double dreamlight;
}

/// Minigame buildings: building and upgrading them, plays (a daily
/// allowance that recharges over real time, or a cooldown), and paying a
/// play exactly once. The games themselves are UI.
abstract final class MinigameRules {
  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  /// Whether [def]'s building can be built (its district is open).
  static bool available(GameState s, MinigameDef def) =>
      def.shipped && UnlockRules.isOpen(s, def.unlock);

  /// Plays a day at the building's level (null: unlimited).
  static int? maxPlays(GameState s, MinigameDef def) {
    final per = def.playsPerDay;
    if (per == null) return null;
    final level = math.max(1, s.minigame(def.id).level);
    final n = per + def.extraPlaysPerLevel * (level - 1);
    return math.min(n, def.maxPlays ?? n);
  }

  /// Milliseconds for one play to recharge (a day's allowance over a day).
  static int _rechargeMs(GameState s, MinigameDef def) =>
      (86400000 / (def.playsPerDay ?? 1)).round();

  /// Cost to build (level 0) or upgrade the building; null at max.
  static double? buildCost(GameState s, MinigameDef def) {
    final level = s.minigame(def.id).level;
    if (level >= Minigames.maxLevel) return null;
    return def.buildCost * math.pow(Minigames.levelCostGrowth, level);
  }

  /// Builds [id]'s building, or upgrades it one level. A new building
  /// comes with a full day of plays.
  static GameState build(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null || !available(s, def)) return s;
    final cost = buildCost(s, def);
    if (cost == null || cost > s.dreamlight) return s;
    final st = refresh(s, def, now).minigame(id);
    var next = st.copyWith(level: st.level + 1);
    final max = maxPlays(
      s.copyWith(minigames: {...s.minigames, id: next}),
      def,
    );
    if (max != null) {
      next = next.copyWith(
        plays: st.built
            ? math.min(max, st.plays + def.extraPlaysPerLevel)
            : max,
      );
    }
    return s.copyWith(
      dreamlight: math.max(0, s.dreamlight - cost),
      minigames: Map.unmodifiable({...s.minigames, id: next}),
    );
  }

  /// Recharges plays that came due (limited games). Same state when none.
  static GameState refresh(GameState s, MinigameDef def, DateTime now) {
    final st = s.minigame(def.id);
    final max = maxPlays(s, def);
    if (!st.built || max == null) return s;
    final ms = _ms(now);
    final step = _rechargeMs(s, def);
    var plays = math.min(st.plays, max);
    var at = st.rechargeMs;
    if (plays >= max) {
      at = 0;
    } else if (at == 0 || at - ms > step) {
      // Not running, or the clock moved back: start a fresh wait.
      at = ms + step;
    } else {
      while (at <= ms && plays < max) {
        plays++;
        at += step;
      }
      if (plays >= max) at = 0;
    }
    if (plays == st.plays && at == st.rechargeMs) return s;
    return s.copyWith(
      minigames: Map.unmodifiable({
        ...s.minigames,
        def.id: st.copyWith(plays: plays, rechargeMs: at),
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
    if (def == null || !def.limited || !s.minigame(id).built) return s;
    final next = refresh(s, def, now);
    final st = next.minigame(id);
    return next.copyWith(
      minigames: Map.unmodifiable({
        ...next.minigames,
        id: st.copyWith(plays: st.plays + 1),
      }),
    );
  }

  /// Plays left now (null: unlimited).
  static int? playsLeft(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null || !def.limited) return null;
    return refresh(s, def, now).minigame(id).plays;
  }

  /// When the next play is ready (cooldown or recharge); null when now.
  static DateTime? readyAt(GameState s, String id, DateTime now) {
    final def = Minigames.byId[id];
    if (def == null) return null;
    final st = refresh(s, def, now).minigame(id);
    if (def.limited) {
      return st.plays > 0 || st.rechargeMs == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(st.rechargeMs);
    }
    return st.rechargeMs > _ms(now)
        ? DateTime.fromMillisecondsSinceEpoch(st.rechargeMs)
        : null;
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
    return def.limited ? st.plays > 0 : st.rechargeMs <= _ms(now);
  }

  /// Uses a play (refused with none left, during a cooldown, or while a
  /// play is in progress). A forgotten play past the timeout is forfeit.
  static GameState start(GameState s, String id, DateTime now) {
    if (!canStart(s, id, now)) return s;
    final def = Minigames.byId[id]!;
    final next = refresh(s, def, now);
    final st = next.minigame(id);
    final ms = _ms(now);
    final step = _rechargeMs(next, def);
    return next.copyWith(
      minigames: Map.unmodifiable({
        ...next.minigames,
        id: st.copyWith(
          startedMs: ms,
          runScore: 0,
          plays: def.limited ? st.plays - 1 : st.plays,
          rechargeMs: def.limited
              ? (st.rechargeMs == 0 ? ms + step : st.rechargeMs)
              : ms + (def.cooldownMinutes * 60000).round(),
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

  static (GameState, double) _pay(
    GameState s,
    MinigameDef def,
    MinigameReward r,
    MinigameState st,
    DateTime now,
    bool partial,
  ) {
    final ms = _ms(now);
    var m = 1 + Minigames.levelRewardBonus * (math.max(1, st.level) - 1);
    if (def.id == 'nightmare_run') {
      m *= Perks.value(s, PerkEffect.runRewardMult);
    } else if (def.id == 'bottle') {
      m *= Perks.value(s, PerkEffect.bottleYieldMult);
    }
    if (partial) m *= 0.5;
    var next = s;
    final income = Economy.potentialIncome(s, boosted: ms < s.boostEndMs);
    final light = clampValue(income * r.incomeSeconds * m);
    if (light > 0) {
      next = next.copyWith(
        dreamlight: clampValue(next.dreamlight + light),
        totalEarned: clampValue(next.totalEarned + light),
        runEarned: clampValue(next.runEarned + light),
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
