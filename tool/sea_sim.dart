import 'dart:math' as math;

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/engine/sea_goals.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';

/// How someone plays the Sleepsea.
class SeaPlayer {
  const SeaPlayer(
    this.name, {
    required this.hours,
    required this.minutes,
    this.tapEvery = 0.45,
  });
  final String name;

  /// Hours of the day they open it, and for how long each time.
  final List<int> hours;
  final double minutes;

  /// Seconds between two taps in a dive.
  final double tapEvery;

  static const regular = SeaPlayer(
    'regular',
    hours: [8, 12, 16, 19, 22],
    minutes: 6,
  );
  static const casual = SeaPlayer(
    'casual',
    hours: [8, 14, 21],
    minutes: 4,
    tapEvery: 0.9,
  );
}

class SeaDay {
  SeaDay(this.day, this.state, this.sessions, this.bought, this.news);
  final int day;
  final SeaState state;
  final int sessions;
  final int bought;

  /// Things that happened for the first time.
  final int news;
}

/// Plays the Sleepsea alone, dive by dive with the real dive engine.
class SeaSimulator {
  SeaSimulator(this.player);
  final SeaPlayer player;

  static final DateTime arrival = DateTime(2027, 1, 3, 8);

  /// Minutes after arrival of each first (first 30 minutes and later).
  final Map<String, double> firsts = {};
  final List<SeaDay> days = [];

  late GameState _g;
  late DateTime _now;
  int _bought = 0;

  static GameState fresh() =>
      GameState.initial(
        arrival.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
      ).copyWith(
        dawnCount: 3,
        islands: const IslandsState(
          boatRepaired: true,
          bottleRead: true,
          visited: {IslandId.sleepsea},
        ),
      );

  SeaState get _s => SeaRules.of(_g);

  /// Playing one island of a whole game (tool/world_sim.dart), which keeps
  /// the time itself.
  bool _guest = false;

  /// Everything there is to do on the island, but dives.
  GameState visit(GameState g, DateTime now) {
    _guest = true;
    _g = g;
    _now = now;
    _chores();
    return _g;
  }

  /// One dive, if the Bell has air for it: the game after it and how many
  /// seconds it took.
  (GameState, double)? dive(GameState g, DateTime now) {
    _guest = true;
    _g = g;
    _now = now;
    if (!SeaRules.canDive(_s, SeaRules.deepestLayer(_s)) ||
        (_s.air <= 0.6 && _s.tides == 0)) {
      return null;
    }
    final took = _dive();
    return (_g, took);
  }

  void _wait(double seconds) {
    if (_guest) return;
    _now = _now.add(Duration(milliseconds: (seconds * 1000).round()));
    _g = SeaRules.tick(_g, _now);
  }

  void _first(String what) =>
      firsts.putIfAbsent(what, () => _now.difference(arrival).inSeconds / 60);

  void run(int count, {double firstMinutes = 30}) {
    _now = arrival;
    _g = SeaRules.advance(fresh(), _now);
    for (var day = 0; day < count; day++) {
      _bought = 0;
      final before = firsts.length + _s.dreams.length + _s.pages.length;
      final midnight = DateTime(2027, 1, 3 + day);
      for (final (i, h) in player.hours.indexed) {
        final at = midnight.add(Duration(hours: h));
        if (at.isAfter(_now)) {
          _wait(at.difference(_now).inMilliseconds / 1000);
        }
        // Two Dawns a day, on average, for most of the game.
        if ((day > 0 && i == 0) || i == 3) {
          _g = SeaRules.dawnTide(_g, 8 * 3600, _now);
        }
        _session(day == 0 && i == 0 ? firstMinutes : player.minutes);
      }
      days.add(
        SeaDay(
          day,
          _s,
          player.hours.length,
          _bought,
          firsts.length + _s.dreams.length + _s.pages.length - before,
        ),
      );
    }
  }

  void _session(double minutes) {
    final end = _now.add(Duration(seconds: (minutes * 60).round()));
    do {
      _chores();
      if (SeaRules.canDive(_s, SeaRules.deepestLayer(_s)) &&
          (_s.air > 0.6 || _s.tides > 0)) {
        _dive();
      } else {
        _wait(15);
      }
    } while (_now.isBefore(end));
    _chores();
  }

  void _chores() {
    _g = SeaRules.collect(_g);
    for (var b = 0; b < Sleepsea.crew.length; b++) {
      if (SeaRules.tripBack(_s, b, _now)) {
        _g = SeaRules.unpack(_g, b, _now);
        _first('first trip back');
      }
      if (SeaRules.canSend(_s, b)) _g = SeaRules.send(_g, b, 60, _now);
    }
    _g = SeaRules.plantBest(_g);
    for (var g = 0; g < _s.pearls.length; g++) {
      while (SeaRules.canPolish(_s, g)) {
        _g = SeaRules.polish(_g, g);
      }
    }
    _g = SeaRules.plantBest(_g);
    // What the reef has no room for goes home.
    if (_s.plantedCount >= SeaRules.room(_s)) {
      for (var g = 0; g < _s.pearls.length; g++) {
        // The Stargarden and the caravans want a few.
        final keep = _g.islands.visited.length > 1 ? 4 : 0;
        if (_s.pearls[g] > keep) {
          _g = SeaRules.sendHome(_g, g, _s.pearls[g] - keep);
          _first('first inlay');
        }
      }
    }
    while (SeaGoals.ready(_s)) {
      _g = SeaGoals.claim(_g);
    }
    // The cheapest thing first; the hull when it is not much dearer.
    for (;;) {
      SeaUpgrade? best;
      var bestCost = double.infinity;
      for (final u in SeaUpgrade.values) {
        final c = SeaRules.cost(_s, u);
        if (c == null || !SeaRules.unlocked(_s, u)) continue;
        final weighed = u == SeaUpgrade.hull ? c / 4 : c;
        if (weighed < bestCost) {
          best = u;
          bestCost = weighed;
        }
      }
      if (best == null || !SeaRules.canBuy(_s, best)) break;
      _g = SeaRules.buy(_g, best);
      _bought++;
      _first('buy ${best.name}');
      _wait(2);
    }
    if (SeaRules.rank(_s) >= 2) _first('rank 2');
  }

  double _dive() {
    final layer = SeaRules.deepestLayer(_s);
    final run = DiveRun(SeaRules.setup(_g, layer));
    play(run, player.tapEvery);
    _wait(run.time + 6);
    _g = SeaRules.land(_g, run, _now);
    _first('dive');
    _first('layer ${_s.reached}');
    if (_s.records > 0) _first('record ${_s.records}');
    if (_s.whales > 0) _first('whale');
    for (final c in _s.companions.keys) {
      _first(c);
    }
    if (_s.dreams.isNotEmpty) _first('sunken dream');
    if (_s.dreams.length == Sleepsea.dreams.length) _first('all dreams');
    if (_s.pages.values.where((p) => p == 31).length ==
        Sleepsea.stories.length) {
      _first('all stories');
    }
    return run.time + 6;
  }

  /// A sensible player: ping when ready, take the best thing in sight,
  /// tap what drifts by, and go up with the last breath or a full hold.
  static void play(DiveRun run, double tapEvery) {
    var tapAt = 1.0;
    const dt = 0.1;
    while (!run.over) {
      run.tick(dt);
      if (run.time < tapAt) continue;
      final e = run.event;
      if (e != null) {
        run.tapEvent(part: e.tapped);
        tapAt = run.time + tapEvery;
        continue;
      }
      if (run.holdFull || run.air < 1.5) {
        if (run.reaching == null) run.surface();
        continue;
      }
      if (run.canPing) {
        run.ping();
        tapAt = run.time + tapEvery;
        continue;
      }
      if (run.reaching != null) continue;
      WaterFind? best;
      for (final f in run.water) {
        if (!run.visible(f) || (f.y - run.depth).abs() > 1) continue;
        if (best == null || _worth(f.find) > _worth(best.find)) best = f;
      }
      if (best != null) {
        run.grab(best);
        tapAt = run.time + tapEvery;
      }
    }
  }

  static double _worth(SeaFind f) => f.rare ? 100 : math.max(0, f.value) + 1;
}
