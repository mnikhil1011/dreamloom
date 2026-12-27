import 'dart:math' as math;

import '../../config/choices.dart';
import '../../config/balance.dart';
import '../../config/moon_tree.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'landmarks.dart';
import 'perks.dart';
import 'seeded.dart';
import 'taps.dart';
import 'unlocks.dart';

/// What each step of the flow can do now, and what the town earns. Rates
/// are in base value per second (before the multipliers); [income] is in
/// dreamlight per second.
class StationRates {
  const StationRates({
    required this.well,
    required this.looms,
    required this.post,
    required this.multiplier,
  });

  /// Moonlight the well gathers per second.
  final double well;

  /// Each loom's spinning capacity (0 for looms not counted).
  final List<double> looms;

  /// Dreams the Post delivers per second (0 before it is built).
  final double post;

  /// Global, time, Loomworks and Market multipliers on delivered dreams.
  final double multiplier;

  double get loomsTotal => looms.fold(0.0, (a, b) => a + b);

  /// The steady flow through the town: its slowest step.
  double get flow => math.min(well, math.min(loomsTotal, post));

  /// Dreamlight per second.
  double get income => clampValue(flow * multiplier);

  /// The station that limits income (the first of the slowest, in flow
  /// order).
  StationId get bottleneck {
    final l = loomsTotal;
    if (well <= l && well <= post) return StationId.well;
    if (l <= post) return StationId.looms;
    return StationId.post;
  }

  /// A flow station's rate as a share of the fastest one (for gauges).
  double share(StationId id) {
    final top = math.max(well, math.max(loomsTotal, post));
    if (top <= 0) return 0;
    return switch (id) {
          StationId.well => well,
          StationId.looms => loomsTotal,
          StationId.post => post,
          _ => 0.0,
        } /
        top;
  }
}

/// The result of running the automated flow for a while.
class FlowRun {
  const FlowRun({
    required this.well,
    required this.porch,
    required this.woven,
    required this.delivered,
    required this.phases,
  });

  /// Stocks at the end.
  final double well;
  final double porch;

  /// Moonlight spun into dreams, and dreams delivered (base value).
  final double woven;
  final double delivered;

  /// (start offset s, length s, delivery rate) of each phase, so the
  /// caller can weigh deliveries by time-varying multipliers exactly.
  final List<(double, double, double)> phases;
}

/// The dream pipeline: Moon Well -> looms -> (Loomworks) -> Dream Post,
/// sold at Market prices. Pure formulas and the flow solver; actions are
/// in stations.dart.
abstract final class Pipeline {
  // --------------------------------------------------------------- scale

  /// A keeper's level multiplies its station's rate.
  static double keeperMultiplier(StationState st) => st.keeper
      ? math.pow(Stations.keeperLevelBonus, st.keeperLevel - 1).toDouble()
      : 1;

  /// The well and the Post twice as fast at each of the steps the looms
  /// have too (Balance.milestoneLevels).
  static double milestones(int level) {
    var m = 1.0;
    for (final l in Balance.milestoneLevels) {
      if (level < l) break;
      m *= 2;
    }
    return m;
  }

  static double _grown(int level) =>
      LevelCurves.rate[level.clamp(1, Balance.maxLevel)] * milestones(level);

  // ---------------------------------------------------------------- well

  static int wellLevel(GameState s) => math.max(1, s.well.level);

  static double _wellRateAtLevel(GameState s, int level) => clampValue(
    Stations.wellBaseRate *
        _grown(level) *
        keeperMultiplier(s.well) *
        Perks.value(s, PerkEffect.wellRateMult),
  );

  /// Moonlight per second at the well's level, keeper and perks.
  static double wellRate(GameState s) => clampValue(
    _wellRateAtLevel(s, wellLevel(s)) * LandmarkRules.flow(s, StationId.well),
  );

  /// The bucket's capacity.
  static double wellCap(GameState s) => clampValue(
    wellRate(s) *
        Stations.wellCapSeconds *
        Perks.value(s, PerkEffect.stockCapMult),
  );

  // ---------------------------------------------------------------- post

  /// Whether the Post (Tide Dock, Wind Lift) is built or due.
  static bool postOpen(GameState s) =>
      s.post.level > 0 || UnlockRules.isOpen(s, 'post');

  static int postLevel(GameState s) =>
      postOpen(s) ? math.max(1, s.post.level) : 0;

  static int carriers(GameState s) =>
      postOpen(s) ? math.max(Stations.startCarriers, s.post.carriers) : 0;

  static double _loadAtLevel(GameState s, int level) => clampValue(
    Stations.postBaseLoad *
        _grown(level) *
        keeperMultiplier(s.post) *
        Perks.value(s, PerkEffect.carrierLoadMult),
  );

  /// Dreams one carrier takes per round.
  static double carrierLoad(GameState s) => postOpen(s)
      ? clampValue(
          _loadAtLevel(s, postLevel(s)) *
                  LandmarkRules.flow(s, StationId.post) +
              Perks.value(s, PerkEffect.carrierLoadAdd),
        )
      : 0;

  /// Seconds per delivery round.
  static double tripSeconds(GameState s) =>
      Stations.postTripSeconds / (1 + Stations.speedStep * s.post.speed);

  /// Dreams one round takes (every carrier).
  static double roundLoad(GameState s) =>
      clampValue(carriers(s) * carrierLoad(s));

  /// Dreams per second the Post delivers when it runs non-stop (before
  /// the Bottler, wind, skills and lanterns).
  static double postRate(GameState s) =>
      clampValue(roundLoad(s) / tripSeconds(s));

  // --------------------------------------------------------------- looms

  /// Capacity of every owned loom, or only those with a helper.
  static double loomsCapacity(GameState s, {bool automatedOnly = false}) {
    var total = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (automatedOnly && !s.looms[i].hasHelper) continue;
      total += Economy.loomCapacity(s, i);
    }
    return clampValue(total);
  }

  /// The porches hold this much (at least two rounds of the Post).
  static double porchCap(GameState s) => clampValue(
    math.max(loomsCapacity(s) * Stations.porchCapSeconds, roundLoad(s) * 2) *
        Perks.value(s, PerkEffect.stockCapMult),
  );

  // ----------------------------------------------------------- Loomworks

  static bool worksOpen(GameState s) => UnlockRules.isOpen(s, 'works');

  /// Whether the Loomworks line runs at [ms]: a Foreman, or a hand run.
  static bool lineRunning(GameState s, int ms) =>
      worksOpen(s) &&
      (s.station(StationId.works).keeper ||
          ms < s.station(StationId.works).runEndMs);

  /// How far machine [m] counts: its levels, and more for the one picked
  /// for the machine spot (1.9).
  static int machineLevel(GameState s, Machine m) =>
      s.station(StationId.works).track(m) +
      (worksOpen(s) &&
              Choices.machineOf(s.growth.picks[Choices.works] ?? '') == m
          ? Choices.machineLevels
          : 0);

  /// The Polisher's value multiplier while the line runs.
  static double polish(GameState s) =>
      1 + Stations.polishPerLevel * machineLevel(s, Machine.polisher);

  /// The Bottler's batch multiplier on the Post while the line runs.
  static double bottle(GameState s) =>
      1 + Stations.bottlePerLevel * machineLevel(s, Machine.bottler);

  // -------------------------------------------------------------- Market

  static bool marketOpen(GameState s) => UnlockRules.isOpen(s, 'market');

  static int pricePeriod(int ms) =>
      (ms / (Stations.priceMinutes * 60000)).floor();

  /// Price of dream kind (loom) [i] in [period]: seeded, the same for
  /// everyone.
  static double priceOf(GameState s, int i, int period) =>
      Stations.priceMin +
      (Stations.priceMax - Stations.priceMin) *
          Seeded.unit(period, i + 8 * s.town, 909);

  /// The dream kind the market features at [ms]: the Stallkeeper picks
  /// the best price among owned looms; otherwise the player's choice.
  static int featured(GameState s, int ms) {
    final m = s.station(StationId.market);
    if (!m.keeper) {
      final c = m.choice;
      return c >= 0 && c < s.looms.length && s.looms[c].owned ? c : -1;
    }
    return bestKind(s, ms);
  }

  /// The owned dream kind with the best market factor at [ms].
  static int bestKind(GameState s, int ms) {
    var best = -1;
    var top = 1.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned) continue;
      final f = marketFactorFor(s, i, ms);
      if (f > top) {
        top = f;
        best = i;
      }
    }
    return best;
  }

  /// The market's income factor if kind [i] is featured at [ms]: that
  /// kind's share of the spinning sells at its price, never below 1.
  static double marketFactorFor(GameState s, int i, int ms) {
    if (!marketOpen(s) || i < 0 || i >= s.looms.length) return 1;
    final total = loomsCapacity(s);
    if (total <= 0) return 1;
    final share = Economy.loomCapacity(s, i) / total;
    final level = math.max(1, s.station(StationId.market).level);
    final price =
        priceOf(s, i, pricePeriod(ms)) +
        Stations.marketLevelBonus * (Stations.power(level) - 1);
    return 1 + share * math.max(0.0, price - 1);
  }

  /// The market's income factor at [ms].
  static double marketFactor(GameState s, int ms) =>
      marketFactorFor(s, featured(s, ms), ms);

  /// Loomworks and Market multipliers on delivered dreams at [ms].
  static double valueFactor(GameState s, int ms) =>
      (lineRunning(s, ms) ? polish(s) : 1) * marketFactor(s, ms);

  // -------------------------------------------------------- time effects

  /// Isles wind (Wind Lift speed) at [ms]: a seeded gust value that holds
  /// for [Stations.windGustSeconds]. 1 elsewhere.
  static double windAt(GameState s, int ms) =>
      s.townDef.twist == TownTwist.winds ? windOfGust(gustOf(ms)) : 1;

  static int gustOf(int ms) => (ms / (Stations.windGustSeconds * 1000)).floor();

  static double windOfGust(int gust) =>
      Stations.windMin +
      (Stations.windMax - Stations.windMin) * Seeded.unit(gust, 4242);

  /// The town's best helper card rarity and total card levels.
  static ({int rarity, int levels}) townCards(GameState s) {
    var rarity = 0;
    var levels = 0;
    for (final def in s.townDef.looms) {
      final c = s.cards[def.id];
      if (c == null || c.level <= 0) continue;
      rarity = math.max(rarity, c.rarity);
      levels += c.level;
    }
    return (rarity: rarity, levels: levels);
  }

  /// A keeper skill's multiplier: the base plus the town's card levels.
  static double skillMultiplier(GameState s) {
    final bonus =
        (townCards(s).levels ~/ Stations.skillLevelsStep) *
        Stations.skillMultPerLevels;
    return Stations.skillMultiplier +
        math.min(Stations.skillMultMaxBonus, bonus);
  }

  /// How long a keeper skill lasts: the base plus the town's best card
  /// rarity, and perks.
  static double skillSeconds(GameState s) =>
      (Stations.skillSeconds +
          Stations.skillSecondsPerRarity * townCards(s).rarity) *
      Perks.value(s, PerkEffect.skillDurationMult);

  /// Recharge time of [id]'s skill: shorter with perks and keeper levels.
  static double skillCooldown(GameState s, StationId id) {
    final level = id == StationId.looms ? 1 : s.station(id).keeperLevel;
    final cut = math.min(
      0.5,
      Stations.skillCooldownPerKeeperLevel * math.max(0, level - 1),
    );
    return Stations.skillCooldownSeconds *
        Perks.value(s, PerkEffect.skillCooldownMult) *
        (1 - cut);
  }

  static bool skillActive(GameState s, StationId id, int ms) =>
      ms < s.station(id).skillEndMs;

  static bool lanternActive(GameState s, StationId id, int ms) =>
      ms < s.station(id).boostEndMs;

  /// Skill and lantern multiplier of a flow station at [ms].
  static double boostFactor(GameState s, StationId id, int ms) =>
      (skillActive(s, id, ms) ? skillMultiplier(s) : 1) *
      (lanternActive(s, id, ms) ? Stations.lanternMultiplier : 1);

  /// What changes a station's speed only while the game is open: jams and
  /// mist, and the player's taps.
  static double liveFactor(GameState s, int ms, {StationId? id, int? loom}) =>
      slowFactor(s, ms, id: id, loom: loom) *
      TapRules.factor(s, TapRules.idOf(id, loom), ms);

  /// Jams (Loomworks) and mist (Nightmare Edge) slow a station, online
  /// only: [id] for the well or the Post, [loom] for one loom.
  static double slowFactor(GameState s, int ms, {StationId? id, int? loom}) {
    var f = 1.0;
    for (final m in s.moments.active) {
      if (m.untilMs <= ms) continue;
      final hit = loom != null
          ? m.jammedLoom == loom
          : id != null && m.target == id.index;
      if (!hit) continue;
      if (m.kind == MomentKind.jammedLoom) f *= Moments.jamFactor;
      if (m.kind == MomentKind.mist &&
          ms - m.sinceMs >=
              Stations.mistGraceSeconds *
                  1000 *
                  Perks.value(s, PerkEffect.wardSecondsMult)) {
        f *= Stations.mistDim;
      }
    }
    return f;
  }

  // ------------------------------------------------------- steady state

  /// The flow's rates. With [automatedOnly], stations without a keeper
  /// count as stopped (what the town makes on its own, and while away).
  /// [ms] adds the skills, lanterns, jams, mist, Bottler and wind at that
  /// moment.
  static StationRates rates(
    GameState s, {
    bool automatedOnly = false,
    int? ms,
    double multiplier = 1,
  }) {
    final well = automatedOnly && !s.well.keeper
        ? 0.0
        : wellRate(s) *
              (ms == null
                  ? 1
                  : boostFactor(s, StationId.well, ms) *
                        liveFactor(s, ms, id: StationId.well));
    final loomBoost = ms == null ? 1.0 : boostFactor(s, StationId.looms, ms);
    final looms = [
      for (var i = 0; i < s.looms.length; i++)
        automatedOnly && !s.looms[i].hasHelper
            ? 0.0
            : Economy.loomCapacity(s, i) *
                  loomBoost *
                  (ms == null ? 1 : liveFactor(s, ms, loom: i)),
    ];
    final post = automatedOnly && !s.post.keeper
        ? 0.0
        : postRate(s) * (ms == null ? 1 : postFactor(s, ms));
    return StationRates(
      well: clampValue(well),
      looms: List.unmodifiable(looms),
      post: clampValue(post),
      multiplier: multiplier,
    );
  }

  /// Everything that speeds up or slows the Post at [ms].
  static double postFactor(GameState s, int ms) =>
      boostFactor(s, StationId.post, ms) *
      liveFactor(s, ms, id: StationId.post) *
      windAt(s, ms) *
      (lineRunning(s, ms) ? bottle(s) : 1);

  /// Steady base flow per second (see [rates]).
  static double flow(GameState s, {required bool automatedOnly}) =>
      rates(s, automatedOnly: automatedOnly).flow;

  /// Rates now, with every multiplier: what the UI shows. By default the
  /// town as if every station ran; [automatedOnly] for what it makes on
  /// its own.
  static StationRates ratesAt(
    GameState s,
    DateTime now, {
    bool automatedOnly = false,
  }) {
    final ms = now.millisecondsSinceEpoch;
    final boosted = ms < s.boostEndMs;
    return rates(
      s,
      automatedOnly: automatedOnly,
      ms: ms,
      multiplier:
          Economy.globalMultiplier(s, boosted: boosted) *
          Economy.timeMultiplier(s, now) *
          valueFactor(s, ms),
    );
  }

  /// Extra dreamlight per second [after] would make compared with [s]
  /// (both as if every station ran): what an upgrade would add.
  static double gain(GameState s, GameState after, DateTime now) =>
      ratesAt(after, now).income - ratesAt(s, now).income;

  // ------------------------------------------------------------ solver

  /// Runs the automated flow for [seconds] at constant rates: the well
  /// gathers [gather] into its bucket ([wellStock] of [wellCap]), the
  /// looms spin up to [spin] from it onto the porches ([porch] of
  /// [porchCap]), and the Post delivers up to [deliver] from them. Exact:
  /// the time is split where a stock fills up or runs dry.
  static FlowRun run({
    required double wellStock,
    required double wellCap,
    required double porch,
    required double porchCap,
    required double gather,
    required double spin,
    required double deliver,
    required double seconds,
  }) {
    final wc = math.max(0.0, wellCap);
    final pc = math.max(0.0, porchCap);
    var w = wellStock.clamp(0.0, wc);
    var p = porch.clamp(0.0, pc);
    var left = seconds;
    var t = 0.0;
    var woven = 0.0;
    var delivered = 0.0;
    final phases = <(double, double, double)>[];
    const eps = 1e-12;
    for (var guard = 0; guard < 24 && left > 0; guard++) {
      final wEmpty = w <= wc * eps;
      final wFull = w >= wc * (1 - eps);
      final pEmpty = p <= pc * eps;
      final pFull = p >= pc * (1 - eps);
      var u = wEmpty ? math.min(spin, gather) : spin;
      if (pFull) u = math.min(u, deliver);
      final d = pEmpty ? math.min(deliver, u) : deliver;
      final g = wFull ? math.min(gather, u) : gather;
      final dw = g - u;
      final dp = u - d;
      // Time until the next stock reaches empty or full.
      var step = left;
      var event = 0; // 1: the well, 2: the porch.
      double? wTarget;
      double? pTarget;
      if (dw < 0 && !wEmpty) {
        final tt = w / -dw;
        if (tt < step) (step, event, wTarget) = (tt, 1, 0.0);
      } else if (dw > 0 && !wFull) {
        final tt = (wc - w) / dw;
        if (tt < step) (step, event, wTarget) = (tt, 1, wc);
      }
      if (dp < 0 && !pEmpty) {
        final tt = p / -dp;
        if (tt < step) (step, event, pTarget) = (tt, 2, 0.0);
      } else if (dp > 0 && !pFull) {
        final tt = (pc - p) / dp;
        if (tt < step) (step, event, pTarget) = (tt, 2, pc);
      }
      w = event == 1 ? wTarget! : (w + dw * step).clamp(0.0, wc);
      p = event == 2 ? pTarget! : (p + dp * step).clamp(0.0, pc);
      woven += u * step;
      delivered += d * step;
      if (d > 0 && step > 0) phases.add((t, step, d));
      t += step;
      left -= step;
      if (event == 0) break;
    }
    return FlowRun(
      well: w,
      porch: p,
      woven: clampValue(woven),
      delivered: clampValue(delivered),
      phases: phases,
    );
  }

  // ------------------------------------------------------- online tick

  /// One tick of the pipeline: hand cycles of the well, looms and Post
  /// finish, then the keepers' flow runs for [dt]. Returns the new state
  /// (stocks, cycles, woven count) and what was delivered in base value;
  /// the caller pays it at the current multipliers.
  static ({
    GameState state,
    double delivered,
    List<double> perLoom,
    int manualPayouts,
    double loomSeconds,
  })
  tick(GameState s, double dt, int ms) {
    var wellSt = s.well;
    var postSt = s.post;
    var stock = wellSt.stock;
    var porch = s.porch;
    final wCap = wellCap(s);
    final pCap = porchCap(s);
    final produced = List<double>.filled(s.looms.length, 0);
    var delivered = 0.0;
    var manualPayouts = 0;
    var perfectSpins = 0;
    var luckySpins = 0;
    var loomSeconds = 0.0;
    final wellNow =
        wellRate(s) *
        boostFactor(s, StationId.well, ms) *
        liveFactor(s, ms, id: StationId.well);
    final loomBoost = boostFactor(s, StationId.looms, ms);
    final postNow = postOpen(s) ? postFactor(s, ms) : 0.0;

    var extraDraws = 0;
    var extraRounds = 0;
    // A hand draw at the well; a queued tap starts the next one.
    if (!wellSt.keeper && wellSt.running) {
      final p = wellSt.progress + dt;
      if (p >= Stations.wellCycleSeconds) {
        // The very first draw fills the bucket: a tap worth making.
        final first =
            s.tutorialStep < GameState.tutorialDone && s.stats.wellDraws <= 1;
        stock = first
            ? wCap
            : math.min(wCap, stock + wellNow * Stations.wellCycleSeconds);
        wellSt = wellSt.copyWith(progress: 0, running: false);
      } else {
        wellSt = wellSt.copyWith(progress: p);
      }
    }
    if (!wellSt.keeper && !wellSt.running && wellSt.queued > 0) {
      wellSt = wellSt.copyWith(
        running: true,
        progress: 0,
        queued: wellSt.queued - 1,
      );
      extraDraws++;
    }

    // Hand spins at the looms; helper looms only animate here.
    final looms = List<LoomState>.of(s.looms);
    for (var i = 0; i < looms.length; i++) {
      final loom = looms[i];
      if (!loom.owned) continue;
      final cycle = Economy.milestoneEffect(
        Economy.loomDef(s, i),
        loom.level,
      ).cycle;
      if (loom.hasHelper) {
        looms[i] = loom.copyWith(
          progress: (loom.progress + dt) % cycle,
          running: true,
        );
      } else if (loom.running) {
        loomSeconds += math.min(dt, math.max(0.0, cycle - loom.progress));
        final p = loom.progress + dt;
        if (p >= cycle) {
          final want =
              Economy.basePerCycle(s, i) *
              loomBoost *
              liveFactor(s, ms, loom: i);
          final take = math.max(
            0.0,
            math.min(want, math.min(stock, pCap - porch)),
          );
          // Perfect taps and lucky spins make more dreams of the same
          // moonlight, as far as the porch holds them.
          final lucky =
              take > 0 &&
              Seeded.below(SpinLuck.luckyOneIn, s.installMs ~/ 1000, ms, i) ==
                  0;
          final made = math.min(
            pCap - porch,
            take *
                (loom.perfect ? SpinLuck.perfectBonus : 1) *
                (lucky ? SpinLuck.luckyBonus : 1),
          );
          stock -= take;
          porch += made;
          produced[i] += made;
          manualPayouts++;
          if (loom.perfect && take > 0) perfectSpins++;
          if (lucky) luckySpins++;
          looms[i] = loom.copyWith(
            progress: 0,
            running: false,
            doneMs: ms,
            perfect: false,
            luckyMs: lucky ? ms : null,
          );
        } else {
          looms[i] = loom.copyWith(progress: p);
        }
      }
      // A queued spin starts as soon as the loom is free and the bucket
      // holds moonlight.
      final now = looms[i];
      if (!now.hasHelper && !now.running && now.queued > 0 && stock > 0) {
        looms[i] = now.copyWith(
          running: true,
          progress: 0,
          queued: now.queued - 1,
        );
      }
    }

    // A hand-sent delivery round.
    if (!postSt.keeper && postSt.running) {
      final p = postSt.progress + dt;
      if (p >= tripSeconds(s)) {
        final amount = math.min(porch, roundLoad(s) * postNow);
        porch -= amount;
        delivered += amount;
        postSt = postSt.copyWith(progress: 0, running: false);
      } else {
        postSt = postSt.copyWith(progress: p);
      }
    }
    if (!postSt.keeper && !postSt.running && postSt.queued > 0 && porch > 0) {
      postSt = postSt.copyWith(
        running: true,
        progress: 0,
        queued: postSt.queued - 1,
      );
      extraRounds++;
    }

    // The keepers' flow.
    var spin = 0.0;
    final caps = List<double>.filled(s.looms.length, 0);
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].hasHelper) continue;
      caps[i] =
          Economy.loomCapacity(s, i) * loomBoost * liveFactor(s, ms, loom: i);
      spin += caps[i];
    }
    final run = Pipeline.run(
      wellStock: stock,
      wellCap: wCap,
      porch: porch,
      porchCap: pCap,
      gather: wellSt.keeper ? wellNow : 0,
      spin: spin,
      deliver: postSt.keeper ? postRate(s) * postNow : 0,
      seconds: dt,
    );
    if (spin > 0) {
      for (var i = 0; i < caps.length; i++) {
        produced[i] += run.woven * caps[i] / spin;
      }
      final helpers = caps.where((c) => c > 0).length;
      loomSeconds += helpers * dt * math.min(1.0, run.woven / (spin * dt));
    }
    delivered += run.delivered;
    final totalProduced = produced.fold(0.0, (a, b) => a + b);
    final perLoom = [
      for (final p in produced)
        totalProduced > 0 ? delivered * p / totalProduced : 0.0,
    ];
    final next = s
        .copyWith(
          looms: List.unmodifiable(looms),
          porch: run.porch,
          stats: totalProduced > 0 || extraDraws > 0 || extraRounds > 0
              ? s.stats.copyWith(
                  woven: clampValue(s.stats.woven + totalProduced),
                  wellDraws: s.stats.wellDraws + extraDraws,
                  deliveries: s.stats.deliveries + extraRounds,
                  perfectSpins: s.stats.perfectSpins + perfectSpins,
                  luckySpins: s.stats.luckySpins + luckySpins,
                )
              : null,
        )
        .withStation(StationId.well, wellSt.copyWith(stock: run.well))
        .withStation(StationId.post, postSt);
    return (
      state: next,
      delivered: delivered,
      perLoom: perLoom,
      manualPayouts: manualPayouts,
      loomSeconds: loomSeconds,
    );
  }

  // ------------------------------------------------------------ offline

  /// Runs the keepers' flow over [seconds] from [startMs] (time away).
  /// Jams and mist don't happen while away. Skills, lanterns, a hand run
  /// of the Loomworks line, Market price changes and Isles gusts that
  /// change partway through split the time exactly. Returns the end
  /// stocks, the dreams woven, the delivery phases (start in seconds after
  /// [startMs], length s, rate x value factor) and each helper loom's share.
  static ({
    double well,
    double porch,
    double woven,
    List<(double, double, double)> phases,
    List<double> loomShare,
  })
  offline(GameState s, int startMs, double seconds) {
    final cuts = <double>{0, seconds};
    void cut(int endMs) {
      final at = (endMs - startMs) / 1000;
      if (at > 0 && at < seconds) cuts.add(at);
    }

    void periodic(double periodSeconds) {
      if (seconds <= 0) return;
      final periodMs = (periodSeconds * 1000).round();
      final first = startMs ~/ periodMs + 1;
      final last = (startMs + (seconds * 1000).round()) ~/ periodMs;
      for (var g = first; g <= last; g++) {
        cut(g * periodMs);
      }
    }

    for (final id in flowStations) {
      cut(s.station(id).skillEndMs);
      cut(s.station(id).boostEndMs);
    }
    cut(s.station(StationId.works).runEndMs);
    if (s.townDef.twist == TownTwist.winds) {
      periodic(Stations.windGustSeconds);
    }
    if (marketOpen(s)) periodic(Stations.priceMinutes * 60);
    final points = cuts.toList()..sort();
    // Moments and taps don't run while away.
    final away = TapRules.still(s)
        .copyWith(moments: s.moments.copyWith(active: const []));
    var w = s.well.stock;
    var p = s.porch;
    var woven = 0.0;
    final phases = <(double, double, double)>[];
    final wCap = wellCap(s);
    final pCap = porchCap(s);
    final caps = [
      for (var i = 0; i < s.looms.length; i++)
        s.looms[i].hasHelper ? Economy.loomCapacity(s, i) : 0.0,
    ];
    final spinBase = caps.fold(0.0, (a, b) => a + b);
    for (var k = 0; k + 1 < points.length; k++) {
      final a = points[k];
      final b = points[k + 1];
      final mid = startMs + ((a + b) / 2 * 1000).round();
      final run = Pipeline.run(
        wellStock: w,
        wellCap: wCap,
        porch: p,
        porchCap: pCap,
        gather: s.well.keeper
            ? wellRate(s) * boostFactor(s, StationId.well, mid)
            : 0,
        spin: spinBase * boostFactor(s, StationId.looms, mid),
        deliver: s.post.keeper && postOpen(s)
            ? postRate(s) * postFactor(away, mid)
            : 0,
        seconds: b - a,
      );
      w = run.well;
      p = run.porch;
      woven += run.woven;
      final value = valueFactor(s, mid);
      for (final (t, len, rate) in run.phases) {
        phases.add((a + t, len, rate * value));
      }
    }
    return (
      well: w,
      porch: p,
      woven: clampValue(woven),
      phases: phases,
      loomShare: [for (final c in caps) spinBase > 0 ? c / spinBase : 0.0],
    );
  }

  /// Fits the well and the Post to the looms: the lowest levels at which
  /// both keep up with every owned loom running non-stop. Used by the
  /// save migration and at night start, so nobody starts bottlenecked by
  /// a station the old game didn't have.
  static ({int well, int post}) fitLevels(GameState s) {
    final need = loomsCapacity(s);
    var well = wellLevel(s);
    while (well < Balance.maxLevel && _wellRateAtLevel(s, well) < need) {
      well++;
    }
    var post = math.max(1, s.post.level);
    final n = math.max(Stations.startCarriers, s.post.carriers);
    final trip = tripSeconds(s);
    while (post < Balance.maxLevel && n * _loadAtLevel(s, post) / trip < need) {
      post++;
    }
    return (well: well, post: post);
  }
}
