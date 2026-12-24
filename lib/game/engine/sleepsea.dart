import 'dart:math' as math;

import '../../config/tuning.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/islands.dart';
import '../../config/sleepsea.dart';
import '../model/game_state.dart';
import '../model/sea_state.dart';
import 'dive.dart';
import 'helper_cards.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'dunes.dart';
import 'stargarden.dart';

/// The Sleepsea's rules (1.6). It runs on the clock, not on ticks: the
/// reef, the air and the crew are worked out for any moment, so one long
/// absence pays exactly what many short ones do.
abstract final class SeaRules {
  static SeaState of(GameState s) => s.islands.sea;
  static GameState _with(GameState s, SeaState sea) =>
      s.copyWith(islands: s.islands.copyWith(sea: sea));

  static bool open(GameState s) =>
      s.islands.visited.contains(IslandId.sleepsea);

  // ------------------------------------------------------------- the reef

  static int room(SeaState s) =>
      Sleepsea.plotsAt(s.level(SeaUpgrade.plots)) * Sleepsea.pearlsPerPlot;

  /// Layers whose sunken dreams are all found.
  static int dreamSets(SeaState s) => [
    for (var l = 0; l < Sleepsea.layers.length; l++)
      if (Sleepsea.dreams
          .where((d) => d.layer == l)
          .every((d) => s.dreams.contains(d.id)))
        l,
  ].length;

  static double reefBonus(SeaState s) =>
      (1 + Sleepsea.dreamSetStep * dreamSets(s)) *
      (1 + 0.1 * s.records) *
      s.boost *
      Tuning.sea.value;

  /// Deepglow a second.
  static double glowRate(SeaState s) {
    var sum = 0.0;
    for (var g = 0; g < s.planted.length; g++) {
      sum += s.planted[g] * Sleepsea.glowOf(g);
    }
    return sum * reefBonus(s);
  }

  static double tankCap(SeaState s) =>
      glowRate(s) * Sleepsea.poolHours(s.level(SeaUpgrade.pool)) * 3600;

  /// Counts the reef and the air up to [now]. A clock set back pays
  /// nothing and loses nothing.
  static GameState advance(GameState g, DateTime now) {
    if (!open(g)) return g;
    final s = of(g);
    final ms = now.millisecondsSinceEpoch;
    if (s.lastMs == ms) return g;
    if (s.lastMs == 0 || ms < s.lastMs) {
      return _with(
        g,
        s.copyWith(
          lastMs: ms,
          // A trip that would start later than now starts now.
          trips: s.trips.any((t) => t != null && t.startMs > ms)
              ? List.unmodifiable([
                  for (final t in s.trips)
                    t != null && t.startMs > ms
                        ? CrewTrip(
                            startMs: ms,
                            minutes: t.minutes,
                            layer: t.layer,
                          )
                        : t,
                ])
              : null,
        ),
      );
    }
    final dt = (ms - s.lastMs) / 1000;
    return _with(
      g,
      s.copyWith(
        lastMs: ms,
        // Never below what already waits (its pearls may have changed).
        tank: math.max(s.tank, math.min(tankCap(s), s.tank + glowRate(s) * dt)),
        air: math.min(1, s.air + dt / Sleepsea.refillSeconds),
      ),
    );
  }

  static SeaState _earn(SeaState s, double glow) => s.copyWith(
    deepglow: math.min(Balance.valueCap, s.deepglow + glow),
    lifetimeGlow: math.min(Balance.valueCap, s.lifetimeGlow + glow),
  );

  /// Every live tick: the clock, and the tender's gathering.
  static GameState tick(GameState g, DateTime now) {
    var next = advance(g, now);
    if (!open(next)) return next;
    final boost = GardenRules.seaBonus(next) * DunesRules.seaBonus(next);
    if (of(next).boost != boost) {
      next = _with(next, of(next).copyWith(boost: boost));
    }
    if (of(next).level(SeaUpgrade.tender) == 0) return next;
    return collect(next);
  }

  /// The deepglow waiting on the reef goes to the bank.
  static GameState collect(GameState g) {
    final s = of(g);
    if (s.tank <= 0) return g;
    return _with(g, _earn(s, s.tank).copyWith(tank: 0));
  }

  static List<int> _change(List<int> list, int i, int by) => List.unmodifiable([
    for (var k = 0; k < list.length; k++) list[k] + (k == i ? by : 0),
  ]);

  /// The plainest pearl on the reef, or null when it is bare.
  static int? plainest(SeaState s) {
    for (var g = 0; g < s.planted.length; g++) {
      if (s.planted[g] > 0) return g;
    }
    return null;
  }

  static bool canPlant(SeaState s, int grade) =>
      s.pearls[grade] > 0 &&
      (s.plantedCount < room(s) || (plainest(s) ?? grade) < grade);

  /// Plants a pearl. On a full reef it takes the plainest one's place,
  /// which goes back into the bag: planting is never a loss.
  static GameState plant(GameState g, int grade) {
    var s = of(g);
    if (!canPlant(s, grade)) return g;
    if (s.plantedCount >= room(s)) {
      final out = plainest(s)!;
      s = s.copyWith(
        planted: _change(s.planted, out, -1),
        pearls: _change(s.pearls, out, 1),
      );
    }
    return _with(
      g,
      s.copyWith(
        planted: _change(s.planted, grade, 1),
        pearls: _change(s.pearls, grade, -1),
      ),
    );
  }

  /// Plants the best pearls until nothing would get better.
  static GameState plantBest(GameState g) {
    var next = g;
    for (var grade = Sleepsea.pearls.length - 1; grade >= 0; grade--) {
      while (canPlant(of(next), grade)) {
        next = plant(next, grade);
      }
    }
    return next;
  }

  // -------------------------------------------------------- to the town

  static int inlayLevel(SeaState s) => Sleepsea.inlayLevel(s.inlay);

  /// Every loom's lasting bonus from the inlays.
  static double inlayBonus(SeaState s) =>
      1 + Sleepsea.inlayStep * inlayLevel(s);

  /// Sends [count] pearls to the town as loom inlays.
  static GameState sendHome(GameState g, int grade, int count) {
    final s = of(g);
    final n = math.min(count, s.pearls[grade]);
    if (n <= 0) return g;
    return _with(
      g,
      s.copyWith(
        pearls: _change(s.pearls, grade, -n),
        inlay: s.inlay + n * Sleepsea.inlayOf(grade),
      ),
    );
  }

  static final List<double> _rankNeeds = [
    for (var r = 0; r <= Sleepsea.maxRank; r++) Sleepsea.rankNeed(r),
  ];

  static int rank(SeaState s) {
    var r = 1;
    while (r < Sleepsea.maxRank && s.lifetimeGlow >= _rankNeeds[r + 1]) {
      r++;
    }
    return r;
  }

  static double rankBonus(SeaState s) => 1 + Sleepsea.rankStep * (rank(s) - 1);

  /// What the Sleepsea adds to all dream income.
  static double townBonus(GameState g) =>
      open(g) ? inlayBonus(of(g)) * rankBonus(of(g)) : 1;

  /// A Dawn's tide: a free dive with a full tank, and deepglow for the
  /// night's length.
  static GameState dawnTide(GameState g, double nightSeconds, DateTime now) {
    if (!open(g)) return g;
    final s = of(advance(g, now));
    return _with(
      g,
      _earn(
        s,
        tideGlow(s, nightSeconds),
      ).copyWith(tides: math.min(Sleepsea.maxTides, s.tides + 1)),
    );
  }

  static double tideGlow(SeaState s, double nightSeconds) => math.max(
    Sleepsea.tideMin,
    glowRate(s) *
        nightSeconds.clamp(0.0, Sleepsea.tideHours * 3600) *
        Sleepsea.tideShare,
  );

  // ----------------------------------------------------------- upgrades

  /// Testers only: money for the next hull (one layer a tap), five pearls
  /// of the deepest layer's grade, a full tank and every diver back.
  static GameState testBoost(GameState g) {
    if (!open(g)) return g;
    final s = of(g);
    final need = cost(s, SeaUpgrade.hull) ?? s.lifetimeGlow;
    return _with(
      g,
      _earn(s, math.max(1000, need * 1.5)).copyWith(
        air: 1,
        pearls: _change(s.pearls, deepestLayer(s), 5),
        trips: [
          for (final t in s.trips)
            t == null
                ? null
                : CrewTrip(startMs: 0, minutes: t.minutes, layer: t.layer),
        ],
      ),
    );
  }

  static double? cost(SeaState s, SeaUpgrade u) {
    final lv = s.level(u);
    return lv >= Sleepsea.upgrades[u]!.max ? null : Sleepsea.costOf(u, lv);
  }

  static bool unlocked(SeaState s, SeaUpgrade u) =>
      s.reached >= Sleepsea.upgrades[u]!.needsLayer;

  static bool canBuy(SeaState s, SeaUpgrade u) {
    final c = cost(s, u);
    return c != null && unlocked(s, u) && s.deepglow >= c;
  }

  static GameState buy(GameState g, SeaUpgrade u) {
    final s = of(g);
    if (!canBuy(s, u)) return g;
    final next = _with(
      g,
      s.copyWith(
        deepglow: s.deepglow - cost(s, u)!,
        levels: Map.unmodifiable({...s.levels, u: s.level(u) + 1}),
      ),
    );
    // A new berth comes with its diver's first card.
    return u == SeaUpgrade.berths
        ? HelperCards.add(next, Sleepsea.crew[s.level(u)].id, Rarity.common, 1)
        : next;
  }

  static bool canPolish(SeaState s, int grade) =>
      grade < s.level(SeaUpgrade.workshop) &&
      // No finer than the deepest layer's own pearl.
      grade < s.reached &&
      s.pearls[grade] >= Sleepsea.polishCount;

  /// Three pearls of [grade] become one of the next.
  static GameState polish(GameState g, int grade) {
    final s = of(g);
    if (!canPolish(s, grade)) return g;
    return _with(
      g,
      s.copyWith(
        pearls: _change(
          _change(s.pearls, grade, -Sleepsea.polishCount),
          grade + 1,
          1,
        ),
      ),
    );
  }

  // --------------------------------------------------------------- dives

  /// The deepest layer the hull stands, and the Deep Record it allows.
  static int deepestLayer(SeaState s) =>
      math.min(Sleepsea.layers.length - 1, s.level(SeaUpgrade.hull));
  static int recordOpen(SeaState s) =>
      math.max(0, s.level(SeaUpgrade.hull) - (Sleepsea.layers.length - 1));

  /// The Starlit Deep: past the Heart, by starlight.
  static bool starlitOpen(SeaState s) =>
      s.starlight > 0 && s.reached >= Sleepsea.layers.length - 1;

  static bool canDive(SeaState s, int layer) =>
      layer >= 0 &&
      (layer <= deepestLayer(s) ||
          layer == Sleepsea.starlitLayer && starlitOpen(s)) &&
      (s.tides > 0 || s.air >= Sleepsea.minAir);

  /// The dive's abilities; a Dawn's tide is used when the tank isn't full.
  static DiveSetup setup(GameState g, int layer) {
    final s = of(g);
    return diveSetup(
      s,
      layer: math.min(layer, Sleepsea.layers.length - 1),
      starlit: layer == Sleepsea.starlitLayer,
      record: layer == Sleepsea.layers.length - 1 ? recordOpen(s) : 0,
      seed: Seeded.hash(g.installMs & 0x7FFFFFFF, s.dives, 1606),
      tide: usesTide(s),
    );
  }

  static bool usesTide(SeaState s) => s.tides > 0 && s.air < 0.95;

  /// Brings a finished dive home.
  static GameState land(GameState g, DiveRun run, DateTime now) {
    var s = of(g);
    final tide = run.setup.tide;
    final deepest = math.max(run.layer, run.setup.layer);
    // A current may have shown a layer the hull can't stand yet.
    final reached = math.min(deepestLayer(s), deepest);
    s = s.copyWith(
      lastMs: now.millisecondsSinceEpoch,
      dives: s.dives + 1,
      layerDives: reached > s.reached ? 1 : s.layerDives + 1,
      reached: math.max(s.reached, reached),
      records: math.max(s.records, run.setup.record),
      tides: tide ? math.max(0, s.tides - 1) : null,
      air: tide ? null : (run.air / run.setup.tankSeconds).clamp(0.0, 1.0),
    );
    return bring(_with(g, s), run.haul(), Seeded.hash(run.setup.seed, 99));
  }

  /// Puts [finds] where they belong. The sorting table may find a second
  /// pearl behind one.
  static GameState bring(GameState g, List<SeaFind> finds, int seed) {
    var next = g;
    final chance = Sleepsea.sorterChance(of(g).level(SeaUpgrade.sorter));
    for (final (i, f) in finds.indexed) {
      final s = of(next);
      switch (f.kind) {
        case FindKind.pearl:
          final n = Seeded.unit(seed, i, 7) < chance ? 2 : 1;
          next = _with(next, s.copyWith(pearls: _change(s.pearls, f.value, n)));
        case FindKind.glow:
          next = _with(next, _earn(s, glowFind(s)));
        case FindKind.dream:
          next = s.dreams.contains(f.id)
              ? _with(next, _earn(s, glowFind(s)))
              : _with(
                  next,
                  s.copyWith(dreams: Set.unmodifiable({...s.dreams, f.id})),
                );
        case FindKind.page:
          final have = s.pages[f.id] ?? 0;
          if (have >= 31) {
            next = _with(next, _earn(s, glowFind(s)));
          } else {
            // Pages come in reading order.
            final now = have * 2 + 1;
            next = _with(
              next,
              s.copyWith(pages: Map.unmodifiable({...s.pages, f.id: now})),
            );
            // The last page: a postcard, and stars for the reader.
            if (now == 31) next = next.copyWith(stars: next.stars + 15);
          }
        case FindKind.card:
          final berths = math.max(1, s.level(SeaUpgrade.berths));
          next = HelperCards.add(
            next,
            Sleepsea.crew[Seeded.below(berths, seed, i, 8)].id,
            Seeded.unit(seed, i, 9) < 0.2 ? Rarity.rare : Rarity.common,
            1,
          );
        case FindKind.seed:
          next = GardenRules.fallingSeed(next, Seeded.hash(seed, i, 12));
        case FindKind.friend:
          final lv = s.companions[f.id] ?? 0;
          next = _with(
            next,
            s.copyWith(
              companions: Map.unmodifiable({
                ...s.companions,
                f.id: math.min(Sleepsea.companionMax, lv + 1),
              }),
            ),
          );
        case FindKind.whale:
          next = Rewards.addShards(
            _with(next, s.copyWith(whales: s.whales + 1)),
            2,
          );
      }
    }
    return next;
  }

  /// Loose deepglow: half a minute of the reef, and never nothing.
  static double glowFind(SeaState s) => math.max(4, glowRate(s) * 30);

  // ------------------------------------------------------------ the crew

  static bool canSend(SeaState s, int berth) =>
      berth < s.level(SeaUpgrade.berths) && s.trips[berth] == null;

  static GameState send(GameState g, int berth, int minutes, DateTime now) {
    final s = of(g);
    if (!canSend(s, berth) || !Sleepsea.trips.containsKey(minutes)) return g;
    return _with(
      g,
      s.copyWith(
        trips: _trip(
          s.trips,
          berth,
          CrewTrip(
            startMs: now.millisecondsSinceEpoch,
            minutes: minutes,
            layer: s.reached,
          ),
        ),
      ),
    );
  }

  static List<CrewTrip?> _trip(List<CrewTrip?> l, int i, CrewTrip? t) =>
      List.unmodifiable([for (var k = 0; k < l.length; k++) k == i ? t : l[k]]);

  static bool tripBack(SeaState s, int berth, DateTime now) {
    final t = s.trips[berth];
    return t != null && now.millisecondsSinceEpoch >= t.endMs;
  }

  /// A clock set back can't leave a diver out for longer than the trip.
  static Duration tripLeft(CrewTrip t, DateTime now) => Duration(
    milliseconds: (t.endMs - now.millisecondsSinceEpoch).clamp(
      0,
      t.minutes * 60000,
    ),
  );

  static int tripsBack(SeaState s, DateTime now) => [
    for (var i = 0; i < s.trips.length; i++)
      if (tripBack(s, i, now)) i,
  ].length;

  static double crewBonus(GameState g, int berth) =>
      1 +
      Sleepsea.crewStep *
          math.max(0, HelperCards.of(g, Sleepsea.crew[berth].id).level - 1);

  /// What a trip brings back: the same whenever it is unpacked.
  static List<SeaFind> tripHaul(GameState g, int berth) {
    final t = of(g).trips[berth];
    if (t == null) return const [];
    final seed = Seeded.hash(t.startMs & 0x7FFFFFFF, berth, t.minutes);
    final n = (Sleepsea.trips[t.minutes]! * crewBonus(g, berth)).round();
    return [
      for (var i = 0; i < n; i++)
        SeaFind(
          FindKind.pearl,
          value: DiveRun.pickGrade(t.layer, 0, Seeded.unit(seed, i, 5)),
        ),
      // An hour down there is long enough to find a page.
      if (t.minutes >= 60 && Seeded.unit(seed, 77) < 0.3)
        SeaFind(
          FindKind.page,
          id: Sleepsea.stories[Seeded.below(t.layer + 1, seed, 78)].id,
        ),
    ];
  }

  static GameState unpack(GameState g, int berth, DateTime now) {
    final s = of(g);
    if (!tripBack(s, berth, now)) return g;
    final haul = tripHaul(g, berth);
    return bring(
      _with(
        g,
        s.copyWith(
          trips: _trip(s.trips, berth, null),
          tripsDone: s.tripsDone + 1,
        ),
      ),
      haul,
      Seeded.hash(s.trips[berth]!.startMs & 0x7FFFFFFF, berth, 5),
    );
  }

  /// Every diver who is back unpacks.
  static GameState unpackAll(GameState g, DateTime now) {
    var next = g;
    for (var i = 0; i < of(g).trips.length; i++) {
      next = unpack(next, i, now);
    }
    return next;
  }

  // ------------------------------------------------------------- waiting

  /// Things to come back for (the world map's badge).
  static int waiting(GameState g, DateTime now) {
    if (!open(g)) return 0;
    final s = of(advance(g, now));
    return tripsBack(s, now) + (s.tides > 0 ? 1 : 0) + (reefFull(s) ? 1 : 0);
  }

  /// Never with a tender, who empties it on sight.
  static bool reefFull(SeaState s) =>
      s.level(SeaUpgrade.tender) == 0 &&
      s.tank > 0 &&
      s.tank >= tankCap(s) * 0.999;
}
