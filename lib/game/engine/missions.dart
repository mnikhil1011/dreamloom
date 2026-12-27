import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/islands.dart';
import '../../config/moon_tree.dart';
import '../../config/night_pass.dart';
import '../../config/growth.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../core/clock.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'first_days.dart';
import 'economy.dart';
import 'growth.dart';
import 'helper_cards.dart';
import 'launch.dart';
import 'minigames.dart';
import 'perks.dart';
import 'rewards.dart';
import 'seeded.dart';
import '../../core/i18n.dart';

/// Daily (3) and weekly (5) missions, drawn from [MissionPool] by the day
/// and week number, so everyone gets the same set on the same day. Days
/// are the chest's days ([localDayIndex]); weeks start on Monday.
abstract final class MissionRules {
  /// Week number of a day index (day 0, 1 Jan 1970, was a Thursday).
  static int weekOf(int day) => (day + 3) ~/ 7;

  static final Map<String, MissionTemplate> _templates = {
    for (final t in [
      ...MissionPool.daily,
      ...MissionPool.weekly,
      ...MissionPool.dailyIslands,
      ...MissionPool.weeklyIslands,
    ])
      t.id: t,
  };

  static MissionTemplate? template(String id) => _templates[id];

  /// Counter metrics count from when the mission was set; the others are
  /// a value reached at any moment.
  static bool isCounter(MissionMetric m) =>
      m.index < MissionMetric.anyLoomLevel.index;

  static double metric(GameState s, MissionMetric m) => switch (m) {
    MissionMetric.taps => s.stats.taps.toDouble(),
    MissionMetric.levelsBought =>
      (s.stats.levelsBought + s.stats.stationLevels).toDouble(),
    MissionMetric.nightmares => s.stats.nightmaresChased.toDouble(),
    MissionMetric.helpersHired => s.stats.helpersHired.toDouble(),
    MissionMetric.lucidCaught => s.stats.lucidCaught.toDouble(),
    MissionMetric.commissionsDone => s.stats.commissionsDone.toDouble(),
    MissionMetric.chestsClaimed => s.stats.chestsClaimed.toDouble(),
    MissionMetric.upgradesBought => s.stats.stationLevels.toDouble(),
    MissionMetric.buildsDone => (s.growth.built + s.growth.looks).toDouble(),
    MissionMetric.missionsDone => s.stats.missionsDone.toDouble(),
    MissionMetric.rareDrops => s.stats.rareDrops.toDouble(),
    MissionMetric.cardLevelUps => s.stats.cardLevelUps.toDouble(),
    MissionMetric.skillNodes => s.skills.length.toDouble(),
    MissionMetric.highTides => s.stats.highTides.toDouble(),
    MissionMetric.seaDives => s.islands.sea.dives.toDouble(),
    MissionMetric.seaTrips => s.islands.sea.tripsDone.toDouble(),
    MissionMetric.starHarvests => s.islands.garden.harvests.toDouble(),
    MissionMetric.starsMisted => s.islands.garden.mists.toDouble(),
    MissionMetric.gardenVisitors => s.islands.garden.moths.toDouble(),
    MissionMetric.caravansSent => s.islands.dunes.handTrips.toDouble(),
    MissionMetric.loadsSold => s.islands.dunes.loads.toDouble(),
    MissionMetric.stormFinds => s.islands.dunes.finds.toDouble(),
    MissionMetric.earned => s.totalEarned,
    MissionMetric.anyLoomLevel =>
      s.looms.fold<int>(0, (m, l) => math.max(m, l.level)).toDouble(),
  };

  /// The target for [t] given the player's progress.
  static double targetFor(GameState s, MissionTemplate t) {
    if (t.metric != MissionMetric.earned) return t.target;
    final v = math.max(
      1000.0,
      Economy.potentialIncome(s, boosted: false) * t.target * 60,
    );
    // Round down to 1, 2 or 5 x a power of ten so it reads well.
    // 10.0, not 10: an int power overflows past 10^18.
    final p = math
        .pow(10.0, (math.log(v) / math.ln10 + 1e-9).floor())
        .toDouble();
    final m = v / p;
    return clampValue(p * (m >= 5 ? 5 : (m >= 2 ? 2 : 1)));
  }

  /// A target for a value mission the player has already reached
  /// ([now] >= the usual target): the next step up, or null when there is
  /// none (the loom is as big as they get).
  static double? _raised(MissionMetric m, double now) =>
      m == MissionMetric.anyLoomLevel
      ? Economy.nextMilestone(now.round())?.toDouble()
      : null;

  /// Whether the helpers' cards have [times] more levels in them; with
  /// every card at its last level that mission could never be finished.
  static bool _cardsCanLevel(GameState s, double times) {
    var left = 0;
    for (final def in Towns.allLooms) {
      left += HelperCards.stepsLeft(s, def.id);
      if (left >= times) return true;
    }
    return false;
  }

  /// Whether something in the town still waits for a hand: a station
  /// without its keeper, or a loom without its helper.
  static bool handWork(GameState s) =>
      !s.well.keeper ||
      !s.post.keeper ||
      s.looms.any((l) => l.owned && !l.hasHelper);

  /// Levels still to be bought at looms, the well and the Post.
  static int _levelsLeft(GameState s) => [
    for (final l in s.looms)
      if (l.owned) l.level,
    s.well.level,
    s.post.level,
  ].fold(0, (n, l) => n + math.max(0, Balance.maxLevel - l));

  /// Jobs for the builders within reach: buildings of the next levels and
  /// looks no more than ten levels away.
  static int _buildsAhead(GameState s) =>
      Roster.all
          .where(
            (b) =>
                b.level <= GrowthRules.level(s) + 3 &&
                !GrowthRules.isBuilt(s, b.id),
          )
          .length +
      [
        for (final l in s.looms)
          if (l.owned) l.level,
        s.well.level,
        s.post.level,
      ].where((l) {
        final next = Tiers.nextLevel(l);
        return next != null && next - l <= 10;
      }).length;

  /// Whether the player can get [t] done the way the town stands now: a
  /// full house has nobody left to hire (QA, 1.5 playtest).
  static bool fits(GameState s, MissionTemplate t, double target) =>
      switch (t.metric) {
        MissionMetric.taps => handWork(s),
        MissionMetric.levelsBought ||
        MissionMetric.upgradesBought => _levelsLeft(s) >= target * 2,
        MissionMetric.helpersHired =>
          s.looms.where((l) => l.owned && !l.hasHelper).length >= target,
        MissionMetric.cardLevelUps => _cardsCanLevel(s, target),
        MissionMetric.buildsDone => _buildsAhead(s) >= target,
        MissionMetric.seaTrips => s.islands.sea.tripsDone > 0,
        MissionMetric.stormFinds => s.islands.dunes.finds > 0,
        _ => true,
      };

  /// Draws [count] missions from [pool] in a seeded order. A value
  /// mission the player has already reached (a loom past level 50 at
  /// midnight, a night already over the target) would be done the moment
  /// it is set, so its target is raised to the next step; if there is no
  /// next step, the next template in the order is used instead.
  static List<Mission> _generate(
    GameState s,
    List<MissionTemplate> pool,
    int count,
    int seed,
    int nowMs, {
    Set<String> not = const {},
  }) {
    final out = <Mission>[];
    for (final i in Seeded.pick(pool.length, pool.length, seed)) {
      if (out.length >= count) break;
      final t = pool[i];
      if (not.contains(t.id)) continue;
      if (t.metric == MissionMetric.nightmares && !FirstDays.nightmares(s)) {
        continue;
      }
      final counter = isCounter(t.metric);
      var target = targetFor(s, t);
      final now = metric(s, t.metric);
      if (!counter && now >= target) {
        final raised = _raised(t.metric, now);
        if (raised == null) continue;
        target = raised;
      }
      if (!fits(s, t, target)) continue;
      out.add(
        Mission(
          templateId: t.id,
          target: target,
          baseline: counter ? now : 0,
          seed: Seeded.hash(seed, i),
        ),
      );
    }
    return List.unmodifiable(out);
  }

  /// The town's missions with one on an island among them, once there is
  /// one: a different island each day or week.
  static List<Mission> _mixed(
    GameState s, {
    required bool weekly,
    required int round,
    required int nowMs,
  }) {
    final (pool, islands, count, salt) = weekly
        ? (
            MissionPool.weekly,
            MissionPool.weeklyIslands,
            MissionPool.weeklyCount,
            202,
          )
        : (
            MissionPool.daily,
            MissionPool.dailyIslands,
            MissionPool.dailyCount,
            101,
          );
    final seed = Seeded.hash(round, salt);
    final open = [
      for (final id in IslandId.values)
        if (s.islands.visited.contains(id)) id,
    ];
    final there = open.isEmpty
        ? const <Mission>[]
        : _generate(
            s,
            [
              for (final t in islands)
                if (t.place == open[round % open.length]) t,
            ],
            1,
            seed,
            nowMs,
          );
    return List.unmodifiable([
      ...there,
      ..._generate(s, pool, count - there.length, seed, nowMs),
    ]);
  }

  /// A mission to spin by hand can't be finished once a keeper runs every
  /// station: another takes its place.
  static List<Mission>? _unstuck(
    GameState s,
    List<Mission> list,
    List<MissionTemplate> pool,
    int nowMs,
  ) {
    final i = list.indexWhere(
      (m) =>
          !m.done &&
          !m.claimed &&
          template(m.templateId)?.metric == MissionMetric.taps,
    );
    if (i < 0) return null;
    final next = _generate(
      s,
      pool,
      1,
      Seeded.hash(nowMs ~/ Duration.millisecondsPerDay, 505),
      nowMs,
      not: {for (final m in list) m.templateId},
    );
    return next.isEmpty
        ? null
        : List.unmodifiable(List.of(list)..[i] = next.first);
  }

  /// Sets new daily and weekly missions when the day or week has changed.
  /// A clock moved backwards keeps the current missions.
  static GameState refresh(GameState s, DateTime now) {
    final day = localDayIndex(now);
    final week = weekOf(day);
    final b = s.missions;
    final newDay = day > b.day;
    final newWeek = week > b.week;
    final nowMs = now.millisecondsSinceEpoch;
    if (!newDay && !newWeek) {
      if (handWork(s)) return s;
      final daily = _unstuck(s, b.daily, MissionPool.daily, nowMs);
      final weekly = _unstuck(s, b.weekly, MissionPool.weekly, nowMs);
      return daily == null && weekly == null
          ? s
          : s.copyWith(
              missions: b.copyWith(daily: daily, weekly: weekly),
            );
    }
    return s.copyWith(
      missions: b.copyWith(
        day: newDay ? day : null,
        dailyBonus: newDay ? false : null,
        chestSteps: newWeek ? 0 : null,
        week: newWeek ? week : null,
        daily: newDay
            ? _mixed(s, weekly: false, round: day, nowMs: nowMs)
            : null,
        weekly: newWeek
            ? _mixed(s, weekly: true, round: week, nowMs: nowMs)
            : null,
      ),
    );
  }

  static List<Mission>? _progressed(GameState s, List<Mission> list) {
    List<Mission>? out;
    for (var i = 0; i < list.length; i++) {
      final m = list[i];
      if (m.claimed || m.done) continue;
      final t = template(m.templateId);
      if (t == null) continue;
      final v = metric(s, t.metric);
      final p = isCounter(t.metric) ? v - m.baseline : v;
      if (p > m.progress) {
        out ??= List.of(list);
        out[i] = m.copyWith(progress: p);
      }
    }
    return out;
  }

  /// Updates mission progress from the game's counters (same state when
  /// nothing moved).
  static GameState update(GameState s) {
    final daily = _progressed(s, s.missions.daily);
    final weekly = _progressed(s, s.missions.weekly);
    if (daily == null && weekly == null) return s;
    return s.copyWith(
      missions: s.missions.copyWith(
        daily: daily == null ? null : List.unmodifiable(daily),
        weekly: weekly == null ? null : List.unmodifiable(weekly),
      ),
    );
  }

  /// The reward for [m], including the Card sense perk.
  static Reward reward(GameState s, Mission m) {
    final t = template(m.templateId);
    if (t == null) return Reward.none;
    final extra = Perks.value(s, PerkEffect.cardDropAdd).round();
    return t.reward.cards > 0 ? t.reward.plusCards(extra) : t.reward;
  }

  /// Claims a finished mission. Same state if it isn't done, was claimed,
  /// or [index] is out of range.
  static GameState claim(
    GameState s, {
    required bool weekly,
    required int index,
  }) {
    final list = weekly ? s.missions.weekly : s.missions.daily;
    if (index < 0 || index >= list.length) return s;
    final m = list[index];
    if (m.claimed || !m.done) return s;
    final updated = List.of(list)..[index] = m.copyWith(claimed: true);
    var next = s.copyWith(
      missions: weekly
          ? s.missions.copyWith(weekly: List.unmodifiable(updated))
          : s.missions.copyWith(daily: List.unmodifiable(updated)),
      stats: weekly
          ? null
          : s.stats.copyWith(missionsDone: s.stats.missionsDone + 1),
    );
    next = Rewards.grant(next, reward(s, m), m.seed);
    next = GrowthRules.addLevels(
      next,
      weekly ? TownLevels.perDaily : TownLevels.perMission,
    );
    next = PassRules.add(
      next,
      weekly ? NightPass.perWeekly : NightPass.perDaily,
    );
    return update(next);
  }

  static bool dailyBonusReady(GameState s) =>
      !s.missions.dailyBonus &&
      s.missions.daily.isNotEmpty &&
      s.missions.daily.every((m) => m.claimed);

  /// Pays the bonus for a finished day.
  static GameState claimDailyBonus(GameState s) {
    if (!dailyBonusReady(s)) return s;
    return Rewards.grant(
      GrowthRules.addLevels(
        s.copyWith(missions: s.missions.copyWith(dailyBonus: true)),
        TownLevels.perDaily,
      ),
      MissionPool.dailyBonus,
      Seeded.hash(s.missions.day, 303),
    );
  }

  /// Steps of the weekly chest earned (opened or not).
  static int chestStepsEarned(GameState s) => math.min(
    MissionPool.weeklyChest.length,
    s.missions.weekly.where((m) => m.claimed).length,
  );

  static int chestStepsReady(GameState s) =>
      math.max(0, chestStepsEarned(s) - s.missions.chestSteps);

  /// Opens the next earned step of the weekly chest.
  static GameState openChestStep(GameState s) {
    if (chestStepsReady(s) == 0) return s;
    final k = s.missions.chestSteps;
    final step = MissionPool.weeklyChest[k];
    final next = Rewards.grant(
      s.copyWith(missions: s.missions.copyWith(chestSteps: k + 1)),
      step.reward,
      Seeded.hash(s.missions.week, 404, k),
    );
    final last = k + 1 == MissionPool.weeklyChest.length;
    return MinigameRules.addEssence(
      last
          ? next.copyWith(
              stats: next.stats.copyWith(
                weeklyChests: next.stats.weeklyChests + 1,
              ),
            )
          : next,
      step.essence,
    );
  }

  /// Player-facing text, e.g. "Buy 75 loom levels".
  static String describe(Mission m) {
    final t = template(m.templateId);
    if (t == null) return '';
    final n = m.target >= 1e6
        ? formatNumber(m.target)
        : m.target.round().toString();
    return tr(t.text).replaceAll('{n}', n);
  }
}
