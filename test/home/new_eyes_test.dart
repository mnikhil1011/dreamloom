// The first fifteen minutes as pictures: what a brand-new player sees.
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/first_minutes.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

void main() {
  testWidgets('new eyes', (tester) async {
    await tester.runAsync(loadFonts);
    final bank = testBank(decodeScale: 0.5);
    final rich = playedFor(const Duration(minutes: 25));
    await preloadTown(tester, bank, rich);
    final h = AppHarness(sprites: () => bank);
    await preloadTown(
      tester,
      bank,
      GameState.initial(appStart.millisecondsSinceEpoch),
    );
    await h.pump(tester, width: 360, height: 800);
    await settleReal(tester, ms: 400);
    var n = 0;
    await playFirstMinutes(
      tester,
      h,
      minutes: 15,
      onRound: (t) async {
        const at = [
          2,
          8,
          16,
          30,
          50,
          80,
          120,
          170,
          240,
          330,
          450,
          600,
          780,
          890,
        ];
        if (n < at.length &&
            t >= at[n] &&
            find.byType(WorldHome).evaluate().isNotEmpty) {
          await settleReal(tester, ms: 150);
          // The town's clock stands still in tests: walk everyone on.
          for (var k = 0; k < 28; k++) {
            h.world.town.scene.update(0.1);
          }
          final cam = h.world.widget.home.camera;
          cam.flyTo(cam.home, zoom: 1, duration: Duration.zero);
          cam.advance(1);
          await tester.pump();
          await capture(tester, const Key('screen'), 'eyes_${at[n]}');
          n++;
        }
      },
    );
  }, timeout: const Timeout(Duration(minutes: 8)));
}
