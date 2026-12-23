// The Hourglass Dunes in pictures (with CAPTURE_SCREENSHOTS=1); without it
// the scenes still run as checks.
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/ui/islands/island_ride.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'dunes_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Future<AppHarness> open(
    WidgetTester tester,
    DunesState? s, {
    int sky = 5,
    double height = 760,
  }) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: inDunes(s, sky: sky), asIs: true);
    await h.pump(tester, width: 360, height: height);
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  for (final (name, s, sky) in [
    ('new', null, 2),
    ('mid', dunesMid, 5),
    ('late', dunesLate, 20),
  ]) {
    testWidgets('the Dunes, $name', (tester) async {
      final h = await open(tester, s, sky: sky);
      await shot(tester, 'dunes_$name');
      // The keeper says a line, then lets the player be.
      await tester.pump(const Duration(milliseconds: 1500));
      await shot(tester, 'dunes_${name}_line');
      expect(find.byKey(const Key('keeper-line')), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect(find.byKey(const Key('keeper-line')), findsNothing);
      if (s != null) {
        for (var i = 1; i < 5; i++) {
          await tester.drag(
            find.byKey(const Key('dunes-map')),
            const Offset(0, 330),
          );
          await h.settle(tester, frames: 6);
          await shot(tester, 'dunes_${name}_$i');
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('its sheets', (tester) async {
    final h = await open(tester, dunesMid);
    for (final nav in ['market', 'yard', 'glass', 'sleep', 'grain']) {
      await h.tap(tester, 'dunes-nav-$nav');
      await h.settle(tester, frames: 15);
      await shot(tester, 'dunes_sheet_$nav');
      Navigator.of(tester.element(find.byKey(Key('$nav-sheet')))).pop();
      await h.settle(tester, frames: 15);
    }
    await h.tap(tester, 'oasis-0');
    await h.settle(tester);
    await h.tap(tester, 'oasis-2');
    await h.settle(tester);
    await shot(tester, 'dunes_planner');
  });

  testWidgets('waking the Sandman', (tester) async {
    final h = await open(tester, dunesLate, sky: 20);
    await h.tap(tester, 'dunes-nav-grain');
    await h.settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('sandman-wake')),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('grain-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await h.settle(tester);
    await shot(tester, 'dunes_clues');
    await h.tap(tester, 'sandman-wake');
    await h.settle(tester);
    await tester.tap(find.byKey(const Key('wake-show')));
    await h.settle(tester);
    await tester.tap(find.byKey(const Key('wake-show')));
    await h.settle(tester, frames: 30);
    await shot(tester, 'dunes_wake');
    await h.tap(tester, 'wake-ok');
    await h.settle(tester);
  });

  testWidgets('the first ride', (tester) async {
    await tester.runAsync(loadFonts);
    final base = inDunes(null, there: false);
    final h = AppHarness(
      save: base.copyWith(
        islands: base.islands.copyWith(
          visited: const {IslandId.sleepsea, IslandId.stargarden},
          dunes: const DunesState(),
        ),
      ),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'islands-button');
    await h.settle(tester);
    await h.tap(tester, 'place-dunes');
    await h.settle(tester);
    await shot(tester, 'dunes_ride_1');
    final ride = tester.state<IslandRideState>(find.byType(IslandRide));
    for (var i = 0; i < 6; i++) {
      ride.tap();
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, 'dunes_ride_2');
    while (ride.scene != RideScene.arrive) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, 'dunes_ride_3');
    await h.settle(tester, frames: 40);
    expect(h.game.islands.place, IslandId.dunes);
    expect(find.byKey(const Key('dunes-page')), findsOneWidget);
  });
}
