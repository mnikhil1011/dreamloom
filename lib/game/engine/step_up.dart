import 'dart:math' as math;

import '../../config/goals.dart';
import '../../config/stations.dart';
import '../model/game_state.dart';
import 'economy.dart';
import 'engine.dart';

/// What the next step at a building is.
enum StepKind { level, train, carrier, slippers, boost, polisher, bottler }

/// One step up at a building of the flow (1.8): everything that makes it
/// faster sits behind one Upgrade button, and this says which part comes
/// next, for how much, and what the building makes before and after.
class StepUp {
  const StepUp({
    required this.station,
    required this.loom,
    required this.kind,
    required this.cost,
    required this.before,
    required this.after,
    required this.next,
  });

  final StationId station;
  final int loom;
  final StepKind kind;
  final double cost;

  /// What it makes a second: moonlight, dreams or dreams delivered.
  final double before;
  final double after;

  /// The town with the step taken for free, to look ahead.
  final GameState next;

  double get worth => cost <= 0 ? double.infinity : (after - before) / cost;
}

abstract final class StepUps {
  /// What [id] (loom [loom]) can make a second.
  static double makes(GameState s, StationId id, int loom, DateTime now) {
    final r = Engine.stationRates(s, now);
    return switch (id) {
      StationId.well => r.well,
      StationId.post => r.post,
      // Not a rate: how many times over the Loomworks pays each dream.
      StationId.works => Pipeline.polish(s) * Pipeline.bottle(s),
      _ => loom < r.looms.length ? r.looms[loom] : 0,
    };
  }

  /// Whether the mission wants more levels of [id] (loom [loom]).
  static bool _missionLevels(GameState s, StationId id, int loom) {
    final goal = GoalRules.current(s);
    if (goal == null || goal.done) return false;
    return id == StationId.looms
        ? goal.def.kind == GoalKind.loom && goal.def.index == loom
        : goal.def.kind == GoalKind.station && goal.def.station == id;
  }

  /// The step that adds most for its price; null when all is bought or the
  /// place isn't built. While the mission counts this building's levels the
  /// next step is a level: the one button always moves the mission.
  static StepUp? next(GameState s, StationId id, DateTime now, {int loom = 0}) {
    final looms = id == StationId.looms;
    if (looms && !s.looms[loom].owned) return null;
    if (id == StationId.post && !Pipeline.postOpen(s)) return null;
    if (id == StationId.works && !Pipeline.worksOpen(s)) return null;
    final before = makes(s, id, loom, now);
    StepUp? best;
    void look(
      StepKind kind,
      double? cost,
      GameState Function(GameState rich) take,
    ) {
      if (cost == null) return;
      // As if it cost nothing the player has to save for.
      final after = take(
        s.copyWith(dreamlight: math.max(s.dreamlight, cost * 2)),
      );
      final step = StepUp(
        station: id,
        loom: loom,
        kind: kind,
        cost: cost,
        before: before,
        after: makes(after, id, loom, now),
        next: after.copyWith(dreamlight: s.dreamlight),
      );
      if (best == null || step.worth > best!.worth * 1.0001) best = step;
    }

    if (looms) {
      look(
        StepKind.level,
        Engine.costFor(s, loom, BuyMode.x1),
        (g) => Engine.buyLevels(g, loom, BuyMode.x1, now),
      );
      if (_missionLevels(s, id, loom)) return best;
      look(
        StepKind.boost,
        Engine.loomUpgradeCost(s, loom),
        (g) => Engine.buyLoomUpgrade(g, loom, now),
      );
      return best;
    }
    if (id == StationId.works) {
      final m = StationRules.nextMachine(s);
      if (m == null) return null;
      look(
        m == Machine.polisher ? StepKind.polisher : StepKind.bottler,
        StationRules.machineCost(s, m),
        (g) => StationRules.buyMachine(g, m, now),
      );
      return best;
    }
    look(
      StepKind.level,
      StationRules.levelCost(s, id),
      (g) => StationRules.buyLevel(g, id, now),
    );
    if (best != null && _missionLevels(s, id, loom)) return best;
    look(
      StepKind.train,
      StationRules.trainCost(s, id),
      (g) => StationRules.trainKeeper(g, id, now),
    );
    if (id == StationId.post) {
      look(
        StepKind.carrier,
        StationRules.carrierCost(s),
        (g) => StationRules.buyCarrier(g, now),
      );
      look(
        StepKind.slippers,
        StationRules.speedCost(s),
        (g) => StationRules.buySpeed(g, now),
      );
    }
    return best;
  }

  /// What [step] adds to the town's dreamlight a second.
  static double income(GameState s, StepUp step, DateTime now) => math.max(
    0,
    Engine.stationRates(step.next, now).income -
        Engine.stationRates(s, now).income,
  );

  /// The share of the way from the last doubling to the next, and the
  /// level that brings it (null once all are reached).
  static (double, int?) star(GameState s, StationId id, {int loom = 0}) {
    if (id == StationId.works) return (1, null);
    final looms = id == StationId.looms;
    final level = looms ? s.looms[loom].level : StationRules.level(s, id);
    final marks = looms ? null : Tiers.levels;
    final next = looms ? Economy.nextMilestone(level) : Tiers.nextLevel(level);
    if (next == null) return (1, null);
    final last = looms
        ? Economy.previousMilestone(level)
        : marks!.lastWhere((l) => l <= level, orElse: () => 0);
    return (((level - last) / (next - last)).clamp(0.0, 1.0), next);
  }
}
