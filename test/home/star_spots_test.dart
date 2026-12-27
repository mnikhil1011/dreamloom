import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'round19_test.dart' show veteran;

/// The mission "Catch ten little stars" points a hand at them, one by one.
/// Each must be in sight and under the finger, however big the town grew:
/// the grown Dream Theater hid one, and the hand led to its shows instead.
void main() {
  /// The town with looms and stations at [level], places at [venue].
  GameState town(int level, int venue) {
    var g = veteran();
    for (final id in StationId.values) {
      final st = g.station(id);
      if (id != StationId.looms && st.level > 0) {
        g = g.withStation(id, st.copyWith(level: level, keeper: true));
      }
    }
    return g.copyWith(
      looms: [
        for (final _ in g.looms) LoomState(level: level, hasHelper: true),
      ],
      venues: g.venues.copyWith(
        dropMs: const [],
        venues: {
          if (venue > 0)
            for (final v in Venues.all) v.id: VenueState(level: venue),
        },
      ),
    );
  }

  for (final (level, venue) in [(1, 0), (12, 1), (30, 3), (120, 6)]) {
    testWidgets('all stars in sight: buildings $level, places $venue', (
      tester,
    ) async {
      final bank = testBank(decodeScale: 0.25);
      final h = AppHarness(save: town(level, venue), sprites: () => bank);
      // All pictures first, in real time: a missing one hides nothing.
      await tester.runAsync(() => bank.ensure(loadManifest().sprites.keys));
      await h.pump(tester);
      final scene = h.world.town.scene;
      final camera = h.world.widget.home.camera;
      expect([
        for (final s in scene.sprites)
          if (s.tappable && bank.frame(s.nameAt(0)) == null) s.id,
      ], isEmpty);
      final hidden = <String>[];
      for (var i = 0; i < Venues.dropSlots; i++) {
        final s = scene.byId('drop_$i')!;
        final f = bank.frame(s.nameAt(0))!;
        // It bobs: where it is drawn at the moment of the tap.
        final at = camera.toScreen(
          WorldPoint(s.pos.x, s.pos.z, s.pos.y + s.bobAt(0)),
        );
        final scale = camera.spriteScale(f.info.ppu) * s.scale;
        final r = f.screenRect(at, scale);
        // How much of the little star takes the tap.
        var on = 0, all = 0;
        for (var x = 1; x < 10; x++) {
          for (var y = 1; y < 10; y++) {
            final p = r.topLeft + Offset(r.width * x / 10, r.height * y / 10);
            if (!f.hit(p, at, scale)) continue;
            all++;
            final hit = hitTestWorld(
              scene: scene,
              bank: bank,
              camera: camera,
              p: p,
            );
            if (hit is SpriteHit && hit.sprite.id == s.id) on++;
          }
        }
        if (on < all * 0.6) hidden.add('drop_$i $on/$all');
      }
      expect(hidden, isEmpty);
      expect(TownMap.drops, hasLength(Venues.dropSlots));
    });
  }
}
