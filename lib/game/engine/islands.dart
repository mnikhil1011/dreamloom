import 'dart:math' as math;

import '../../config/islands.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import 'growth.dart';
import 'stargarden.dart';

/// When the islands open and how the player gets there (1.6). The islands
/// earn side by side: neither they nor the town reset each other.
abstract final class IslandRules {
  /// Days since install by the player's own calendar; the first is 1. A
  /// clock set back never goes below that.
  static int day(GameState s, DateTime now) => math.max(
    1,
    1 +
        localDayIndex(now) -
        localDayIndex(
          // A damaged save may hold any number.
          DateTime.fromMillisecondsSinceEpoch(
            s.installMs.clamp(0, 8640000000000000),
          ),
        ),
  );

  /// Layers of the Sleepsea reached.
  static int layersReached(GameState s) =>
      s.islands.visited.contains(IslandId.sleepsea)
      ? s.islands.sea.reached + 1
      : 0;

  /// Constellations finished in the Stargarden.
  static int constellations(GameState s) =>
      GardenRules.finishedCount(s.islands.garden);

  static IslandStage stage(GameState s, IslandId id, DateTime now) {
    final def = Islands.of(id);
    if (!def.built && !Islands.previewUnbuilt) return IslandStage.hidden;
    if (s.islands.visited.contains(id)) return IslandStage.open;
    // The town's own first steps come before any teaser.
    if (s.tutorialStep < GameState.tutorialDone) return IslandStage.hidden;
    final level = s.growth.level;
    if (level >= def.level) return IslandStage.ready;
    return level >= def.teaserLevel ? IslandStage.teaser : IslandStage.hidden;
  }

  /// Whether the wreck lies on the shore (until it is repaired).
  static bool wreckShows(GameState s, DateTime now) =>
      !s.islands.boatRepaired &&
      stage(s, IslandId.sleepsea, now) != IslandStage.hidden;

  /// Whether the bottle waits to be read.
  static bool bottleShows(GameState s, DateTime now) =>
      !s.islands.bottleRead &&
      stage(s, IslandId.sleepsea, now) != IslandStage.hidden &&
      s.growth.level >= Islands.bottleLevel;

  static GameState readBottle(GameState s, DateTime now) => bottleShows(s, now)
      ? s.copyWith(islands: s.islands.copyWith(bottleRead: true))
      : s;

  static double boatCost(GameState s) => Islands.boatCost;

  static bool canRepairBoat(GameState s, DateTime now) =>
      !s.islands.boatRepaired &&
      stage(s, IslandId.sleepsea, now) == IslandStage.ready &&
      s.dreamlight >= boatCost(s);

  static GameState repairBoat(GameState s, DateTime now) =>
      canRepairBoat(s, now)
      ? GrowthRules.pay(s, boatCost(s)).copyWith(
          islands: s.islands.copyWith(boatRepaired: true, bottleRead: true),
        )
      : s;

  static bool canTravel(GameState s, IslandId id, DateTime now) =>
      s.islands.boatRepaired &&
      switch (stage(s, id, now)) {
        IslandStage.ready || IslandStage.open => true,
        _ => false,
      };

  /// Goes to [id], or back to the town for null. The first arrival opens
  /// the island for good.
  static GameState travel(GameState s, IslandId? id, DateTime now) {
    if (id == s.islands.place) return s;
    if (id == null) {
      return s.copyWith(islands: s.islands.copyWith(toTown: true));
    }
    if (!canTravel(s, id, now)) return s;
    return s.copyWith(
      islands: s.islands.copyWith(
        place: id,
        visited: Set<IslandId>.unmodifiable({...s.islands.visited, id}),
      ),
    );
  }

  /// The Islands button shows only once the boat sails, so new players
  /// never see it.
  static bool buttonShows(GameState s) => s.islands.boatRepaired;
}
