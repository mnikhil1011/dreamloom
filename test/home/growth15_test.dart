import 'dart:io';

import 'package:dreamloom/ui/home/flow_strip.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/building_album.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// Every building grows (1.5): decorations between looks, more looks and
/// the building album.
void main() {
  test('a decoration every five levels between looks, up to level 100', () {
    expect(Tiers.propCount(4), 0);
    expect(Tiers.propCount(5), 1);
    expect(Tiers.propCount(10), 1, reason: '10 is a new look');
    expect(Tiers.propCount(15), 2);
    expect(Tiers.propCount(25), 3);
    expect(Tiers.propCount(100), 16);
    expect(Tiers.propCount(5000), 16);
    // Every step up to 100 shows something new on the map.
    String look(int l) => [
      Tiers.of(l),
      for (final p in TownMap.propsOf('x', TownMap.well, l))
        '${p.sprite} ${p.scale} ${p.gold}',
    ].join();
    for (var l = 10; l <= 100; l += 5) {
      expect(look(l), isNot(look(l - 5)), reason: 'level $l');
    }
    expect(Tiers.nextProp(1), (level: 5, name: 'flower box'));
    expect(Tiers.nextProp(5)!.level, 15);
    expect(Tiers.nextProp(95), isNull);
  });

  test('every look in the album has its picture, in every town', () {
    final base = quietGame();
    for (var town = 0; town < Towns.all.length; town++) {
      final g = base.copyWith(town: town);
      for (final (id, n) in [
        (StationId.well, Tiers.count),
        (StationId.looms, Tiers.count),
        (StationId.post, Tiers.count),
        (StationId.lantern, 3),
        (StationId.works, 3),
      ]) {
        final looks = BuildingAlbum.looks(g, id);
        expect(looks, hasLength(n));
        for (final l in looks) {
          expect(File(l.asset).existsSync(), isTrue, reason: l.asset);
        }
      }
    }
  });

  testWidgets('a town with decorations, and the album', (tester) async {
    var g = playedFor(const Duration(minutes: 45));
    g = Engine.markHint(
      Engine.claimChest(g, appStart).copyWith(stars: 0),
      FlowDialog.hint,
    );
    for (var i = 0; i < g.looms.length; i++) {
      if (g.looms[i].owned) {
        g = g.withLoom(i, g.looms[i].copyWith(level: [40, 20, 60, 15][i % 4]));
      }
    }
    g = g
        .withStation(
          StationId.well,
          g.well.copyWith(level: 45, keeper: true, keeperLevel: 25),
        )
        .withStation(
          StationId.post,
          g.post.copyWith(level: 20, keeper: true, keeperLevel: 10),
        );
    await tester.runAsync(loadFonts);
    final bank = testBank(decodeScale: 0.5);
    await preloadTown(tester, bank, g);
    final h = AppHarness(
      save: g,
      asIs: true,
      cardMore: true,
      sprites: () => bank,
    );
    await h.pump(tester, width: 360, height: 800);
    await settleReal(tester, ms: 400);
    await h.settle(tester, frames: 20);
    await capture(tester, const Key('screen'), 'town_grown');
    final w = tester.state<WorldHomeState>(find.byType(WorldHome));
    expect(w.town.scene.byId('well_prop_0'), isNotNull);
    expect(w.town.scene.byId('home_0_prop_bunting'), isNotNull);
    expect(w.town.scene.byId('home_1_prop_bunting'), isNull);
    w.openCard('well');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'card-album');
    await settleReal(tester, ms: 600);
    await h.settle(tester);
    expect(find.text('4 of 7 looks earned'), findsNothing);
    expect(find.text('3 of 7 looks earned'), findsOneWidget);
    expect(find.text('???'), findsNWidgets(4));
    await capture(tester, const Key('screen'), 'building_album');
  });
}
