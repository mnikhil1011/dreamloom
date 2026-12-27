import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// A mission that says "Hire a Well-keeper" and a hand on the well with
/// "Hire!" need a Hire button behind them, however little was earned before.
void main() {
  /// A new player at mission [n] with [light] in hand, all ever earned.
  GameState at(int n, double light) {
    final start = quietGame();
    final g = start.copyWith(
      dreamlight: light,
      totalEarned: light,
      venues: start.venues.copyWith(goal: n),
    );
    return UnlockRules.update(g);
  }

  int mission(StationId id) => Goals.chain.indexWhere(
    (d) => d.kind == GoalKind.keeper && d.station == id,
  );

  for (final id in [StationId.well, StationId.post]) {
    test('the mission to hire at ${id.name} can be done at once', () {
      final n = mission(id);
      final cost = StationRules.keeperCost(at(n, 0), id)!;
      final g = at(n, cost + 1);
      expect(GoalRules.current(g)!.number, n);
      expect(StationRules.canHireKeeper(g, id), isTrue);
      expect(
        StationRules.hireKeeper(g, id, appStart).station(id).keeper,
        isTrue,
      );
    });
  }

  test('before that mission the amount still counts', () {
    final g = at(mission(StationId.well) - 1, 60);
    expect(StationRules.keeperAvailable(g, StationId.well), isFalse);
    expect(StationRules.keeperAvailable(at(0, 200), StationId.well), isTrue);
  });

  testWidgets('the well\'s card has its Hire button', (tester) async {
    final h = AppHarness(asIs: true, save: at(mission(StationId.well), 60));
    await h.pump(tester);
    await h.settle(tester);
    await h.openCard(tester, 'well');
    await h.tap(tester, 'card-hire');
    expect(h.game.well.keeper, isTrue);
  });
}
