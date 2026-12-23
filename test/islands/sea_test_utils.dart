import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';

import '../helpers/app_harness.dart';

/// A game standing in the Sleepsea.
GameState atSea(SeaState sea, {bool there = true}) => quietGame().copyWith(
  installMs: appStart.subtract(const Duration(days: 20)).millisecondsSinceEpoch,
  dawnCount: 6,
  dreamlight: 1e6,
  cards: {
    for (var i = 0; i < sea.level(SeaUpgrade.berths); i++)
      Sleepsea.crew[i].id: const CardState(level: 1),
  },
  islands: IslandsState(
    boatRepaired: true,
    bottleRead: true,
    visited: const {IslandId.sleepsea},
    place: there ? IslandId.sleepsea : null,
    sea: sea.copyWith(lastMs: appStart.millisecondsSinceEpoch),
  ),
);

const SeaState seaNew = SeaState();

/// About day 8.
final SeaState seaMid = SeaState(
  deepglow: 2.2e6,
  lifetimeGlow: 3e6,
  tank: 9000,
  pearls: const [4, 9, 5, 1, 0, 0],
  planted: const [6, 22, 19, 3, 0, 0],
  levels: const {
    SeaUpgrade.hull: 2,
    SeaUpgrade.air: 14,
    SeaUpgrade.lamp: 6,
    SeaUpgrade.sonar: 6,
    SeaUpgrade.claw: 6,
    SeaUpgrade.hold: 7,
    SeaUpgrade.berths: 3,
    SeaUpgrade.sorter: 2,
    SeaUpgrade.workshop: 2,
    SeaUpgrade.plots: 5,
    SeaUpgrade.pool: 3,
  },
  reached: 2,
  air: 0.6,
  tides: 1,
  dives: 80,
  layerDives: 9,
  trips: [
    CrewTrip(
      startMs: appStart
          .subtract(const Duration(minutes: 70))
          .millisecondsSinceEpoch,
      minutes: 60,
      layer: 2,
    ),
    CrewTrip(
      startMs: appStart
          .subtract(const Duration(minutes: 12))
          .millisecondsSinceEpoch,
      minutes: 30,
      layer: 2,
    ),
    null,
    null,
  ],
  tripsDone: 12,
  dreams: const {'kite_sea', 'sock_school', 'bath_ocean', 'jelly_disco'},
  pages: const {'button': 31, 'lamp': 3},
  companions: const {'bubblefin': 2, 'lampjelly': 1},
  inlay: 700,
  goal: 12,
  whales: 1,
);

/// At the Sleeping Heart, everything big.
final SeaState seaLate = seaMid.copyWith(
  deepglow: 4e10,
  lifetimeGlow: 3e11,
  pearls: const [2, 1, 0, 6, 9, 4],
  planted: const [0, 0, 0, 0, 10, 110],
  levels: const {
    SeaUpgrade.hull: 8,
    SeaUpgrade.air: 20,
    SeaUpgrade.lamp: 10,
    SeaUpgrade.sonar: 10,
    SeaUpgrade.claw: 10,
    SeaUpgrade.hold: 11,
    SeaUpgrade.berths: 4,
    SeaUpgrade.sorter: 5,
    SeaUpgrade.workshop: 5,
    SeaUpgrade.plots: 10,
    SeaUpgrade.pool: 8,
    SeaUpgrade.tender: 1,
  },
  reached: 5,
  records: 3,
  goal: 21,
);
