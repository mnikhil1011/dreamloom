import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 UX review): scrolling a sheet's list back up to its top and a
/// little further closed the sheet. Only a pull that starts at the top is
/// a swipe down to close.
void main() {
  Future<AppHarness> settings(WidgetTester tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester, width: 360, height: 640);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester, frames: 16);
    return h;
  }

  final list = find.byType(ListView);
  final sheet = find.byKey(const Key('set-sound'));

  Future<void> pullDown(WidgetTester tester, AppHarness h) async {
    final finger = await tester.startGesture(tester.getCenter(list.last));
    for (var i = 0; i < 25; i++) {
      await finger.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await h.settle(tester, frames: 16);
  }

  testWidgets('scrolling back up to the top keeps the sheet open', (
    tester,
  ) async {
    final h = await settings(tester);
    await tester.drag(list.last, const Offset(0, -150));
    await h.settle(tester);
    await pullDown(tester, h);
    expect(sheet, findsOneWidget);
    // Now it is at the top: the next pull closes it.
    await pullDown(tester, h);
    expect(sheet, findsNothing);
  });
}
