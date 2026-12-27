// 1.8: the sixth loom stood behind the Dream Theater. Its price and "Needs
// moonlight" hung on the theater's roof, and a tap on it opened the theater.
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../world/world_test_utils.dart';

void main() {
  test('no building stands behind another', () {
    final manifest = loadManifest();
    // The building itself: from the anchor as far right as left (the rest
    // is its shadow), and up.
    Rect body(String sprite, WorldPoint at) {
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
          final o = r.intersect(cover);
          final hidden = o.width <= 0 || o.height <= 0
              ? 0.0
              : o.width * o.height / (r.width * r.height);
          expect(
            hidden,
            lessThan(0.45),
            reason: '$name behind $front, look $tier',
          );
        }
      }
    }
  });
}
