import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/upgrade_chip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

/// 2.0: the town's price tag and "Best next" in the Upgrades tab name the
/// same thing to buy.
void main() {
  test('a helper to hire is the best next in both places', () {
    var g = playedFor(const Duration(minutes: 13));
    g = g.withLoom(3, const LoomState(level: 1));
    g = g.copyWith(
      dreamlight: Economy.helperCostFor(g, 3) * 2,
      venues: g.venues.copyWith(
        goal: Goals.chain.indexWhere(
          (d) => d.kind == GoalKind.helper && d.index == 3,
        ),
        small: -1,
      ),
    );
    expect(GoalRules.bestBuy(g, appStart), 'loom_3');
    final tag = ChipOffer.of(g, const StationRef.loom(3), appStart)!;
    expect(tag.hires, isTrue);
    final best = Upgrades.best(g, appStart).first;
    expect(best.building, 'loom_3');
    expect(best.kind, UpKind.hire);
    expect(best.cost, tag.cost);
  });
}
