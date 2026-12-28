// 1.8: the sixth loom stood behind the Dream Theater. Its price and "Needs
// moonlight" hung on the theater's roof, and a tap on it opened the theater.
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/sprite_manifest.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../world/world_test_utils.dart';

/// The building itself: from the anchor as far right as left (the rest is
/// its shadow), and up.
Rect bodyOf(SpriteManifest manifest, String sprite, WorldPoint at) {
  final i = manifest[sprite]!;
  final foot = IsoProjection.project(at, 100);
  final k = 100 / i.ppu;
  return Rect.fromLTRB(
    foot.dx - i.anchor.dx * k,
    foot.dy - i.anchor.dy * k,
    foot.dx + i.anchor.dx * k,
    foot.dy,
  );
}

/// How much of [r] lies under [cover], 0 to 1.
double covered(Rect r, Rect cover) {
  final o = r.intersect(cover);
  if (o.width <= 0 || o.height <= 0) return 0;
  return o.width * o.height / (r.width * r.height);
}

void main() {
  test('no building stands behind another', () {
    final manifest = loadManifest();
    Rect body(String sprite, WorldPoint at) => bodyOf(manifest, sprite, at);

    for (var tier = 1; tier <= 3; tier++) {
      final town = <(String, WorldPoint, Rect)>[
        for (final (i, p) in TownMap.loomPlots.indexed)
          ('loom ${i + 1}', p, body('loom_workshop_t$tier', p)),
        ('well', TownMap.well, body('moon_well_t$tier', TownMap.well)),
        ('post', TownMap.post, body('dream_post_t$tier', TownMap.post)),
        for (final MapEntry(key: id, value: p) in TownMap.venues.entries)
          (
            id,
            p,
            body(
              TownMap.venueSprite(
                Venues.byId[id]!,
                const [1, 3, 6][tier - 1],
                null,
                on: true,
              ),
              p,
            ),
          ),
      ];
      for (final (name, at, r) in town) {
        for (final (front, there, cover) in town) {
          if (front == name || there.x + there.z <= at.x + at.z) continue;
          expect(
            covered(r, cover),
            lessThan(0.45),
            reason: '$name behind $front, look $tier',
          );
        }
      }
    }
  });

  // 1.9: the fourth cottage stood behind the Wish Fountain, in every town.
  test('no cottage stands behind a building, nor hides one', () {
    final manifest = loadManifest();
    Rect body(String sprite, WorldPoint at) => bodyOf(manifest, sprite, at);
    for (final look in const [1, 2, 3]) {
      final town = <(String, WorldPoint, Rect)>[
        for (final (i, p) in TownMap.loomPlots.indexed)
          ('loom ${i + 1}', p, body('loom_workshop_t$look', p)),
        ('well', TownMap.well, body('moon_well_t$look', TownMap.well)),
        ('post', TownMap.post, body('dream_post_t$look', TownMap.post)),
        ('cove', TownMap.cove, body('cove_pier', TownMap.cove)),
        for (final MapEntry(key: id, value: p) in TownMap.landmarks.entries)
          (id, p, body('landmark_${id}_$look', p)),
        for (final MapEntry(key: id, value: p) in TownMap.venues.entries)
          (
            id,
            p,
            body(
              TownMap.venueSprite(
                Venues.byId[id]!,
                const [1, 3, 6][look - 1],
                null,
                on: true,
              ),
              p,
            ),
          ),
      ];
      for (final kind in const ['village', 'harbour', 'isles']) {
        for (final (i, (at, variant)) in TownMap.homes.indexed) {
          final home = body('${kind}_cottage_$variant', at);
          for (final (name, there, r) in town) {
            final front = there.x + there.z > at.x + at.z;
            expect(
              front ? covered(home, r) : covered(r, home),
              lessThan(0.45),
              reason: '$kind cottage ${i + 1} and $name, look $look',
            );
          }
        }
      }
    }
  });
}
