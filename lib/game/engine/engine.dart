import 'dart:math' as math;

import '../../config/islands.dart';
import '../../config/balance.dart';
import '../../config/collections.dart';
import '../../config/content.dart';
import '../../config/events.dart';
import '../../config/moon_tree.dart';
import '../../config/night_pass.dart';
import '../../config/social.dart';
import '../../config/packs.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../core/clock.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'achievements.dart';
import 'commissions.dart';
import 'companions.dart';
import 'dream_jar.dart';
import 'dunes.dart';
import 'economy.dart';
import 'events.dart';
import 'helper_cards.dart';
import 'lessons.dart';
import 'lucid_moments.dart';
import 'minigames.dart';
import 'missions.dart';
import 'moments.dart';
import 'moon_tree.dart';
import 'morning_murmur.dart';
import 'perks.dart';
import 'launch.dart';
import 'offers.dart';
import 'pipeline.dart';
import 'rare_dreams.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'sleepsea.dart';
import 'social.dart';
import 'first_days.dart';
import 'stargarden.dart';
import 'stations.dart';
import 'town_rules.dart';
import 'unlocks.dart';
import 'venues.dart';

export 'achievements.dart' show AchievementRules;
export 'commissions.dart' show CommissionRules;
export 'companions.dart' show CompanionRules, HatchResult;
export 'dream_jar.dart' show DreamJarRules;
export 'events.dart' show EventRules;
export 'helper_cards.dart' show HelperCards;
export 'lessons.dart' show LessonRules;
export 'lucid_moments.dart' show LucidMoments;
export 'minigames.dart' show MinigameRules, MinigameResult;
export 'missions.dart' show MissionRules;
export 'moments.dart' show MomentRules, MomentView;
export 'moon_tree.dart' show SkillRules;
export 'morning_murmur.dart' show MorningMurmur;
export 'perks.dart' show Perks;
export 'pipeline.dart' show Pipeline, StationRates, FlowRun;
export 'rare_dreams.dart' show RareDreams;
export 'rewards.dart' show Rewards;
export 'first_days.dart' show FirstDays;
export 'stations.dart' show StationRules, WorkerView;
export 'step_up.dart' show StepKind, StepUp, StepUps;
export 'town_rules.dart' show TownRules;
export 'venues.dart' show VenueRules, GoalRules, GoalView;
export 'unlocks.dart' show UnlockRules, UnlockProgress, DistrictView;

/// How many levels a Buy button buys.
enum BuyMode { x1, x10, x100, max }

/// Result of coming back after time away.
class OfflineReport {
  const OfflineReport({
    required this.awaySeconds,
    required this.creditedSeconds,
    required this.earned,
    this.startMs = 0,
    this.loomEarned = const [],
    this.wellStock,
    this.porch,
    this.woven = 0,
    this.drawn = 0,
    this.delivered = 0,
  });

  static const none = OfflineReport(
    awaySeconds: 0,
    creditedSeconds: 0,
    earned: 0,
  );

  /// Real time away (0 if the clock went backwards).
  final double awaySeconds;

  /// Away time after the offline cap.
  final double creditedSeconds;

  /// Dreamlight earned while away (before any ad doubling).
  final double earned;

  /// When the time away began (last seen).
  final int startMs;

  /// [earned] split by loom of the town (for commissions).
  final List<double> loomEarned;

  /// The well's moonlight and the porches' dreams when the absence ended
  /// (null: unchanged). Engine.settleOffline sets them.
  final double? wellStock;
  final double? porch;

  /// Dreams spun while away (base value).
  final double woven;

  /// Moonlight the Well-keeper drew and dreams the Postmaster sent.
  final double drawn;
  final double delivered;

  /// Two absences in a row, both not yet collected.
  OfflineReport plus(OfflineReport other) => OfflineReport(
    awaySeconds: awaySeconds + other.awaySeconds,
    creditedSeconds: creditedSeconds + other.creditedSeconds,
    earned: clampValue(earned + other.earned),
    startMs: startMs == 0 ? other.startMs : math.min(startMs, other.startMs),
    loomEarned: [
      for (
        var i = 0;
        i < math.max(loomEarned.length, other.loomEarned.length);
        i++
      )
        (i < loomEarned.length ? loomEarned[i] : 0.0) +
            (i < other.loomEarned.length ? other.loomEarned[i] : 0.0),
    ],
    drawn: clampValue(drawn + other.drawn),
    delivered: clampValue(delivered + other.delivered),
    wellStock: other.wellStock ?? wellStock,
    porch: other.porch ?? porch,
    woven: woven + other.woven,
  );

  bool get worthShowing =>
      awaySeconds >= Balance.welcomeBackMinSeconds && earned > 0;
}

/// Result of tapping a nightmare away.
class NightmareResult {
  const NightmareResult(this.state, this.reward, {required this.offerAd});

  final GameState state;
  final double reward;

  /// True on every Nth nightmare while today's ad limit isn't used up.
  final bool offerAd;
}

/// Status of the daily chest for today.
class ChestStatus {
  const ChestStatus({
    required this.available,
    required this.day,
    this.waited = false,
  });

  final bool available;

  /// Streak day (1 to 7) that claiming now would give.
  final int day;

  /// A missed day was forgiven to keep the streak.
  final bool waited;

  int get stars => Balance.dailyChestStars[day - 1];
}

/// The pure-Dart game engine. Every method takes the state and returns a
/// new one; when an action isn't allowed the same instance comes back, so
/// callers can test with [identical].
abstract final class Engine {
  /// Longest single step the ticker may apply; longer gaps go through
  /// [computeOffline] instead.
  static const double maxTickSeconds = 10;

  // ------------------------------------------------------------- earning

  static GameState addEarnings(GameState s, double amount) {
    if (amount.isNaN || amount <= 0) return s;
    return s.copyWith(
      dreamlight: clampValue(s.dreamlight + amount),
      totalEarned: clampValue(s.totalEarned + amount),
      runEarned: clampValue(s.runEarned + amount),
    );
  }

  /// Turns the Great Hourglass over in [place] (null is the town) and pays
  /// what the town earned in the saved time.
  static FlipResult flipGlass(GameState s, IslandId? place, DateTime now) {
    final r = DunesRules.flip(s, place, now);
    if (r.dreamlight <= 0) return r;
    return FlipResult(
      addEarnings(r.state, r.dreamlight),
      r.minutes,
      dreamlight: r.dreamlight,
    );
  }

  static bool isBoosted(GameState s, DateTime now) =>
      now.millisecondsSinceEpoch < s.boostEndMs;

  static Duration boostRemaining(GameState s, DateTime now) {
    final ms = s.boostEndMs - now.millisecondsSinceEpoch;
    return Duration(milliseconds: math.max(0, ms));
  }

  /// Advances the game by [dt] seconds of real time.
  static GameState tick(
    GameState s,
    double dt,
    DateTime now,
    RandomSource rng,
  ) {
    if (dt.isNaN || dt <= 0) return s;
    dt = math.min(dt, maxTickSeconds);
    final ms = now.millisecondsSinceEpoch;
    final boosted = isBoosted(s, now);
    final flow = Pipeline.tick(s, dt, ms);
    final value =
        Economy.globalMultiplier(s, boosted: boosted) *
        Economy.timeMultiplier(s, now) *
        Pipeline.valueFactor(s, ms);
    final earned = clampValue(flow.delivered * value);
    final perLoom = [for (final d in flow.perLoom) d * value];
    var next = flow.state.copyWith(
      lastSeenMs: ms,
      stats: flow.state.stats.copyWith(
        playSeconds: flow.state.stats.playSeconds + dt,
      ),
    );
    next = addEarnings(next, earned);
    next = UnlockRules.update(next);
    next = StationRules.tick(next, dt, now);
    next = MinigameRules.tick(next, now);
    next = _tickNightmares(next, dt, rng);
    next = _tickContent(
      next,
      dt,
      now,
      rng,
      perLoom: perLoom,
      manualPayouts: flow.manualPayouts,
      loomSeconds: flow.loomSeconds,
    );
    next = EventRules.tick(next, dt, now);
    next = GardenRules.advance(SeaRules.tick(next, now), now);
    next = DunesRules.advance(DunesRules.play(next, dt), now);
    next = LaunchRules.tick(_finishTutorialIfDone(next, now), now);
    next = OfferRules.tick(next, now);
    next = GoalRules.tick(next);
    return _checkTutorial(next, now);
  }

  /// Lucid moments, rare dreams, the dream jar, missions, commissions and
  /// the auto-buy perk. Off during the tutorial.
  static GameState _tickContent(
    GameState s,
    double dt,
    DateTime now,
    RandomSource rng, {
    required List<double> perLoom,
    required int manualPayouts,
    required double loomSeconds,
  }) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    var next = DreamJarRules.addPoints(
      s,
      manualPayouts * DreamJar.pointsPerManualPayout,
    );
    next = RareDreams.tick(RareDreams.addMeter(next, loomSeconds), rng);
    // Lucid bubbles float from the Lantern Workshop; commissions are
    // pinned to the Request Board.
    // A due bubble waits while a map moment is out (they never stack).
    final ms = now.millisecondsSinceEpoch;
    final mapBusy = next.moments.active.any(
      (m) => m.kind != MomentKind.parade && m.untilMs > ms,
    );
    if (UnlockRules.isOpen(next, 'lantern') &&
        !(mapBusy && ms >= next.lucid.nextMs)) {
      next = LucidMoments.tick(next, now, rng);
    }
    next = CommissionRules.addProduced(next, perLoom);
    if (UnlockRules.isOpen(next, 'board')) {
      next = CommissionRules.tick(next, now);
    }
    next = MomentRules.tick(next, dt, now);
    next = _autoBuy(next, dt, now);
    next = MissionRules.update(MissionRules.refresh(next, now));
    return _firstStars(next);
  }

  static const String firstStarsHint = 'first-stars';

  /// By minute 5 every new player holds some stars: the first finished
  /// achievements pay by themselves if none was claimed yet.
  static GameState _firstStars(GameState s) {
    if (s.stats.playSeconds < 240 || s.hintsSeen.contains(firstStarsHint)) {
      return s;
    }
    final ready = claimableAchievements(s);
    if (s.claimedAchievements.isEmpty && s.stars == 0 && ready.isEmpty) {
      return s;
    }
    var next = markHint(s, firstStarsHint);
    if (s.claimedAchievements.isEmpty && s.stars == 0) {
      for (final a in ready.take(2)) {
        next = claimAchievement(next, a.id);
      }
    }
    return next;
  }

  /// The Tidy workshop perk: every N seconds, buys a level for the
  /// slowest station (the cheapest loom level when it is the looms).
  static GameState _autoBuy(GameState s, double dt, DateTime now) {
    final every = Perks.autoBuySeconds(s);
    if (every == null) return s;
    final timer = s.autoBuyTimer - dt;
    if (timer > 0) return s.copyWith(autoBuyTimer: timer);
    final slowest = Pipeline.rates(s).bottleneck;
    if (slowest != StationId.looms && StationRules.canBuyLevel(s, slowest)) {
      final bought = StationRules.buyLevel(s, slowest, now);
      return bought.copyWith(
        autoBuyTimer: math.max(0.0, timer + every),
        stats: bought.stats.copyWith(autoBuys: bought.stats.autoBuys + 1),
      );
    }
    var cheapest = -1;
    var best = double.infinity;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned) continue;
      final cost = Economy.levelCost(Economy.loomDef(s, i), s.looms[i].level);
      if (cost < best) {
        best = cost;
        cheapest = i;
      }
    }
    var next = s.copyWith(autoBuyTimer: math.max(0.0, timer + every));
    if (cheapest >= 0 && best <= s.dreamlight) {
      next = buyLevels(next, cheapest, BuyMode.x1, now);
      next = next.copyWith(
        stats: next.stats.copyWith(autoBuys: next.stats.autoBuys + 1),
      );
    }
    return next;
  }

  static GameState _tickNightmares(GameState s, double dt, RandomSource rng) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    if (!s.nightmareVisible && !FirstDays.nightmares(s)) return s;
    if (s.nightmareVisible) {
      final left = s.nightmareLeft - dt;
      return s.copyWith(nightmareLeft: left > 0 ? left : 0);
    }
    final timer = s.nightmareTimer - dt;
    if (timer > 0) return s.copyWith(nightmareTimer: timer);
    // A due nightmare waits while a map moment is out (no stacking).
    if (s.moments.active.any((m) => m.kind != MomentKind.parade)) {
      return s.copyWith(nightmareTimer: 0);
    }
    return s.copyWith(
      nightmareLeft: Balance.nightmareLifetimeSeconds,
      nightmareCount: s.nightmareCount + 1,
      nightmareTimer:
          nextNightmareDelay(rng) *
          Perks.value(s, PerkEffect.nightmareFrequency),
    );
  }

  /// Seconds until the next nightmare: uniform in [min, max].
  static double nextNightmareDelay(RandomSource rng) =>
      Balance.nightmareMinSeconds +
      (Balance.nightmareMaxSeconds - Balance.nightmareMinSeconds) *
          rng.nextDouble().clamp(0.0, 1.0);

  // ---------------------------------------------------------------- looms

  /// Starts one manual cycle of a loom without a helper. It spins the
  /// well's moonlight, so the bucket must hold some.
  static GameState tapLoom(GameState s, int index, DateTime now) {
    if (index < 0 || index >= s.looms.length) return s;
    final loom = s.looms[index];
    if (!loom.owned || loom.hasHelper) return s;
    // Busy, or waiting on a draw already under way: the tap is saved and
    // starts the next spin (at most StationState.maxQueue).
    final wellBusy = s.well.running || s.well.queued > 0;
    if (loom.running || (s.well.stock <= 0 && wellBusy)) {
      if (loom.queued >= StationState.maxQueue) return s;
      return s
          .withLoom(index, loom.copyWith(queued: loom.queued + 1))
          .copyWith(stats: s.stats.copyWith(taps: s.stats.taps + 1));
    }
    if (s.well.stock <= 0) return s;
    final next = s
        .withLoom(
          index,
          loom.copyWith(
            running: true,
            progress: 0,
            // Right on time: this spin pays more (1.5).
            perfect: _justReady(loom, now),
          ),
        )
        .copyWith(stats: s.stats.copyWith(taps: s.stats.taps + 1));
    return _checkTutorial(next, now);
  }

  static bool _justReady(LoomState l, DateTime now) {
    final since = now.millisecondsSinceEpoch - l.doneMs;
    return l.doneMs > 0 && since >= 0 && since <= SpinLuck.perfectMs;
  }

  /// How many levels [mode] buys right now (0 if none affordable). For
  /// x10 and x100 the full amount must be affordable.
  static int levelsFor(GameState s, int index, BuyMode mode) {
    final def = Economy.loomDef(s, index);
    final owned = s.looms[index].level;
    switch (mode) {
      case BuyMode.x1:
        return 1;
      case BuyMode.x10:
        return 10;
      case BuyMode.x100:
        return 100;
      case BuyMode.max:
        return math.max(1, Economy.maxAffordable(def, owned, s.dreamlight));
    }
  }

  static double costFor(GameState s, int index, BuyMode mode) =>
      Economy.bulkCost(
        Economy.loomDef(s, index),
        s.looms[index].level,
        levelsFor(s, index, mode),
      );

  static bool canBuy(GameState s, int index, BuyMode mode) =>
      costFor(s, index, mode) <= s.dreamlight;

  static GameState buyLevels(
    GameState s,
    int index,
    BuyMode mode,
    DateTime now,
  ) {
    final count = levelsFor(s, index, mode);
    final cost = Economy.bulkCost(
      Economy.loomDef(s, index),
      s.looms[index].level,
      count,
    );
    if (count <= 0 || cost > s.dreamlight) return s;
    final loom = s.looms[index];
    var next = s
        .withLoom(index, loom.copyWith(level: loom.level + count))
        .copyWith(dreamlight: math.max(0, s.dreamlight - cost));
    next = _recordTown(next, levels: count);
    return _checkTutorial(next, now);
  }

  /// Updates lifetime level counts and the town's best looms and level.
  static GameState _recordTown(GameState s, {int levels = 0}) {
    final t = s.town;
    final owned = s.looms.where((l) => l.owned).length;
    final top = s.looms.fold<int>(0, (m, l) => math.max(m, l.level));
    return s.copyWith(
      stats: s.stats.copyWith(
        levelsBought: s.stats.levelsBought + levels,
        townBestOwned: Stats.raised(s.stats.townBestOwned, t, owned),
        townBestLevel: Stats.raised(s.stats.townBestLevel, t, top),
      ),
    );
  }

  static bool canHire(GameState s, int index) {
    final loom = s.looms[index];
    return loom.owned &&
        UnlockRules.isOpen(s, 'loom_helper') &&
        !loom.hasHelper &&
        s.dreamlight >= Economy.helperCostFor(s, index);
  }

  static GameState hireHelper(GameState s, int index, DateTime now) {
    if (!canHire(s, index)) return s;
    final loom = s.looms[index];
    final next = s
        .withLoom(index, loom.copyWith(hasHelper: true, running: true))
        .copyWith(
          dreamlight: s.dreamlight - Economy.helperCostFor(s, index),
          stats: s.stats.copyWith(helpersHired: s.stats.helpersHired + 1),
        );
    return _checkTutorial(next, now);
  }

  // ------------------------------------------------------------ upgrades

  static double? loomUpgradeCost(GameState s, int index) {
    final u = s.looms[index].upgrades;
    if (u >= Balance.loomUpgradeCostFactors.length) return null;
    return Economy.loomUpgradeCost(Economy.loomDef(s, index), u);
  }

  static bool canBuyLoomUpgrade(GameState s, int index) {
    final cost = loomUpgradeCost(s, index);
    return cost != null && s.looms[index].owned && s.dreamlight >= cost;
  }

  static GameState buyLoomUpgrade(GameState s, int index, DateTime now) {
    if (!canBuyLoomUpgrade(s, index)) return s;
    final cost = loomUpgradeCost(s, index)!;
    final loom = s.looms[index];
    final next = s
        .withLoom(index, loom.copyWith(upgrades: loom.upgrades + 1))
        .copyWith(
          dreamlight: s.dreamlight - cost,
          stats: s.stats.copyWith(upgradesBought: s.stats.upgradesBought + 1),
        );
    return _checkTutorial(next, now);
  }

  /// The flat global upgrades were replaced by Dream Library research
  /// (schema 3). A save from before keeps tonight's upgrades until Dawn;
  /// no more can be bought.
  static bool globalUpgradeUnlocked(GameState s) => false;

  static double? globalUpgradeCost(GameState s) => null;

  static GameState buyGlobalUpgrade(GameState s) => s;

  static double? offlineCapUpgradeCost(GameState s) {
    final i = s.offlineCapLevel;
    if (i >= Balance.offlineCapUpgradeCosts.length) return null;
    return Balance.offlineCapUpgradeCosts[i];
  }

  static GameState buyOfflineCapUpgrade(GameState s) {
    final cost = offlineCapUpgradeCost(s);
    if (cost == null || s.dreamlight < cost) return s;
    return s.copyWith(
      dreamlight: s.dreamlight - cost,
      offlineCapLevel: s.offlineCapLevel + 1,
    );
  }

  // ---------------------------------------------------------------- dawn

  /// Towns the next night may be spent in if the player greets Dawn now
  /// (unlocks count the Dawn about to happen).
  static List<int> dawnTowns(GameState s) =>
      TownRules.unlocked(s.copyWith(dawnCount: s.dawnCount + 1));

  /// Dream shards a Dawn at [now] would give (default: last seen). Paid by
  /// the night's length, capped; Village nights give more (the Moon Tree
  /// grows there).
  static int shardsForDawn(GameState s, [DateTime? now]) {
    if (!Economy.canDawn(s)) return 0;
    final nowMs = now?.millisecondsSinceEpoch ?? s.lastSeenMs;
    final minutes = ((nowMs - s.lastDawnMs) / 60000).clamp(
      0.0,
      Shards.dawnMinutesCap,
    );
    var v = Shards.dawnBase + minutes / Shards.dawnMinutesPerShard;
    v *= Perks.value(s, PerkEffect.shardDawnMult);
    v *=
        1 +
        Stations.gateLevelShards *
            math.max(0, s.station(StationId.gate).level - 1);
    if (s.townDef.twist == TownTwist.hearth) v *= Towns.villageShardBonus;
    return v.floor();
  }

  /// Ends the night: looms, helpers, loom and global upgrades and
  /// dreamlight reset; moonstones and dream shards are added. Stars,
  /// purchases, the offline cap, boosts, achievements, invite rewards,
  /// shards, the Moon Tree, cards and rare dreams are kept. The next night
  /// is in [town] (default: the same town); refused if it isn't unlocked.
  static GameState dawn(GameState s, DateTime now, {int? town}) {
    if (!Economy.canDawn(s)) return s;
    final target = town ?? s.town;
    if (!dawnTowns(s).contains(target)) return s;
    final nowMs = now.millisecondsSinceEpoch;
    final shards = shardsForDawn(s, now);
    final ended = s.town;
    var next = _recordTown(s);
    next = Rewards.addShards(next, shards);
    next = next.copyWith(
      town: target,
      looms: _nightStartLooms(next),
      dreamlight: Balance.startingDreamlight,
      runEarned: 0,
      moonstones: s.moonstones + Economy.dawnGain(s),
      dawnCount: s.dawnCount + 1,
      globalUpgrades: 0,
      lastDawnMs: nowMs,
      lastSeenMs: nowMs,
      commissions: List.unmodifiable([
        for (final c in s.commissions)
          if (c.town == target) c,
      ]),
      stats: next.stats.copyWith(
        bestRunEarned: math.max(next.stats.bestRunEarned, s.runEarned),
        townNights: _bumped(next.stats.townNights, ended),
      ),
    );
    next = StationRules.nightStart(next);
    next = CompanionRules.wakeAtDawn(next, now);
    final boost = Perks.value(next, PerkEffect.startBoostMinutes);
    if (boost > 0) next = addBoost(next, now, boost / 60);
    final nightStart = s.lastDawnMs > 0 ? s.lastDawnMs : s.installMs;
    return OfferRules.afterDawn(
      SeaRules.dawnTide(next, (nowMs - nightStart) / 1000, now),
      Economy.dawnGain(s),
      now,
    );
  }

  static List<int> _bumped(List<int> list, int i) => List.unmodifiable([
    for (var k = 0; k < list.length; k++) list[k] + (k == i ? 1 : 0),
  ]);

  /// A new night's looms, with the Head start and Morning crew perks.
  /// The night starts with its first keepers already hired: the first
  /// loom's helper here, plus the Well-keeper, Postmaster and district
  /// keepers, who are kept. So a Dawn followed by time away never pays
  /// nothing (playtest: "I lost everything").
  static List<LoomState> _nightStartLooms(GameState s) {
    final start = Perks.startLevels(s);
    final crew = math.max(1, Perks.value(s, PerkEffect.startHelpers).round());
    return List.unmodifiable([
      for (var i = 0; i < Towns.all.first.looms.length; i++)
        LoomState(
          level: math.max(
            i == 0 ? Balance.startingFirstLoomLevel : 0,
            i < start.looms ? start.level : 0,
          ),
          hasHelper: i < crew && (i == 0 || i < start.looms),
          running: i < crew && (i == 0 || i < start.looms),
        ),
    ]);
  }

  // ------------------------------------------------------------- offline

  /// What the town earned while the player was away: the same flow as
  /// online with only the stations that have keepers running (stocks fill
  /// and drain exactly). Boost time counts only while it was running; away
  /// time is capped at the offline cap; a clock moved backwards gives
  /// nothing. Exact however short the absence.
  static OfflineReport computeOffline(GameState s, DateTime now) {
    final nowMs = now.millisecondsSinceEpoch;
    final awayMs = nowMs - s.lastSeenMs;
    if (awayMs <= 0) return OfflineReport.none;
    final away = awayMs / 1000;
    final credited = math.min(away, Economy.offlineCapSeconds(s));
    final flow = Pipeline.offline(s, s.lastSeenMs, credited);
    var weighted = 0.0;
    // Each phase weighs the boost, lucid and tide multipliers over its own
    // stretch: the difference of their running integral from the start.
    for (final (at, len, rate) in flow.phases) {
      weighted +=
          rate *
          (offlineMultiplierSeconds(s, s.lastSeenMs, at + len) -
              offlineMultiplierSeconds(s, s.lastSeenMs, at));
    }
    final earned = clampValue(
      weighted *
          Economy.globalMultiplier(s, boosted: false) *
          Perks.value(s, PerkEffect.offlineMult) *
          VenueRules.away(s) *
          (1 + Social.clanAway(s.social.clanLevel)),
    );
    return OfflineReport(
      awaySeconds: away,
      creditedSeconds: credited,
      earned: earned,
      startMs: s.lastSeenMs,
      loomEarned: List.unmodifiable([
        for (final share in flow.loomShare) clampValue(earned * share),
      ]),
      wellStock: flow.well,
      porch: flow.porch,
      woven: flow.woven,
      drawn: clampValue(math.max(0, flow.woven + flow.well - s.well.stock)),
      delivered: clampValue(math.max(0, flow.woven + s.porch - flow.porch)),
    );
  }

  /// Moves the stocks to where the absence left them and marks now as
  /// seen, without paying (the Welcome back pop-up pays on Collect).
  static GameState settleOffline(
    GameState s,
    OfflineReport report,
    DateTime now,
  ) {
    var next = s.copyWith(
      lastSeenMs: now.millisecondsSinceEpoch,
      porch: report.porch,
      stats: report.woven > 0
          ? s.stats.copyWith(woven: clampValue(s.stats.woven + report.woven))
          : null,
    );
    final w = report.wellStock;
    if (w != null) {
      next = next.withStation(StationId.well, next.well.copyWith(stock: w));
    }
    next = StationRules.finishResearch(UnlockRules.update(next), now);
    next = GardenRules.advance(SeaRules.advance(next, now), now);
    return DunesRules.advance(DunesRules.away(next, report.awaySeconds), now);
  }

  /// The integral of the time-varying multipliers (boost, lucid bonus,
  /// tide) over [seconds] from [startMs], in multiplier-seconds. Exact:
  /// the interval is split where the boost and lucid bonus end.
  static double offlineMultiplierSeconds(
    GameState s,
    int startMs,
    double seconds,
  ) {
    if (seconds <= 0) return 0;
    final boostEnd = (s.boostEndMs - startMs) / 1000;
    final lucidEnd = (s.lucid.endMs - startMs) / 1000;
    final cuts = <double>{
      0,
      seconds,
      if (boostEnd > 0 && boostEnd < seconds) boostEnd,
      if (lucidEnd > 0 && lucidEnd < seconds) lucidEnd,
    }.toList()..sort();
    final tides = s.townDef.twist == TownTwist.tides;
    final lucid = LucidMoments.multiplierValue(s);
    var total = 0.0;
    for (var k = 0; k + 1 < cuts.length; k++) {
      final a = cuts[k];
      final b = cuts[k + 1];
      final mid = (a + b) / 2;
      var m = mid < boostEnd ? Balance.boostMultiplier : 1.0;
      if (mid < lucidEnd) m *= lucid;
      final span = tides
          ? TownRules.tideIntegral(startMs + (a * 1000).round(), b - a)
          : b - a;
      total += m * span;
    }
    return total;
  }

  /// Credits an offline report (optionally doubled) without touching
  /// last-seen: dreamlight, commission progress (only the part before each
  /// deadline) and dream luck. The Welcome back Collect buttons call this.
  static GameState collectOffline(
    GameState s,
    OfflineReport report, {
    double multiplier = 1,
  }) {
    var next = addEarnings(s, report.earned * multiplier);
    if (report.loomEarned.isNotEmpty && report.creditedSeconds > 0) {
      next = CommissionRules.addProduced(
        next,
        [for (final e in report.loomEarned) e * multiplier],
        fraction: (c) =>
            ((c.deadlineMs - report.startMs) / 1000 / report.creditedSeconds)
                .clamp(0.0, 1.0),
      );
    }
    if (next.tutorialStep >= GameState.tutorialDone) {
      final helpers = next.looms.where((l) => l.hasHelper).length;
      next = RareDreams.addMeter(
        next,
        report.creditedSeconds * helpers * Collections.offlineMeterFactor,
      );
    }
    return next;
  }

  /// Credits an offline report (optionally doubled) and marks now as seen.
  /// If the clock went backwards, last-seen is simply reset to now.
  static GameState applyOffline(
    GameState s,
    OfflineReport report,
    DateTime now, {
    double multiplier = 1,
  }) => settleOffline(
    collectOffline(s, report, multiplier: multiplier),
    report,
    now,
  );

  static GameState touch(GameState s, DateTime now) =>
      s.copyWith(lastSeenMs: now.millisecondsSinceEpoch);

  // ------------------------------------------------------------ stations

  /// The flow's rates now (see Pipeline.ratesAt): per station, the
  /// bottleneck and the income. [automatedOnly]: keepers only.
  static StationRates stationRates(
    GameState s,
    DateTime now, {
    bool automatedOnly = false,
  }) => Pipeline.ratesAt(s, now, automatedOnly: automatedOnly);

  static GameState tapWell(GameState s, DateTime now) =>
      _checkTutorial(StationRules.tapWell(s, now), now);

  static GameState tapPost(GameState s, DateTime now) =>
      _checkTutorial(StationRules.tapPost(s, now), now);

  static GameState runLine(GameState s, DateTime now) =>
      StationRules.runLine(s, now);

  static GameState buyStationLevel(GameState s, StationId id, DateTime now) =>
      _checkTutorial(StationRules.buyLevel(s, id, now), now);

  static GameState buyCarrier(GameState s, DateTime now) =>
      StationRules.buyCarrier(s, now);

  static GameState buySpeed(GameState s, DateTime now) =>
      StationRules.buySpeed(s, now);

  static GameState buyMachine(GameState s, Machine m, DateTime now) =>
      StationRules.buyMachine(s, m, now);

  static GameState hireKeeper(GameState s, StationId id, DateTime now) =>
      _checkTutorial(StationRules.hireKeeper(s, id, now), now);

  static GameState trainKeeper(GameState s, StationId id, DateTime now) =>
      StationRules.trainKeeper(s, id, now);

  static GameState useKeeperSkill(GameState s, StationId id, DateTime now) =>
      StationRules.useSkill(s, id, now);

  static GameState lightLantern(GameState s, StationId id, DateTime now) =>
      StationRules.lightLantern(s, id, now);

  static GameState setFeatured(GameState s, int loom) =>
      StationRules.setFeatured(s, loom);

  static GameState startResearch(GameState s, String id, DateTime now) =>
      StationRules.startResearch(s, id, now);

  static GameState rushResearch(GameState s, DateTime now) =>
      StationRules.rushResearch(s, now);

  /// What unlocks next and what it needs.
  static UnlockProgress? nextUnlock(GameState s) => UnlockRules.next(s);

  static List<DistrictView> districts(GameState s) => UnlockRules.districts(s);

  static int musicLevel(GameState s) => UnlockRules.musicLevel(s);

  static LessonDef? lessonDue(GameState s, DateTime now) =>
      LessonRules.due(s, now);

  static GameState markLessonSeen(GameState s, String id) =>
      LessonRules.markSeen(s, id);

  // ------------------------------------------------------------ workers

  static List<WorkerView> workers(GameState s) => StationRules.workers(s);

  // ---------------------------------------------------------- minigames

  static GameState buildMinigame(GameState s, String id, DateTime now) =>
      MinigameRules.build(s, id, now);

  static GameState startMinigame(GameState s, String id, DateTime now) =>
      MinigameRules.start(s, id, now);

  static GameState checkpointMinigame(
    GameState s,
    String id,
    double score,
    DateTime now,
  ) => MinigameRules.checkpoint(s, id, score, now);

  static MinigameResult finishMinigame(
    GameState s,
    String id,
    double score,
    DateTime now,
  ) => MinigameRules.finish(s, id, score, now);

  // --------------------------------------------------------- companions

  static HatchResult hatch(GameState s, DateTime now) =>
      CompanionRules.hatch(s, now);

  static GameState setActiveCompanion(GameState s, String id, {int slot = 0}) =>
      CompanionRules.setActive(s, id, slot: slot);

  static GameState feedCompanion(GameState s, String id) =>
      CompanionRules.feed(s, id);

  // --------------------------------------------------------- map moments

  static List<MomentView> moments(GameState s, DateTime now) =>
      MomentRules.visible(s, now);

  /// Taps a map moment. The nightmare and the lucid bubble go through
  /// their own rules (use tapNightmare directly for its ad offer).
  static GameState tapMoment(GameState s, int seq, DateTime now) =>
      switch (seq) {
        MomentView.nightmareSeq => tapNightmare(s, now).state,
        MomentView.lucidSeq => tapLucid(s, now),
        _ => MomentRules.tap(s, seq, now),
      };

  static GameState dismissMoment(GameState s, int seq, DateTime now) =>
      MomentRules.dismiss(s, seq, now);

  // ----------------------------------------------------- boosts and stars

  static Duration get boostCap =>
      Duration(milliseconds: (Balance.boostMaxHours * 3600000).round());

  static bool canAddBoost(GameState s, DateTime now) =>
      boostRemaining(s, now) < boostCap;

  /// Adds [hours] of 2x boost, stacking up to the 12-hour cap.
  static GameState addBoost(GameState s, DateTime now, double hours) {
    final nowMs = now.millisecondsSinceEpoch;
    final start = math.max(s.boostEndMs, nowMs);
    final end = math.min(
      start + (hours * 3600000).round(),
      nowMs + boostCap.inMilliseconds,
    );
    return s.copyWith(boostEndMs: math.max(end, s.boostEndMs));
  }

  /// Hours a boost of [hours] lasts after the Sweet slumber perk. Use for
  /// the ad and star boosts.
  static double boostHoursFor(GameState s, double hours) =>
      hours * Perks.value(s, PerkEffect.boostDurationMult);

  static GameState buyBoostWithStars(GameState s, DateTime now) {
    if (s.stars < Balance.boostStarCost || !canAddBoost(s, now)) return s;
    return addBoost(
      s.copyWith(stars: s.stars - Balance.boostStarCost),
      now,
      boostHoursFor(s, Balance.boostHours),
    );
  }

  /// Rewards are sized on the income every owned loom would make running
  /// non-stop, including the boost if active.
  static double rewardIncome(GameState s, DateTime now) =>
      Economy.potentialIncome(s, boosted: isBoosted(s, now));

  static GameState timeWarp(
    GameState s,
    DateTime now, {
    required double hours,
    required int stars,
  }) {
    if (s.stars < stars) return s;
    final gain = rewardIncome(s, now) * hours * 3600;
    return addEarnings(s.copyWith(stars: s.stars - stars), gain);
  }

  // ------------------------------------------------------------ nightmares

  static NightmareResult tapNightmare(GameState s, DateTime now) {
    if (!s.nightmareVisible) return NightmareResult(s, 0, offerAd: false);
    final reward =
        rewardIncome(s, now) *
        Balance.nightmareRewardSeconds *
        Perks.value(s, PerkEffect.nightmareRewardMult);
    var next = addEarnings(s, reward).copyWith(
      nightmareLeft: 0,
      stats: s.stats.copyWith(nightmaresChased: s.stats.nightmaresChased + 1),
    );
    next = DreamJarRules.addPoints(next, DreamJar.pointsPerNightmare);
    // The bonus is offered on a strip, on the nightmare just chased.
    next = OfferRules.afterNightmare(next, now);
    return NightmareResult(
      next,
      reward,
      offerAd:
          OfferRules.showing(next, null, now)?.kind == AdPlacement.nightmare,
    );
  }

  // ------------------------------------------------------- ad day limits

  /// Resets the per-day ad counters when a new local day starts. A day
  /// earlier than the counters' (clock or time zone moved back) keeps
  /// them, like the chest, so the limits can't be refilled that way.
  static GameState rollAdDay(GameState s, DateTime now) {
    final today = localDayIndex(now);
    if (today <= s.adDay) return s;
    return s.copyWith(adDay: today, freeStarAdsToday: 0, nightmareAdsToday: 0);
  }

  static int freeStarAdsLeft(GameState s, DateTime now) {
    final rolled = rollAdDay(s, now);
    return math.max(0, Balance.freeStarAdsPerDay - rolled.freeStarAdsToday);
  }

  static GameState grantFreeStars(GameState s, DateTime now) {
    final next = rollAdDay(s, now);
    if (next.freeStarAdsToday >= Balance.freeStarAdsPerDay) return s;
    return next.copyWith(
      stars: next.stars + Balance.freeStarsPerAd,
      freeStarAdsToday: next.freeStarAdsToday + 1,
    );
  }

  // ----------------------------------------------------------- daily chest

  static ChestStatus chestStatus(GameState s, DateTime now) {
    final today = localDayIndex(now);
    if (today <= s.chestLastDay) {
      // Claimed today, or the clock went backwards: nothing until tomorrow.
      return ChestStatus(available: false, day: _clampDay(s.chestStreak));
    }
    // It never starts over (1.6): a missed day only makes it wait. After
    // the seventh chest the next round begins.
    return ChestStatus(
      available: true,
      day: s.chestStreak < Balance.dailyChestStars.length
          ? math.max(0, s.chestStreak) + 1
          : 1,
      waited: s.chestStreak > 0 && today > s.chestLastDay + 1,
    );
  }

  static int _clampDay(int d) =>
      d.clamp(1, Balance.dailyChestStars.length).toInt();

  static GameState claimChest(GameState s, DateTime now) {
    final status = chestStatus(s, now);
    if (!status.available) return s;
    final today = localDayIndex(now);
    // The long run doesn't wrap at day 7. Saves from before 1.5 start it
    // at their 7-day streak.
    final run = math.max(s.stats.chestRun, s.chestStreak) + 1;
    final next = s.copyWith(
      stars: s.stars + status.stars,
      chestLastDay: today,
      chestStreak: status.day,
      stats: s.stats.copyWith(
        bestChestStreak: math.max(s.stats.bestChestStreak, status.day),
        chestsClaimed: s.stats.chestsClaimed + 1,
        chestRun: run,
        bestChestRun: math.max(s.stats.bestChestRun, run),
      ),
    );
    return OfferRules.afterChest(
      chestHasCards(s, now)
          ? Rewards.grant(next, chestCards(status), Seeded.hash(today, 55))
          : next,
      status,
      now,
    );
  }

  /// Helper cards come into the game on day 3, and so into the chest.
  static bool chestHasCards(GameState s, DateTime now) =>
      FirstDays.day(s, now, 3);

  /// The helper cards in a chest: one, rare on the seventh day.
  static Reward chestCards(ChestStatus status) => Reward(
    cards: Cards.chestCards,
    cardRarity: status.day >= Balance.dailyChestStars.length
        ? Rarity.rare
        : Rarity.common,
  );

  // ---------------------------------------------------------- achievements

  static double achievementProgress(GameState s, AchievementDef a) =>
      AchievementRules.progress(s, a);

  static String achievementText(AchievementDef a) =>
      AchievementRules.describe(a);

  static bool achievementComplete(GameState s, AchievementDef a) =>
      achievementProgress(s, a) >= a.target;

  static List<AchievementDef> claimableAchievements(GameState s) => [
    for (final a in Balance.achievements)
      if (!s.claimedAchievements.contains(a.id) && achievementComplete(s, a)) a,
  ];

  static GameState claimAchievement(GameState s, String id) {
    final matches = Balance.achievements.where((a) => a.id == id);
    if (matches.isEmpty) return s;
    final a = matches.first;
    if (s.claimedAchievements.contains(id) || !achievementComplete(s, a)) {
      return s;
    }
    return Rewards.addShards(
      s.copyWith(
        stars: s.stars + a.stars,
        claimedAchievements: {...s.claimedAchievements, id},
      ),
      a.shards,
    );
  }

  // -------------------------------------------------------------- products

  static const String removeAdsId = 'remove_ads';
  static const String starterPackId = 'starter_pack';
  static const String goldenLoomId = 'golden_loom';
  static final Set<String> oneTimeProducts = {
    removeAdsId,
    starterPackId,
    goldenLoomId,
    ...IslandPacks.ids.values,
  };
  static Set<String> get allProducts => {
    ...oneTimeProducts,
    ...Balance.consumableProducts,
  };

  /// Grants a confirmed purchase. A token that was already granted returns
  /// the same state, so a repeated callback never double-grants.
  static GameState grantPurchase(
    GameState s,
    String productId,
    String token,
    DateTime now,
  ) {
    if (token.isEmpty || s.grantedTokens.contains(token)) return s;
    var next = s.copyWith(grantedTokens: {...s.grantedTokens, token});
    switch (productId) {
      case removeAdsId:
        next = next.copyWith(removeAds: true);
      case goldenLoomId:
        next = next.copyWith(goldenLoom: true);
      case starterPackId:
        if (s.starterPackBought) return next;
        next = addBoost(
          next.copyWith(
            starterPackBought: true,
            stars: next.stars + Balance.starterPackStars,
          ),
          now,
          Balance.starterPackBoostHours,
        );
      case DreamJar.productId:
        next = DreamJarRules.open(next, Seeded.ofString(token));
      case NightPass.productId:
        next = PassRules.buy(next, now);
      case NightPass.midnightId:
        next = PassRules.buy(next, now, midnight: true);
      case NightPass.upgradeId:
        next = PassRules.buy(next, now, night: false, midnight: true);
      default:
        final island = IslandPacks.of(productId);
        if (island != null) return LaunchRules.givePack(next, island, now);
        final stars = Balance.starPacks[productId];
        if (stars == null) return s;
        next = next.copyWith(stars: next.stars + stars);
    }
    return next;
  }

  /// Re-applies one-time products Play reports as owned (restore).
  static GameState restoreOwned(GameState s, Iterable<String> productIds) {
    var next = s;
    for (final id in productIds) {
      switch (id) {
        case removeAdsId when !next.removeAds:
          next = next.copyWith(removeAds: true);
        case goldenLoomId when !next.goldenLoom:
          next = next.copyWith(goldenLoom: true);
        case starterPackId when !next.starterPackBought:
          next = next.copyWith(starterPackBought: true);
        default:
          final island = IslandPacks.of(id);
          if (island != null && !next.launch.packs.contains(island)) {
            next = LaunchRules.ownPack(next, island);
          }
      }
    }
    return next;
  }

  static bool starterPackOffered(GameState s, DateTime now) {
    final deadline = s.starterPackDeadlineMs;
    return !s.starterPackBought &&
        deadline != null &&
        now.millisecondsSinceEpoch < deadline;
  }

  // --------------------------------------------------------------- invites

  /// Stars the inviter earns for friend number [n] (1-based).
  static int inviterStarsForFriend(int n) {
    if (n > Balance.inviteMaxFriends) return 0;
    final ladderTop = Balance.inviteLadder.last.friends;
    return n <= ladderTop
        ? Balance.inviterStarsPerFriend
        : Balance.inviteExtraStarsAfterLadder;
  }

  /// Grants rewards for friends who qualified since the last call.
  static GameState applyInviteProgress(
    GameState s,
    int friendsQualified,
    DateTime now,
  ) {
    final target = math.min(friendsQualified, Balance.inviteMaxFriends);
    var next = s;
    for (var n = s.invite.friendsRewarded + 1; n <= target; n++) {
      next = next.copyWith(stars: next.stars + inviterStarsForFriend(n));
      for (final tier in Balance.inviteLadder.where((t) => t.friends == n)) {
        next = next.copyWith(stars: next.stars + tier.stars);
        if (tier.boostHours > 0) {
          next = _addBoostUncapped(next, now, tier.boostHours);
        }
      }
    }
    return next.copyWith(
      invite: next.invite.copyWith(
        friendsQualified: math.max(friendsQualified, s.invite.friendsQualified),
        friendsRewarded: math.max(target, s.invite.friendsRewarded),
      ),
    );
  }

  /// Ladder boosts (24 h) are a gift, so they may exceed the normal cap.
  static GameState _addBoostUncapped(GameState s, DateTime now, double hours) {
    final start = math.max(s.boostEndMs, now.millisecondsSinceEpoch);
    return s.copyWith(boostEndMs: start + (hours * 3600000).round());
  }

  /// Highest ladder tier reached, or null.
  static InviteTier? inviteTier(GameState s) {
    InviteTier? best;
    for (final t in Balance.inviteLadder) {
      if (s.friendsWhoCount >= t.friends) best = t;
    }
    return best;
  }

  static bool hasGoldenNightcaps(GameState s) => Balance.inviteLadder.any(
    (t) => t.goldenNightcaps && s.friendsWhoCount >= t.friends,
  );

  static bool hasAurora(GameState s) => Balance.inviteLadder.any(
    (t) => t.auroraTheme && s.friendsWhoCount >= t.friends,
  );

  static bool isAmbassador(GameState s) => Balance.inviteLadder.any(
    (t) => t.ambassadorTitle && s.friendsWhoCount >= t.friends,
  );

  /// Whether a code may still be typed in (first 7 days, none applied yet).
  static bool canEnterInviteCode(GameState s, DateTime now) {
    final windowMs = Balance.inviteCodeWindowDays * Duration.millisecondsPerDay;
    return s.invite.appliedCode == null &&
        now.millisecondsSinceEpoch - s.installMs < windowMs;
  }

  /// The invited player's own gift, granted once they reach their first Dawn.
  static GameState grantInviteeGift(GameState s, DateTime now) {
    if (s.invite.appliedCode == null ||
        !s.invite.codeConfirmed ||
        s.invite.inviteeGiftClaimed ||
        s.dawnCount < 1) {
      return s;
    }
    return addBoost(
      s.copyWith(
        stars: s.stars + Balance.inviteeStars,
        invite: s.invite.copyWith(inviteeGiftClaimed: true),
      ),
      now,
      Balance.inviteeBoostHours,
    );
  }

  // ----------------------------------------------------------------- towns

  /// Loom [index] of the current night's town.
  static LoomDef loomDef(GameState s, int index) => Economy.loomDef(s, index);

  static List<int> unlockedTowns(GameState s) => TownRules.unlocked(s);

  /// Harbour tide multiplier now (1 elsewhere).
  static double tide(GameState s, DateTime now) =>
      TownRules.timeMultiplier(s, now.millisecondsSinceEpoch);

  static bool highTideAvailable(GameState s, DateTime now) =>
      TownRules.highTideAvailable(s, now);

  /// Collects the high-tide bonus: seconds of income, once per tide.
  static GameState collectHighTide(GameState s, DateTime now) {
    if (!highTideAvailable(s, now)) return s;
    final reward = rewardIncome(s, now) * TownRules.highTideSeconds(s);
    return addEarnings(s, reward).copyWith(
      highTideCycle: TownRules.tideNumber(now.millisecondsSinceEpoch),
      stats: s.stats.copyWith(highTides: s.stats.highTides + 1),
    );
  }

  // -------------------------------------------------------------- Moon Tree

  static bool canBuySkill(GameState s, String id) => SkillRules.canBuy(s, id);

  static GameState rankUpBranch(GameState s, SkillBranch b) =>
      SkillRules.rankUp(s, b);

  static GameState buySkill(GameState s, String id) => SkillRules.buy(s, id);

  // ---------------------------------------------------------- helper cards

  static bool canLevelUpCard(GameState s, String loomId) =>
      HelperCards.canLevelUp(s, loomId);

  static GameState levelUpCard(GameState s, String loomId) =>
      HelperCards.levelUp(s, loomId);

  // --------------------------------------------------------------- missions

  /// Sets today's and this week's missions if they changed (also done by
  /// the ticker); call on resume so the list is fresh before the first
  /// tick.
  static GameState refreshMissions(GameState s, DateTime now) =>
      MissionRules.update(MissionRules.refresh(s, now));

  static GameState claimDailyBonus(GameState s) =>
      MissionRules.claimDailyBonus(s);

  static GameState openWeeklyChest(GameState s) =>
      MissionRules.openChestStep(s);

  static GameState claimMission(
    GameState s, {
    required bool weekly,
    required int index,
  }) => MissionRules.claim(s, weekly: weekly, index: index);

  // ------------------------------------------------------------ commissions

  static GameState acceptCommission(GameState s, int slot, DateTime now) =>
      CommissionRules.accept(s, slot, now);

  static GameState declineCommission(GameState s, int slot, DateTime now) =>
      CommissionRules.decline(s, slot, now);

  static GameState claimCommission(GameState s, int slot, DateTime now) =>
      CommissionRules.claim(s, slot, now);

  // ----------------------------------------------------------- lucid moments

  static bool lucidVisible(GameState s, DateTime now) =>
      LucidMoments.visible(s, now);

  static bool lucidActive(GameState s, DateTime now) =>
      LucidMoments.active(s, now);

  /// Taps the visible lucid moment: x7 income for 60 s (perks improve it).
  static GameState tapLucid(GameState s, DateTime now) {
    final next = LucidMoments.tap(s, now);
    if (identical(next, s)) return s;
    // A lucid dreamer steers the dream: the card goes to the helper
    // closest to its next level.
    return Rewards.grant(
      DreamJarRules.addPoints(next, DreamJar.pointsPerLucid),
      Lucid.reward,
      Seeded.hash(next.stats.lucidCaught, 13),
      cardLoom: HelperCards.nearestLevelUp(next),
    );
  }

  // -------------------------------------------------------------- dream jar

  static bool canOpenDreamJar(GameState s) => DreamJarRules.canOpen(s);

  static int dreamJarCapacity(GameState s) => DreamJarRules.capacity(s);

  // ----------------------------------------------------------------- events

  static EventDef? activeEvent(DateTime now, [GameState? s]) =>
      EventRules.active(now, s);

  static GameState eventTapLoom(GameState s, int i, DateTime now) =>
      EventRules.tapLoom(s, i, now);

  static GameState eventBuyLevels(
    GameState s,
    int i,
    int count,
    DateTime now,
  ) => EventRules.buyLevels(s, i, count, now);

  static GameState eventHireHelper(GameState s, int i, DateTime now) =>
      EventRules.hireHelper(s, i, now);

  // ---------------------------------------------------------- morning murmur

  static String murmur(GameState s, DateTime now) =>
      MorningMurmur.headline(s, now);

  // -------------------------------------------------------------- tutorial

  /// Tutorial steps (1.3, the station pipeline): tap the Moon Well, tap a
  /// loom, send a delivery from the Dream Post, buy a first upgrade (a
  /// station level, loom level or loom upgrade), hire a first keeper or
  /// loom helper.
  static bool tutorialStepDone(GameState s, int step) => switch (step) {
    0 => s.stats.wellDraws > 0 || s.well.keeper,
    1 => s.stats.woven > 0 || s.looms.any((l) => l.running || l.hasHelper),
    2 => s.stats.deliveries > 0 || s.post.keeper,
    3 =>
      s.stats.stationLevels > 0 ||
          s.stats.levelsBought > 0 ||
          s.stats.upgradesBought > 0,
    4 => s.stats.keepersHired > 0 || s.looms.any((l) => l.hasHelper),
    _ => true,
  };

  static GameState _checkTutorial(GameState s, DateTime now) {
    var step = s.tutorialStep;
    if (step >= GameState.tutorialDone) return s;
    while (step < GameState.tutorialDone && tutorialStepDone(s, step)) {
      step++;
    }
    if (step == s.tutorialStep) return s;
    return _finishTutorialIfDone(s.copyWith(tutorialStep: step), now);
  }

  static GameState skipTutorial(GameState s, DateTime now) {
    if (s.tutorialStep >= GameState.tutorialDone) return s;
    return _finishTutorialIfDone(
      // Skipped before the first draw: the bucket that draw fills.
      (s.stats.wellDraws == 0 && s.well.stock <= 0
              ? s.withStation(
                  StationId.well,
                  s.well.copyWith(stock: Pipeline.wellCap(s)),
                )
              : s)
          .copyWith(tutorialStep: GameState.tutorialDone),
      now,
    );
  }

  static GameState _finishTutorialIfDone(GameState s, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone ||
        s.starterPackDeadlineMs != null ||
        !FirstDays.extras(s, now)) {
      return s;
    }
    final hours = (Balance.starterPackOfferHours * 3600000).round();
    return s.copyWith(
      starterPackDeadlineMs: now.millisecondsSinceEpoch + hours,
    );
  }

  static GameState markHint(GameState s, String hint) =>
      s.hintsSeen.contains(hint)
      ? s
      : s.copyWith(hintsSeen: {...s.hintsSeen, hint});
}
