import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/landmarks.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'engine.dart';

/// What an upgrade of a building is.
enum UpKind { level, hire, train, carrier, slippers, machine, study }

/// What the numbers of an upgrade count.
enum UpUnit {
  /// Moonlight or dreams a second.
  rate,

  /// Dreamlight a second, the whole town.
  light,

  /// How many times over.
  times,

  /// Nothing to count: words do.
  none,
}

/// One thing to buy at a building (1.9).
class Upgrade {
  const Upgrade({
    required this.building,
    required this.kind,
    required this.cost,
    this.after,
    this.machine,
    this.study,
    this.unit = UpUnit.none,
    this.before = 0,
    this.then = 0,
    this.busy = false,
  });

  /// Map id ('loom_3', 'well', 'venue_inn').
  final String building;
  final UpKind kind;

  /// Null once there is nothing more to buy.
  final double? cost;

  /// The town with it, taken for free, to look ahead.
  final GameState? after;
  final Machine? machine;
  final String? study;

  /// What it counts, now and with it.
  final UpUnit unit;
  final double before;
  final double then;

  /// Needs a builder (or a free desk), and there is none.
  final bool busy;

  bool ready(GameState s) => cost != null && cost! <= s.dreamlight && !busy;
}

/// Everything there is to better, building by building, for the Upgrades
/// menu.
abstract final class Upgrades {
  /// The buildings with something to better that stand, in town order: the
  /// flow first, then as they opened.
  static List<String> buildings(GameState s, BuildGroup tab) => [
    if (tab == BuildGroup.gather) StationId.well.name,
    if (tab == BuildGroup.deliver && Pipeline.postOpen(s)) StationId.post.name,
    for (final d in Landmarks.all)
      if (d.tab == tab &&
          LandmarkRules.stands(s, d.id) &&
          !LandmarkRules.gone(s, d.id))
        Landmarks.mapId(d.id),
    for (final b in Roster.all)
      if (b.tab == tab && GrowthRules.isBuilt(s, b.id) && _betters(b.id)) b.id,
  ];

  static bool _betters(String id) =>
      Roster.loomOf(id) >= 0 ||
      Roster.venueOf(id) != null ||
      switch (Roster.stationOf(id)) {
        null || StationId.gate => false,
        _ => true,
      };

  static BuildGroup tabOf(String id) => id == StationId.well.name
      ? BuildGroup.gather
      : id == StationId.post.name
      ? BuildGroup.deliver
      : Landmarks.of(id)?.tab ?? Roster.byId[id]?.tab ?? BuildGroup.weave;

  static GameState _rich(GameState s, double cost) =>
      s.copyWith(dreamlight: math.max(s.dreamlight, cost * 2));

  static double _income(GameState s, DateTime now) =>
      Engine.stationRates(s, now).income;

  /// What can be bought at building [id], its levels first.
  static List<Upgrade> of(GameState s, String id, DateTime now) {
    final out = <Upgrade>[];
    void add(
      UpKind kind,
      double? cost,
      GameState Function(GameState rich)? take, {
      UpUnit unit = UpUnit.light,
      double Function(GameState g)? count,
      Machine? machine,
      bool busy = false,
    }) {
      final after = cost == null || take == null
          ? null
          : take(_rich(s, cost)).copyWith(dreamlight: s.dreamlight);
      final of = count ?? (g) => _income(g, now);
      out.add(
        Upgrade(
          building: id,
          kind: kind,
          cost: cost,
          after: after,
          machine: machine,
          unit: unit,
          before: unit == UpUnit.none ? 0 : of(s),
          then: unit == UpUnit.none || after == null ? 0 : of(after),
          busy: busy,
        ),
      );
    }

    if (Landmarks.of(id) case final d?) {
      add(
        UpKind.level,
        LandmarkRules.levelCost(s, d),
        (g) => LandmarkRules.raised(g, d),
      );
      return out;
    }
    if (Roster.venueOf(id) case final VenueDef v) {
      add(
        UpKind.level,
        VenueRules.cost(s, v),
        (g) => GrowthRules.withVenueLevel(g, v.id),
      );
      return out;
    }
    final loom = Roster.loomOf(id);
    if (loom >= 0) {
      if (loom >= s.looms.length || !s.looms[loom].owned) return out;
      final l = s.looms[loom];
      add(
        UpKind.level,
        l.level >= Balance.maxLevel
            ? null
            : Engine.costFor(s, loom, BuyMode.x1),
        (g) => GrowthRules.withLevel(g, id),
        unit: UpUnit.rate,
        count: (g) => StepUps.makes(g, StationId.looms, loom, now),
        busy:
            GrowthRules.jobAt(s, id) != null ||
            Economy.lookNext(l.level) && !GrowthRules.canStartLook(s),
      );
      if (!l.hasHelper) {
        add(
          UpKind.hire,
          Economy.helperCostFor(s, loom),
          null,
          unit: UpUnit.none,
          busy: !UnlockRules.isOpen(s, 'loom_helper'),
        );
      }
      return out;
    }
    final st = Roster.stationOf(id);
    if (st == null) return out;
    if (st == StationId.works) {
      for (final m in Machine.values) {
        add(
          UpKind.machine,
          StationRules.machineCost(s, m),
          (g) => StationRules.buyMachine(g, m, now),
          unit: m == Machine.ribboner ? UpUnit.none : UpUnit.times,
          count: m == Machine.polisher ? Pipeline.polish : Pipeline.bottle,
          machine: m,
        );
      }
    } else {
      final flow = st == StationId.well || st == StationId.post;
      add(
        UpKind.level,
        StationRules.levelCost(s, st),
        (g) =>
            flow ? GrowthRules.withLevel(g, id) : StationRules.levelUp(g, st),
        unit: flow ? UpUnit.rate : UpUnit.light,
        count: flow ? (g) => StepUps.makes(g, st, 0, now) : null,
        busy:
            GrowthRules.jobAt(s, id) != null ||
            StationRules.lookNext(s, st) && !GrowthRules.canStartLook(s),
      );
      if (st == StationId.post) {
        add(
          UpKind.carrier,
          StationRules.carrierCost(s),
          (g) => StationRules.buyCarrier(g, now),
          unit: UpUnit.rate,
          count: (g) => StepUps.makes(g, st, 0, now),
        );
        add(
          UpKind.slippers,
          StationRules.speedCost(s),
          (g) => StationRules.buySpeed(g, now),
          unit: UpUnit.rate,
          count: (g) => StepUps.makes(g, st, 0, now),
        );
      }
    }
    if (s.station(st).keeper) {
      add(
        UpKind.train,
        StationRules.trainCost(s, st),
        (g) => StationRules.trainKeeper(g, st, now),
        unit: flowStations.contains(st) ? UpUnit.rate : UpUnit.none,
        count: (g) => StepUps.makes(g, st, 0, now),
      );
    } else if (StationRules.keeperCost(s, st) != null &&
        StationRules.keeperAvailable(s, st)) {
      add(UpKind.hire, StationRules.keeperCost(s, st), null, unit: UpUnit.none);
    }
    if (st == StationId.library) {
      for (final r in StationRules.researchAvailable(s).take(3)) {
        out.add(
          Upgrade(
            building: id,
            kind: UpKind.study,
            cost: r.cost,
            study: r.id,
            busy: s.research.running,
          ),
        );
      }
    }
    return out;
  }

  /// The best three things to buy now: the one the hand points at, someone
  /// to hire, then what adds most light for its price. What can't be paid
  /// yet comes only when nothing else is left.
  static List<Upgrade> best(GameState s, DateTime now, {int most = 3}) {
    final hand = GoalRules.bestBuy(s, now);
    final base = _income(TapRules.still(s), now);
    final list = <(double, Upgrade)>[];
    for (final tab in BuildGroup.values) {
      for (final id in buildings(s, tab)) {
        for (final u in of(s, id, now)) {
          if (u.cost == null || u.busy || u.kind == UpKind.study) continue;
          final gain = u.kind == UpKind.hire || u.after == null
              ? 0.0
              : math.max(0.0, _income(TapRules.still(u.after!), now) - base);
          var worth = gain / math.max(u.cost!, 1e-9) * math.max(base, 1);
          if (u.kind == UpKind.hire) worth = 1e6;
          // There someone to hire comes first, as on the town's price tag.
          if (id == hand) worth += u.kind == UpKind.hire ? 2e7 : 1e7;
          if (!u.ready(s)) worth *= 1e-12;
          if (worth > 0) list.add((worth, u));
        }
      }
    }
    list.sort((a, b) => b.$1.compareTo(a.$1));
    // One for each building: three places to go, not one three times.
    final seen = <String>{};
    return [
      for (final (_, u) in list)
        if (seen.length < most && seen.add(u.building)) u,
    ];
  }
}
