import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/upgrade_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// 2.0: gems paid to finish an upgrade must buy that upgrade.
void main() {
  testWidgets('what the gems were for is bought', (tester) async {
    var g = quietGame();
    // A loom without a helper whose next level costs a bit more than one.
    var loom = -1;
    for (var i = 0; i < 4 && loom < 0; i++) {
      for (var l = 1; l < 90; l++) {
        final s = g.withLoom(i, LoomState(level: l));
        final up = Engine.costFor(s, i, BuyMode.x1);
        final hire = Economy.helperCostFor(s, i);
        if (up > hire * 1.02 && !Economy.lookNext(l)) {
          loom = i;
          g = s.copyWith(dreamlight: hire * 0.99, stars: 5000);
          break;
        }
      }
    }
    expect(loom, greaterThanOrEqualTo(0));
    final h = AppHarness(save: g);
    await h.pump(tester);
    final offer = ChipOffer.of(h.game, StationRef.loom(loom), appStart);
    expect(offer!.hires, isFalse);
    final chip = find.byKey(Key('chip-buy-loom_$loom'));
    h.world.home.focusOn('loom_$loom');
    await tester.pump();
    await tester.tap(chip);
    await h.settle(tester);
    await h.tap(tester, 'short-gems');
    await h.settle(tester);
    expect(h.game.stars, lessThan(5000));
    expect(h.game.looms[loom].level, 20);
  });
}
