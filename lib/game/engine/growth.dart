import 'dart:math' as math;

import '../../config/choices.dart';
import '../../config/growth.dart';
import '../../config/landmarks.dart';
import '../../config/moon_tree.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/venues_state.dart';
import 'bedtime.dart';
import 'economy.dart';
import 'islands.dart';
import 'landmarks.dart';
import 'minigames.dart';
import 'perks.dart';
import 'rewards.dart';
import 'sleepsea.dart';
import 'stations.dart';
import 'venues.dart';

/// Where a building of the roster stands.
enum BuildingStage {
  /// Its Town Level is still to come.
  locked,

  /// It can be bought.
  open,

  /// Builders are at it.
  building,

  /// It stands.
  built,
}

/// The Town Level, the builders and their timers (1.9). Nothing here ever
/// takes anything away.
abstract final class GrowthRules {
  // ---------------------------------------------------------- Town Level

  static int level(GameState s) => s.growth.level;

  /// How full the bar is, 0 to 1 (full at the last level).
  static double fraction(GameState s) =>
      level(s) >= TownLevels.max ? 1 : s.growth.town - level(s);

  static GameState _with(GameState s, GrowthState g) => s.copyWith(growth: g);

  /// Moves the bar on by [levels] and gives what new levels bring.
  static GameState addLevels(GameState s, double levels) {
    if (levels.isNaN || levels <= 0 || level(s) >= TownLevels.max) return s;
    return _raise(s, s.growth.town + levels);
  }

  static GameState _raise(GameState s, double town) {
    final before = level(s);
    var next = _with(
      s,
      s.growth.copyWith(town: math.min(town, TownLevels.max.toDouble())),
    );
    for (var l = before + 1; l <= level(next); l++) {
      next = Rewards.addShards(next, levelShards(next, l));
      next = SeaRules.tide(next);
      if (l >= Builders.freeThirdAt && next.growth.builders < 3) {
        next = _with(next, next.growth.copyWith(builders: 3));
      }
    }
    return next;
  }

  /// Dream shards for reaching Town Level [l].
  static int levelShards(GameState s, int l) =>
      (TownLevels.shards(l) *
              Perks.value(s, PerkEffect.levelShardMult) *
              (1 +
                  Stations.gateLevelShards *
                      math.max(0, s.station(StationId.gate).level - 1)))
          .floor();

  /// Pays [cost] and fills the bar with what it is worth in seconds of the
  /// town's income. Callers check that it can be afforded.
  static GameState pay(GameState s, double cost) {
    final paid = s.copyWith(dreamlight: math.max(0, s.dreamlight - cost));
    if (cost <= 0 || !cost.isFinite) return paid;
    final a = level(s);
    if (a >= TownLevels.max) return paid;
    final income = math.max(1.0, Economy.potentialIncome(s, boosted: false));
    // One purchase never fills more than a level: a price set for another
    // town must not run away with the bar.
    final fill = math.min(1.0, cost / income / TownLevels.step(a));
    final extra = math.min(fill, s.growth.rest);
    if (extra <= 0) return addLevels(paid, fill);
    return addLevels(
      _with(paid, paid.growth.copyWith(rest: s.growth.rest - extra)),
      fill + extra,
    );
  }

  /// Time away makes the town well rested (TownLevels.restPerHour).
  static GameState rested(GameState s, double awaySeconds) {
    final hours = awaySeconds / 3600 - TownLevels.restAfter;
    if (level(s) < TownLevels.restFrom || !(hours > 0)) return s;
    return _with(
      s,
      s.growth.copyWith(
        rest: math.min(
          TownLevels.restMost,
          s.growth.rest + hours * TownLevels.restPerHour,
        ),
      ),
    );
  }

  // ------------------------------------------------------------ building

  static BuildJob? jobAt(GameState s, String id) {
    for (final j in s.growth.jobs) {
      if (j.id == id) return j;
    }
    return null;
  }

  static int freeBuilders(GameState s) =>
      math.max(0, s.growth.builders - s.growth.jobs.length);

  /// Whether building [id] stands.
  static bool isBuilt(GameState s, String id) {
    final loom = Roster.loomOf(id);
    if (loom >= 0) return loom < s.looms.length && s.looms[loom].owned;
    if (Landmarks.of(id) case final d?) return LandmarkRules.stands(s, d.id);
    if (Roster.venueOf(id) case final v?) {
      return s.venues.venue(v.id).level > 0;
    }
    if (Roster.gameOf(id) case final m?) return s.minigame(m.id).built;
    return s.unlocked.contains(id);
  }

  static BuildingStage stage(GameState s, BuildingDef b) => isBuilt(s, b.id)
      ? BuildingStage.built
      : jobAt(s, b.id) != null
      ? BuildingStage.building
      : level(s) >= b.level && _placeOpen(s, b)
      ? BuildingStage.open
      : BuildingStage.locked;

  /// A game's building stands in a district that has to be there first.
  static bool _placeOpen(GameState s, BuildingDef b) {
    final game = Roster.gameOf(b.id);
    return game == null || s.unlocked.contains(game.unlock);
  }

  /// What [b] costs before perks. Where a building went into a landmark
  /// the next one is priced for the town as it was then.
  static double baseCost(GameState s, BuildingDef b) {
    final again = s.growth.again[b.id];
    return again == null || again <= b.level
        ? b.cost
        : TownLevels.price(again) * b.dear;
  }

  static double buildCost(GameState s, BuildingDef b) =>
      (baseCost(s, b) * Perks.value(s, PerkEffect.buildCostMult))
          .ceilToDouble();

  static double pace(GameState s) =>
      Perks.value(s, PerkEffect.buildTimeMult) * VenueRules.lodge(s);

  static double buildSeconds(GameState s, BuildingDef b) {
    final v = b.seconds * pace(s) * BedtimeRules.time(s, b.tab);
    return s.growth.built < Builders.quickBuilds
        ? math.min(v, Builders.quickSeconds)
        : v;
  }

  /// A new look, of building [id] where today's dream may help.
  static double lookSeconds(GameState s, [String? id]) =>
      Builders.lookSeconds(level(s)) *
      pace(s) *
      BedtimeRules.time(s, id == null ? null : _tabOf(id));

  static BuildGroup? _tabOf(String id) => switch (id) {
    // These two always stood, so the roster doesn't have them.
    'well' => BuildGroup.gather,
    'post' => BuildGroup.deliver,
    _ => Roster.byId[id]?.tab,
  };

  /// Whether a builder can begin a new look now (one that takes no time
  /// needs nobody).
  static bool canStartLook(GameState s) =>
      lookSeconds(s) <= 0 || freeBuilders(s) > 0;

  static bool canBuild(GameState s, BuildingDef b) =>
      stage(s, b) == BuildingStage.open &&
      freeBuilders(s) > 0 &&
      s.dreamlight >= buildCost(s, b);

  /// Buys [b] and sends a builder; [pick] is what to put on a plot with a
  /// choice.
  static GameState build(
    GameState s,
    BuildingDef b,
    DateTime now, {
    String? pick,
  }) => canBuild(s, b)
      ? startJob(
          _withPick(pay(s, buildCost(s, b)), b.id, pick),
          b.id,
          BuildKind.build,
          buildSeconds(s, b),
          now,
        )
      : s;

  // ------------------------------------------------------------- choices

  /// What stands on the plot of [id], or will (the first one unless
  /// something else was picked); null where there is no choice.
  static PlotChoice? pickOf(GameState s, String id) {
    final all = Choices.of(id);
    if (all.isEmpty) return null;
    final pick = s.growth.picks[id];
    return all.firstWhere((c) => c.id == pick, orElse: () => all.first);
  }

  static GameState _withPick(GameState s, String id, String? pick) =>
      Choices.of(id).any((c) => c.id == pick)
      ? _with(
          s,
          s.growth.copyWith(
            picks: Map.unmodifiable({...s.growth.picks, id: pick!}),
          ),
        )
      : s;

  /// The choice that fits how the player has played so far: many taps, or
  /// many rare dreams, or neither.
  static PlotChoice? suits(GameState s, String id) {
    final all = Choices.of(id);
    if (all.isEmpty) return null;
    final minutes = s.stats.playSeconds / 60;
    // Too early to tell: somebody new is here, watching and tapping.
    if (minutes < 15) return all.first;
    final way = s.venues.cheers / minutes >= 2.5
        ? PlayWay.wakeful
        : s.stats.rareDrops / minutes >= 0.12
        ? PlayWay.curious
        : PlayWay.steady;
    return all.firstWhere((c) => c.way == way, orElse: () => all.last);
  }

  static bool swapFree(GameState s, DateTime now) =>
      localDayIndex(now) > s.growth.swapDay;

  /// Gems for a rebuild now: one a day is free.
  static int swapGems(GameState s, DateTime now) =>
      swapFree(s, now) ? 0 : Choices.rebuildGems;

  static bool canSwap(GameState s, String id, String pick, DateTime now) =>
      isBuilt(s, id) &&
      jobAt(s, id) == null &&
      LandmarkRules.into(s, id) == null &&
      freeBuilders(s) > 0 &&
      pickOf(s, id)?.id != pick &&
      Choices.of(id).any((c) => c.id == pick) &&
      s.stars >= swapGems(s, now);

  /// Turns the building on plot [id] into [pick]. It works on until the
  /// builders are done, and keeps its level.
  static GameState swap(GameState s, String id, String pick, DateTime now) {
    if (!canSwap(s, id, pick, now)) return s;
    final free = swapFree(s, now);
    final next = startJob(
      s.copyWith(stars: s.stars - swapGems(s, now)),
      id,
      BuildKind.swap,
      Choices.rebuildSeconds,
      now,
      to: pick,
    );
    return free
        ? _with(next, next.growth.copyWith(swapDay: localDayIndex(now)))
        : next;
  }

  static GameState _swapped(GameState s, String id, String pick, int ms) {
    final v = Roster.venueOf(id);
    final now = DateTime.fromMillisecondsSinceEpoch(ms);
    final next = _withPick(
      v == null ? s : VenueRules.settle(s, v, now),
      id,
      pick,
    );
    if (v == null) return next;
    // The new one starts afresh: no show of the old one, no old wait.
    final was = next.venues.venue(v.id);
    return next.copyWith(
      venues: next.venues.withVenue(
        v.id,
        VenueState(level: was.level, times: was.times),
      ),
    );
  }

  /// Sends a builder to [id] for [seconds]; what takes no time is done at
  /// once. The caller has paid and checked that somebody is free.
  static GameState startJob(
    GameState s,
    String id,
    BuildKind kind,
    double seconds,
    DateTime now, {
    String to = '',
  }) {
    final ms = now.millisecondsSinceEpoch;
    if (seconds <= 0) return _done(s, id, kind, ms, fresh: false, into: to);
    final long = _withTea(s, seconds, ms);
    return _with(
      s,
      s.growth.copyWith(
        jobs: List.unmodifiable([
          ...s.growth.jobs,
          BuildJob(
            id: id,
            kind: kind,
            startMs: ms,
            endMs: ms + (long * 1000).ceil(),
            to: to,
          ),
        ]),
      ),
    );
  }

  /// How long [seconds] of work take while Moon tea lasts.
  static double _withTea(GameState s, double seconds, int ms) {
    final tea = math.min(Builders.teaSeconds, (s.growth.teaMs - ms) / 1000);
    if (tea <= 0) return seconds;
    final work = tea * Builders.teaSpeed;
    return seconds <= work ? seconds / Builders.teaSpeed : tea + seconds - work;
  }

  static GameState _done(
    GameState s,
    String id,
    BuildKind kind,
    int ms, {
    bool fresh = true,
    String into = '',
  }) {
    final to = jobAt(s, id)?.to ?? into;
    var next = _with(
      s,
      s.growth.copyWith(
        jobs: List.unmodifiable([
          for (final j in s.growth.jobs)
            if (j.id != id) j,
        ]),
        built: s.growth.built + (kind == BuildKind.build ? 1 : 0),
        looks: s.growth.looks + (kind == BuildKind.look ? 1 : 0),
        fresh: fresh
            ? List.unmodifiable([
                for (final f
                    in s.growth.fresh.reversed.take(19).toList().reversed)
                  if (f != id) f,
                id,
              ])
            : null,
      ),
    );
    if (kind == BuildKind.swap) return _swapped(next, id, to, ms);
    if (kind == BuildKind.merge) {
      final d = Landmarks.of(id);
      return d == null ? next : LandmarkRules.finish(next, d, to, ms);
    }
    if (kind == BuildKind.look) {
      next = _applyLook(next, id);
      return addLevels(next, TownLevels.perLook);
    }
    next = raise(next, id);
    return addLevels(next, TownLevels.perBuilding);
  }

  /// Puts building [id] on the map (level 1), free of charge.
  static GameState raise(GameState s, String id) {
    if (isBuilt(s, id)) return s;
    final loom = Roster.loomOf(id);
    if (loom >= 0) {
      if (loom >= s.looms.length) return s;
      final next = s.withLoom(loom, s.looms[loom].copyWith(level: 1));
      return next.copyWith(
        stats: next.stats.copyWith(
          levelsBought: next.stats.levelsBought + 1,
          townBestOwned: Stats.raised(
            next.stats.townBestOwned,
            next.town,
            next.looms.where((l) => l.owned).length,
          ),
        ),
      );
    }
    if (Roster.venueOf(id) case final v?) {
      return s.copyWith(
        venues: s.venues.withVenue(
          v.id,
          s.venues.venue(v.id).copyWith(level: 1),
        ),
      );
    }
    if (Roster.gameOf(id) case final m?) return MinigameRules.open(s, m);
    if (!Unlocks.byId.containsKey(id)) return s;
    var next = s.copyWith(unlocked: {...s.unlocked, id});
    if (Roster.stationOf(id) case final station?) {
      final st = next.station(station);
      next = next.withStation(
        station,
        st.copyWith(
          level: math.max(1, st.level),
          stock: station == StationId.lantern
              ? Stations.lanternBaseMax.toDouble()
              : null,
        ),
      );
    }
    return next;
  }

  /// [s] with one level more at [id], paid or not: to look ahead.
  static GameState withLevel(GameState s, String id) => _applyLook(s, id);

  /// [s] with one level more at place [id]: to look ahead.
  static GameState withVenueLevel(GameState s, String id) {
    final v = s.venues.venue(id);
    return s.copyWith(
      venues: s.venues.withVenue(id, v.copyWith(level: v.level + 1)),
    );
  }

  static GameState _applyLook(GameState s, String id) {
    final loom = Roster.loomOf(id);
    if (loom >= 0 && loom < s.looms.length) {
      final l = s.looms[loom];
      final next = s.withLoom(loom, l.copyWith(level: l.level + 1));
      return next.copyWith(
        stats: next.stats.copyWith(
          levelsBought: next.stats.levelsBought + 1,
          townBestLevel: Stats.raised(
            next.stats.townBestLevel,
            next.town,
            l.level + 1,
          ),
        ),
      );
    }
    final station = Roster.stationOf(id);
    if (station == StationId.well || station == StationId.post) {
      return StationRules.levelUp(s, station!);
    }
    return s;
  }

  // -------------------------------------------------------------- timers

  static Duration left(BuildJob j, DateTime now) =>
      Duration(milliseconds: math.max(0, j.endMs - now.millisecondsSinceEpoch));

  static double progress(BuildJob j, DateTime now) => j.endMs <= j.startMs
      ? 1
      : ((now.millisecondsSinceEpoch - j.startMs) / (j.endMs - j.startMs))
            .clamp(0.0, 1.0)
            .toDouble();

  /// The third builder comes by itself on the fifth day too.
  static bool _thirdDue(GameState s, DateTime now) =>
      s.growth.builders < 3 &&
      s.tutorialStep >= GameState.tutorialDone &&
      IslandRules.day(s, now) >= Builders.freeThirdDay;

  /// Finishes what is due. A clock set back can't make a build longer than
  /// it was.
  static GameState tick(GameState s, DateTime now) {
    var next = _thirdDue(s, now) ? _with(s, s.growth.copyWith(builders: 3)) : s;
    if (s.growth.jobs.isEmpty) return next;
    final ms = now.millisecondsSinceEpoch;
    for (final j in s.growth.jobs) {
      if (ms >= j.endMs) {
        next = _done(next, j.id, j.kind, ms);
      } else if (ms < j.startMs - 60000) {
        next = _replace(
          next,
          j.copyWith(startMs: ms, endMs: ms + j.endMs - j.startMs),
        );
      }
    }
    return next;
  }

  static GameState _replace(GameState s, BuildJob job) => _with(
    s,
    s.growth.copyWith(
      jobs: List.unmodifiable([
        for (final j in s.growth.jobs) j.id == job.id ? job : j,
      ]),
    ),
  );

  /// Gems to finish job [id] now (null when nothing is built there).
  static int? skipGems(GameState s, String id, DateTime now) {
    final j = jobAt(s, id);
    return j == null
        ? null
        : Builders.skipGems(left(j, now).inMilliseconds / 1000);
  }

  static GameState skip(GameState s, String id, DateTime now) {
    final gems = skipGems(s, id, now);
    if (gems == null || gems > s.stars) return s;
    final j = jobAt(s, id)!;
    return _done(
      s.copyWith(stars: s.stars - gems),
      id,
      j.kind,
      now.millisecondsSinceEpoch,
    );
  }

  static int _adsToday(GameState s, DateTime now) =>
      localDayIndex(now) > s.growth.adDay ? 0 : s.growth.adsToday;

  /// Whether an ad can take half an hour off job [id].
  static bool canCut(GameState s, String id, DateTime now) {
    final j = jobAt(s, id);
    return j != null &&
        j.ads < Builders.adsPerBuild &&
        _adsToday(s, now) < Builders.adsPerDay &&
        left(j, now).inSeconds > Builders.freeSeconds;
  }

  static GameState cut(GameState s, String id, DateTime now) {
    if (!canCut(s, id, now)) return s;
    final j = jobAt(s, id)!;
    final ms = now.millisecondsSinceEpoch;
    final next = _replace(
      s,
      j.copyWith(
        endMs: math.max(ms, j.endMs - (Builders.adSeconds * 1000).round()),
        ads: j.ads + 1,
      ),
    );
    return tick(
      _with(
        next,
        next.growth.copyWith(
          adDay: math.max(localDayIndex(now), s.growth.adDay),
          adsToday: _adsToday(s, now) + 1,
        ),
      ),
      now,
    );
  }

  // ------------------------------------------------------------ builders

  /// Gems for one more builder; null with all of them here.
  static int? builderGems(GameState s) => Builders.gems[s.growth.builders + 1];

  static GameState hireBuilder(GameState s) {
    final gems = builderGems(s);
    if (gems == null || gems > s.stars) return s;
    return _with(
      s.copyWith(stars: s.stars - gems),
      s.growth.copyWith(builders: s.growth.builders + 1),
    );
  }

  static Duration teaLeft(GameState s, DateTime now) => Duration(
    milliseconds: (s.growth.teaMs - now.millisecondsSinceEpoch).clamp(
      0,
      (Builders.teaSeconds * 1000).round(),
    ),
  );

  static bool canBrewTea(GameState s, DateTime now) =>
      s.stars >= Builders.teaGems && teaLeft(s, now) == Duration.zero;

  /// Moon tea: every builder ten times as fast for an hour, also for what
  /// is begun while it lasts.
  static GameState brewTea(GameState s, DateTime now) => canBrewTea(s, now)
      ? pourTea(s.copyWith(stars: s.stars - Builders.teaGems), now)
      : s;

  static GameState pourTea(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final next = _with(
      s,
      s.growth.copyWith(teaMs: ms + (Builders.teaSeconds * 1000).round()),
    );
    return _with(
      next,
      next.growth.copyWith(
        jobs: List.unmodifiable([
          for (final j in next.growth.jobs)
            j.copyWith(
              endMs:
                  ms +
                  (_withTea(next, math.max(0, j.endMs - ms) / 1000, ms) * 1000)
                      .ceil(),
            ),
        ]),
      ),
    );
  }

  /// The player looked at building [id].
  static GameState seen(GameState s, String id) => !s.growth.fresh.contains(id)
      ? s
      : _with(
          s,
          s.growth.copyWith(
            fresh: List.unmodifiable([
              for (final f in s.growth.fresh)
                if (f != id) f,
            ]),
          ),
        );

  // -------------------------------------------------------------- looking

  /// Every building that can be bought now, cheapest level first.
  static List<BuildingDef> open(GameState s) => [
    for (final b in Roster.all)
      if (stage(s, b) == BuildingStage.open) b,
  ];

  /// The next one to come, for the goal line.
  static BuildingDef? next(GameState s) {
    for (final b in Roster.all) {
      if (stage(s, b) == BuildingStage.locked) return b;
    }
    return null;
  }
}
