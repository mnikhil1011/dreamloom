import 'package:dreamloom/ui/world/frame_budget.dart';
import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_painter.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../world/world_test_utils.dart';

/// The 1.3 world UI at phone size (1080×2400 at 3×). Writes
/// docs/screens13/*.png with CAPTURE_SCREENSHOTS=1.
void main() {
  setUpAll(loadFonts);

  testWidgets('world demo: Lantern Square with the Loomworks under mist', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bank = testBank();
    addTearDown(bank.dispose);
    final scene = lanternSquareDemo();
    // Step the walkers so they are mid-stride.
    scene.update(2.3);
    await preloadScene(tester, bank, scene);
    final camera = WorldCamera(centre: const WorldPoint(1.7, 1.1), zoom: 1.15);
    final stats = WorldPaintStats();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: const Key('shot'),
          child: WorldView(
            scene: scene,
            bank: bank,
            camera: camera,
            frozenTime: 2.3,
            stats: stats,
            budget: FrameBudget(),
          ),
        ),
      ),
    );
    await settleReal(tester);
    final size = await capture(tester, const Key('shot'), 'world_demo');
    expect(size, const Size(1080, 2400));
    expect(stats.sprites, greaterThan(25));
  });
}
