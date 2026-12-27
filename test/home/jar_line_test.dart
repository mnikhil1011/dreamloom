import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// 1.8: what the full night jar says is read whole on a small phone with
/// large text, and a jar filled to the brim says "Full!".
void main() {
  Future<void> back(
    WidgetTester tester,
    Duration away, {
    double w = 360,
    double h = 780,
    double text = 1,
  }) async {
    await tester.runAsync(loadFonts);
    final app = AppHarness(save: playedFor(const Duration(hours: 3)));
    app.clock.advance(away);
    await app.pump(tester, width: w, height: h, textScale: text);
    app.c.dismissChest();
    await app.settle(tester, frames: 30);
    await tester.pump(const Duration(seconds: 2));
  }

  final line = find.byKey(const Key('welcome-cap-text'));

  for (final text in [1.0, 1.5]) {
    testWidgets('a full jar on a small phone, text $text', (tester) async {
      await back(tester, const Duration(hours: 20), w: 320, h: 568, text: text);
      final view = tester.getRect(
        find.ancestor(of: line, matching: find.byType(SingleChildScrollView)),
      );
      final said = tester.getRect(line);
      expect(said.bottom, lessThanOrEqualTo(view.bottom + 0.5));
      expect(said.right, lessThanOrEqualTo(view.right + 0.5));
    });
  }

  testWidgets('8 hours to the second is a full jar', (tester) async {
    await back(tester, const Duration(hours: 8));
    expect(find.byKey(const Key('welcome-cap')), findsOneWidget);
  });
}
