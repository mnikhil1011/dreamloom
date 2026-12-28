// 1.9 played by random taps: a building's card opened from the Upgrades tab
// ran off the bottom of its sheet once "More" was tapped, with no way to
// scroll to the rest.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  for (final (w, t, scale) in const [
    (360.0, 640.0, 1.3),
    (320.0, 570.0, 2.0),
  ]) {
    testWidgets('the whole card can be reached at $w x $t, text $scale', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame(dreamlight: 1e6));
      await h.pump(tester, width: w, height: t, textScale: scale);
      await h.openTab(tester, 'Upgrades');
      await tester.scrollUntilVisible(
        find.byKey(const Key('station-row-loom_0')),
        80,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('upgrades-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await h.settle(tester);
      await h.tap(tester, 'station-row-loom_0');
      await h.settle(tester, frames: 12);
      final more = find.byKey(const Key('card-more'));
      await tester.ensureVisible(more);
      await h.settle(tester);
      await tester.tap(more);
      await h.settle(tester, frames: 12);
      expect(tester.takeException(), isNull);
      expect(find.text('Less'), findsOneWidget);
      await tester.ensureVisible(more);
      await h.settle(tester);
      expect(more.hitTestable(), findsOneWidget);
    });
  }
}
