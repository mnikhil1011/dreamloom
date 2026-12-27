import 'dart:math' as math;

import '../../config/tuning.dart';
import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/dunes.dart';
import '../../config/islands.dart';
import '../../config/sleepsea.dart';
import '../../config/stargarden.dart';
import '../../config/stations.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import '../model/garden_state.dart';
import '../model/sea_state.dart';
import 'helper_cards.dart';
import 'seeded.dart';
import 'trade.dart';
import 'stations.dart';

/// Why two stars can't be crossed right now.
enum CrossBlock {
  none,
  noPair,
  noHouse,
  needsPearl,
  needsShower,
  needsSeason,
  noStar,
  busy,
}

/// The Stargarden's rules (1.6). Like the Sleepsea it runs on the clock:
/// any moment can be worked out from when each star was planted, so one
/// long absence pays exactly what many short ones do.
abstract final class GardenRules {
  static GardenState of(GameState s) => s.islands.garden;
  static GameState _with(GameState s, GardenState garden) =>
      s.copyWith(islands: s.islands.copyWith(garden: garden));

  static bool open(GameState s) =>
      s.islands.visited.contains(IslandId.stargarden);

  /// The first seeds, on arrival.
  static GameState start(GameState g, DateTime now) {
    if (!open(g) || of(g).startedMs > 0) return g;
    return _with(
      g,
      GardenState(
        startedMs: now.millisecondsSinceEpoch,
        seeds: {for (final k in Stargarden.starters) k: 3},
        known: {...Stargarden.starters},
        plots: List.filled(Stargarden.plotsAt(0), GardenPlot.empty),
      ),
    );
  }

  // ----------------------------------------------------------- the clock

  static bool tended(GardenState s, int plot) =>
      plot < s.level(GardenUpgrade.gardener) * Stargarden.plotsPerGardener;
  static bool rained(GardenState s, int plot) =>
      plot < s.level(GardenUpgrade.cloud) * Stargarden.plotsPerGardener;

  static int friendLevel(GardenState s, int friend) {
    final have = switch (friend) {
      0 => s.moths,
      1 => s.mists,
      _ => s.known.length,
    };
    return Stargarden.friends[friend].steps.where((n) => have >= n).length;
  }

  static bool hasFriend(GardenState s) =>
      [for (var i = 0; i < Stargarden.friends.length; i++) friendLevel(s, i)]
          .any((l) => l > 0);

  /// Constellations finished, and those of one gift.
  static bool finished(GardenState s, int c) =>
      (s.placed[c] ?? 0) == (1 << Stargarden.sky[c].points.length) - 1;
  static int finishedCount(GardenState s) => [
    for (final c in s.placed.keys)
      if (finished(s, c)) c,
  ].length;
  static int _gifts(GardenState s, SkyGift gift) => [
    for (final c in s.placed.keys)
      if (finished(s, c) && Stargarden.giftFor(c) == gift) c,
  ].length;

  static double _sky(GardenState s, SkyGift gift) =>
      (1 + Stargarden.skyStep * finishedCount(s)) *
      (1 + Stargarden.giftOf(gift) * _gifts(s, gift));

  /// What the garden adds to all dream income, and to the Sleepsea's reef.
  static double townBonus(GameState g) {
    if (!open(g)) return 1;
    final s = of(g);
    return _sky(s, SkyGift.town) * (1 + Stargarden.starLoomStep * s.starLooms);
  }

  static double seaBonus(GameState g) => open(g) ? _sky(of(g), SkyGift.sea) : 1;

  /// How long a star on [plot] takes, in milliseconds.
  static int growMs(GardenState s, int plot, int kind) {
    var f = 1 - Stargarden.giftOf(SkyGift.grow) * _gifts(s, SkyGift.grow);
    f *= 1 - Stargarden.puffkinStep * friendLevel(s, 1);
    f *= 1 - Dunes.cropsLull * s.sand;
    if (rained(s, plot)) f *= 1 - mistCut(s);
    return (Stargarden.minutesOf(kind) * 60000 * f).round();
  }

  static double mistCut(GardenState s) =>
      Stargarden.mistCut(s.level(GardenUpgrade.mist));
  static int barnCap(GardenState s) =>
      Stargarden.barnAt(s.level(GardenUpgrade.barn));

  static bool ripe(GardenState s, int plot, DateTime now) {
    final p = s.plots[plot];
    return p.kind != null &&
        now.millisecondsSinceEpoch - p.startMs >= growMs(s, plot, p.kind!);
  }

  static double progress(GardenState s, int plot, DateTime now) {
    final p = s.plots[plot];
    if (p.kind == null) return 0;
    return ((now.millisecondsSinceEpoch - p.startMs) / growMs(s, plot, p.kind!))
        .clamp(0.0, 1.0);
  }

  static Duration left(GardenState s, int plot, DateTime now) {
    final p = s.plots[plot];
    if (p.kind == null) return Duration.zero;
    final grow = growMs(s, plot, p.kind!);
    return Duration(
      milliseconds: (p.startMs + grow - now.millisecondsSinceEpoch).clamp(
        0,
        grow,
      ),
    );
  }

  /// Gardeners' work up to [now]: whole growths go to the barn, and a star
  /// that finds it full stands ripe. A clock set back loses nothing.
  static GameState advance(GameState g, DateTime now) {
    if (!open(g)) return g;
    if (of(g).startedMs == 0) return start(g, now);
    final s = _clockBack(of(g), now.millisecondsSinceEpoch);
    final ms = now.millisecondsSinceEpoch;
    final cap = barnCap(s);
    List<GardenPlot>? next;
    for (var i = 0; i < s.plots.length; i++) {
      final p = s.plots[i];
      if (p.kind == null) continue;
      GardenPlot? q;
      if (p.startMs > ms) {
        q = p.copyWith(startMs: ms);
      } else if (tended(s, i)) {
        final grow = growMs(s, i, p.kind!);
        final done = (ms - p.startMs) ~/ grow;
        final k = math.min(done, cap - p.stored);
        if (k > 0) {
          q = p.copyWith(
            stored: p.stored + k,
            // A full barn: the last one waits, ripe, from now on.
            startMs: k < done ? ms - grow : p.startMs + k * grow,
            misted: false,
          );
        } else if (done > 1) {
          q = p.copyWith(startMs: ms - grow);
        }
      }
      if (q != null) (next ??= [...s.plots])[i] = q;
    }
    if (next != null) {
      return _with(g, s.copyWith(plots: List.unmodifiable(next)));
    }
    return identical(s, of(g)) ? g : _with(g, s);
  }

  /// A cross or a run that would start later than now starts now, so it
  /// never takes longer than its own length.
  static GardenState _clockBack(GardenState s, int ms) {
    final run = s.run;
    final late = run != null && run.startMs > ms;
    if (!late && !s.crosses.any((c) => c != null && c.startMs > ms)) return s;
    return s.copyWith(
      run: late ? GardenRun(ms, run.minutes) : null,
      crosses: List.unmodifiable([
        for (final c in s.crosses)
          c != null && c.startMs > ms
              ? GardenCross(a: c.a, b: c.b, startMs: ms, seconds: c.seconds)
              : c,
      ]),
    );
  }

  // -------------------------------------------------- planting, harvest

  static Map<int, int> _add(Map<int, int> m, int kind, int n) {
    final v = (m[kind] ?? 0) + n;
    return Map.unmodifiable({
      for (final e in m.entries)
        if (e.key != kind) e.key: e.value,
      if (v > 0) kind: v,
    });
  }

  static List<GardenPlot> _plot(GardenState s, int i, GardenPlot p) =>
      List.unmodifiable([
        for (var k = 0; k < s.plots.length; k++) k == i ? p : s.plots[k],
      ]);

  static GardenState _earn(GardenState s, double dust) => s.copyWith(
    dust: math.min(Balance.valueCap, s.dust + dust),
    lifetimeDust: math.min(Balance.valueCap, s.lifetimeDust + dust),
  );

  static int houses(GardenState s) =>
      Stargarden.familiesAt(s.level(GardenUpgrade.greenhouse));
  static bool hasHouse(GardenState s, int kind) =>
      Stargarden.familyOf(kind) < houses(s);

  /// The starters never run out: a garden can't get stuck without seeds.
  static bool hasSeed(GardenState s, int kind) =>
      s.seedsOf(kind) > 0 || Stargarden.starters.contains(kind);

  static bool canPlant(GardenState s, int kind) =>
      s.known.contains(kind) && hasSeed(s, kind) && hasHouse(s, kind);

  /// Plants [kind]. What already grows there gives its seed back; what is
  /// ripe or in the barn is harvested first.
  static GameState plant(GameState g, int plot, int kind, DateTime now) {
    if (plot < 0 || plot >= of(g).plots.length || !canPlant(of(g), kind)) {
      return g;
    }
    var next = harvest(advance(g, now), plot, now, replant: false);
    final s = of(next);
    final old = s.plots[plot].kind;
    var seeds = _add(s.seeds, kind, s.seedsOf(kind) > 0 ? -1 : 0);
    if (old != null) seeds = _add(seeds, old, 1);
    next = _with(
      next,
      s.copyWith(
        seeds: seeds,
        plots: _plot(
          s,
          plot,
          GardenPlot(kind: kind, startMs: now.millisecondsSinceEpoch),
        ),
      ),
    );
    return next;
  }

  static List<int> empties(GardenState s) => [
    for (final (i, p) in s.plots.indexed)
      if (p.kind == null) i,
  ];

  /// Plants [kind] in every empty plot, as far as its seeds go.
  static GameState plantEmpties(GameState g, int kind, DateTime now) {
    var next = g;
    for (final i in empties(of(g))) {
      next = plant(next, i, kind, now);
    }
    return next;
  }

  static double gardenerBonus(GameState g, int plot) {
    if (!tended(of(g), plot)) return 1;
    final id = Stargarden.gardeners[plot ~/ Stargarden.plotsPerGardener].id;
    return 1 +
        Stargarden.gardenerStep * math.max(0, HelperCards.of(g, id).level - 1);
  }

  static double dustBonus(GardenState s) =>
      Stargarden.soilAt(s.level(GardenUpgrade.soil)) *
      _sky(s, SkyGift.garden) *
      (1 + Stargarden.mothlingStep * friendLevel(s, 0)) *
      Tuning.garden.value;

  static double dustOf(GameState g, int plot, int kind) =>
      Stargarden.dustOf(kind) *
      dustBonus(of(g)) *
      gardenerBonus(g, plot) *
      TradeRules.placeBonus(g, IslandId.stargarden);

  /// Stardust a second, were every star harvested the moment it is ripe.
  static double dustRate(GameState g) {
    final s = of(g);
    var sum = 0.0;
    for (final (i, p) in s.plots.indexed) {
      if (p.kind != null) {
        sum += dustOf(g, i, p.kind!) * 1000 / growMs(s, i, p.kind!);
      }
    }
    return sum;
  }

  /// Takes what [plot] has ready (the barn's share and a ripe star) and,
  /// with [replant], grows the same star again from one of its seeds.
  static GameState harvest(
    GameState g,
    int plot,
    DateTime now, {
    bool replant = true,
  }) {
    final s = of(g);
    final p = s.plots[plot];
    final kind = p.kind;
    if (kind == null) return g;
    final isRipe = ripe(s, plot, now);
    final n = p.stored + (isRipe ? 1 : 0);
    if (n == 0) return g;
    var extra = 0;
    for (var i = 0; i < n; i++) {
      if (Seeded.unit(s.harvests + i, kind, plot) < Stargarden.extraSeed) {
        extra++;
      }
    }
    // Each star leaves one seed, which goes straight back into the plot;
    // the barn's harvests were replanted already.
    final grows = !isRipe || replant;
    return _with(
      g,
      _earn(s, dustOf(g, plot, kind) * n).copyWith(
        fruit: s.fruit + Stargarden.fruitOf(kind) * n,
        stars: _add(s.stars, kind, n),
        seeds: _add(s.seeds, kind, extra + (grows ? 0 : 1)),
        harvests: s.harvests + n,
        plots: _plot(
          s,
          plot,
          grows
              ? GardenPlot(
                  kind: kind,
                  startMs: isRipe ? now.millisecondsSinceEpoch : p.startMs,
                  misted: !isRipe && p.misted,
                )
              : GardenPlot.empty,
        ),
      ),
    );
  }

  static GameState harvestAll(GameState g, DateTime now) {
    var next = advance(g, now);
    for (var i = 0; i < of(next).plots.length; i++) {
      next = harvest(next, i, now);
    }
    return next;
  }

  /// Stars ready to take, in plots and in the barn.
  static int ready(GardenState s, DateTime now) {
    var n = 0;
    for (var i = 0; i < s.plots.length; i++) {
      n += s.plots[i].stored + (ripe(s, i, now) ? 1 : 0);
    }
    return n;
  }

  static bool canMist(GardenState s, int plot, DateTime now) {
    final p = s.plots[plot];
    return p.kind != null &&
        !p.misted &&
        !rained(s, plot) &&
        !ripe(s, plot, now);
  }

  /// A cloud's worth of water: once for every star.
  static GameState mist(GameState g, int plot, DateTime now) {
    final s = of(g);
    if (!canMist(s, plot, now)) return g;
    final p = s.plots[plot];
    final cut = (growMs(s, plot, p.kind!) * mistCut(s)).round();
    return _with(
      g,
      s.copyWith(
        mists: s.mists + 1,
        plots: _plot(
          s,
          plot,
          p.copyWith(startMs: p.startMs - cut, misted: true),
        ),
      ),
    );
  }

  static GameState mistAll(GameState g, DateTime now) {
    var next = g;
    for (var i = 0; i < of(g).plots.length; i++) {
      next = mist(next, i, now);
    }
    return next;
  }

  // ------------------------------------------------------------- crosses

  static bool shower(DateTime now) => Stargarden.showerOn(now.weekday);
  static GardenSeason season(DateTime now) =>
      Stargarden.seasonOf(localDayIndex(now));

  static int basins(GardenState s) => 1 + s.level(GardenUpgrade.pollinator);
  static int? freeBasin(GardenState s) {
    for (var i = 0; i < basins(s); i++) {
      if (s.crosses[i] == null) return i;
    }
    return null;
  }

  /// Whether [a] and [b] can be crossed now, and what is missing if not.
  static CrossBlock crossBlock(GameState g, int a, int b, DateTime now) {
    final s = of(g);
    final child = Stargarden.childOf(a, b);
    if (child == null) return CrossBlock.noPair;
    if (!hasHouse(s, child)) return CrossBlock.noHouse;
    switch (Stargarden.needOf(child)) {
      case NeedsPearl(:final grade) when _pearl(g, grade) == null:
        return CrossBlock.needsPearl;
      case NeedsShower() when !shower(now):
        return CrossBlock.needsShower;
      case NeedsSeason(season: final want) when season(now) != want:
        return CrossBlock.needsSeason;
      default:
    }
    if (s.starsOf(a) < 1 || s.starsOf(b) < 1) return CrossBlock.noStar;
    return freeBasin(s) == null ? CrossBlock.busy : CrossBlock.none;
  }

  /// The plainest pearl in the bag that is fine enough.
  static int? _pearl(GameState g, int grade) {
    final bag = g.islands.sea.pearls;
    for (var i = grade; i < bag.length; i++) {
      if (bag[i] > 0) return i;
    }
    return null;
  }

  static GameState cross(GameState g, int a, int b, DateTime now) {
    if (crossBlock(g, a, b, now) != CrossBlock.none) return g;
    final s = of(g);
    final child = Stargarden.childOf(a, b)!;
    var next = g;
    if (Stargarden.needOf(child) case NeedsPearl(:final grade)) {
      final sea = g.islands.sea;
      final use = _pearl(g, grade)!;
      next = g.copyWith(
        islands: g.islands.copyWith(
          sea: sea.copyWith(
            pearls: List.unmodifiable([
              for (final (i, n) in sea.pearls.indexed) i == use ? n - 1 : n,
            ]),
          ),
        ),
      );
    }
    final basin = freeBasin(s)!;
    return _with(
      next,
      s.copyWith(
        stars: _add(_add(s.stars, a, -1), b, -1),
        crosses: List.unmodifiable([
          for (var i = 0; i < s.crosses.length; i++)
            i == basin
                ? GardenCross(
                    a: a,
                    b: b,
                    startMs: now.millisecondsSinceEpoch,
                    seconds: Stargarden.crossSeconds(
                      child,
                      first: s.crossed == 0,
                    ),
                  )
                : s.crosses[i],
        ]),
      ),
    );
  }

  static Duration crossLeft(GardenCross c, DateTime now) => Duration(
    milliseconds: (c.endMs - now.millisecondsSinceEpoch).clamp(
      0,
      c.seconds * 1000,
    ),
  );

  static bool crossDone(GardenState s, int basin, DateTime now) {
    final c = s.crosses[basin];
    return c != null && now.millisecondsSinceEpoch >= c.endMs;
  }

  static int crossSeeds(GardenState s) =>
      Stargarden.crossSeeds + friendLevel(s, 2) ~/ 2;

  /// Opens the Pollinator: the new kind's seeds, and its page if it's new.
  static GameState openCross(GameState g, int basin, DateTime now) {
    final s = of(g);
    if (!crossDone(s, basin, now)) return g;
    final child = s.crosses[basin]!.child;
    final isNew = !s.known.contains(child);
    return _with(
      isNew ? g.copyWith(stars: g.stars + 2) : g,
      s.copyWith(
        known: Set.unmodifiable({...s.known, child}),
        seeds: _add(s.seeds, child, crossSeeds(s)),
        crossed: s.crossed + 1,
        crosses: List.unmodifiable([
          for (var i = 0; i < s.crosses.length; i++)
            i == basin ? null : s.crosses[i],
        ]),
      ),
    );
  }

  /// New kinds whose parents are both in the Starbook (and that have a
  /// greenhouse): what could be crossed next.
  static List<int> withinReach(GardenState s) => [
    for (var k = 0; k < Stargarden.kindCount; k++)
      if (Stargarden.parents[k] case (final a, final b)
          when !s.known.contains(k) &&
              hasHouse(s, k) &&
              s.known.contains(a) &&
              s.known.contains(b))
        k,
  ];

  // ------------------------------------------------------ constellations

  /// The unfinished constellations that can be worked on, in order.
  static List<int> openSky(GardenState s) => [
    for (var c = 0; c < Stargarden.sky.length; c++)
      if (!finished(s, c)) c,
  ].take(Stargarden.openAtOnce).toList();

  static bool isPlaced(GardenState s, int c, int point) =>
      (s.placed[c] ?? 0) & (1 << point) != 0;

  static bool canPlace(GardenState s, int c, int point) =>
      openSky(s).contains(c) &&
      !isPlaced(s, c, point) &&
      s.starsOf(Stargarden.wants[c][point]) > 0;

  static GameState place(GameState g, int c, int point) {
    final s = of(g);
    if (!canPlace(s, c, point)) return g;
    final next = s.copyWith(
      stars: _add(s.stars, Stargarden.wants[c][point], -1),
      placed: Map.unmodifiable({
        ...s.placed,
        c: (s.placed[c] ?? 0) | (1 << point),
      }),
    );
    return _with(finished(next, c) ? g.copyWith(stars: g.stars + 10) : g, next);
  }

  // ----------------------------------------------------------- upgrades

  /// Every star in hand that constellation [c] asks for.
  static GameState placeAll(GameState g, int c) {
    var next = g;
    for (var p = 0; p < Stargarden.sky[c].points.length; p++) {
      next = place(next, c, p);
    }
    return next;
  }

  static double? cost(GardenState s, GardenUpgrade u) {
    final lv = s.level(u);
    return lv >= Stargarden.upgrades[u]!.max ? null : Stargarden.costOf(u, lv);
  }

  static bool unlocked(GardenState s, GardenUpgrade u) =>
      s.level(GardenUpgrade.greenhouse) >= Stargarden.upgrades[u]!.needsHouse;

  static bool canBuy(GardenState s, GardenUpgrade u) {
    final c = cost(s, u);
    return c != null && unlocked(s, u) && s.dust >= c;
  }

  static GameState buy(GameState g, GardenUpgrade u) {
    final s = of(g);
    if (!canBuy(s, u)) return g;
    final next = _with(
      g,
      s.copyWith(
        dust: s.dust - cost(s, u)!,
        levels: Map.unmodifiable({...s.levels, u: s.level(u) + 1}),
        plots: u == GardenUpgrade.plots
            ? List.unmodifiable([
                ...s.plots,
                GardenPlot.empty,
                GardenPlot.empty,
              ])
            : null,
      ),
    );
    // A new gardener comes with their first card.
    return u == GardenUpgrade.gardener
        ? HelperCards.add(
            next,
            Stargarden.gardeners[s.level(u)].id,
            Rarity.common,
            1,
          )
        : next;
  }

  // ---------------------------------------------------------- starfruit

  static int? starLoomCost(GardenState s) =>
      s.starLooms >= Stargarden.starLoomMax
      ? null
      : Stargarden.starLoomCost(s.starLooms);

  static GameState buyStarLoom(GameState g) {
    final s = of(g);
    final c = starLoomCost(s);
    if (!open(g) || c == null || s.fruit < c) return g;
    return _with(g, s.copyWith(fruit: s.fruit - c, starLooms: s.starLooms + 1));
  }

  static int? starlightCost(SeaState s) => s.starlight >= Sleepsea.starlightMax
      ? null
      : Sleepsea.starlightCost(s.starlight);

  /// Starlight for the Bell's lamp; the first opens the Starlit Deep.
  static GameState buyStarlight(GameState g) {
    final sea = g.islands.sea;
    final c = starlightCost(sea);
    if (c == null) return g;
    final next = spendFruit(g, c);
    return next == null
        ? g
        : next.copyWith(
            islands: next.islands.copyWith(
              sea: sea.copyWith(starlight: sea.starlight + 1),
            ),
          );
  }

  static List<StationId> tiredKeepers(GameState g, DateTime now) => [
    for (final id in StationId.values)
      if (StationRules.hasSkill(g, id) &&
          g.station(id).skillReadyMs > now.millisecondsSinceEpoch)
        id,
  ];

  /// Every keeper's skill is ready again. Null when there is nothing to
  /// do or not enough starfruit.
  static GameState? refreshSkills(GameState g, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final tired = tiredKeepers(g, now);
    if (tired.isEmpty) return null;
    var next = spendFruit(g, Stargarden.skillFruit);
    for (final id in tired) {
      next = next?.withStation(id, next.station(id).copyWith(skillReadyMs: ms));
    }
    return next;
  }

  /// An hour off the Library's research. Null as above.
  static GameState? hurryResearch(GameState g, DateTime now) {
    if (!g.research.running) return null;
    final next = spendFruit(g, Stargarden.researchFruit);
    if (next == null) return null;
    final end = next.research.endMs - Stargarden.researchMinutes * 60000;
    return StationRules.finishResearch(
      next.copyWith(
        research: next.research.copyWith(
          endMs: math.max(end, now.millisecondsSinceEpoch),
        ),
      ),
      now,
    );
  }

  /// Takes [n] starfruit, or returns null when there aren't enough.
  static GameState? spendFruit(GameState g, int n) {
    final s = of(g);
    if (!open(g) || s.fruit < n) return null;
    return _with(g, s.copyWith(fruit: s.fruit - n));
  }

  // ------------------------------------------------------- Ondo's runs

  static bool runBack(GardenState s, DateTime now) =>
      s.run != null && now.millisecondsSinceEpoch >= s.run!.endMs;

  static Duration runLeft(GardenRun r, DateTime now) => Duration(
    milliseconds: (r.endMs - now.millisecondsSinceEpoch).clamp(
      0,
      r.minutes * 60000,
    ),
  );

  static GameState sendRun(GameState g, int minutes, DateTime now) {
    final s = of(g);
    if (!open(g) || s.run != null || !Stargarden.runs.containsKey(minutes)) {
      return g;
    }
    return _with(
      g,
      s.copyWith(run: GardenRun(now.millisecondsSinceEpoch, minutes)),
    );
  }

  /// What a run brings: seeds of the latest kinds, some starfruit, and on
  /// a long one perhaps a gardener's card.
  static ({List<int> seeds, int fruit, int? card}) runHaul(GameState g) {
    final s = of(g);
    final r = s.run;
    if (r == null) return (seeds: const [], fruit: 0, card: null);
    final seed = Seeded.hash(r.startMs & 0x7FFFFFFF, r.minutes, s.runsDone);
    final known = s.known.where((k) => hasHouse(s, k)).toList()..sort();
    final late = known.skip(math.max(0, known.length - 12)).toList();
    final n = Stargarden.runs[r.minutes]!;
    final crew = s.level(GardenUpgrade.gardener);
    return (
      seeds: [
        for (var i = 0; i < n; i++) late[Seeded.below(late.length, seed, i)],
      ],
      fruit: n,
      card: crew > 0 && Seeded.unit(seed, 90) < r.minutes / 480
          ? Seeded.below(crew, seed, 91)
          : null,
    );
  }

  static GameState unpackRun(GameState g, DateTime now) {
    var s = of(g);
    if (!runBack(s, now)) return g;
    final haul = runHaul(g);
    for (final k in haul.seeds) {
      s = s.copyWith(seeds: _add(s.seeds, k, 1));
    }
    final next = _with(
      g,
      s.copyWith(
        fruit: s.fruit + haul.fruit,
        noRun: true,
        runsDone: s.runsDone + 1,
      ),
    );
    return haul.card == null
        ? next
        : HelperCards.add(
            next,
            Stargarden.gardeners[haul.card!].id,
            Seeded.unit(s.runsDone, 17) < 0.2 ? Rarity.rare : Rarity.common,
            1,
          );
  }

  // ------------------------------------------------------------ visitors

  /// A moth to shoo or, in a shower, a falling star to catch.
  static bool visitorHere(GardenState s, DateTime now) {
    final gap = shower(now)
        ? Stargarden.showerVisitSeconds
        : Stargarden.visitSeconds;
    final since = now.millisecondsSinceEpoch - s.visitMs;
    return s.startedMs > 0 && (since >= gap * 1000 || since < 0);
  }

  static double visitDust(GameState g) => math.max(5, dustRate(g) * 45);

  static GameState greet(GameState g, DateTime now) {
    final s = of(g);
    if (!visitorHere(s, now)) return g;
    final next = _with(
      g,
      _earn(
        s,
        visitDust(g),
      ).copyWith(moths: s.moths + 1, visitMs: now.millisecondsSinceEpoch),
    );
    return shower(now) ? fallingSeed(next, s.moths) : next;
  }

  /// A falling star becomes a seed of a kind already known: from a shower,
  /// or caught in the town.
  static GameState fallingSeed(GameState g, int seed) {
    if (!open(g) || of(g).startedMs == 0) return g;
    final s = of(g);
    final known = s.known.where((k) => hasHouse(s, k)).toList()..sort();
    final k = known[Seeded.below(known.length, seed, s.harvests, 23)];
    return _with(g, s.copyWith(seeds: _add(s.seeds, k, 1)));
  }

  // ------------------------------------------------------------- waiting

  /// Everything that waits, at one tap: the welcome back's Collect.
  static GameState collectAll(GameState g, DateTime now) {
    if (!open(g)) return g;
    var next = unpackRun(harvestAll(g, now), now);
    for (var i = 0; i < of(next).crosses.length; i++) {
      // A new kind waits for its show; more seeds of an old one don't.
      if (crossDone(of(next), i, now) &&
          of(next).known.contains(of(next).crosses[i]!.child)) {
        next = openCross(next, i, now);
      }
    }
    return next;
  }

  /// Things to come back for (the world map's badge).
  static int waiting(GameState g, DateTime now) {
    if (!open(g)) return 0;
    final s = of(advance(g, now));
    return (ready(s, now) > 0 ? 1 : 0) +
        [
          for (var i = 0; i < s.crosses.length; i++)
            if (crossDone(s, i, now)) i,
        ].length +
        (runBack(s, now) ? 1 : 0);
  }

  /// Testers only: dust for the next greenhouse, every star ripe, every
  /// cross done.
  static GameState testBoost(GameState g, DateTime now) {
    if (!open(g)) return g;
    final s = of(advance(g, now));
    final need = cost(s, GardenUpgrade.greenhouse) ?? s.lifetimeDust;
    return _with(
      g,
      _earn(s, math.max(1000, need * 1.5)).copyWith(
        fruit: s.fruit + 20,
        plots: List.unmodifiable([
          for (final p in s.plots) p.kind == null ? p : p.copyWith(startMs: 0),
        ]),
        crosses: List.unmodifiable([
          for (final c in s.crosses)
            c == null
                ? null
                : GardenCross(a: c.a, b: c.b, startMs: 0, seconds: c.seconds),
        ]),
        run: s.run == null ? null : GardenRun(0, s.run!.minutes),
      ),
    );
  }
}
