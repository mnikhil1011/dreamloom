import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';

import '../helpers/app_harness.dart';
import 'sea_test_utils.dart';

/// A game standing in the Stargarden; without [garden] it just arrived.
GameState inGarden(GardenState? garden, {bool there = true}) {
  final g = atSea(seaMid, there: false);
  final state = g.copyWith(
    installMs: appStart
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch,
    growth: const GrowthState(town: 20),
    cards: {
      ...g.cards,
      for (var i = 0; i < (garden?.level(GardenUpgrade.gardener) ?? 0); i++)
        Stargarden.gardeners[i].id: const CardState(level: 2, copies: 1),
    },
    islands: g.islands.copyWith(
      visited: const {IslandId.sleepsea, IslandId.stargarden},
      place: there ? IslandId.stargarden : null,
      garden: garden,
    ),
  );
  return garden == null ? GardenRules.start(state, appStart) : state;
}

GardenPlot bed(int kind, {int minutesAgo = 0, int stored = 0}) => GardenPlot(
  kind: kind,
  startMs: appStart
      .subtract(Duration(minutes: minutesAgo))
      .millisecondsSinceEpoch,
  stored: stored,
);

/// About a week in: four families, one gardener, two constellations.
final GardenState gardenMid = GardenState(
  startedMs: appStart.subtract(const Duration(days: 7)).millisecondsSinceEpoch,
  dust: 260000,
  lifetimeDust: 1.4e6,
  fruit: 34,
  seeds: const {0: 3, 1: 2, 2: 4, 12: 3, 13: 1, 14: 2, 24: 3, 25: 2, 36: 1},
  stars: const {0: 6, 1: 3, 2: 1, 12: 4, 13: 2, 14: 1, 24: 2, 25: 1},
  known: const {0, 1, 2, 3, 12, 13, 14, 24, 25, 26, 36},
  plots: [
    bed(24, stored: 2),
    bed(25, minutesAgo: 9),
    bed(26, minutesAgo: 12),
    bed(14, minutesAgo: 25),
    bed(2, minutesAgo: 14),
    bed(3, minutesAgo: 1),
    bed(12, minutesAgo: 2),
    GardenPlot.empty,
    GardenPlot.empty,
    bed(36, minutesAgo: 9),
  ],
  crosses: [
    GardenCross(
      a: 24,
      b: 13,
      startMs: appStart
          .subtract(const Duration(minutes: 30))
          .millisecondsSinceEpoch,
      seconds: 75,
    ),
    null,
    null,
  ],
  levels: const {
    GardenUpgrade.greenhouse: 2,
    GardenUpgrade.plots: 3,
    GardenUpgrade.soil: 9,
    GardenUpgrade.mist: 2,
    GardenUpgrade.gardener: 1,
    GardenUpgrade.barn: 2,
    GardenUpgrade.cloud: 1,
    GardenUpgrade.pollinator: 1,
  },
  placed: const {0: 7, 1: 7, 2: 3},
  run: GardenRun(
    appStart.subtract(const Duration(minutes: 70)).millisecondsSinceEpoch,
    60,
  ),
  runsDone: 5,
  harvests: 210,
  crossed: 12,
  mists: 130,
  moths: 40,
  visitMs: appStart
      .subtract(const Duration(minutes: 10))
      .millisecondsSinceEpoch,
  starLooms: 3,
  goal: 12,
);

/// Everything open, nearly every kind known.
final GardenState gardenLate = gardenMid.copyWith(
  dust: 4e11,
  lifetimeDust: 9e12,
  fruit: 5400,
  known: {for (var k = 0; k < 90; k++) k},
  seeds: {for (var k = 0; k < 90; k++) k: 1 + k % 7},
  stars: {for (var k = 0; k < 90; k++) k: k % 5},
  plots: [
    for (var i = 0; i < 24; i++)
      bed(66 + i, minutesAgo: 400 * (i % 6), stored: i % 4),
  ],
  levels: const {
    GardenUpgrade.greenhouse: 6,
    GardenUpgrade.plots: 10,
    GardenUpgrade.soil: 40,
    GardenUpgrade.mist: 5,
    GardenUpgrade.gardener: 4,
    GardenUpgrade.barn: 10,
    GardenUpgrade.cloud: 4,
    GardenUpgrade.pollinator: 2,
  },
  placed: {
    for (var c = 0; c < 19; c++) c: (1 << Stargarden.sky[c].points.length) - 1,
    19: 5,
  },
  starLooms: 40,
  goal: 23,
);
