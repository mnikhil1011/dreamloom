// The simulated town player: plays Dreamloom with the real engine and a
// simple "best value" rule, the way someone does who follows the arrow.
// long_sim.dart gives it a life (visits, ads, gems) and checks the pacing.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/landmarks.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// A purchase the player can take.
class SimOption {
  SimOption(this.label, this.cost, this.gain, this.apply);

  final String label;
  final double cost;

  /// Estimated extra dreamlight per second.
  final double gain;
  final GameState Function(GameState s, DateTime now) apply;

  double get payback => gain <= 0 ? double.infinity : cost / gain;
}

class Simulator {
  Simulator({this.tapIntervalSeconds = 2, this.moments = true});

  /// How often the player re-taps stations without a keeper.
  final double tapIntervalSeconds;

  /// Whether the player taps map moments, uses keeper skills and lights
  /// lanterns (the active player).
  final bool moments;

  /// Share of time a hand-worked station of [cycle] seconds is busy.
  double _eff(double cycle) => cycle / (cycle + tapIntervalSeconds / 2);

  /// Income per second as this player gets it: stations without a keeper
  /// only run while tapped.
  double effectiveIncome(GameState s) {
    final r = Pipeline.rates(s);
    final well = s.well.keeper
        ? r.well
        : r.well * _eff(Stations.wellCycleSeconds);
    var looms = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned) continue;
      final cycle = Economy.milestoneEffect(
        Balance.looms[i],
        math.max(1, s.looms[i].level),
      ).cycle;
      looms += s.looms[i].hasHelper ? r.looms[i] : r.looms[i] * _eff(cycle);
    }
    final post = s.post.keeper
        ? r.post
        : r.post * _eff(Pipeline.tripSeconds(s));
    // A soft minimum: the slowest station counts most, but a station
    // close behind it counts too, so the greedy player sees the value of
    // levelling two stations that are nearly tied.
    if (well <= 0 || looms <= 0 || post <= 0) return 0;
    const p = 6.0;
    final flow = math
        .pow(
          math.pow(well, -p) + math.pow(looms, -p) + math.pow(post, -p),
          -1 / p,
        )
        .toDouble();
    return flow *
        Economy.globalMultiplier(s, boosted: false) *
        Pipeline.valueFactor(s, 0);
  }

  /// Builds [b]; on a plot with a choice, the one marked "Suits you".
  static GameState _build(GameState g, BuildingDef b, DateTime now) =>
      GrowthRules.build(g, b, now, pick: GrowthRules.suits(g, b.id)?.id);

  /// Everything that can be bought now or saved for.
  List<SimOption> options(GameState s, DateTime now) {
    final base = effectiveIncome(s);
    final out = <SimOption>[];
    void add(
      String label,
      double? cost,
      GameState Function(GameState) after,
      GameState Function(GameState, DateTime) buy, {
      double bonus = 0,
    }) {
      if (cost == null || !cost.isFinite) return;
      final gain = effectiveIncome(after(s)) - base + bonus * base;
      if (gain <= base * 1e-9) return;
      out.add(SimOption(label, cost, gain, buy));
    }

    // Rich for a moment, to see what a purchase would do.
    GameState Function(GameState) then(
      GameState Function(GameState, DateTime) buy,
    ) =>
        (g) => buy(g.copyWith(dreamlight: Balance.valueCap), now);

    final free = GrowthRules.freeBuilders(s) > 0;
    if (free) {
      for (final b in GrowthRules.open(s)) {
        add(
          'build ${b.id}',
          GrowthRules.buildCost(s, b),
          (g) => GrowthRules.raise(g, b.id),
          (g, n) => _build(g, b, n),
          // Something new to see is worth more than its light.
          bonus: 0.25,
        );
      }
    }
    for (var i = 0; i < s.looms.length; i++) {
      final loom = s.looms[i];
      if (!loom.owned) continue;
      final id = Roster.loomId(i);
      if (loom.level < Balance.maxLevel &&
          GrowthRules.jobAt(s, id) == null &&
          (!Economy.lookNext(loom.level) || GrowthRules.canStartLook(s))) {
        // Several at once when they are as cheap as one: "Buy max".
        final many = math.max(
          1,
          math.min(
            Engine.levelsFor(
              s.copyWith(dreamlight: s.dreamlight * 0.1),
              i,
              BuyMode.max,
            ),
            10,
          ),
        );
        final mode = many >= 10 ? BuyMode.x10 : BuyMode.x1;
        add(
          'loom $i lvl ${loom.level + 1}',
          Engine.costFor(s, i, mode),
          (g) => mode == BuyMode.x1
              ? GrowthRules.withLevel(g, id)
              : g.withLoom(
                  i,
                  loom.copyWith(
                    level: loom.level + Engine.levelsFor(g, i, mode),
                  ),
                ),
          (g, n) => Engine.buyLevels(g, i, mode, n),
        );
      }
      if (!loom.hasHelper) {
        add(
          'helper $i',
          Economy.helperCostFor(s, i),
          then((g, n) => Engine.hireHelper(g, i, n)),
          (g, n) => Engine.hireHelper(g, i, n),
          bonus: 0.1,
        );
      }
    }
    for (final id in [StationId.well, StationId.post]) {
      if (GrowthRules.jobAt(s, id.name) != null ||
          (StationRules.lookNext(s, id) && !GrowthRules.canStartLook(s))) {
        continue;
      }
      final (many, sum) = StationRules.worth(s, id, s.dreamlight * 0.1);
      final ten = many >= 10;
      add(
        '${id.name} lvl ${s.station(id).level + 1}',
        ten ? sum : StationRules.levelCost(s, id),
        (g) {
          if (!ten) return GrowthRules.withLevel(g, id.name);
          var next = g;
          for (var i = 0; i < 10; i++) {
            next = StationRules.levelUp(next, id);
          }
          return next;
        },
        (g, n) => ten
            ? StationRules.buyLevels(g, id, n)
            : Engine.buyStationLevel(g, id, n),
      );
    }
    add(
      'carrier',
      StationRules.carrierCost(s),
      then(Engine.buyCarrier),
      Engine.buyCarrier,
    );
    add(
      'speed',
      StationRules.speedCost(s),
      then(Engine.buySpeed),
      Engine.buySpeed,
    );
    // When the well and the Post are tied, a level of one alone adds
    // nothing: a player levels whichever is slowest until the looms are.
    final flowUp = _flowUpgrade(s, now);
    if (flowUp != null) {
      add(
        'balance well and Post',
        flowUp.$1,
        flowUp.$2,
        (g, n) => flowUp.$2(g),
      );
    }
    for (final id in keeperStations) {
      if (!StationRules.keeperAvailable(s, id) || s.station(id).keeper) {
        continue;
      }
      add(
        'keeper ${id.name}',
        StationRules.keeperCost(s, id),
        then((g, n) => Engine.hireKeeper(g, id, n)),
        (g, n) => Engine.hireKeeper(g, id, n),
        // District keepers free the player's hands: count a share.
        bonus: flowStations.contains(id) ? 0.05 : 0.15,
      );
    }
    for (final m in Machine.values) {
      add(
        'machine ${m.name}',
        StationRules.machineCost(s, m),
        then((g, n) => Engine.buyMachine(g, m, n)),
        (g, n) => Engine.buyMachine(g, m, n),
        bonus: m == Machine.ribboner ? 0.05 : 0,
      );
    }
    for (final id in supportStations) {
      add(
        '${id.name} lvl ${s.station(id).level + 1}',
        StationRules.levelCost(s, id),
        then((g, n) => Engine.buyStationLevel(g, id, n)),
        (g, n) => Engine.buyStationLevel(g, id, n),
      );
    }
    for (final v in Venues.all) {
      if (s.venues.venue(v.id).level <= 0) continue;
      add(
        '${v.id} lvl ${s.venues.venue(v.id).level + 1}',
        VenueRules.cost(s, v),
        then((g, n) => VenueRules.build(g, v, n)),
        (g, n) => VenueRules.build(g, v, n),
      );
    }
    for (final def in Minigames.shipped) {
      if (!s.minigame(def.id).built) continue;
      add(
        '${def.id} better',
        MinigameRules.buildCost(s, def),
        (g) => g,
        (g, n) => Engine.buildMinigame(g, def.id, n),
        bonus: 0.05,
      );
    }
    for (final d in Landmarks.all) {
      if (free && LandmarkRules.ready(s, d)) {
        add(
          'merge ${d.id}',
          LandmarkRules.cost(s, d),
          (g) => g,
          (g, n) => LandmarkRules.merge(g, d, n),
          bonus: 0.5,
        );
      }
      // Ten at once when they are as cheap as one, as for the looms.
      final (n, sum) = LandmarkRules.worth(s, d, s.dreamlight * 0.1);
      add('land ${d.id} lvl', n >= 10 ? sum : LandmarkRules.levelCost(s, d), (
        g,
      ) {
        var next = g;
        for (var i = 0; i < (n >= 10 ? 10 : 1); i++) {
          next = LandmarkRules.raised(next, d);
        }
        return next;
      }, (g, _) => LandmarkRules.levels(g, d, most: n >= 10 ? 10 : 1));
    }
    if (!s.research.running) {
      for (final r in StationRules.researchAvailable(s)) {
        if (s.growth.level < r.level) continue;
        add(
          'research ${r.id}',
          r.cost,
          (g) => g,
          (g, n) => Engine.startResearch(g, r.id, n),
          // Research pays off later (it runs in real time).
          bonus: 0.2,
        );
      }
    }
    return out;
  }

  /// Levels the slowest of the well and the Post, a few times over, until
  /// the looms are the bottleneck: (total cost, the purchase).
  (double, GameState Function(GameState))? _flowUpgrade(
    GameState s,
    DateTime now,
  ) {
    var g = s.copyWith(dreamlight: Balance.valueCap);
    var cost = 0.0;
    var buys = 0;
    for (; buys < 4; buys++) {
      final slow = Pipeline.rates(g).bottleneck;
      if (slow == StationId.looms ||
          StationRules.lookNext(g, slow) ||
          GrowthRules.jobAt(g, slow.name) != null) {
        break;
      }
      final level = StationRules.levelCost(g, slow);
      final carrier = slow == StationId.post
          ? StationRules.carrierCost(g)
          : null;
      if (level == null && carrier == null) break;
      if (carrier != null && (level == null || carrier < level)) {
        cost += carrier;
        g = Engine.buyCarrier(g, now);
      } else {
        cost += level!;
        g = Engine.buyStationLevel(g, slow, now);
      }
    }
    if (buys < 2) return null;
    return (
      cost,
      (GameState st) {
        var x = st;
        for (var k = 0; k < buys; k++) {
          final slow = Pipeline.rates(x).bottleneck;
          if (slow == StationId.looms || StationRules.lookNext(x, slow)) break;
          final level = StationRules.levelCost(x, slow);
          final carrier = slow == StationId.post
              ? StationRules.carrierCost(x)
              : null;
          x = carrier != null && (level == null || carrier < level)
              ? Engine.buyCarrier(x, now)
              : Engine.buyStationLevel(x, slow, now);
        }
        return x;
      },
    );
  }

  /// The cheapest keeper or loom helper that is affordable, hired.
  GameState firstHire(GameState s, DateTime now) {
    final options = <(double, GameState Function())>[
      for (final id in keeperStations)
        if (StationRules.canHireKeeper(s, id))
          (
            StationRules.keeperCost(s, id)!,
            () => Engine.hireKeeper(s, id, now),
          ),
      for (var i = 0; i < s.looms.length; i++)
        if (Engine.canHire(s, i))
          (Economy.helperCostFor(s, i), () => Engine.hireHelper(s, i, now)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return options.isEmpty ? s : options.first.$2();
  }

  /// Keepers and loom helpers at work.
  static int automation(GameState s) =>
      s.looms.where((l) => l.hasHelper).length +
      keeperStations.where((id) => s.station(id).keeper).length;

  /// Hand cycles, a tap on the slowest building, lanterns and map moments.
  GameState tap(GameState s, DateTime now) {
    var g = Engine.tapWell(s, now);
    for (final l in g.growth.landmarks) {
      g = LandmarkRules.take(g, Landmarks.byId[l.id]!, now);
    }
    for (var i = 0; i < g.looms.length; i++) {
      g = Engine.tapLoom(g, i, now);
    }
    g = Engine.tapPost(g, now);
    if (Pipeline.worksOpen(g)) g = Engine.runLine(g, now);
    // Whoever taps nothing else still takes what is ready.
    g = story(g, now);
    if (!moments) return g;
    // Someone who watches no ads: no rushes, a tap where it helps and the
    // dream motes.
    g = TapRules.catchMote(g, now);
    final slow = Pipeline.rates(g).bottleneck;
    for (final id in TapRules.working(g)) {
      if (id.startsWith(slow == StationId.looms ? 'loom_' : slow.name)) {
        g = TapRules.tap(g, id, now);
      }
    }
    if (StationRules.lanterns(g) >= 1) {
      g = Engine.lightLantern(g, Pipeline.rates(g).bottleneck, now);
    }
    if (Pipeline.marketOpen(g) && !g.station(StationId.market).keeper) {
      g = Engine.setFeatured(
        g,
        Pipeline.bestKind(g, now.millisecondsSinceEpoch),
      );
    }
    // The minigames, at a silver average, whenever a play is in.
    for (final def in Minigames.shipped) {
      if (MinigameRules.canStart(g, def.id, now)) {
        g = MinigameRules.simulatePlay(g, def.id, now);
      }
    }
    for (final m in Engine.moments(g, now)) {
      if (m.kind == MomentKind.merchant && m.price > g.dreamlight * 0.2) {
        g = Engine.dismissMoment(g, m.seq, now);
      } else {
        g = Engine.tapMoment(g, m.seq, now);
      }
    }
    return g;
  }

  /// Buys what the mission asks for, once it costs under a minute's light:
  /// the hand on the map points at it.
  GameState _mission(GameState s, GoalDef d, DateTime now) {
    final cost = GoalRules.cost(s);
    if (cost == null ||
        cost > s.dreamlight ||
        cost > effectiveIncome(s) * 60 + 200) {
      return s;
    }
    if (GoalRules.building(s, d) case final b?) {
      return _build(s, b, now);
    }
    return switch (d.kind) {
      GoalKind.loom => Engine.buyLevels(s, d.index, BuyMode.x1, now),
      GoalKind.helper => Engine.hireHelper(s, d.index, now),
      GoalKind.keeper => Engine.hireKeeper(s, d.station!, now),
      GoalKind.station => Engine.buyStationLevel(s, d.station!, now),
      GoalKind.venue => VenueRules.build(s, Venues.byId[d.id]!, now),
      GoalKind.machine => Engine.buyMachine(
        s,
        StationRules.nextMachine(s)!,
        now,
      ),
      _ => s,
    };
  }

  /// The mission chain and the theater (1.8): takes every reward and
  /// keeps the best show on.
  GameState story(GameState s, DateTime now) {
    var g = s;
    // One little star a round.
    for (var i = 0; i < Venues.dropSlots; i++) {
      if (!VenueRules.drop(g, i, now)) continue;
      g = VenueRules.catchDrop(g, i, now);
      break;
    }
    for (var i = 0; i < 5; i++) {
      final goal = GoalRules.current(g);
      if (goal == null) break;
      if (goal.def.kind == GoalKind.cheer && !goal.done) {
        for (final id in TapRules.working(g)) {
          g = TapRules.tap(g, id, now);
        }
      }
      // A small one may show meanwhile; money goes to the mission.
      final main = GoalRules.mission(g);
      if (main != null && !main.done) g = _mission(g, main.def, now);
      final next = GoalRules.claim(g, now);
      if (identical(next, g)) break;
      g = next;
    }
    for (final plot in Venues.all) {
      if (g.venues.venue(plot.id).level <= 0) continue;
      final d = VenueRules.face(g, plot);
      g = VenueRules.collect(g, d, now);
      final level = g.venues.venue(d.id).level;
      g = VenueRules.start(
        g,
        d,
        d.shows.lastIndexWhere((x) => x.level <= level),
        now,
      );
    }
    return g;
  }

  /// Buys what pays back soonest, counting the wait for it: the best one
  /// is saved for, and only small change goes elsewhere meanwhile. Tells
  /// [bought] about each purchase.
  GameState buyBest(
    GameState s,
    DateTime now, {
    void Function(String label)? bought,
  }) {
    // The dot on Build: today's decoration, and the Wednesday market.
    if (DecorRules.ready(s, now) case final b?) s = DecorRules.add(s, b, now);
    for (final d in MarketRules.stalls(s, now)) {
      s = MarketRules.buy(s, d, now);
    }
    for (var guard = 0; guard < 400; guard++) {
      final income = math.max(1e-9, effectiveIncome(s));
      double score(SimOption o) =>
          o.payback + math.max(0, o.cost - s.dreamlight) / income;
      final all = options(s, now);
      if (all.isEmpty) break;
      all.sort((a, b) => score(a).compareTo(score(b)));
      final best = all.first;
      final spare = best.cost > s.dreamlight;
      var any = false;
      for (final o in all) {
        final limit = spare
            // Saving up: only what hardly delays it.
            ? best.cost * 0.05
            : identical(o, best)
            ? s.dreamlight
            : s.dreamlight * 0.03;
        if (o.cost > limit || o.cost > s.dreamlight) continue;
        final next = o.apply(s, now);
        if (identical(next, s)) continue;
        s = next;
        any = true;
        bought?.call(o.label);
      }
      if (!any) break;
    }
    return s;
  }
}
