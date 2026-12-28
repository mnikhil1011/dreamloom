import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/growth.dart';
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
import 'unlocks.dart';

/// A worker on the map, for its badge and look: a station keeper, a
/// carrier, a loom helper.
class WorkerView {
  const WorkerView({
    required this.station,
    required this.name,
    required this.level,
    required this.rarity,
    required this.outfit,
    this.loom = -1,
  });

  final StationId station;

  /// For loom helpers: which loom (else -1).
  final int loom;
  final String name;

  /// Keeper level (helpers: their card's level, 0 without a card).
  final int level;

  /// The scarf colour: the best helper card rarity in town (or the loom's
  /// own card), null without one.
  final Rarity? rarity;

  /// New looks at levels 5, 10 and 25: 0 to 3.
  final int outfit;
}

/// Station actions: hand cycles, levels, carriers, machines, keepers,
/// keeper skills, lanterns, the Market's featured dream and Library
/// research. Refused actions return the same state object.
abstract final class StationRules {
  static int _ms(DateTime t) => t.millisecondsSinceEpoch;

  /// Whether station [id] is on the map (built or due).
  static bool isOpen(GameState s, StationId id) => switch (id) {
    StationId.well || StationId.looms => true,
    StationId.post => Pipeline.postOpen(s),
    _ => UnlockRules.isOpen(s, Unlocks.forStation(id)!.id),
  };

  /// The station's level, counting a due station as level 1.
  static int level(GameState s, StationId id) {
    final l = s.station(id).level;
    if (id == StationId.well || id == StationId.looms) return math.max(1, l);
    return isOpen(s, id) ? math.max(1, l) : 0;
  }

  // --------------------------------------------------------- hand cycles

  /// Starts a hand draw at the Moon Well (no Well-keeper).
  static GameState tapWell(GameState s, DateTime now) {
    final w = s.well;
    if (w.keeper) return s;
    if (w.running) {
      // Busy: the tap is saved and starts the next draw.
      if (w.queued >= StationState.maxQueue) return s;
      return s
          .withStation(StationId.well, w.copyWith(queued: w.queued + 1))
          .copyWith(stats: s.stats.copyWith(taps: s.stats.taps + 1));
    }
    return s
        .withStation(StationId.well, w.copyWith(running: true, progress: 0))
        .copyWith(
          stats: s.stats.copyWith(
            taps: s.stats.taps + 1,
            wellDraws: s.stats.wellDraws + 1,
          ),
        );
  }

  /// Sends a delivery round from the Post (no Postmaster; something on
  /// the porches).
  static GameState tapPost(GameState s, DateTime now) {
    final p = s.post;
    if (!Pipeline.postOpen(s) || p.keeper) return s;
    if (p.running) {
      if (p.queued >= StationState.maxQueue) return s;
      return s
          .withStation(StationId.post, p.copyWith(queued: p.queued + 1))
          .copyWith(stats: s.stats.copyWith(taps: s.stats.taps + 1));
    }
    if (s.porch <= 0) return s;
    return s
        .withStation(
          StationId.post,
          p.copyWith(
            running: true,
            progress: 0,
            level: math.max(1, p.level),
            carriers: math.max(Stations.startCarriers, p.carriers),
          ),
        )
        .copyWith(
          stats: s.stats.copyWith(
            taps: s.stats.taps + 1,
            deliveries: s.stats.deliveries + 1,
          ),
        );
  }

  /// Runs the Loomworks line for a while (no Foreman).
  static GameState runLine(GameState s, DateTime now) {
    final w = s.station(StationId.works);
    if (!Pipeline.worksOpen(s) || w.keeper || _ms(now) < w.runEndMs) return s;
    return s
        .withStation(
          StationId.works,
          w.copyWith(
            level: math.max(1, w.level),
            runEndMs: _ms(now) + (Stations.lineRunSeconds * 1000).round(),
          ),
        )
        .copyWith(stats: s.stats.copyWith(taps: s.stats.taps + 1));
  }

  // -------------------------------------------------------------- levels

  /// Cost of the next level of [id] (null at the max or for stations
  /// without levels: the looms, Loomworks).
  static double? levelCost(GameState s, StationId id) {
    final l = level(s, id);
    if (l <= 0) return null;
    switch (id) {
      case StationId.well || StationId.post:
        if (l >= Balance.maxLevel) return null;
        return Economy.clampCost(
          (id == StationId.well
                  ? Stations.wellBaseCost
                  : Stations.postBaseCost) *
              LevelCurves.cost[l] *
              (Balance.lookCost[l + 1] ?? 1) *
              _discount(s, l),
        );
      case StationId.looms || StationId.works:
        return null;
      default:
        if (l >= Balance.maxSupportLevel) return null;
        return supportCost(Roster.byId[id.name]!.cost, l);
    }
  }

  /// What the Moon Tree takes off a level (or a new look) of the well, the
  /// looms and the Post.
  static double _discount(GameState s, int level) =>
      Perks.value(s, PerkEffect.levelCostMult) *
      (Economy.lookNext(level) ? Perks.value(s, PerkEffect.lookCostMult) : 1);

  static double discount(GameState s, int level) => _discount(s, level);

  /// The price of level [level] + 1 of a building bought for [price].
  static double supportCost(double price, int level) => Economy.clampCost(
    price *
        Stations.supportCostShare *
        math.pow(Stations.supportCostGrowth, level - 1),
  );

  /// Whether the next level of [id] is a new look that a builder makes.
  static bool lookNext(GameState s, StationId id) =>
      hasLooks(id) && Economy.lookNext(level(s, id));

  /// Whether a builder gives [id] a new look now and then.
  static bool hasLooks(StationId id) =>
      id == StationId.well || id == StationId.post;

  static bool canBuyLevel(GameState s, StationId id) {
    final c = levelCost(s, id);
    return c != null &&
        c <= s.dreamlight &&
        GrowthRules.jobAt(s, id.name) == null &&
        (!lookNext(s, id) || GrowthRules.canStartLook(s));
  }

  /// Buys one level of [id]. One that brings a new look sends a builder,
  /// who may need a while: until then it works on as it is.
  static GameState buyLevel(GameState s, StationId id, DateTime now) {
    if (!canBuyLevel(s, id)) return s;
    final paid = GrowthRules.pay(s, levelCost(s, id)!);
    return lookNext(s, id)
        ? GrowthRules.startJob(
            paid,
            id.name,
            BuildKind.look,
            GrowthRules.lookSeconds(s, id.name),
            now,
          )
        : levelUp(paid, id);
  }

  /// How many levels of [id] can be bought at once with [light], up to
  /// [most] and never past a new look (a builder makes that one), and what
  /// they cost.
  static (int, double) worth(
    GameState s,
    StationId id,
    double light, {
    int most = 10,
  }) {
    if (GrowthRules.jobAt(s, id.name) != null) return (0, 0);
    var next = s;
    var sum = 0.0;
    for (var n = 0; n < most; n++) {
      final cost = levelCost(next, id);
      if (cost == null || sum + cost > light || lookNext(next, id)) {
        return (n, sum);
      }
      sum += cost;
      next = levelUp(next, id);
    }
    return (most, sum);
  }

  /// Up to [most] levels of [id], as far as the light goes.
  static GameState buyLevels(
    GameState s,
    StationId id,
    DateTime now, {
    int most = 10,
  }) {
    final (n, _) = worth(s, id, s.dreamlight, most: most);
    if (n <= 1) return buyLevel(s, id, now);
    var next = s;
    for (var i = 0; i < n; i++) {
      next = buyLevel(next, id, now);
    }
    return next;
  }

  /// One level more, paid for.
  static GameState levelUp(GameState s, StationId id) {
    final l = level(s, id) + 1;
    var st = s.station(id).copyWith(level: l);
    if (id == StationId.post) {
      st = st.copyWith(carriers: math.max(Stations.startCarriers, st.carriers));
    }
    return s
        .withStation(id, st)
        .copyWith(
          stats: s.stats.copyWith(
            stationLevels: s.stats.stationLevels + 1,
            bestWellLevel: id == StationId.well
                ? math.max(s.stats.bestWellLevel, l)
                : null,
          ),
        );
  }

  /// Cost of the next carrier (null at the max or before the Post).
  static double? carrierCost(GameState s) {
    final n = Pipeline.carriers(s);
    if (n <= 0 || n >= Stations.maxCarriers) return null;
    return Stations.carrierBaseCost *
        math.pow(Stations.carrierCostGrowth, n - 1);
  }

  static GameState buyCarrier(GameState s, DateTime now) {
    final cost = carrierCost(s);
    if (cost == null || cost > s.dreamlight) return s;
    final p = s.post;
    s = GrowthRules.pay(s, cost);
    return s
        .withStation(
          StationId.post,
          p.copyWith(
            level: math.max(1, p.level),
            carriers: Pipeline.carriers(s) + 1,
          ),
        )
        .copyWith(
          stats: s.stats.copyWith(stationLevels: s.stats.stationLevels + 1),
        );
  }

  /// Cost of the next carrier speed level.
  static double? speedCost(GameState s) {
    if (!Pipeline.postOpen(s) || s.post.speed >= Stations.maxSpeed) {
      return null;
    }
    return Stations.speedBaseCost *
        math.pow(Stations.speedCostGrowth, s.post.speed);
  }

  static GameState buySpeed(GameState s, DateTime now) {
    final cost = speedCost(s);
    if (cost == null || cost > s.dreamlight) return s;
    final p = s.post;
    s = GrowthRules.pay(s, cost);
    return s
        .withStation(
          StationId.post,
          p.copyWith(level: math.max(1, p.level), speed: p.speed + 1),
        )
        .copyWith(
          stats: s.stats.copyWith(stationLevels: s.stats.stationLevels + 1),
        );
  }

  /// Cost of the next level of Loomworks machine [m].
  static double? machineCost(GameState s, Machine m) {
    if (!Pipeline.worksOpen(s)) return null;
    final l = s.station(StationId.works).track(m);
    if (l >= Stations.maxMachineLevel) return null;
    return Economy.clampCost(
      Stations.machineCostShare[m.index] *
          Roster.byId[StationId.works.name]!.cost *
          math.pow(Stations.machineCostGrowth, l),
    );
  }

  /// The machine to better next: the cheaper of the two that make the
  /// town earn more (1.8: the player just upgrades the Loomworks).
  static Machine? nextMachine(GameState s) {
    Machine? best;
    for (final m in const [Machine.polisher, Machine.bottler]) {
      final cost = machineCost(s, m);
      if (cost == null) continue;
      if (best == null || cost < machineCost(s, best)!) best = m;
    }
    return best;
  }

  static GameState buyMachine(GameState s, Machine m, DateTime now) {
    final cost = machineCost(s, m);
    if (cost == null || cost > s.dreamlight) return s;
    final w = s.station(StationId.works);
    s = GrowthRules.pay(s, cost);
    return s
        .withStation(
          StationId.works,
          w.withTrack(m, w.track(m) + 1).copyWith(level: math.max(1, w.level)),
        )
        .copyWith(
          stats: s.stats.copyWith(stationLevels: s.stats.stationLevels + 1),
        );
  }

  // ------------------------------------------------------------- keepers

  /// The unlock a keeper for [id] waits for.
  static String? _keeperUnlock(StationId id) => switch (id) {
    StationId.well => 'well_keeper',
    StationId.post => 'postmaster',
    StationId.looms || StationId.lantern || StationId.gate => null,
    _ => Unlocks.forStation(id)!.id,
  };

  /// Whether a keeper can be hired at [id] now (unlocked, station open).
  static bool keeperAvailable(GameState s, StationId id) {
    final unlock = _keeperUnlock(id);
    return unlock != null && UnlockRules.isOpen(s, unlock) && isOpen(s, id);
  }

  /// Hire cost of [id]'s keeper, always in dreamlight; cards only make
  /// keepers stronger.
  static double? keeperCost(GameState s, StationId id) {
    final base =
        Stations.keeperCost[id] ??
        (keeperStations.contains(id)
            ? Roster.byId[id.name]!.cost * Stations.keeperCostShare
            : null);
    if (base == null) return null;
    return base * Perks.value(s, PerkEffect.helperCostMult);
  }

  static bool canHireKeeper(GameState s, StationId id) {
    final cost = keeperCost(s, id);
    return cost != null &&
        !s.station(id).keeper &&
        keeperAvailable(s, id) &&
        cost <= s.dreamlight;
  }

  /// Hires [id]'s keeper (kept through Dawn and across towns).
  static GameState hireKeeper(GameState s, StationId id, DateTime now) {
    if (!canHireKeeper(s, id)) return s;
    final st = s.station(id);
    s = GrowthRules.pay(s, keeperCost(s, id)!);
    return s
        .withStation(
          id,
          st.copyWith(
            keeper: true,
            keeperLevel: 1,
            running: false,
            progress: 0,
            level: math.max(1, st.level),
            carriers: id == StationId.post
                ? math.max(Stations.startCarriers, st.carriers)
                : null,
          ),
        )
        .copyWith(
          stats: s.stats.copyWith(keepersHired: s.stats.keepersHired + 1),
        );
  }

  /// Cost of training [id]'s keeper one level.
  static double? trainCost(GameState s, StationId id) {
    final st = s.station(id);
    final hire = keeperCost(s, id);
    if (!st.keeper ||
        hire == null ||
        st.keeperLevel >= Stations.maxKeeperLevel) {
      return null;
    }
    return hire *
        Stations.keeperTrainBaseCost *
        math.pow(Stations.keeperTrainGrowth, st.keeperLevel - 1);
  }

  static GameState trainKeeper(GameState s, StationId id, DateTime now) {
    final cost = trainCost(s, id);
    if (cost == null || cost > s.dreamlight) return s;
    final st = s.station(id);
    s = GrowthRules.pay(s, cost);
    return s.withStation(id, st.copyWith(keeperLevel: st.keeperLevel + 1));
  }

  // ------------------------------------------------------ keeper skills

  /// Whether [id] has a keeper whose skill can be used (Well surge, Loom
  /// rush, Post express).
  static bool hasSkill(GameState s, StationId id) => switch (id) {
    StationId.well => s.well.keeper,
    StationId.looms => s.looms.any((l) => l.hasHelper),
    StationId.post => s.post.keeper && Pipeline.postOpen(s),
    _ => false,
  };

  static bool canUseSkill(GameState s, StationId id, DateTime now) =>
      hasSkill(s, id) && _ms(now) >= s.station(id).skillReadyMs;

  /// Time until [id]'s skill can be used again.
  static Duration skillCooldownLeft(GameState s, StationId id, DateTime now) =>
      Duration(
        milliseconds: math.max(0, s.station(id).skillReadyMs - _ms(now)),
      );

  /// Uses [id]'s keeper skill: x3 (more with cards) for 30 s (longer with
  /// rarer cards), then a cooldown.
  static GameState useSkill(GameState s, StationId id, DateTime now) {
    if (!canUseSkill(s, id, now)) return s;
    final ms = _ms(now);
    final st = s.station(id);
    return s
        .withStation(
          id,
          st.copyWith(
            skillEndMs: ms + (Pipeline.skillSeconds(s) * 1000).round(),
            skillReadyMs: ms + (Pipeline.skillCooldown(s, id) * 1000).round(),
          ),
        )
        .copyWith(stats: s.stats.copyWith(skillsUsed: s.stats.skillsUsed + 1));
  }

  // ----------------------------------------------------------- lanterns

  static int lanternMax(GameState s) =>
      Stations.lanternBaseMax +
      (Stations.power(level(s, StationId.lantern)) - 1).floor();

  static double lanternRecharge(GameState s) =>
      Stations.lanternRechargeSeconds *
      Perks.value(s, PerkEffect.lanternRechargeMult);

  /// Whole lanterns ready to light.
  static int lanterns(GameState s) => isOpen(s, StationId.lantern)
      ? s.station(StationId.lantern).stock.floor()
      : 0;

  /// Lights a lantern over flow station [target]: x2 for a minute.
  static GameState lightLantern(GameState s, StationId target, DateTime now) {
    if (!flowStations.contains(target) || lanterns(s) < 1) return s;
    final ms = _ms(now);
    final lantern = s.station(StationId.lantern);
    final st = s.station(target);
    final end = math.min(
      math.max(ms, st.boostEndMs) + (Stations.lanternSeconds * 1000).round(),
      ms + (Stations.lanternMaxSeconds * 1000).round(),
    );
    return s
        .withStation(
          StationId.lantern,
          lantern.copyWith(
            stock: lantern.stock - 1,
            level: math.max(1, lantern.level),
          ),
        )
        .withStation(
          target,
          st.copyWith(boostEndMs: math.max(end, st.boostEndMs)),
        )
        .copyWith(
          stats: s.stats.copyWith(lanternsLit: s.stats.lanternsLit + 1),
        );
  }

  // -------------------------------------------------------------- market

  /// Features dream kind (loom) [loom] at the Market (no Stallkeeper).
  static GameState setFeatured(GameState s, int loom) {
    final m = s.station(StationId.market);
    if (!Pipeline.marketOpen(s) ||
        loom < 0 ||
        loom >= s.looms.length ||
        !s.looms[loom].owned ||
        m.choice == loom) {
      return s;
    }
    return s.withStation(
      StationId.market,
      m.copyWith(choice: loom, level: math.max(1, m.level)),
    );
  }

  // ------------------------------------------------------------ research

  static bool libraryOpen(GameState s) => isOpen(s, StationId.library);

  /// Real minutes [r] takes at the Library's level.
  static double researchMinutes(GameState s, ResearchDef r) =>
      r.minutes /
      (1 +
          Stations.libraryLevelSpeed *
              (Stations.power(level(s, StationId.library)) - 1));

  /// Research whose prerequisite is done and which isn't done or running.
  static List<ResearchDef> researchAvailable(GameState s) => [
    for (final r in Research.all)
      if (!s.research.done.contains(r.id) &&
          s.research.activeId != r.id &&
          s.growth.level >= r.level &&
          (r.requires == null || s.research.done.contains(r.requires)))
        r,
  ];

  static bool canStartResearch(GameState s, String id) {
    final r = Research.byId[id];
    return r != null &&
        libraryOpen(s) &&
        !s.research.running &&
        researchAvailable(s).contains(r) &&
        r.cost <= s.dreamlight;
  }

  /// Starts research [id]; it finishes in real time.
  static GameState startResearch(GameState s, String id, DateTime now) {
    if (!canStartResearch(s, id)) return s;
    final r = Research.byId[id]!;
    final ms = _ms(now);
    s = GrowthRules.pay(s, r.cost);
    return s.copyWith(
      research: s.research.copyWith(
        activeId: id,
        startMs: ms,
        endMs: ms + (researchMinutes(s, r) * 60000).round(),
      ),
    );
  }

  /// 0 to 1 for the running research (0 when none).
  static double researchProgress(GameState s, DateTime now) {
    final r = s.research;
    if (!r.running || r.endMs <= r.startMs) return 0;
    return ((_ms(now) - r.startMs) / (r.endMs - r.startMs))
        .clamp(0.0, 1.0)
        .toDouble();
  }

  /// Gems to finish the running research now (null when none).
  static int? rushCost(GameState s, DateTime now) {
    final r = s.research;
    if (!r.running) return null;
    return Builders.skipGems(math.max(0, r.endMs - _ms(now)) / 1000);
  }

  /// Finishes the running research now for stars.
  static GameState rushResearch(GameState s, DateTime now) {
    final cost = rushCost(s, now);
    if (cost == null || cost > s.stars) return s;
    return finishResearch(
      s.copyWith(
        stars: s.stars - cost,
        research: s.research.copyWith(endMs: _ms(now)),
      ),
      now,
    );
  }

  /// Completes the running research once its time is up. A clock moved
  /// back can't make it run longer than a fresh one.
  static GameState finishResearch(GameState s, DateTime now) {
    final r = s.research;
    final id = r.activeId;
    if (id == null) return s;
    final ms = _ms(now);
    final def = Research.byId[id]!;
    final fresh = (researchMinutes(s, def) * 60000).round();
    if (r.endMs - ms > fresh) {
      return s.copyWith(
        research: r.copyWith(startMs: ms, endMs: ms + fresh),
      );
    }
    if (ms < r.endMs) return s;
    return s.copyWith(
      research: r.copyWith(done: {...r.done, id}, clearActive: true),
      stats: s.stats.copyWith(researchDone: s.stats.researchDone + 1),
    );
  }

  // -------------------------------------------------------------- workers

  /// Every worker on the map with its level and card rarity.
  static List<WorkerView> workers(GameState s) {
    final cards = Pipeline.townCards(s);
    final town = cards.levels > 0 ? Rarity.values[cards.rarity] : null;
    int outfit(int l) => l >= 25
        ? 3
        : l >= 10
        ? 2
        : l >= 5
        ? 1
        : 0;
    return [
      for (final id in keeperStations)
        if (s.station(id).keeper)
          WorkerView(
            station: id,
            name: Stations.keeperName[id]!,
            level: s.station(id).keeperLevel,
            rarity: town,
            outfit: outfit(s.station(id).keeperLevel),
          ),
      for (var i = 0; i < Pipeline.carriers(s); i++)
        WorkerView(
          station: StationId.post,
          name: 'Carrier',
          level: math.max(1, s.post.speed + 1),
          rarity: town,
          outfit: outfit(s.post.speed + 1),
          loom: -1,
        ),
      for (var i = 0; i < s.looms.length; i++)
        if (s.looms[i].hasHelper)
          () {
            final card = s.cards[Economy.loomDef(s, i).id];
            final level = card?.level ?? 0;
            return WorkerView(
              station: StationId.looms,
              loom: i,
              name: 'Helper',
              level: level,
              rarity: card == null || card.level <= 0
                  ? null
                  : Rarity.values[card.rarity],
              outfit: outfit(level),
            );
          }(),
    ];
  }

  // ----------------------------------------------------------------- tick

  /// Lanterns refill, research finishes (the Astronomer queues the next),
  /// and the Loomworks Ribboner ties cards while the line runs.
  static GameState tick(GameState s, double dt, DateTime now) {
    var next = s;
    final ms = _ms(now);
    if (isOpen(next, StationId.lantern)) {
      final l = next.station(StationId.lantern);
      final max = lanternMax(next).toDouble();
      if (l.stock < max) {
        next = next.withStation(
          StationId.lantern,
          l.copyWith(
            stock: math.min(max, l.stock + dt / lanternRecharge(next)),
          ),
        );
      }
    }
    next = finishResearch(next, now);
    if (!next.research.running && next.station(StationId.library).keeper) {
      final options = researchAvailable(next)
        ..sort((a, b) => a.cost.compareTo(b.cost));
      if (options.isNotEmpty) next = startResearch(next, options.first.id, now);
    }
    final works = next.station(StationId.works);
    final ribbons = Pipeline.machineLevel(next, Machine.ribboner);
    if (ribbons > 0 && Pipeline.lineRunning(next, ms)) {
      var meter =
          works.meter + dt / 60 * Stations.ribbonCardsPerMinute * ribbons;
      var cards = 0;
      while (meter >= 1 && cards < 5) {
        meter -= 1;
        cards++;
      }
      next = next.withStation(StationId.works, works.copyWith(meter: meter));
      if (cards > 0) {
        next = Rewards.grant(
          next,
          Reward(cards: cards),
          Seeded.hash(next.stats.woven.floor(), 31),
        );
      }
    }
    return next;
  }

  /// A new night: the Well and Post back to the levels the starting looms
  /// need, stocks reset, Loomworks machines and the Market level reset.
  /// Keepers, keeper levels, skills and town stations are kept.
  static GameState nightStart(GameState s) {
    final fit = Pipeline.fitLevels(
      s
          .withStation(StationId.well, s.well.copyWith(level: 1))
          .withStation(
            StationId.post,
            s.post.copyWith(
              level: 1,
              carriers: Stations.startCarriers,
              speed: 0,
            ),
          ),
    );
    final postOpen = Pipeline.postOpen(s);
    var next = s
        .withStation(
          StationId.well,
          s.well.copyWith(level: fit.well, running: false, progress: 0),
        )
        .withStation(
          StationId.post,
          s.post.copyWith(
            level: postOpen ? fit.post : 0,
            carriers: postOpen ? Stations.startCarriers : 0,
            speed: 0,
            running: false,
            progress: 0,
          ),
        )
        .withStation(
          StationId.works,
          s
              .station(StationId.works)
              .copyWith(tracks: const [0, 0, 0], runEndMs: 0),
        )
        .withStation(
          StationId.market,
          s
              .station(StationId.market)
              .copyWith(level: isOpen(s, StationId.market) ? 1 : 0, choice: -1),
        );
    next = next.withStation(
      StationId.well,
      next.well.copyWith(stock: Pipeline.wellCap(next)),
    );
    return next.copyWith(porch: 0);
  }

  /// The dreamlight cost of every kind of purchase as one number (for
  /// "anything affordable" checks): the cheapest station purchase.
  static double cheapestStationCost(GameState s) {
    var best = double.infinity;
    for (final c in [
      levelCost(s, StationId.well),
      levelCost(s, StationId.post),
      carrierCost(s),
      speedCost(s),
      for (final m in Machine.values) machineCost(s, m),
    ]) {
      if (c != null && c < best) best = c;
    }
    return clampValue(best);
  }
}
