import 'dart:math' as math;

import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/dune_goals.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';

import 'sea_sim.dart';

class DuneDay {
  DuneDay(this.day, this.state, this.bought, this.news);
  final int day;
  final DunesState state;
  final int bought;

  /// Oases, contracts, finds, clues and firsts.
  final int news;
}

/// Plays the Hourglass Dunes alone. The Stargarden goes on lighting
/// constellations beside it, at the pace garden_sim.dart measures.
class DuneSimulator {
  DuneSimulator(this.player, {this.skyDays = 55});
  final SeaPlayer player;

  /// The day of the Stargarden on which the sky is full.
  final double skyDays;

  static final DateTime arrival = DateTime(2027, 2, 14, 8);
  final Map<String, double> firsts = {};
  final List<DuneDay> days = [];

  late GameState _g;
  late DateTime _now;
  int _bought = 0;

  static GameState fresh({int stars = 9}) =>
      GameState.initial(
        arrival.subtract(const Duration(days: 45)).millisecondsSinceEpoch,
      ).copyWith(
        dawnCount: 20,
        islands: IslandsState(
          boatRepaired: true,
          bottleRead: true,
          visited: const {
            IslandId.sleepsea,
            IslandId.stargarden,
            IslandId.dunes,
          },
          garden: sky(stars),
        ),
      );

  /// A garden with [n] finished constellations.
  static GardenState sky(int n) => GardenState(
    startedMs: 1,
    placed: {
      for (var c = 0; c < math.min(n, Stargarden.sky.length); c++)
        c: (1 << Stargarden.sky[c].points.length) - 1,
    },
  );

  DunesState get _s => DunesRules.of(_g);

  /// Everything there is to do on the island, as one place of a whole game
  /// (tool/world_sim.dart).
  GameState visit(GameState g, DateTime now) {
    _g = g;
    _now = now;
    _chores();
    return _g;
  }

  void _wait(double seconds, {bool playing = true}) {
    _now = _now.add(Duration(milliseconds: (seconds * 1000).round()));
    _g = playing ? DunesRules.play(_g, seconds) : DunesRules.away(_g, seconds);
    _g = DunesRules.advance(_g, _now);
  }

  void _first(String what) =>
      firsts.putIfAbsent(what, () => _now.difference(arrival).inSeconds / 60);

  void run(int count, {int firstMinutes = 30}) {
    _now = arrival;
    _g = DunesRules.start(fresh(), _now);
    for (var day = 0; day < count; day++) {
      _bought = 0;
      final before = _news;
      _g = _g.copyWith(
        islands: _g.islands.copyWith(
          garden: _g.islands.garden.copyWith(
            placed: sky((24 * (24 + day) / skyDays).floor()).placed,
          ),
        ),
      );
      final midnight = DateTime(2027, 2, 14 + day);
      for (final (i, h) in player.hours.indexed) {
        final at = midnight.add(Duration(hours: h));
        if (at.isAfter(_now)) {
          _wait(at.difference(_now).inSeconds.toDouble(), playing: false);
        }
        _session(day == 0 && i == 0 ? firstMinutes.toDouble() : player.minutes);
      }
      days.add(DuneDay(day, _s, _bought, _news - before));
    }
  }

  int get _news =>
      firsts.length +
      _s.opened.length +
      _s.contractsDone +
      _s.finds +
      _s.letters;

  void _session(double minutes) {
    final end = _now.add(Duration(seconds: (minutes * 60).round()));
    while (_now.isBefore(end)) {
      _chores();
      _wait(20);
    }
    _chores();
  }

  void _chores() {
    _g = DunesRules.dig(DunesRules.sellAll(_g, _now), _now);
    for (var i = 0; i < Dunes.contractSlots; i++) {
      _g = DunesRules.claimContract(_g, i, _now);
    }
    _g = DunesRules.claimWeek(_g, _now);
    while (DuneGoals.ready(_s)) {
      _g = DuneGoals.claim(_g);
      _first('goal ${_s.goal}');
    }
    if (_s.bank >= DunesRules.bankCap(_s) - 1 &&
        !(DunesRules.dunesKnown(_s) && !_s.awake)) {
      // Turned over for each place in turn.
      _g = DunesRules.flip(
        _g,
        [null, ...IslandId.values][_s.flips % 4],
        _now,
      ).state;
    }
    _g = DunesRules.wake(_g);
    if (_s.awake) _first('awake');
    for (final l in Lull.values) {
      if (l == Lull.town || DunesRules.lullLevel(_g, l) < _s.sleepers ~/ 3) {
        final before = _s.sleep;
        _g = DunesRules.spread(_g, l, _now);
        if (_s.sleep < before) _bought++;
      }
    }
    _spend();
    _roads();
    for (var r = 1; r < Dunes.rings; r++) {
      if (DunesRules.reached(_s) >= r) _first('ring $r');
    }
    if (_s.finds > 0) _first('dig');
    if (_s.opened.length == 30) _first('all oases');
  }

  void _spend() {
    for (;;) {
      final o = DunesRules.nextSpring(_g);
      // A new oasis is worth waiting for a little.
      final spring = o == null ? double.infinity : Dunes.openCost[o] / 3;
      DuneUpgrade? best;
      var bestCost = double.infinity;
      for (final u in DuneUpgrade.values) {
        final c = DunesRules.cost(_s, u);
        if (c == null || !DunesRules.unlocked(_s, u)) continue;
        if (c < bestCost) {
          best = u;
          bestCost = c;
        }
      }
      if (spring < bestCost) {
        final before = _s.opened.length;
        _g = DunesRules.openSpring(_g, o!);
        if (_s.opened.length == before) return;
      } else {
        if (best == null || !DunesRules.canBuy(_s, best)) {
          if (_s.awake) _g = DunesRules.wish(_g);
          return;
        }
        _g = DunesRules.buy(_g, best);
        _first('buy ${best.name} ${_s.level(best)}');
      }
      _bought++;
    }
  }

  void _roads() {
    while (DunesRules.freeCaravan(_s) != null) {
      // One caravan in three goes for sleep sand.
      final sleep = _s.handTrips % 3 == 2 && _s.opened.contains(2);
      final (a, b) = DunesRules.bestRoute(_g, _now, sleep: sleep)!;
      final extra = DunesRules.crates(_s, _now) > 0 ? Extra.dreams : Extra.none;
      _g = DunesRules.send(_g, a, b, _now, extra: extra);
    }
  }
}
