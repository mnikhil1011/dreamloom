import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/landmarks.dart';
import '../../config/moon_tree.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../model/game_state.dart';
import '../model/landmark_state.dart';
import '../model/venues_state.dart';
import 'economy.dart';
import 'engine.dart';
import 'seeded.dart';

/// Merges (1.9): what can go into a landmark, what one brings and the
/// present that waits there.
abstract final class LandmarkRules {
  static LandmarkState? stateOf(GameState s, String id) {
    for (final l in s.growth.landmarks) {
      if (l.id == id) return l;
    }
    return null;
  }

  static bool stands(GameState s, String id) => stateOf(s, id) != null;

  /// Whether it went into a bigger one.
  static bool gone(GameState s, String id) => s.growth.landmarks.any(
    (l) => l.parts.any((p) => p.id == Landmarks.mapId(id)),
  );

  static BuildJob? job(GameState s, String id) =>
      GrowthRules.jobAt(s, Landmarks.mapId(id));

  /// Its name in this town: what was chosen on its plot decides.
  static String nameOf(GameState s, GrandWorkDef d) {
    if (d.names.isEmpty) return d.name;
    final st = stateOf(s, d.id);
    final pick = st == null
        ? GrowthRules.pickOf(s, d.namedBy)?.id
        : st.parts.where((p) => p.id == d.namedBy).firstOrNull?.pick;
    return d.names[pick] ?? d.name;
  }

  // ------------------------------------------------------------- merging

  /// How far building [id] is on its way into a landmark, 0 to 1.
  static double _grown(GameState s, String id) {
    final loom = Roster.loomOf(id);
    if (loom >= 0) return s.looms[loom].level / Balance.maxLevel;
    if (Roster.venueOf(id) case final v?) {
      return s.venues.venue(v.id).level / VenueRules.topLevel(v);
    }
    if (Landmarks.of(id) case final l?) return stands(s, l.id) ? 1 : 0;
    final station = Roster.stationOf(id);
    return station == null ? 0 : s.station(station).level / Balance.maxLevel;
  }

  /// What would go into [d]: the building's ids and how far each is.
  static List<({String id, double grown})> parts(GameState s, GrandWorkDef d) {
    if (d.looms <= 0) {
      return [for (final id in d.parts) (id: id, grown: _grown(s, id))];
    }
    // The furthest looms; of those that are finished, the smallest.
    final looms = [for (var i = 0; i < s.looms.length; i++) i]
      ..sort((a, b) {
        final d = s.looms[b].level.compareTo(s.looms[a].level);
        if (d != 0) return d;
        final r = s.looms[a].rank.compareTo(s.looms[b].rank);
        return r != 0 ? r : a.compareTo(b);
      });
    return [
      for (final i in looms.take(d.looms))
        (id: Roster.loomId(i), grown: _grown(s, Roster.loomId(i))),
    ];
  }

  /// Whether [d] is the next of its kind to work for (it may be far off).
  static bool shown(GameState s, GrandWorkDef d) =>
      !stands(s, d.id) &&
      !gone(s, d.id) &&
      s.growth.level >= d.level &&
      (d.after == null || stands(s, d.after!));

  static double cost(GameState s, GrandWorkDef d) =>
      (Landmarks.price(d) * Perks.value(s, PerkEffect.buildCostMult))
          .ceilToDouble();

  /// All its parts are finished and none is being worked on.
  static bool ready(GameState s, GrandWorkDef d) =>
      shown(s, d) &&
      job(s, d.id) == null &&
      parts(
        s,
        d,
      ).every((p) => p.grown >= 1 && GrowthRules.jobAt(s, p.id) == null);

  static bool canMerge(GameState s, GrandWorkDef d) =>
      ready(s, d) &&
      GrowthRules.freeBuilders(s) > 0 &&
      s.dreamlight >= cost(s, d);

  /// The first landmark whose parts are finished.
  static GrandWorkDef? next(GameState s) {
    for (final d in Landmarks.all) {
      if (ready(s, d)) return d;
    }
    return null;
  }

  /// Whether building [id] is going into a landmark that is being built.
  static GrandWorkDef? into(GameState s, String id) {
    for (final j in s.growth.jobs) {
      if (j.kind == BuildKind.merge && j.to.split(',').contains(id)) {
        return Landmarks.of(j.id);
      }
    }
    return null;
  }

  static double seconds(GameState s) =>
      Landmarks.mergeSeconds * GrowthRules.pace(s);

  static GameState merge(GameState s, GrandWorkDef d, DateTime now) =>
      !canMerge(s, d)
      ? s
      : GrowthRules.startJob(
          GrowthRules.pay(s, cost(s, d)),
          Landmarks.mapId(d.id),
          BuildKind.merge,
          seconds(s),
          now,
          to: parts(s, d).map((p) => p.id).join(','),
        );

  /// The builders are done: the parts go in, their plots are free, and
  /// nothing they made is lost.
  static GameState finish(GameState s, GrandWorkDef d, String to, int ms) {
    if (stands(s, d.id)) return s;
    final ids = to.isEmpty
        ? [for (final p in parts(s, d)) p.id]
        : to.split(',');
    final state = LandmarkState(
      id: d.id,
      level: 1,
      parts: List.unmodifiable([
        for (final id in ids)
          (id: id, pick: GrowthRules.pickOf(s, id)?.id ?? ''),
      ]),
      nextMs: ms,
    );
    var next = s;
    final now = DateTime.fromMillisecondsSinceEpoch(ms);
    for (final id in ids) {
      if (Roster.venueOf(id) case final v?) {
        next = VenueRules.settle(next, v, now);
      }
    }
    final again = Map.of(s.growth.again);
    for (final id in ids) {
      final loom = Roster.loomOf(id);
      if (loom >= 0 && loom < next.looms.length) {
        final l = next.looms[loom];
        final top = next.looms.map((x) => x.rank).reduce(math.max);
        next = next.withLoom(
          loom,
          LoomState(
            hasHelper: l.hasHelper,
            rank: top + 1,
            since: next.growth.level,
            legacy: l.legacy + Economy.ownCapacity(next, loom),
          ),
        );
        again[id] = next.growth.level;
      } else if (Roster.venueOf(id) case final v?) {
        next = next.copyWith(
          venues: next.venues.withVenue(v.id, const VenueState()),
        );
        again[id] = next.growth.level;
      }
    }
    // Parts that are landmarks live on inside this one.
    final inside = {for (final id in ids) ?Landmarks.of(id)?.id};
    final kept = <LandmarkPart>[
      for (final l in s.growth.landmarks)
        if (inside.contains(l.id)) ...l.parts,
    ];
    next = next.copyWith(
      moonstones: next.moonstones + Landmarks.moonstones,
      stars: next.stars + Landmarks.gems,
      growth: next.growth.copyWith(
        again: Map.unmodifiable(again),
        landmarks: List.unmodifiable([
          ...next.growth.landmarks,
          state.copyWith(parts: List.unmodifiable([...state.parts, ...kept])),
        ]),
      ),
    );
    return GrowthRules.addLevels(next, Landmarks.townLevels);
  }

  // --------------------------------------------------------------- levels

  /// What the next level of [d] costs; null at the last one.
  static double? levelCost(GameState s, GrandWorkDef d) {
    final l = stateOf(s, d.id);
    if (l == null || gone(s, d.id) || l.level >= Landmarks.maxLevel) {
      return null;
    }
    if (d.flow case final f?) {
      final base = f == StationId.well
          ? Stations.wellBaseCost
          : Stations.postBaseCost;
      return Economy.clampCost(
        base *
            LevelCurves.cost.last *
            math.pow(Landmarks.flowGrowth, l.level - 1),
      );
    }
    return Economy.clampCost(
      Landmarks.price(d) *
          Landmarks.levelShare *
          math.pow(Landmarks.levelGrowth, l.level - 1),
    );
  }

  static GameState level(GameState s, GrandWorkDef d) {
    final cost = levelCost(s, d);
    if (cost == null || cost > s.dreamlight) return s;
    return raised(GrowthRules.pay(s, cost), d);
  }

  /// Up to [most] levels at once, as far as the light goes.
  static GameState levels(GameState s, GrandWorkDef d, {int most = 10}) {
    var next = s;
    for (var i = 0; i < most; i++) {
      final after = level(next, d);
      if (identical(after, next)) break;
      next = after;
    }
    return next;
  }

  /// How many levels [light] buys, up to [most], and what they cost.
  static (int, double) worth(
    GameState s,
    GrandWorkDef d,
    double light, {
    int most = 10,
  }) {
    var next = s;
    var sum = 0.0;
    for (var n = 0; n < most; n++) {
      final cost = levelCost(next, d);
      if (cost == null || sum + cost > light) return (n, sum);
      sum += cost;
      next = raised(next, d);
    }
    return (most, sum);
  }

  /// [s] with one level more at [d], paid or not.
  static GameState raised(GameState s, GrandWorkDef d) => s.copyWith(
    growth: s.growth.copyWith(
      landmarks: List.unmodifiable([
        for (final l in s.growth.landmarks)
          l.id == d.id ? l.copyWith(level: l.level + 1) : l,
      ]),
    ),
    stats: s.stats.copyWith(stationLevels: s.stats.stationLevels + 1),
  );

  // -------------------------------------------------------- what it helps

  /// What one landmark at [level] makes of all the town earns.
  static double lift(int level) =>
      1 + Landmarks.share + Landmarks.sharePerLevel * (level - 1);

  /// All of them together. What the places that went in did counts on.
  static double multiplier(GameState s) {
    var m = 1.0;
    for (final l in s.growth.landmarks) {
      m *= lift(l.level);
      if (gone(s, l.id)) continue;
      for (final p in l.parts) {
        final v = Roster.venueOf(p.id);
        if (v == null) continue;
        m *= VenueRules.shareAt(s, _face(v, p.pick), VenueRules.topLevel(v));
      }
    }
    return m;
  }

  static VenueDef _face(VenueDef v, String pick) =>
      v.choices.where((c) => c.pick == pick).firstOrNull ?? v;

  /// Levels of the places inside landmarks: they still lift the town.
  static int supportLevels(GameState s) {
    var n = 0;
    for (final l in s.growth.landmarks) {
      if (gone(s, l.id)) continue;
      for (final p in l.parts) {
        final v = Roster.venueOf(p.id);
        if (v != null) n += VenueRules.topLevel(v) - 1;
      }
    }
    return n;
  }

  /// Levels of place [id] that went into a landmark.
  static int kept(GameState s, String id) {
    for (final l in s.growth.landmarks) {
      if (l.parts.any((p) => p.id == id)) return Balance.maxSupportLevel;
    }
    return 0;
  }

  /// How much quicker the well or the Post is inside its landmark.
  static double flow(GameState s, StationId id) {
    for (final l in s.growth.landmarks) {
      if (Landmarks.byId[l.id]!.flow == id) {
        return math.pow(Landmarks.flowPerLevel, l.level).toDouble();
      }
    }
    return 1;
  }

  // ------------------------------------------------------------- presents

  static bool presentReady(GameState s, GrandWorkDef d, DateTime now) {
    final l = stateOf(s, d.id);
    if (l == null || gone(s, d.id)) return false;
    final ms = now.millisecondsSinceEpoch;
    // A clock set back never makes the wait longer than it was.
    return ms >= l.nextMs || l.nextMs - ms > Landmarks.presentSeconds * 1000;
  }

  static Duration presentLeft(GameState s, GrandWorkDef d, DateTime now) =>
      presentReady(s, d, now)
      ? Duration.zero
      : Duration(
          milliseconds: math.max(
            0,
            (stateOf(s, d.id)?.nextMs ?? 0) - now.millisecondsSinceEpoch,
          ),
        );

  static Reward rewardOf(LandmarkPresent p) => switch (p) {
    LandmarkPresent.gems => const Reward(stars: Landmarks.presentGems),
    LandmarkPresent.shards => const Reward(shards: Landmarks.presentShards),
    LandmarkPresent.cards => const Reward(cards: Landmarks.presentCards),
    LandmarkPresent.all => const Reward(
      stars: Landmarks.presentGems,
      shards: Landmarks.presentShards,
      cards: Landmarks.presentCards,
    ),
    _ => const Reward(),
  };

  /// The dreamlight in the present, now.
  static double light(GameState s, GrandWorkDef d, DateTime now) =>
      d.present == LandmarkPresent.light || d.present == LandmarkPresent.all
      ? (Engine.stationRates(
                  s.copyWith(lucid: const LucidState()),
                  now,
                ).income *
                Landmarks.lightSeconds)
            .roundToDouble()
      : 0;

  static GameState take(GameState s, GrandWorkDef d, DateTime now) {
    if (!presentReady(s, d, now)) return s;
    final ms = now.millisecondsSinceEpoch;
    var next = Engine.addEarnings(s, light(s, d, now));
    next = Rewards.grant(
      next,
      rewardOf(d.present),
      Seeded.hash(ms ~/ 1000, d.id.hashCode & 0xffff),
    );
    if (d.present == LandmarkPresent.rare || d.present == LandmarkPresent.all) {
      next = RareDreams.addMeter(
        next,
        Landmarks.presentRare * RareDreams.meanThreshold(next),
      );
    }
    return next.copyWith(
      growth: next.growth.copyWith(
        landmarks: List.unmodifiable([
          for (final l in next.growth.landmarks)
            l.id == d.id
                ? l.copyWith(nextMs: ms + Landmarks.presentSeconds * 1000)
                : l,
        ]),
      ),
    );
  }

  /// The town's income with and without landmark [d]'s next level.
  static (double, double) gain(GameState s, GrandWorkDef d, DateTime now) => (
    Engine.stationRates(s, now).income,
    Engine.stationRates(raised(s, d), now).income,
  );
}
