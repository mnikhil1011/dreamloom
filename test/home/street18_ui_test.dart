// Dream Street, second half (1.8): seen on the map, and one tap does it.
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';

import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

GameState _street({int level = 1}) {
  final rich = gameWithLooms(level: 60, helpers: true, at: appStart);
  var g = quietGame().copyWith(
    looms: rich.looms,
    dreamlight: 1e9,
    dawnCount: 20,
    moonstones: 40,
  );
  for (final d in Venues.all) {
    g = g.copyWith(venues: g.venues.withVenue(d.id, VenueState(level: level)));
  }
  return g;
}

void main() {
  testWidgets('the whole street', (tester) async {
    await tester.runAsync(loadFonts);
    for (final level in [1, 6]) {
      await tester.pumpWidget(const SizedBox());
      final g = _street(level: level);
      final bank = testBank(decodeScale: 0.5);
      await preloadTown(tester, bank, g);
      final h = AppHarness(save: g, sprites: () => bank);
      await h.pump(tester, width: 900, height: 1150);
      await settleReal(tester, ms: 400);
      h.c.dismissChest();
      h.world.home.flyTo(TownMap.uv(0.5, 13.5), zoom: 0.6);
      await h.settle(tester, frames: 90);
      await settleReal(tester, ms: 900);
      await h.settle(tester, frames: 10);
      await capture(tester, const Key('screen'), 'street_$level');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('one tap takes what is ready, and the card says what it does', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: _street());
    await h.pump(tester, width: 360, height: 800);
    h.c.dismissChest();
    await h.settle(tester);
    for (final d in [
      Venues.menagerie,
      Venues.inn,
      Venues.pier,
      Venues.mender,
    ]) {
      final before = h.game;
      h.world.tapVenue(d);
      await h.settle(tester);
      expect(h.game.venues.venue(d.id).times, 1, reason: d.id);
      expect(
        h.game.dreamlight > before.dreamlight ||
            h.game.stars > before.stars ||
            h.game.shards > before.shards,
        isTrue,
        reason: d.id,
      );
    }
    for (final d in Venues.all.where(
      (d) => d.kind != VenueKind.show || d.level > 10,
    )) {
      h.world.tapVenue(d, sheet: true);
      await h.settle(tester);
      expect(find.byKey(const Key('venue-sheet')), findsOneWidget);
      expect(find.text(VenueRules.face(h.game, d).name), findsOneWidget);
      expect(find.byKey(const Key('venue-buy')), findsOneWidget);
      await capture(tester, const Key('screen'), 'place_${d.id}');
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await h.settle(tester);
    }
  });

  testWidgets('an upgrade promises more pay only while it brings some', (
    tester,
  ) async {
    for (final level in [Venues.levelBonusMost, Venues.levelBonusMost + 1]) {
      await tester.pumpWidget(const SizedBox());
      final g = _street(level: level);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.settle(tester);
      for (final d in Venues.all.where(
        (d) => const {
          VenueKind.show,
          VenueKind.wish,
          VenueKind.guests,
        }.contains(VenueRules.face(g, d).kind),
      )) {
        h.world.tapVenue(d, sheet: true);
        await h.settle(tester);
        expect(find.byKey(const Key('venue-buy')), findsOneWidget);
        expect(
          find.textContaining('+5%'),
          level <= Venues.levelBonusMost ? findsOneWidget : findsNothing,
          reason: '${d.id} at $level',
        );
        await tester.binding.handlePopRoute();
        await h.settle(tester);
      }
    }
  });
}
