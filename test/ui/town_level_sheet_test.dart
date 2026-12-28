// 1.9 played by random taps: the line with what the
// next level brings ran off a small phone with the largest text.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  for (final level in [8.0, 14.0, 38.0]) {
    testWidgets('what level ${level.round() + 1} brings fits a small phone '
        'with big text', (tester) async {
      final g = quietGame();
      final h = AppHarness(
        save: g.copyWith(growth: g.growth.copyWith(town: level)),
      );
      await h.pump(tester, width: 320, height: 570, textScale: 2);
      await h.tap(tester, 'town-level');
      await h.settle(tester, frames: 12);
      expect(tester.takeException(), isNull);
      final brings = tester.getRect(find.byKey(const Key('town-level-brings')));
      expect(brings.left, greaterThanOrEqualTo(0));
      expect(brings.right, lessThanOrEqualTo(320));
    });
  }
}
