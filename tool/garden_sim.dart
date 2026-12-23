import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/garden_goals.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';

import 'sea_sim.dart';

class GardenDay {
  GardenDay(this.day, this.state, this.bought, this.news);
  final int day;
  final GardenState state;
  final int bought;

  /// New kinds, stars placed and other firsts.
  final int news;
}

/// Plays the Stargarden alone. [player]'s hours and minutes are shared
/// with the Sleepsea's simulator.
class GardenSimulator {
  GardenSimulator(this.player);
  final SeaPlayer player;

  /// A Wednesday.
  static final DateTime arrival = DateTime(2027, 1, 20, 8);

  final Map<String, double> firsts = {};
  final List<GardenDay> days = [];
  late GameState _g;
  late DateTime _now;
  int _bought = 0;

  GardenState get _s => GardenRules.of(_g);

  /// Everything there is to do on the island, as one place of a whole game
  /// (tool/world_sim.dart). [minutesAhead]: until the next visit.
  GameState visit(GameState g, DateTime now, int minutesAhead) {
    _g = g;
    _now = now;
    _chores(minutesAhead);
    return _g;
  }

  void _first(String what) =>
      firsts.putIfAbsent(what, () => _now.difference(arrival).inSeconds / 60);

  void _wait(int seconds) {
    _now = _now.add(Duration(seconds: seconds));
    _g = GardenRules.advance(_g, _now);
  }

  static GameState fresh() =>
      GameState.initial(
        arrival.subtract(const Duration(days: 20)).millisecondsSinceEpoch,
      ).copyWith(
        dawnCount: 20,
        islands: const IslandsState(
          boatRepaired: true,
          bottleRead: true,
          visited: {IslandId.sleepsea, IslandId.stargarden},
          // A few pearls of each kind are kept for the garden.
          sea: SeaState(reached: 3, pearls: [40, 40, 40, 40, 40, 40]),
        ),
      );

  void run(int count, {int firstMinutes = 30}) {
    _now = arrival;
    _g = GardenRules.start(fresh(), _now);
    for (var day = 0; day < count; day++) {
      _bought = 0;
      final before = _news;
      final midnight = DateTime(2027, 1, 20 + day);
      for (final (i, h) in player.hours.indexed) {
        final at = midnight.add(Duration(hours: h));
        if (at.isAfter(_now)) _wait(at.difference(_now).inSeconds);
        final next = i + 1 < player.hours.length
            ? player.hours[i + 1] - h
            : 24 - h + player.hours.first;
        _session(
          day == 0 && i == 0 ? firstMinutes : player.minutes.round(),
          next * 60,
        );
      }
      days.add(GardenDay(day, _s, _bought, _news - before));
    }
  }

  int get _news =>
      firsts.length +
      _s.placed.values.fold(0, (a, b) => a + b.toRadixString(2).length);

  void _session(int minutes, int away) {
    final end = _now.add(Duration(minutes: minutes));
    while (_now.isBefore(end)) {
      _chores(end.difference(_now).inMinutes < 2 ? away : 5);
      _wait(20);
    }
    _chores(away);
  }

  /// What the garden still wants a star of: parents of a kind within
  /// reach, and points in the sky.
  Set<int> _wanted() {
    final out = <int>{};
    for (final k in GardenRules.withinReach(_s)) {
      // Weekend kinds are prepared in time; others when they can work.
      final (a, b) = Stargarden.parents[k]!;
      if (_s.starsOf(a) == 0) out.add(a);
      if (_s.starsOf(b) == 0) out.add(b);
    }
    for (final c in GardenRules.openSky(_s)) {
      for (final (i, k) in Stargarden.wants[c].indexed) {
        if (!GardenRules.isPlaced(_s, c, i) && _s.starsOf(k) == 0) out.add(k);
      }
    }
    return out;
  }

  void _chores(int minutesAhead) {
    _g = GardenRules.unpackRun(GardenRules.harvestAll(_g, _now), _now);
    _g = GardenRules.greet(_g, _now);
    if (_s.run == null) {
      _g = GardenRules.sendRun(_g, minutesAhead > 300 ? 480 : 60, _now);
    }
    for (var i = 0; i < 3; i++) {
      final known = _s.known.length;
      _g = GardenRules.openCross(_g, i, _now);
      if (_s.known.length > known) _first('kind ${_s.known.length}');
    }
    for (final k in GardenRules.withinReach(_s)) {
      if (_s.crosses.any((c) => c?.child == k)) continue;
      final (a, b) = Stargarden.parents[k]!;
      _g = GardenRules.cross(_g, a, b, _now);
    }
    for (final c in GardenRules.openSky(_s)) {
      for (var i = 0; i < Stargarden.sky[c].points.length; i++) {
        _g = GardenRules.place(_g, c, i);
      }
      if (GardenRules.finished(_s, c)) {
        _first('constellation ${GardenRules.finishedCount(_s)}');
      }
    }
    while (GardenGoals.ready(_s)) {
      _g = GardenGoals.claim(_g);
    }
    for (;;) {
      GardenUpgrade? best;
      var bestCost = double.infinity;
      for (final u in GardenUpgrade.values) {
        final c = GardenRules.cost(_s, u);
        if (c == null || !GardenRules.unlocked(_s, u)) continue;
        final w = u == GardenUpgrade.greenhouse ? c / 4 : c;
        if (w < bestCost) {
          best = u;
          bestCost = w;
        }
      }
      if (best == null || !GardenRules.canBuy(_s, best)) break;
      _g = GardenRules.buy(_g, best);
      _bought++;
      _first('buy ${best.name} ${_s.level(best)}');
    }
    final fruitBuys = _s.starLooms + _g.islands.sea.starlight;
    // Starfruit: a little for the Bell, the rest for the looms.
    if (_s.starLooms > _g.islands.sea.starlight * 6) {
      _g = GardenRules.buyStarlight(_g);
    }
    if (_s.starLooms <= _g.islands.sea.starlight * 6 ||
        _g.islands.sea.starlight == 5) {
      _g = GardenRules.buyStarLoom(_g);
    }
    _bought += _s.starLooms + _g.islands.sea.starlight - fruitBuys;
    if (_s.starLooms > 0) _first('star loom');
    if (_g.islands.sea.starlight > 0) _first('starlight');
    _plant(minutesAhead);
    _g = GardenRules.mistAll(_g, _now);
  }

  void _plant(int minutesAhead) {
    final wanted = _wanted().where((k) => GardenRules.canPlant(_s, k)).toList();
    final growing = {for (final p in _s.plots) ?p.kind};
    for (var i = 0; i < _s.plots.length; i++) {
      final p = _s.plots[i];
      final started =
          p.kind != null && GardenRules.progress(_s, i, _now) > 0.05;
      // What is needed next first, then what pays best until next time.
      final want = wanted.where((k) => !growing.contains(k)).firstOrNull;
      if (want != null && (!started || !wanted.contains(p.kind))) {
        _g = GardenRules.plant(_g, i, want, _now);
        growing.add(want);
        continue;
      }
      if (p.kind != null && wanted.contains(p.kind)) continue;
      // Before a long break everything but nearly ripe stars makes way.
      final leaving = minutesAhead > 30;
      if (started && !(leaving && GardenRules.progress(_s, i, _now) < 0.6)) {
        continue;
      }
      final best = _s.known
          .where((k) => GardenRules.canPlant(_s, k))
          .reduce(
            (a, b) =>
                _pays(a, i, minutesAhead) >= _pays(b, i, minutesAhead) ? a : b,
          );
      if (best != p.kind) _g = GardenRules.plant(_g, i, best, _now);
    }
  }

  double _pays(int k, int plot, int minutes) {
    final n = GardenRules.tended(_s, plot)
        ? (minutes ~/ Stargarden.minutesOf(k)).clamp(
            0,
            GardenRules.barnCap(_s) + 1,
          )
        : (minutes >= Stargarden.minutesOf(k) ? 1 : 0);
    return n == 0
        ? Stargarden.dustOf(k) * minutes / Stargarden.minutesOf(k) * 0.5
        : Stargarden.dustOf(k) * n;
  }
}
