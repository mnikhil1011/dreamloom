import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// 2.0: while the light is kept for the first helper, the grey Upgrade button
/// must not buy when it is held.
void main() {
  testWidgets('the grey Upgrade buys nothing, held or not', (tester) async {
    final g = quietGame().copyWith(
      tutorialStep: GameState.tutorialHire,
      dreamlight: 30,
      looms: [
        const LoomState(level: 3),
        for (var i = 1; i < Balance.looms.length; i++) const LoomState(),
      ],
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    await h.openCard(tester, 'loom_0');
    expect(find.byKey(const Key('card-saving')), findsOneWidget);
    final f = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('card-what'))),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await f.up();
    await tester.pump();
    expect(h.game.looms[0].level, 3);
    expect(h.game.dreamlight, greaterThanOrEqualTo(30));
  });
}
