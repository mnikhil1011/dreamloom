// 1.9 played by random taps: "+N% for the town" on a landmark's sheet ran
// off a small phone with the largest text.
import 'package:dreamloom/config/landmarks.dart';
import 'package:dreamloom/ui/build/landmark_sheet.dart';
import 'package:dreamloom/ui/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  testWidgets('what a merge brings fits a small phone with big text', (
    tester,
  ) async {
    final g = quietGame();
    final h = AppHarness(
      save: g.copyWith(growth: g.growth.copyWith(town: 38.0)),
    );
    await h.pump(tester, width: 320, height: 570, textScale: 2);
    LandmarkSheet.open(
      tester.element(find.byType(HomeScreen)),
      Landmarks.all.first,
    );
    await h.settle(tester, frames: 16);
    final brings = find.byKey(const Key('landmark-brings'));
    await tester.scrollUntilVisible(
      brings,
      80,
      scrollable: find
          .descendant(
            of: find.byType(LandmarkSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(brings, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
