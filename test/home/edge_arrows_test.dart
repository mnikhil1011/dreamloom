import 'dart:math' show max;

import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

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

  testWidgets('a late town shows an arrow a side, none over another', (
    tester,
  ) async {
    const size = Size(360, 800);
    var g = playedFor(const Duration(minutes: 60));
    for (final b in Roster.all.where((b) => b.level < 40)) {
      g = GrowthRules.raise(g, b.id);
    }
    final h = AppHarness(save: g);
    await h.pump(tester, width: size.width, height: size.height);
    final home = h.world.widget.home;
    var most = 0;
    for (var i = 0; i < 24; i++) {
      final all = EdgeArrows.arrows(h.world.town, home, size, EdgeArrows.clear);
      most = max(most, all.length);
      expect(all.length, lessThanOrEqualTo(4));
      for (final a in all) {
        for (final b in all) {
          if (a == b) continue;
          expect((a.$1 - b.$1).distance, greaterThanOrEqualTo(48));
        }
      }
      home.camera.panBy(Offset(i < 12 ? -70 : 60, i.isEven ? -80 : 30));
      await tester.pump();
    }
    expect(most, greaterThan(0));
  });
}
