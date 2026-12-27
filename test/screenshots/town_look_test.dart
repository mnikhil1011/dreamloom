// The whole town as a player sees it, at four ages (1.9 round 4), for
// judging the art. CAPTURE_SCREENSHOTS=1 writes the pictures to
// docs/look19/ (or $LOOK_DIR); without it every age still draws.
import 'dart:io';

import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/world_home.dart';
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
}
