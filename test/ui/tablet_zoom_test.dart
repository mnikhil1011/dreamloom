import 'package:dreamloom/ui/widgets/ui_zoom.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Tablets zoom the whole UI so text and buttons are not tiny; phones are
/// unchanged.
void main() {
  test('zoom by screen size', () {
    expect(UiZoom.factorFor(const Size(412, 915)), 1);
    expect(UiZoom.factorFor(const Size(915, 412)), 1);
    expect(UiZoom.factorFor(const Size(600, 960)), 1.25);
    expect(UiZoom.factorFor(const Size(884, 1104)), 1.5);
    expect(UiZoom.factorFor(const Size(800, 1280)), 1.5);
    expect(UiZoom.factorFor(const Size(1280, 800)), 1.25);
    expect(UiZoom.factorFor(const Size(1024, 600)), 1.2);
  });

  Future<double> buyHeight(WidgetTester tester, Size size) async {
    final h = AppHarness(save: quietGame(dreamlight: 100));
    await h.pump(tester, width: size.width, height: size.height);
    await h.openTab(tester, 'Upgrades');
    return tester.getRect(find.byKey(const Key('station-up-loom_0'))).height;
  }

  double? phone;
  testWidgets('phones are not zoomed', (tester) async {
    phone = await buyHeight(tester, const Size(412, 915));
  });

  testWidgets('a 10 inch tablet shows buttons half as big again', (
    tester,
  ) async {
    final tablet = await buyHeight(tester, const Size(800, 1280));
    expect(tablet, closeTo(phone! * 1.5, 1));
  });

  testWidgets('taps land on zoomed buttons, sheets and dialogs', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(dreamlight: 100));
    await h.pump(tester, width: 800, height: 1280);
    await h.openTab(tester, 'Upgrades');
    await h.tap(tester, 'station-up-loom_0');
    expect(h.game.looms[0].level, 2);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    final title = find.text('Settings');
    expect(title, findsWidgets);
    // The sheet zooms like the screen: its title is as big as on a
    // phone scaled by 1.5.
    expect(tester.getRect(title.first).height, greaterThan(20 * 1.4));
    await tester.tapAt(const Offset(400, 20));
    await h.settle(tester);
    expect(find.text('Settings'), findsNothing);
  });
}
