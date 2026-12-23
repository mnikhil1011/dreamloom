import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA finding 45: on a short screen the "off this way" arrows also pointed
/// at buildings that were in view.
void main() {
  for (final size in [const Size(320, 570), const Size(360, 800)]) {
    testWidgets('no arrow points at a building in view at $size', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester, width: size.width, height: size.height);
      final home = h.world.widget.home;
      void check() {
        for (final (_, world, _) in EdgeArrows.arrows(
          h.world.town,
          home,
          size,
          EdgeArrows.clear,
        )) {
          final p = home.camera.toScreen(world);
          final inView =
              p.dx > 0 &&
              p.dx < size.width &&
              p.dy > 130 &&
              p.dy < size.height - 110;
          expect(inView, isFalse, reason: '$p');
        }
      }

      check();
      for (var i = 0; i < 8; i++) {
        home.camera.panBy(const Offset(-60, -45));
        await tester.pump();
        check();
      }
    });
  }
}
