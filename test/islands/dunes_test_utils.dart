import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';

import '../helpers/app_harness.dart';
import 'garden_test_utils.dart';

/// Constellations 0 to [n] finished.
Map<int, int> _sky(int n) => {
  for (var c = 0; c < n; c++) c: (1 << Stargarden.sky[c].points.length) - 1,
};

/// A game standing in the Dunes; without [dunes] it just arrived.
GameState inDunes(DunesState? dunes, {bool there = true, int sky = 5}) {
  final g = inGarden(gardenMid, there: false);
  final state = g.copyWith(
    installMs: appStart
        .subtract(const Duration(days: 60))
        .millisecondsSinceEpoch,
    growth: const GrowthState(town: 30),
    cards: {
      ...g.cards,
      for (var i = 0; i < (dunes?.level(DuneUpgrade.masters) ?? 0); i++)
        Dunes.masters[i].id: const CardState(level: 2, copies: 1),
      for (var i = 0; i < (dunes?.level(DuneUpgrade.keepers) ?? 0); i++)
        Dunes.keepers[i].id: const CardState(level: 1, copies: 1),
    },
    islands: g.islands.copyWith(
      visited: {...IslandId.values},
      place: there ? IslandId.dunes : null,
      garden: g.islands.garden.copyWith(placed: _sky(sky)),
      dunes: dunes,
    ),
  );
  return dunes == null ? DunesRules.start(state, appStart) : state;
}

int _ago(num minutes) =>
    appStart.millisecondsSinceEpoch - (minutes * 60000).round();

/// A week in: three rings open, two masters, a storm just over.
final DunesState dunesMid = DunesState(
  startedMs: _ago(7 * 1440 + 22 + 60),
  sand: 48000,
  lifetimeSand: 2.6e6,
  sleep: 37,
  lifetimeSleep: 260,
  opened: const {0, 1, 2, 3, 4, 5, 6, 8, 9, 10},
  emptied: {0: _ago(1), 4: _ago(3), 9: _ago(6), 10: _ago(2)},
  caravans: [
    Caravan(
      a: 4,
      b: 9,
      startMs: _ago(4),
      tripMs: 11 * 60000,
      load: const DuneLoad(sand: 900, loads: 1, mixed: 1),
      yard: const DuneLoad(
        sand: 2300,
        loads: 2,
        mixed: 2,
        goods: {Good.honey: 2, Good.glass: 2},
      ),
    ),
    Caravan(
      a: 6,
      b: 10,
      startMs: _ago(2),
      tripMs: 9 * 60000,
      load: const DuneLoad(sand: 500, sleep: 3, loads: 1, mixed: 1),
    ),
    const Caravan(a: 0, b: 1),
  ],
  levels: const {
    DuneUpgrade.caravans: 2,
    DuneUpgrade.masters: 2,
    DuneUpgrade.saddles: 7,
    DuneUpgrade.wells: 2,
    DuneUpgrade.sails: 2,
    DuneUpgrade.stalls: 3,
    DuneUpgrade.keepers: 1,
    DuneUpgrade.yard: 1,
    DuneUpgrade.hourglass: 2,
  },
  sleepers: 6,
  bank: 64,
  flips: 9,
  contracts: [
    DuneContract(
      seq: 20,
      good: Good.honey,
      need: 3,
      startMs: _ago(200),
      have: 3,
    ),
    DuneContract(seq: 21, good: Good.tea, need: 4, startMs: _ago(300), have: 1),
    DuneContract(seq: 22, good: Good.glass, need: 2, startMs: _ago(-95)),
  ],
  contractSeq: 23,
  contractsDone: 11,
  week: 1,
  weekHave: 7,
  letters: 1,
  loads: 240,
  handTrips: 60,
  mixed: 150,
  finds: 5,
  stormSeen: 50,
  cratesUsed: 12,
  crateMs: _ago(300),
  goal: 15,
);

/// Every oasis open, every clue found, the glass full.
final DunesState dunesLate = dunesMid.copyWith(
  sand: 6e13,
  lifetimeSand: 9e14,
  sleep: 4100,
  opened: {
    for (var i = 0; i < Dunes.oases.length; i++)
      if (i != Dunes.sleepingDune) i,
  },
  caravans: [
    for (final (i, r) in const [
      (24, 26),
      (14, 21),
      (20, 24),
      (16, 11),
      (28, 27),
    ].indexed)
      Caravan(
        a: r.$1,
        b: r.$2,
        startMs: _ago(8 + i * 5),
        tripMs: 48 * 60000,
        load: const DuneLoad(sand: 9e11, loads: 1, mixed: 1),
        yard: i < 4
            ? DuneLoad(sand: 8e11 * i, loads: i, mixed: i)
            : DuneLoad.none,
      ),
  ],
  levels: const {
    DuneUpgrade.caravans: 4,
    DuneUpgrade.masters: 4,
    DuneUpgrade.saddles: 44,
    DuneUpgrade.wells: 10,
    DuneUpgrade.sails: 12,
    DuneUpgrade.stalls: 24,
    DuneUpgrade.keepers: 2,
    DuneUpgrade.yard: 8,
    DuneUpgrade.hourglass: 9,
  },
  bank: 300,
  letters: 6,
  goal: 24,
);
