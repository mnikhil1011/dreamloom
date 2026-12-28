// 1.9.1: the row of the three steps pushed the bars down, and "this way"
// arrows lay between Gifts and Pass, or under the mission on a phone with a
// notch.
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

void main() {
  for (final (size, notch) in [
    (const Size(320, 640), 0.0),
    (const Size(360, 740), 0.0),
    (const Size(360, 800), 40.0),
  ]) {
    testWidgets('no arrow lies on a bar or a button at $size, notch $notch', (
      tester,
    ) async {
      var g = playedFor(const Duration(minutes: 60));
      for (final b in Roster.all.where((b) => b.level < 40)) {
        g = GrowthRules.raise(g, b.id);
      }
      final h = AppHarness(save: g);
      tester.view.padding = FakeViewPadding(top: notch * 3);
      tester.view.viewPadding = FakeViewPadding(top: notch * 3);
      await h.pump(tester, width: size.width, height: size.height);
      final camera = h.world.widget.home.camera;
      final taken = [
        for (final key in ['goal-card', 'open-free', 'open-pass'])
          tester.getRect(find.byKey(Key(key)).last),
      ];
      var seen = 0;
      for (var i = 0; i < 24; i++) {
        for (var n = 0; n < 4; n++) {
          final arrow = find.byKey(Key('edge-arrow-$n'));
          if (arrow.evaluate().isEmpty) continue;
          seen++;
          // As big as it is drawn.
          final r = Rect.fromCenter(
            center: tester.getCenter(arrow),
            width: 30,
            height: 30,
          );
          for (final t in taken) {
            expect(r.overlaps(t), isFalse, reason: '$r on $t');
          }
        }
        camera.panBy(Offset(i < 12 ? -70 : 60, i.isEven ? -80 : 30));
        await tester.pump();
      }
      expect(seen, greaterThan(0));
    });
  }
}
