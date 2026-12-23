// The Stargarden in pictures (with CAPTURE_SCREENSHOTS=1); without it the
// scenes still run as checks.
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/ui/islands/island_ride.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'garden_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Future<AppHarness> open(WidgetTester tester, GardenState? s) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: inGarden(s), asIs: true);
    await h.pump(tester, width: 360, height: 760);
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  for (final (name, s) in [
    ('new', null),
    ('mid', gardenMid),
    ('late', gardenLate),
  ]) {
    testWidgets('the Stargarden, $name', (tester) async {
      await open(tester, s);
      await shot(tester, 'garden_$name');
      // The keeper says a line, then lets the player be.
      await tester.pump(const Duration(milliseconds: 1500));
      await shot(tester, 'garden_${name}_line');
      expect(find.byKey(const Key('keeper-line')), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect(find.byKey(const Key('keeper-line')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('its sheets', (tester) async {
    final h = await open(tester, gardenMid);
    for (final (nav, sheet) in [
      ('cross', 'cross'),
      ('book', 'starbook'),
      ('sky', 'sky'),
      ('garden', 'garden'),
      ('ondo', 'ondo'),
    ]) {
      await h.tap(tester, 'garden-nav-$nav');
      await h.settle(tester, frames: 15);
      await shot(tester, 'garden_sheet_$nav');
      Navigator.of(tester.element(find.byKey(Key('$sheet-sheet')))).pop();
      await h.settle(tester, frames: 15);
    }
    await h.tap(tester, 'plot-7');
    await h.settle(tester, frames: 15);
    await shot(tester, 'garden_sheet_plot');
  });

  testWidgets('a new star appears', (tester) async {
    final h = await open(tester, gardenMid);
    await h.tap(tester, 'garden-nav-cross');
    await h.settle(tester, frames: 15);
    await h.tap(tester, 'basin-open-0');
    await h.settle(tester, frames: 4);
    await shot(tester, 'garden_reveal_1');
    await h.settle(tester, frames: 30);
    await shot(tester, 'garden_reveal_2');
  });

  testWidgets('the first ride', (tester) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: inGarden(null, there: false).copyWith(
        islands: inGarden(
          null,
          there: false,
        ).islands.copyWith(visited: const {IslandId.sleepsea}),
      ),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'islands-button');
    await h.settle(tester);
    await h.tap(tester, 'place-stargarden');
    await h.settle(tester);
    await shot(tester, 'garden_ride_1');
    final ride = tester.state<IslandRideState>(find.byType(IslandRide));
    for (var i = 0; i < 6; i++) {
      ride.tap();
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, 'garden_ride_2');
    while (ride.scene != RideScene.arrive) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, 'garden_ride_3');
    await h.settle(tester, frames: 40);
    expect(h.game.islands.place, IslandId.stargarden);
    expect(find.byKey(const Key('garden-page')), findsOneWidget);
  });
}
