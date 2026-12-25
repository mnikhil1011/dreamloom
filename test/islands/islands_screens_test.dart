// The 1.6 shared base in pictures (docs/screens15/ with
// CAPTURE_SCREENSHOTS=1); without it the scenes still run as checks.
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/ui/guide/how_things_work.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/islands/boat_journey.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';
import '../world/world_test_utils.dart';

const _screen = Key('screen');

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Future<AppHarness> open(WidgetTester tester, IslandsState islands) async {
    final save = quietGame().copyWith(
      installMs: appStart
          .subtract(const Duration(days: 15))
          .millisecondsSinceEpoch,
      dawnCount: 4,
      dreamlight: 1e6,
      islands: islands,
    );
    await tester.runAsync(loadFonts);
    final bank = testBank(decodeScale: 0.5);
    await preloadTown(tester, bank, save);
    final h = AppHarness(save: save, asIs: true, sprites: () => bank);
    await h.pump(tester, width: 360, height: 800);
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(WorldHome));
      for (final n in const [
        'dream_boat',
        'dream_boat_wreck',
        'drift_station',
        'mossback',
        'mossback_nod',
        'nautilus_bell_1',
        'flying_fish',
        'bottle_note',
        'map_town',
        'map_sleepsea',
        'map_stargarden',
        'map_dunes',
      ]) {
        await precacheImage(AssetImage(IslandPic.asset(n)), ctx);
      }
    });
    await settleReal(tester, ms: 400);
    await h.settle(tester, frames: 20);
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settleReal(tester, ms: 300);
    await tester.pump();
    await capture(tester, _screen, name);
  }

  for (final repaired in [false, true]) {
    testWidgets('the bay, ${repaired ? 'its pier' : 'the wreck'}', (
      tester,
    ) async {
      final h = await open(
        tester,
        IslandsState(boatRepaired: repaired, bottleRead: repaired),
      );
      final HomeController home = h.world.home;
      home.flyTo(TownMap.cove, zoom: 1.2, duration: Duration.zero);
      await h.settle(tester, frames: 20);
      await shot(tester, repaired ? 'cove_pier' : 'cove_wreck');
      h.world.tapSprite('cove');
      await h.settle(tester, frames: 20);
      await shot(tester, repaired ? 'cove_sheet_repaired' : 'cove_sheet');
    });
  }

  testWidgets('the first ride, scene by scene', (tester) async {
    final h = await open(tester, const IslandsState(boatRepaired: true));
    h.world.tapSprite('cove');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'set-sail');
    await h.settle(tester, frames: 10);
    final ride = tester.state<BoatJourneyState>(find.byType(BoatJourney));
    Future<void> run(double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    ride.sailed = 0.2;
    ride.tap();
    await run(1);
    await shot(tester, 'ride_sail');
    ride.sailed = 0.999;
    await run(1);
    await shot(tester, 'ride_station');
    ride
      ..tap()
      ..tap();
    await run(0.5);
    await shot(tester, 'ride_bell');
    ride.tap();
    await run(4);
    await shot(tester, 'ride_dive');
    await run(9);
    await shot(tester, 'ride_dark');
    ride.tap();
    await run(1.5);
    await shot(tester, 'ride_lamp');
  });

  testWidgets('the world map and the guide', (tester) async {
    final h = await open(
      tester,
      const IslandsState(
        boatRepaired: true,
        bottleRead: true,
        visited: {IslandId.sleepsea},
      ),
    );
    await shot(tester, 'islands_button');
    await h.tap(tester, 'islands-button');
    await h.settle(tester, frames: 20);
    await shot(tester, 'world_map');
    await tester.binding.handlePopRoute();
    await h.settle(tester, frames: 20);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'open-guide');
    await h.settle(tester, frames: 20);
    await shot(tester, 'guide_currencies');
    await h.tap(tester, 'guide-tab-how');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'guide-how-flow');
    await h.settle(tester, frames: 20);
    expect(find.byType(FlowDrawing), findsOneWidget);
    await shot(tester, 'guide_how');
  });
}
