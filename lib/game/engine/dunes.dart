import 'dart:math' as math;

import '../../config/tuning.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/dunes.dart';
import '../../config/islands.dart';
import '../model/dunes_state.dart';
import '../model/game_state.dart';
import '../model/garden_state.dart';
import 'economy.dart';
import 'helper_cards.dart';
import 'seeded.dart';
import 'trade.dart';
import 'sleepsea.dart';
import 'stargarden.dart';

/// Why an oasis can't be opened yet.
enum SpringBlock { none, buried, stars, road, sand }

/// What a trip would bring, for the route planner.
class TripPlan {
  const TripPlan({
    required this.load,
    required this.duration,
    required this.stormy,
    required this.mixed,
  });
  final DuneLoad load;
  final Duration duration;

  /// A sandstorm lies on the way: a detour.
  final bool stormy;
  final bool mixed;

  double get sandAMinute =>
      load.sand / math.max(0.25, duration.inMilliseconds / 60000);
}

/// What flipping the Great Hourglass did.
class FlipResult {
  const FlipResult(this.state, this.minutes, {this.dreamlight = 0});
  final GameState state;
  final int minutes;
  final double dreamlight;
}

/// The Hourglass Dunes' rules (1.6). Everything runs on the clock: a trip
/// is worked out when it leaves, and masters set off again the moment they
/// are back, so one long absence pays exactly what many short ones do.
abstract final class DunesRules {
  static DunesState of(GameState s) => s.islands.dunes;
  static GameState _with(GameState s, DunesState dunes) =>
      s.copyWith(islands: s.islands.copyWith(dunes: dunes));

  static bool open(GameState s) => s.islands.visited.contains(IslandId.dunes);

  static GameState start(GameState g, DateTime now) {
    if (!open(g) || of(g).startedMs > 0) return g;
    final ms = now.millisecondsSinceEpoch;
    var s = DunesState(
      startedMs: ms,
      opened: {...Dunes.starters},
      caravans: const [Caravan.idle],
      contracts: List.filled(Dunes.contractSlots, null),
      crateMs: ms,
      // Something is in the glass already, for the first flip.
      bank: 15,
    );
    s = _fillContracts(s, ms);
    return _with(g, s);
  }

  // -------------------------------------------------------------- places

  /// How many rings the finished constellations reach.
  static int ringsLit(GameState g) {
    final n = GardenRules.finishedCount(g.islands.garden);
    return Dunes.ringStars.where((need) => n >= need).length;
  }

  /// The furthest ring with an open oasis.
  static int reached(DunesState s) =>
      s.opened.fold(0, (m, o) => math.max(m, Dunes.oases[o].ring));

  static SpringBlock block(GameState g, int o) {
    final s = of(g);
    final def = Dunes.oases[o];
    if (def.buried) return SpringBlock.buried;
    if (def.ring >= ringsLit(g)) return SpringBlock.stars;
    // A road leads on once two oases of the ring before are open.
    if (def.ring > 0 &&
        s.opened.where((k) => Dunes.oases[k].ring == def.ring - 1).length < 2) {
      return SpringBlock.road;
    }
    return s.sand < Dunes.openCost[o] ? SpringBlock.sand : SpringBlock.none;
  }

  static GameState openSpring(GameState g, int o) {
    final s = of(g);
    if (!open(g) || s.opened.contains(o) || block(g, o) != SpringBlock.none) {
      return g;
    }
    return _with(
      g.copyWith(stars: g.stars + 1),
      s.copyWith(
        sand: s.sand - Dunes.openCost[o],
        opened: Set.unmodifiable({...s.opened, o}),
      ),
    );
  }

  /// The next oasis to save up for: the cheapest that could be opened.
  static int? nextSpring(GameState g) {
    int? best;
    for (final o in Dunes.ordinary) {
      if (of(g).opened.contains(o)) continue;
      final b = block(g, o);
      if (b != SpringBlock.none && b != SpringBlock.sand) continue;
      if (best == null || Dunes.openCost[o] < Dunes.openCost[best]) best = o;
    }
    return best;
  }

  // -------------------------------------------------------------- market

  static int priceBlock(DunesState s, DateTime now) =>
      math.max(0, now.millisecondsSinceEpoch - s.startedMs) ~/
      (Dunes.priceHours * 3600000);

  static Duration pricesFor(DunesState s, DateTime now) {
    const len = Dunes.priceHours * 3600000;
    final since = math.max(0, now.millisecondsSinceEpoch - s.startedMs);
    return Duration(milliseconds: len - since % len);
  }

  /// The good everyone wants right now: one the player can bring.
  static Good wanted(DunesState s, DateTime now) =>
      _wantedIn(s, priceBlock(s, now));

  static Good _wantedIn(DunesState s, int block) {
    // The goods of the rings reached, so it never asks for the impossible.
    final top = reached(s);
    final known = [
      for (final g in Good.values)
        if (g != Good.sleep &&
            Dunes.ordinary.any(
              (o) => Dunes.oases[o].ring <= top && Dunes.oases[o].good == g,
            ))
          g,
    ];
    return known[Seeded.below(known.length, 71, block)];
  }

  static double price(DunesState s, Good good, DateTime now) {
    if (good == Good.sleep) return 1;
    final b = priceBlock(s, now);
    if (_wantedIn(s, b) == good) return Dunes.wantedPrice;
    return Dunes.prices[Seeded.below(Dunes.prices.length, 53, b, good.index)];
  }

  // -------------------------------------------------------------- storms

  /// The storm of [now] or the last one: its number (from 0), whether it
  /// still blows, and where. Null before the first.
  static ({int seq, bool blows, int ring, bool west})? storm(
    DunesState s,
    DateTime now,
  ) {
    final since =
        now.millisecondsSinceEpoch -
        s.startedMs -
        Dunes.firstStormMinutes * 60000;
    if (since < 0 || s.startedMs == 0) return null;
    const every = Dunes.stormEveryMinutes * 60000;
    final seq = since ~/ every;
    return (
      seq: seq,
      blows: since % every < Dunes.stormMinutes * 60000,
      ring: Seeded.below(reached(s) + 1, 31, seq),
      west: Seeded.below(2, 37, seq) == 0,
    );
  }

  static Duration stormLeft(DunesState s, DateTime now) {
    final since =
        now.millisecondsSinceEpoch -
        s.startedMs -
        Dunes.firstStormMinutes * 60000;
    const every = Dunes.stormEveryMinutes * 60000;
    return Duration(
      milliseconds: math.max(0, Dunes.stormMinutes * 60000 - since % every),
    );
  }

  static bool inStorm(DunesState s, int o, DateTime now) {
    final st = storm(s, now);
    if (st == null || !st.blows) return false;
    final def = Dunes.oases[o];
    return def.ring == st.ring && (st.west ? def.x <= 0.5 : def.x >= 0.5);
  }

  /// Something glints where a storm has passed.
  static bool findWaits(DunesState s, DateTime now) {
    final st = storm(s, now);
    return st != null && !st.blows && s.stormSeen <= st.seq;
  }

  /// The buried oasis the next find uncovers: the nearest whose ring has
  /// two open oases. A few finds lie between two of them.
  static int? buriedNext(DunesState s) {
    final found = [
      for (final o in s.opened)
        if (Dunes.oases[o].buried && o != Dunes.sleepingDune) o,
    ].length;
    if (s.finds < const [0, 4, 9, 15, 22, 99][found]) return null;
    for (var r = 1; r < Dunes.rings; r++) {
      final o = Dunes.buriedOf(r)!;
      if (s.opened.contains(o)) continue;
      final here = s.opened.where((k) => Dunes.oases[k].ring == r).length;
      // The first one comes with the first storm, near the market.
      return here >= 2 || (r == 1 && found == 0) ? o : null;
    }
    return null;
  }

  static double findSand(GameState g) =>
      math.max(15, bestRate(g) * 8) *
      (1 + Dunes.fennipStep * friendLevel(of(g), 1));

  static GameState dig(GameState g, DateTime now) {
    final s = of(g);
    if (!findWaits(s, now)) return g;
    final o = buriedNext(s);
    return _with(
      o == null ? g : g.copyWith(stars: g.stars + 1),
      _earn(s, findSand(g)).copyWith(
        finds: s.finds + 1,
        stormSeen: storm(s, now)!.seq + 1,
        opened: o == null ? null : Set.unmodifiable({...s.opened, o}),
      ),
    );
  }

  // ------------------------------------------------------------ caravans

  static int friendLevel(DunesState s, int friend) {
    final have = switch (friend) {
      0 => s.loads,
      1 => s.finds,
      _ => s.flips,
    };
    return Dunes.friends[friend].steps.where((n) => have >= n).length;
  }

  static bool hasFriend(DunesState s) =>
      [for (var i = 0; i < Dunes.friends.length; i++) friendLevel(s, i)]
          .any((l) => l > 0);

  /// Whether a master runs caravan [i].
  static bool mastered(DunesState s, int i) => i < s.level(DuneUpgrade.masters);

  static int yardCap(DunesState s) => Dunes.yardAt(s.level(DuneUpgrade.yard));

  static double _card(GameState g, String id) =>
      1 + Dunes.crewStep * math.max(0, HelperCards.of(g, id).level - 1);

  /// What makes every load bigger, whoever carries it.
  static double loadBonus(GameState g) {
    final s = of(g);
    var m =
        Dunes.saddlesAt(s.level(DuneUpgrade.saddles)) *
        Dunes.stallsAt(s.level(DuneUpgrade.stalls)) *
        Dunes.keepersAt(s.level(DuneUpgrade.keepers)) *
        (1 + Dunes.humpkinStep * friendLevel(s, 0));
    for (var k = 0; k < s.level(DuneUpgrade.keepers); k++) {
      m *= _card(g, Dunes.keepers[k].id);
    }
    if (s.awake) m *= 1 + Dunes.awakeBonus;
    return m *
        (1 + Dunes.wishStep * s.wishes) *
        TradeRules.placeBonus(g, IslandId.dunes) *
        Tuning.dunes.value;
  }

  static int refillMs(DunesState s, int o) =>
      (Dunes.refillMinutes[Dunes.oases[o].ring] *
              60000 *
              Dunes.wellsAt(s.level(DuneUpgrade.wells)))
          .round();

  /// How full an oasis is, 0 to 1.
  static double fill(DunesState s, int o, DateTime now) {
    final at = s.emptied[o];
    if (at == null) return 1;
    return ((now.millisecondsSinceEpoch - at) / refillMs(s, o)).clamp(0.0, 1.0);
  }

  static Duration fullIn(DunesState s, int o, DateTime now) =>
      Duration(milliseconds: ((1 - fill(s, o, now)) * refillMs(s, o)).round());

  /// What going from [a] to [b] and home would bring, leaving now.
  static TripPlan plan(
    GameState g,
    int a,
    int b,
    DateTime now, {
    int? caravan,
    Extra extra = Extra.none,
    int grade = 0,
  }) {
    final s = of(g);
    var bonus = loadBonus(g);
    if (caravan != null && mastered(s, caravan)) {
      bonus *= _card(g, Dunes.masters[caravan].id);
    }
    final mixed = Dunes.oases[a].good != Dunes.oases[b].good;
    if (mixed) bonus *= 1 + Dunes.mixedBonus;
    bonus *= 1 + Dunes.extraBonus(extra, grade);
    var sand = 0.0;
    var sleep = 0.0;
    final goods = <Good, int>{};
    for (final o in [a, b]) {
      final def = Dunes.oases[o];
      final full = fill(s, o, now);
      if (def.good == Good.sleep) {
        sleep += Dunes.stopSleep[def.ring] * full;
      } else {
        sand += Dunes.stopSand[def.ring] * full * price(s, def.good, now);
        // A nearly empty stop fills no order.
        if (full >= 0.5) goods[def.good] = (goods[def.good] ?? 0) + 1;
      }
    }
    // Sleep sand grows slowly: only what sits on the caravan lifts it.
    final sleepBonus =
        (1 + Dunes.extraBonus(extra, grade)) *
        (1 + 0.05 * s.level(DuneUpgrade.keepers)) *
        (1 + 0.02 * s.level(DuneUpgrade.saddles)) *
        (s.awake ? 1 + Dunes.awakeBonus : 1);
    final stormy = inStorm(s, a, now) || inStorm(s, b, now);
    final first = s.loads == 0 && s.handTrips == 0;
    final ms = first
        ? Dunes.firstTripSeconds * 1000.0
        : Dunes.minutesOf(a, b) *
              60000 *
              Dunes.sailsAt(s.level(DuneUpgrade.sails)) *
              (stormy ? Dunes.stormSlow : 1);
    return TripPlan(
      load: DuneLoad(
        sand: sand * bonus,
        sleep: (sleep * sleepBonus).round(),
        loads: 1,
        mixed: mixed ? 1 : 0,
        goods: Map.unmodifiable(goods),
      ),
      duration: Duration(milliseconds: ms.round()),
      stormy: stormy,
      mixed: mixed,
    );
  }

  /// Sets caravan [i] on the road, leaving at [at].
  static GameState _leave(
    GameState g,
    int i,
    int a,
    int b,
    DateTime at, {
    Extra extra = Extra.none,
    int grade = 0,
  }) {
    final p = plan(g, a, b, at, caravan: i, extra: extra, grade: grade);
    final s = of(g);
    final ms = at.millisecondsSinceEpoch;
    return _with(
      g,
      s.copyWith(
        emptied: Map.unmodifiable({...s.emptied, a: ms, b: ms}),
        caravans: _caravan(
          s,
          i,
          Caravan(
            a: a,
            b: b,
            startMs: ms,
            tripMs: p.duration.inMilliseconds,
            load: p.load,
            yard: s.caravans[i].yard,
          ),
        ),
      ),
    );
  }

  static List<Caravan> _caravan(DunesState s, int i, Caravan c) =>
      List.unmodifiable([
        for (var k = 0; k < s.caravans.length; k++) k == i ? c : s.caravans[k],
      ]);

  /// The masters' work up to [now], in the order the caravans come home.
  static GameState advance(GameState g, DateTime now) {
    if (!open(g)) return g;
    if (of(g).startedMs == 0) return start(g, now);
    final ms = now.millisecondsSinceEpoch;
    final right = _clockBack(of(g), now);
    var next = identical(right, of(g)) ? g : _with(g, right);
    // A clock set back: nobody travels in the future.
    final s0 = right;
    if (s0.caravans.any((c) => c.out && c.startMs > ms) ||
        s0.emptied.values.any((at) => at > ms)) {
      next = _with(
        g,
        s0.copyWith(
          emptied: Map.unmodifiable({
            for (final e in s0.emptied.entries) e.key: math.min(e.value, ms),
          }),
          caravans: List.unmodifiable([
            for (final c in s0.caravans)
              c.out && c.startMs > ms ? c.copyWith(startMs: ms) : c,
          ]),
        ),
      );
    }
    for (;;) {
      final s = of(next);
      final cap = yardCap(s);
      int? i;
      for (var k = 0; k < s.caravans.length; k++) {
        final c = s.caravans[k];
        if (!mastered(s, k) || !c.out || c.endMs > ms) continue;
        // A full yard: this one waits with its load still on.
        if (c.yard.loads + 1 >= cap) continue;
        if (i == null || c.endMs < s.caravans[i].endMs) i = k;
      }
      if (i == null) break;
      final c = s.caravans[i];
      next = _leave(
        _with(
          next,
          s.copyWith(
            caravans: _caravan(s, i, c.copyWith(yard: c.yard + c.load)),
          ),
        ),
        i,
        c.a!,
        c.b!,
        DateTime.fromMillisecondsSinceEpoch(c.endMs),
      );
    }
    final weekly = _turnWeek(_fillContracts(of(next), ms), now);
    return identical(weekly, of(next)) ? next : _with(next, weekly);
  }

  /// The phone's clock ran ahead and was put right: storms, crates and
  /// Grain's week go on from now, not from that far day.
  static DunesState _clockBack(DunesState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    var next = s;
    if (next.startedMs > ms) next = next.copyWith(startedMs: ms);
    if (next.crateMs > ms) next = next.copyWith(crateMs: ms);
    final seen = (storm(next, now)?.seq ?? -1) + 1;
    if (next.stormSeen > seen) next = next.copyWith(stormSeen: seen);
    final w = weekOf(next, now);
    // A finished request still waits for its thank-you.
    if (next.week > w && (next.weekPaid || !weekDone(next))) {
      next = next.copyWith(
        week: w,
        // Paid stays paid; anything else starts over.
        weekHave: next.weekPaid ? Dunes.weekNeed(Dunes.askOf(w)) : 0,
      );
    }
    return next;
  }

  static bool back(DunesState s, int i, DateTime now) {
    final c = s.caravans[i];
    return c.out && now.millisecondsSinceEpoch >= c.endMs;
  }

  /// Loads caravan [i] has to sell: its yard, and the one it stands with.
  static int waitingLoads(DunesState s, int i, DateTime now) =>
      s.caravans[i].yard.loads + (back(s, i, now) ? 1 : 0);

  static int allWaiting(DunesState s, DateTime now) =>
      [for (var i = 0; i < s.caravans.length; i++) waitingLoads(s, i, now)]
          .fold(0, (a, b) => a + b);

  static Duration tripLeft(Caravan c, DateTime now) => Duration(
    milliseconds: (c.endMs - now.millisecondsSinceEpoch).clamp(0, c.tripMs),
  );

  static int? freeCaravan(DunesState s) {
    for (var i = s.caravans.length - 1; i >= 0; i--) {
      if (!s.caravans[i].out) return i;
    }
    return null;
  }

  // -------------------------------------------------------------- extras

  /// Crates of dreams waiting at the station.
  static int crates(DunesState s, DateTime now) {
    final since = now.millisecondsSinceEpoch - s.crateMs;
    // One is there on arrival.
    final first = s.cratesUsed == 0 && s.startedMs > 0 ? 1 : 0;
    return math.min(
      Dunes.crateMax,
      math.max(0, since) ~/ (Dunes.crateMinutes * 60000) + first,
    );
  }

  static DunesState _useCrate(DunesState s, DateTime now) {
    final left = crates(s, now) - 1;
    const every = Dunes.crateMinutes * 60000;
    final ms = now.millisecondsSinceEpoch;
    final since = math.max(0, ms - s.crateMs);
    return s.copyWith(
      cratesUsed: s.cratesUsed + 1,
      // What is left stays, and so does the part of the next one.
      crateMs:
          ms - left * every - (left + 1 >= Dunes.crateMax ? 0 : since % every),
    );
  }

  /// The finest pearl in the bag, or null.
  static int? finestPearl(GameState g) {
    final bag = g.islands.sea.pearls;
    for (var i = bag.length - 1; i >= 0; i--) {
      if (bag[i] > 0) return i;
    }
    return null;
  }

  static bool hasExtra(GameState g, Extra e, DateTime now, [int grade = 0]) =>
      switch (e) {
        Extra.none => true,
        Extra.dreams => crates(of(g), now) > 0,
        Extra.pearl =>
          grade >= 0 &&
              grade < g.islands.sea.pearls.length &&
              g.islands.sea.pearls[grade] > 0,
        Extra.fruit => g.islands.garden.fruit >= Dunes.fruitLoad,
      };

  static bool canSend(GameState g, int a, int b, DateTime now) {
    final s = of(g);
    return a != b &&
        s.opened.contains(a) &&
        s.opened.contains(b) &&
        freeCaravan(s) != null;
  }

  /// Sends a caravan the player planned. Without [caravan] the first that
  /// is free goes.
  static GameState send(
    GameState g,
    int a,
    int b,
    DateTime now, {
    int? caravan,
    Extra extra = Extra.none,
    int grade = 0,
  }) {
    if (!canSend(g, a, b, now) || !hasExtra(g, extra, now, grade)) return g;
    final i = caravan ?? freeCaravan(of(g))!;
    if (i < 0 || i >= of(g).caravans.length || of(g).caravans[i].out) return g;
    final next = _leave(g, i, a, b, now, extra: extra, grade: grade);
    final s = of(next).copyWith(handTrips: of(next).handTrips + 1);
    final counted = _count(s, WeekAsk.hand, 1);
    return switch (extra) {
      Extra.none => _with(next, counted),
      Extra.dreams => _with(next, _useCrate(counted, now)),
      Extra.pearl => next.copyWith(
        islands: next.islands.copyWith(
          dunes: counted,
          sea: next.islands.sea.copyWith(
            pearls: List.unmodifiable([
              for (final (k, n) in next.islands.sea.pearls.indexed)
                k == grade ? n - 1 : n,
            ]),
          ),
        ),
      ),
      Extra.fruit => next.copyWith(
        islands: next.islands.copyWith(
          dunes: counted,
          garden: next.islands.garden.copyWith(
            fruit: next.islands.garden.fruit - Dunes.fruitLoad,
          ),
        ),
      ),
    };
  }

  /// The route that brings the most glimmer sand a minute right now (or,
  /// with [sleep], the most sleep sand).
  static (int, int)? bestRoute(
    GameState g,
    DateTime now, {
    bool sleep = false,
  }) {
    final open = of(g).opened.toList()..sort();
    (int, int)? best;
    var top = -1.0;
    for (var i = 0; i < open.length; i++) {
      for (var j = i + 1; j < open.length; j++) {
        final p = plan(g, open[i], open[j], now);
        final v = sleep
            ? p.load.sleep * 60000 / p.duration.inMilliseconds
            : p.sandAMinute;
        if (v > top) {
          top = v;
          best = (open[i], open[j]);
        }
      }
    }
    return best;
  }

  /// Glimmer sand a minute on the best of roads at a fair price: what
  /// rewards are sized on. Uses the two finest goods stops.
  static double bestRate(GameState g) {
    final s = of(g);
    final ring = reached(s);
    final per =
        2 * Dunes.stopSand[ring] * loadBonus(g) * (1 + Dunes.mixedBonus);
    return per *
        s.caravans.length /
        (Dunes.ringMinutes[ring] *
            1.3 *
            Dunes.sailsAt(s.level(DuneUpgrade.sails)));
  }

  static DunesState _earn(DunesState s, double sand, [int sleep = 0]) =>
      s.copyWith(
        sand: math.min(Balance.valueCap, s.sand + sand),
        lifetimeSand: math.min(Balance.valueCap, s.lifetimeSand + sand),
        sleep: s.sleep + sleep,
        lifetimeSleep: s.lifetimeSleep + sleep,
      );

  /// What would be sold now, over all caravans.
  static DuneLoad waitingLoad(DunesState s, DateTime now) {
    var sum = DuneLoad.none;
    for (var i = 0; i < s.caravans.length; i++) {
      sum = sum + s.caravans[i].yard;
      if (back(s, i, now)) sum = sum + s.caravans[i].load;
    }
    return sum;
  }

  /// Sells what caravan [i] has brought. Its master sets off again.
  static GameState sell(GameState g, int i, DateTime now) {
    if (i < 0 || i >= of(g).caravans.length) return g;
    var next = advance(g, now);
    var s = of(next);
    if (waitingLoads(s, i, now) == 0) return next;
    final c = s.caravans[i];
    final home = back(s, i, now);
    final sold = home ? c.yard + c.load : c.yard;
    s = _earn(s, sold.sand, sold.sleep).copyWith(
      loads: s.loads + sold.loads,
      mixed: s.mixed + sold.mixed,
      caravans: _caravan(
        s,
        i,
        home ? Caravan(a: c.a, b: c.b) : c.copyWith(yard: DuneLoad.none),
      ),
      contracts: List.unmodifiable([
        for (final k in s.contracts)
          k == null || !contractHere(k, now)
              ? k
              : k.withHave(k.have + (sold.goods[k.good] ?? 0)),
      ]),
    );
    s = _count(s, WeekAsk.mixed, sold.mixed);
    next = _with(next, s);
    return home && mastered(s, i) ? _leave(next, i, c.a!, c.b!, now) : next;
  }

  static GameState sellAll(GameState g, DateTime now) {
    var next = advance(g, now);
    for (var i = 0; i < of(next).caravans.length; i++) {
      next = sell(next, i, now);
    }
    return next;
  }

  /// Caravans at home with a route to run again.
  static List<int> canRepeat(DunesState s) => [
    for (final (i, c) in s.caravans.indexed)
      if (!c.out && c.hasRoute) i,
  ];

  static GameState repeatAll(GameState g, DateTime now) {
    var next = g;
    for (final i in canRepeat(of(g))) {
      final c = of(next).caravans[i];
      next = send(next, c.a!, c.b!, now, caravan: i);
    }
    return next;
  }

  // ----------------------------------------------------------- contracts

  /// New orders for the empty places, on the board [wait] from now, and for
  /// those left too long.
  static DunesState _fillContracts(DunesState s, int ms, {int wait = 0}) {
    var next = s;
    for (var i = 0; i < Dunes.contractSlots; i++) {
      final c = i < next.contracts.length ? next.contracts[i] : null;
      final old =
          c != null &&
          !c.done &&
          (ms - c.startMs > Dunes.contractHours * 3600000);
      const gap = Dunes.contractGapHours * 3600000;
      if (c != null && !old && c.startMs <= ms + gap) continue;
      final goods = {
        for (final o in next.opened)
          if (Dunes.oases[o].good != Good.sleep) Dunes.oases[o].good,
      }.toList()..sort((a, b) => a.index.compareTo(b.index));
      final seq = next.contractSeq;
      final fresh = c != null && !old
          // Only the clock went back: the same order, from now.
          ? DuneContract(
              seq: c.seq,
              good: c.good,
              need: c.need,
              startMs: ms,
              have: c.have,
            )
          : DuneContract(
              seq: seq,
              good: goods[Seeded.below(goods.length, 41, seq)],
              need: Dunes.contractNeed(Seeded.below(97, 43, seq)),
              startMs: old ? ms : ms + wait,
            );
      next = next.copyWith(
        contractSeq: fresh.seq == seq ? seq + 1 : null,
        contracts: List.unmodifiable([
          for (var k = 0; k < Dunes.contractSlots; k++)
            k == i
                ? fresh
                : k < next.contracts.length
                ? next.contracts[k]
                : null,
        ]),
      );
    }
    return next;
  }

  /// Whether the order is on the board yet.
  static bool contractHere(DuneContract c, DateTime now) =>
      c.startMs <= now.millisecondsSinceEpoch;

  static double contractSand(GameState g, DuneContract c) =>
      math.max(20.0 * c.need, bestRate(g) * 4 * c.need);

  static GameState claimContract(GameState g, int slot, DateTime now) {
    final s = of(g);
    if (slot < 0 || slot >= s.contracts.length) return g;
    final c = s.contracts[slot];
    if (c == null || !c.done) return g;
    var next = _earn(s, contractSand(g, c)).copyWith(
      contractsDone: s.contractsDone + 1,
      contracts: List.unmodifiable([
        for (var k = 0; k < s.contracts.length; k++)
          k == slot ? null : s.contracts[k],
      ]),
    );
    next = _count(next, WeekAsk.contracts, 1);
    // The next order comes in a few hours.
    next = _fillContracts(
      next,
      now.millisecondsSinceEpoch,
      wait: Dunes.contractGapHours * 3600000,
    );
    return _with(g.copyWith(stars: g.stars + Dunes.contractStars), next);
  }

  // ------------------------------------------------------ Grain's request

  static int weekOf(DunesState s, DateTime now) =>
      math.max(0, now.millisecondsSinceEpoch - s.startedMs) ~/ (7 * 86400000);

  static Duration weekLeft(DunesState s, DateTime now) {
    const len = 7 * 86400000;
    final since = math.max(0, now.millisecondsSinceEpoch - s.startedMs);
    return Duration(milliseconds: len - since % len);
  }

  static DunesState _turnWeek(DunesState s, DateTime now) {
    final w = weekOf(s, now);
    // A finished one still waits for its thank-you.
    if (w <= s.week || (weekDone(s) && !s.weekPaid)) return s;
    return s.copyWith(week: w, weekHave: 0, weekPaid: false);
  }

  static WeekAsk ask(DunesState s) => Dunes.askOf(s.week);
  static bool weekDone(DunesState s) => s.weekHave >= Dunes.weekNeed(ask(s));

  static DunesState _count(DunesState s, WeekAsk what, int n) =>
      n == 0 || ask(s) != what
      ? s
      : s.copyWith(weekHave: math.min(Dunes.weekNeed(what), s.weekHave + n));

  /// Grain's thanks: stars, a crew card, and in the first weeks a clue.
  static GameState claimWeek(GameState g, DateTime now) {
    final s = of(g);
    if (!weekDone(s) || s.weekPaid) return g;
    final next = _with(
      g.copyWith(stars: g.stars + Dunes.weekStars),
      _turnWeek(
        _earn(
          s,
          bestRate(g) * 60,
        ).copyWith(weekPaid: true, letters: s.letters + 1),
        now,
      ),
    );
    return HelperCards.add(
      next,
      Dunes.crew[Seeded.below(Dunes.crew.length, 61, s.week)].id,
      Rarity.rare,
      1,
    );
  }

  // ------------------------------------------------------------ upgrades

  static double? cost(DunesState s, DuneUpgrade u) =>
      s.level(u) >= Dunes.upgrades[u]!.max ? null : Dunes.costOf(u, s.level(u));

  static bool unlocked(DunesState s, DuneUpgrade u) =>
      reached(s) >= Dunes.upgrades[u]!.needsRing &&
      // Each master needs a caravan to lead.
      (u != DuneUpgrade.masters || s.level(u) < s.caravans.length);

  static bool canBuy(DunesState s, DuneUpgrade u) {
    final c = cost(s, u);
    return c != null && unlocked(s, u) && s.sand >= c;
  }

  static GameState buy(GameState g, DuneUpgrade u) {
    final s = of(g);
    if (!canBuy(s, u)) return g;
    final lv = s.level(u);
    final next = _with(
      g,
      s.copyWith(
        sand: s.sand - cost(s, u)!,
        levels: Map.unmodifiable({...s.levels, u: lv + 1}),
        caravans: u == DuneUpgrade.caravans
            ? List.unmodifiable([...s.caravans, Caravan.idle])
            : null,
      ),
    );
    // New crew come with their first card.
    return switch (u) {
      DuneUpgrade.masters => HelperCards.add(
        next,
        Dunes.masters[lv].id,
        Rarity.common,
        1,
      ),
      DuneUpgrade.keepers => HelperCards.add(
        next,
        Dunes.keepers[lv].id,
        Rarity.common,
        1,
      ),
      _ => next,
    };
  }

  // ---------------------------------------------------------- sleep sand

  static int lullLevel(GameState g, Lull l) => switch (l) {
    Lull.town => of(g).sleepers,
    Lull.coral => g.islands.sea.sand,
    Lull.crops => g.islands.garden.sand,
  };

  static int? lullCost(GameState g, Lull l) {
    final lv = lullLevel(g, l);
    return lv >= Dunes.lulls[l]!.max ? null : Dunes.lullCost(l, lv);
  }

  /// Sends sleep sand to another place, for good.
  static GameState spread(GameState g, Lull l, DateTime now) {
    final c = lullCost(g, l);
    if (!open(g) || c == null || of(g).sleep < c) return g;
    // The clock first, so nothing that has already grown changes.
    final ready = GardenRules.advance(SeaRules.advance(g, now), now);
    final s = of(ready);
    final paid = s.copyWith(sleep: s.sleep - c);
    final i = ready.islands;
    return ready.copyWith(
      islands: switch (l) {
        Lull.town => i.copyWith(dunes: paid.copyWith(sleepers: s.sleepers + 1)),
        Lull.coral => i.copyWith(
          dunes: paid,
          sea: i.sea.copyWith(sand: i.sea.sand + 1),
        ),
        Lull.crops => i.copyWith(
          dunes: paid,
          garden: i.garden.copyWith(sand: i.garden.sand + 1),
        ),
      },
    );
  }

  /// What the Dunes add to all dream income.
  static double townBonus(GameState g) {
    if (!open(g)) return 1;
    final s = of(g);
    return (1 + Dunes.townLull * s.sleepers) *
        (s.awake ? 1 + Dunes.awakeBonus : 1) *
        (1 + Dunes.wishStep * s.wishes);
  }

  /// The awake Sandman helps the sea too.
  static double seaBonus(GameState g) =>
      (1 + Dunes.coralLull * g.islands.sea.sand) *
      (open(g) && of(g).awake ? 1 + Dunes.awakeBonus : 1);

  // ------------------------------------------------------ Great Hourglass

  static int bankCap(DunesState s) =>
      Dunes.bankAt(s.level(DuneUpgrade.hourglass));

  static double _fill(DunesState s) =>
      Dunes.fillAt(s.level(DuneUpgrade.hourglass)) *
      (1 + Dunes.tumbletStep * friendLevel(s, 2));

  static GameState _pour(GameState g, double minutes) {
    final s = of(g);
    final cap = bankCap(s).toDouble();
    if (!open(g) || s.startedMs == 0 || s.bank >= cap || minutes <= 0) return g;
    return _with(g, s.copyWith(bank: math.min(cap, s.bank + minutes)));
  }

  /// [seconds] of play, anywhere.
  static GameState play(GameState g, double seconds) =>
      _pour(g, seconds / 60 * _fill(of(g)));

  /// [seconds] with the game closed.
  static GameState away(GameState g, double seconds) =>
      _pour(g, seconds / 60 * Dunes.awayFill);

  static bool canFlip(GameState g) => open(g) && of(g).bank >= Dunes.flipMin;

  /// Lets [ms] pass at once on [place], and nowhere else.
  static GameState passTime(GameState g, IslandId place, int ms, DateTime now) {
    switch (place) {
      case IslandId.sleepsea:
        final s = SeaRules.of(SeaRules.advance(g, now));
        return SeaRules.advance(
          g.copyWith(
            islands: g.islands.copyWith(
              sea: s.copyWith(
                lastMs: math.max(1, s.lastMs - ms),
                trips: List.unmodifiable([
                  for (final t in s.trips) t?.earlier(ms),
                ]),
              ),
            ),
          ),
          now,
        );
      case IslandId.stargarden:
        final s = GardenRules.of(GardenRules.advance(g, now));
        return GardenRules.advance(
          g.copyWith(
            islands: g.islands.copyWith(
              garden: s.copyWith(
                plots: List.unmodifiable([
                  for (final p in s.plots)
                    p.kind == null
                        ? p
                        : p.copyWith(startMs: math.max(0, p.startMs - ms)),
                ]),
                crosses: List.unmodifiable([
                  for (final c in s.crosses)
                    c == null
                        ? null
                        : GardenCross(
                            a: c.a,
                            b: c.b,
                            startMs: math.max(0, c.startMs - ms),
                            seconds: c.seconds,
                          ),
                ]),
                run: s.run == null
                    ? null
                    : GardenRun(
                        math.max(0, s.run!.startMs - ms),
                        s.run!.minutes,
                      ),
              ),
            ),
          ),
          now,
        );
      case IslandId.dunes:
        final s = of(advance(g, now));
        return advance(
          _with(
            g,
            s.copyWith(
              emptied: Map.unmodifiable({
                for (final e in s.emptied.entries)
                  e.key: math.max(0, e.value - ms),
              }),
              caravans: List.unmodifiable([
                for (final c in s.caravans)
                  c.out ? c.copyWith(startMs: math.max(0, c.startMs - ms)) : c,
              ]),
            ),
          ),
          now,
        );
    }
  }

  /// Turns the glass over: all the saved time passes at once in [place]
  /// (null is the town), and nowhere else.
  static FlipResult flip(GameState g, IslandId? place, DateTime now) {
    if (!canFlip(g)) return FlipResult(g, 0);
    if (place != null && !g.islands.visited.contains(place)) {
      return FlipResult(g, 0);
    }
    final minutes = of(g).bank.floor();
    final ms = minutes * 60000;
    final light = place == null
        ? Economy.potentialIncome(g, boosted: false) * minutes * 60
        : 0.0;
    final next = place == null ? g : passTime(g, place, ms, now);
    final s = of(next);
    return FlipResult(
      _with(next, s.copyWith(bank: s.bank - minutes, flips: s.flips + 1)),
      minutes,
      dreamlight: light,
    );
  }

  // --------------------------------------------------------- the Sandman

  static int oasisClues(DunesState s) =>
      Dunes.clueOases.where(s.opened.contains).length;
  static int letterClues(DunesState s) =>
      math.min(s.letters, Dunes.letterClues.length);
  static int clues(DunesState s) => oasisClues(s) + letterClues(s);

  /// Every clue points the same way.
  static bool dunesKnown(DunesState s) => clues(s) >= Dunes.clues;

  /// The Great Hourglass at the Sleeping Dune.
  static bool canWake(DunesState s) =>
      !s.awake && dunesKnown(s) && s.bank >= Dunes.wakeMinutes;

  static GameState wake(GameState g) {
    final s = of(g);
    if (!open(g) || !canWake(s)) return g;
    return _with(
      g.copyWith(stars: g.stars + Dunes.wakeStars),
      s.copyWith(
        awake: true,
        bank: s.bank - Dunes.wakeMinutes,
        flips: s.flips + 1,
        opened: Set.unmodifiable({...s.opened, Dunes.sleepingDune}),
      ),
    );
  }

  static GameState wish(GameState g) {
    final s = of(g);
    final c = Dunes.wishCost(s.wishes);
    if (!s.awake || s.sand < c) return g;
    return _with(g, s.copyWith(sand: s.sand - c, wishes: s.wishes + 1));
  }

  // ------------------------------------------------------------- waiting

  static GameState collectAll(GameState g, DateTime now) =>
      open(g) ? sellAll(g, now) : g;

  /// Things to come back for (the world map's badge).
  static int waiting(GameState g, DateTime now) {
    if (!open(g)) return 0;
    final s = of(advance(g, now));
    return [
          for (var i = 0; i < s.caravans.length; i++)
            if (waitingLoads(s, i, now) > 0) i,
        ].length +
        s.contracts.where((c) => c?.done ?? false).length +
        (weekDone(s) && !s.weekPaid ? 1 : 0) +
        (findWaits(s, now) ? 1 : 0);
  }

  /// Testers only: sand for the next oasis, a full glass, every caravan
  /// home, a storm just over.
  static GameState testBoost(GameState g, DateTime now) {
    if (!open(g)) return g;
    final s = of(advance(g, now));
    final o = nextSpring(g);
    final need = o == null ? s.lifetimeSand : Dunes.openCost[o];
    return _with(
      g,
      _earn(s, math.max(500, need * 1.5), 40).copyWith(
        bank: bankCap(s).toDouble(),
        emptied: const {},
        letters: s.letters + 1,
        caravans: List.unmodifiable([
          for (final c in s.caravans)
            c.out
                ? c.copyWith(startMs: now.millisecondsSinceEpoch - c.tripMs)
                : c,
        ]),
      ),
    );
  }
}
