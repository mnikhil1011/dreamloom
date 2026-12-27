import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/widgets.dart';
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

  test('without its mission the Postmaster comes with his Town Level', () {
    final n = mission(StationId.post);
    final level = Unlocks.byId['postmaster']!.level;
    GameState low(int goal) {
      final g = at(goal, 200);
      return g.copyWith(
        growth: g.growth.copyWith(town: level - 0.5),
        unlocked: {...g.unlocked}..remove('postmaster'),
      );
    }

    expect(UnlockRules.isOpen(low(n - 1), 'postmaster'), isFalse);
    expect(UnlockRules.isOpen(low(n), 'postmaster'), isTrue);
  });

  testWidgets('the well\'s card has its Hire button', (tester) async {
    final h = AppHarness(asIs: true, save: at(mission(StationId.well), 60));
    await h.pump(tester);
    await h.settle(tester);
    await h.openCard(tester, 'well');
    await h.tap(tester, 'card-hire');
    expect(h.game.well.keeper, isTrue);
  });

  for (final place in ['well', 'loom_1']) {
    testWidgets('$place: hiring works while builders make its new look', (
      tester,
    ) async {
      // The mission can come up in the middle of the work, which takes
      // hours later on; the card showed nothing but the timer.
      final start = at(0, 1e9);
      final g = start
          .withLoom(1, const LoomState(level: 9))
          .copyWith(
            unlocked: {...start.unlocked, 'loom_helper', 'well_keeper'},
            growth: start.growth.copyWith(town: 12),
          );
      final h = AppHarness(
        asIs: true,
        save: GrowthRules.startJob(g, place, BuildKind.look, 600, appStart),
      );
      await h.pump(tester);
      await h.settle(tester);
      await h.openCard(tester, place);
      expect(find.byKey(const Key('job-left')), findsOneWidget);
      // Nothing that can't be bought now, and no More that shows no more.
      expect(find.byKey(const Key('card-up-x1')), findsNothing);
      expect(find.byKey(const Key('card-more')), findsNothing);
      await h.tap(tester, 'card-hire');
      expect(
        place == 'well' ? h.game.well.keeper : h.game.looms[1].hasHelper,
        isTrue,
      );
      expect(GrowthRules.jobAt(h.game, place), isNotNull);
    });
  }
}
