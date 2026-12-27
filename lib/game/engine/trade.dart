import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../model/game_state.dart';
import '../model/trade_state.dart';

/// The trade ring (1.9): counts what each place makes and lights the
/// landmark it is for. It only looks at what the islands already count, so
/// nothing in their own rules had to change.
abstract final class TradeRules {
  static TradeState of(GameState s) => s.islands.trade;
  static GameState _with(GameState s, TradeState t) =>
      s.copyWith(islands: s.islands.copyWith(trade: t));

  /// Nothing is made before the boat that carries it sails.
  static bool open(GameState s) => s.islands.boatRepaired;

  /// All that was ever done in the place that makes [g] (0 for thread,
  /// which goes by the clock).
  static int done(GameState s, TradeGood g) => switch (g) {
    TradeGood.thread => 0,
    TradeGood.pearl => s.islands.sea.dives + s.islands.sea.tripsDone,
    TradeGood.starlight => s.islands.garden.harvests,
    TradeGood.sand => s.islands.dunes.loads,
  };

  /// What [n] doings have made of [g] in all.
  static double madeOf(TradeGood g, int n) => n <= 0
      ? 0
      : switch (g) {
          TradeGood.thread => 0,
          TradeGood.pearl =>
            Trade.pearlScale * math.pow(n, Trade.pearlPower).toDouble(),
          TradeGood.starlight =>
            Trade.starScale * math.pow(n, Trade.starPower).toDouble(),
          TradeGood.sand =>
            Trade.sandScale * math.pow(n, Trade.sandPower).toDouble(),
        };

  /// Counts what was done since the last look. The same state when there
  /// is nothing new.
  static GameState _count(GameState s) {
    if (!open(s)) return s;
    var t = of(s);
    for (final g in TradeGood.values) {
      final now = done(s, g);
      final seen = t.seen[g.index];
      if (seen == now) continue;
      if (seen < 0) {
        // The first look: a game from before the ring gets a good part of
        // what it had already done.
        final gift = g == TradeGood.thread
            ? Trade.firstThread
            : math.min(Trade.oldGameGift, madeOf(g, now));
        t = t.sawIn(g, now);
        if (gift > 0) t = t.plus(g, gift);
      } else {
        final more = madeOf(g, now) - madeOf(g, seen);
        t = t.sawIn(g, now);
        if (more > 0) t = t.plus(g, more);
      }
    }
    return identical(t, of(s)) ? s : _with(s, t);
  }

  static GameState _spin(GameState s, double hours) =>
      open(s) && hours.isFinite && hours > 0
      ? _with(s, of(s).plus(TradeGood.thread, hours))
      : s;

  /// [seconds] of play, anywhere.
  static GameState tick(GameState s, double seconds) =>
      _count(_spin(s, seconds / 3600 * Trade.threadPlay));

  /// [seconds] with the game closed; the town spins as long as it earns.
  static GameState away(GameState s, double seconds) => _count(
    _spin(
      s,
      math.min(seconds / 3600, Balance.offlineHours.toDouble()) *
          Trade.threadAway,
    ),
  );

  // ---------------------------------------------------------- landmarks

  static int _index(IslandId? place) => place?.index ?? IslandId.values.length;

  static int level(GameState s, IslandId? place) => of(s).levels[_index(place)];

  /// Whether the landmark can be seen and tended: its island was visited;
  /// the Great Loom shows as soon as its sand is known.
  static bool shows(GameState s, IslandId? place) =>
      open(s) && s.islands.visited.contains(place ?? IslandId.dunes);

  /// Goods for the next level, or null at the very top.
  static int? cost(GameState s, IslandId? place) {
    final l = level(s, place);
    return l >= Trade.maxLevel ? null : Trade.cost(l);
  }

  static int have(GameState s, IslandId? place) =>
      of(s).have(Trade.landmarkOf(place).good);

  static bool canRaise(GameState s, IslandId? place) {
    final c = cost(s, place);
    return c != null && shows(s, place) && have(s, place) >= c;
  }

  static GameState raise(GameState s, IslandId? place) => !canRaise(s, place)
      ? s
      : _with(
          s,
          of(s).raised(
            _index(place),
            Trade.landmarkOf(place).good,
            cost(s, place)!,
          ),
        );

  /// How many of `Trade.looks` the landmark has reached.
  static int look(int level) => Trade.looks.where((l) => level >= l).length;

  /// Landmarks that could be lit right now.
  static int waiting(GameState s, IslandId? place) =>
      canRaise(s, place) ? 1 : 0;

  // ------------------------------------------------------------- gains

  /// What the landmark adds to its own island.
  static double placeBonus(GameState s, IslandId place) =>
      1 + Trade.landmarkOf(place).gain * level(s, place);

  /// What all four add to the town's dreamlight, side by side.
  static double townBonus(GameState s) {
    final levels = of(s).levels;
    var sum = 1.0;
    for (final (i, l) in Trade.landmarks.indexed) {
      sum += l.town * levels[i];
    }
    return sum;
  }
}
