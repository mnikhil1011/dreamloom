// The whole town as a player sees it, at four ages (1.9 round 4), for
// judging the art. CAPTURE_SCREENSHOTS=1 writes the pictures to
// docs/look19/ (or $LOOK_DIR); without it every age still draws.
import 'dart:io';

import 'package:dreamloom/config/landmarks.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/landmark_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

void main() {
  setUpAll(loadFonts);
  final dir = Platform.environment['LOOK_DIR'] ?? 'docs/look19';

  // (name, level of the well, looms and post, looms owned)
  const ages = [
    ('1_first_minute', 1, 1),
    ('2_first_hour', 10, 4),
    ('3_first_week', 25, 6),
    ('4_first_month', 50, 8),
    ('5_grown', 100, 8),
  ];
  for (final (name, level, looms) in ages) {
    testWidgets('the town at $name', (tester) async {
      final base = quietGame(dreamlight: 5000);
      final plain = base
          .copyWith(
            unlocked: {...base.unlocked, 'well', 'loom', 'post', 'board'},
            looms: [
              for (var i = 0; i < 8; i++)
                LoomState(level: i < looms ? level : 0, hasHelper: level > 1),
            ],
          )
          .withStation(StationId.well, base.well.copyWith(level: level))
          .withStation(
            StationId.post,
            base.post.copyWith(level: level, carriers: 2),
          );
      final bank = testBank();
      // The oldest two have their first places too.
      final places = level >= 50
          ? {
              for (final id in ['theater', 'fountain', 'bakery'])
                id: VenueState(level: level >= 100 ? 5 : 1),
            }
          : const <String, VenueState>{};
      final save = plain.copyWith(
        venues: plain.venues.copyWith(venues: places),
      );
      final h = AppHarness(save: save, asIs: true, sprites: () => bank);
      await h.pump(tester);
      WorldHomeState.debugArrived = true;
      h.c.dismissChest();
      // Every picture in, and every roof in its loom's colour.
      Future<void> draw() async {
        for (var i = 0; i < 120; i++) {
          final scene = tester.widget<WorldView>(find.byType(WorldView)).scene;
          final names = scene.spriteNames;
          if (bank.share(names) >= 1 &&
              find.byKey(const Key('town-loading')).evaluate().isEmpty) {
            break;
          }
          await settleReal(tester, ms: 50);
        }
        for (var i = 0; i < 6; i++) {
          await settleReal(tester, ms: 200);
          await h.settle(tester, frames: 3);
        }
      }

      await draw();
      await capture(tester, const Key('screen'), name, dir: dir);
      final view = tester.widget<WorldView>(find.byType(WorldView));
      view.camera!.zoomTo(0.62);
      await draw();
      await capture(tester, const Key('screen'), '${name}_far', dir: dir);
    });
  }

  // Everything a town can hold, stop by stop. With $LOOK_STOPS (names, or
  // 'all') each stop is shot; without it two are drawn.
  testWidgets('the late town', (tester) async {
    final all = Platform.environment['LOOK_STOPS'] ?? 'works,late_great';
    final want = all.split(',').toSet();
    final base = quietGame(dreamlight: 5000);
    var g = base
        .copyWith(
          unlocked: {...base.unlocked, for (final u in Unlocks.byId.keys) u},
          looms: [
            for (var i = 0; i < 8; i++)
              const LoomState(level: 60, hasHelper: true),
          ],
        )
        .withStation(StationId.well, base.well.copyWith(level: 60))
        .withStation(
          StationId.post,
          base.post.copyWith(level: 60, carriers: 2),
        );
    for (final id in StationId.values) {
      if (id == StationId.looms || g.station(id).level > 0) continue;
      g = g.withStation(id, g.station(id).copyWith(level: 5));
    }
    g = g.copyWith(
      venues: g.venues.copyWith(
        venues: {for (final v in Venues.all) v.id: const VenueState(level: 3)},
      ),
      growth: g.growth.copyWith(
        landmarks: [
          for (final d in Landmarks.all) LandmarkState(id: d.id, level: 3),
        ],
      ),
    );
    final bank = testBank();
    final h = AppHarness(save: g, asIs: true, sprites: () => bank);
    await h.pump(tester);
    WorldHomeState.debugArrived = true;
    h.c.dismissChest();
    final stops = {
      for (final d in DistrictId.values) d.name: TownMap.centreOf(d),
      for (final e in TownMap.venues.entries) e.key: e.value,
      for (final (i, h) in TownMap.homes.indexed) 'home_$i': h.$1,
      for (final e in TownMap.landmarks.entries) 'late_${e.key}': e.value,
    };
    for (final MapEntry(:key, :value) in stops.entries) {
      if (!want.contains('all') && !want.contains(key)) continue;
      // The building stands above its place: look a little higher.
      final at = WorldPoint(value.x - 1.4, value.z - 1.4);
      h.world.home.flyTo(at, zoom: 1, duration: Duration.zero);
      await h.settle(tester, frames: 3);
      for (var i = 0; i < 60; i++) {
        final scene = tester.widget<WorldView>(find.byType(WorldView)).scene;
        if (bank.share(scene.spriteNames) >= 1 &&
            find.byKey(const Key('town-loading')).evaluate().isEmpty) {
          break;
        }
        await settleReal(tester, ms: 50);
      }
      await settleReal(tester, ms: 200);
      await h.settle(tester, frames: 3);
      await capture(tester, const Key('screen'), 'stop_$key', dir: dir);
    }
  });
}
