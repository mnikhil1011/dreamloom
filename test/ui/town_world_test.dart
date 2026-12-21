import 'dart:ui';

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/town/sprites.g.dart';
import 'package:dreamloom/ui/town/town_fx.dart';
import 'package:dreamloom/ui/town/town_world.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The town's layout, growth and walking, without any painting.
void main() {
  group('map', () {
    test('one plot per loom, all on the path, none shared', () {
      expect(TownWorld.plots, hasLength(Balance.looms.length));
      expect(TownWorld.plots.toSet(), hasLength(TownWorld.plots.length));
      for (final p in TownWorld.plots) {
        expect(TownWorld.isPath(p.c, p.r), isTrue, reason: '$p');
      }
    });

    test('cottages, trees and gardens stay off the paths and plots', () {
      final taken = <Tile>{...TownWorld.plots, TownWorld.well};
      for (final (house, door) in TownWorld.houses) {
        expect(TownWorld.isPath(house.c, house.r), isFalse, reason: '$house');
        expect(TownWorld.isPath(door.c, door.r), isTrue, reason: '$door');
        expect(taken.add(house), isTrue, reason: 'house $house');
      }
      for (final t in [...TownWorld.trees, ...TownWorld.gardens]) {
        expect(TownWorld.isPath(t.c, t.r), isFalse, reason: '$t');
        expect(taken.add(t), isTrue, reason: '$t is used twice');
      }
    });

    test('the first loom is the one nearest the viewer', () {
      final ys = [
        for (var i = 0; i < TownWorld.plots.length; i++)
          TownWorld.plotCenter(i).dy,
      ];
      expect(ys.first, ys.reduce((a, b) => a > b ? a : b));
    });
  });

  group('sprites', () {
    test('every sprite the painter can ask for exists', () {
      final names = <String>[
        'grass0',
        'grass1',
        'grass2',
        'path0',
        'path1',
        'plaza',
        'plot',
        'sign',
        'scaffold',
        'lamp',
        'bush',
        'lanterns',
        'flowerbed',
        'banner',
        'tree0',
        'tree1',
        'pine',
        'sheep0',
        'sheep1',
        'sheep0x',
        'sheep1x',
        'well0',
        'well1',
        'well2',
        for (var k = 0; k < 4; k++) ...['house${k}_on', 'house${k}_off'],
        for (var i = 0; i < Balance.looms.length; i++) ...[
          for (var t = 0; t < 4; t++) 'shop${i}_t$t',
          'helper${i}_0',
          'helper${i}_1',
          for (final d in ['f', 'b'])
            for (var f = 0; f < 4; f++) ...[
              'worker${i}_$d$f',
              'worker${i}_$d${f}x',
            ],
        ],
        for (var k = 0; k < 3; k++)
          for (final d in ['f', 'b'])
            for (var f = 0; f < 4; f++) ...[
              'walker${k}_$d$f',
              'walker${k}_$d${f}x',
            ],
      ];
      for (final n in names) {
        expect(townSprites.containsKey(n), isTrue, reason: n);
      }
    });

    test('sprites fit the atlas and anchors sit inside them', () {
      for (final MapEntry(:key, :value) in townSprites.entries) {
        final [x, y, w, h, ax, ay] = value;
        expect(x + w, lessThanOrEqualTo(512), reason: key);
        expect(y + h, lessThanOrEqualTo(256), reason: key);
        expect(ax, inInclusiveRange(0, w), reason: key);
        expect(ay, inInclusiveRange(0, h), reason: key);
      }
    });

    test('workshops grow taller at the big milestones', () {
      for (var i = 0; i < Balance.looms.length; i++) {
        final heights = [
          for (var t = 0; t < 4; t++) townSprites['shop${i}_t$t']![3],
        ];
        for (var t = 1; t < 4; t++) {
          expect(heights[t], greaterThanOrEqualTo(heights[t - 1]));
        }
        expect(heights[3], greaterThan(heights[0] + 15));
      }
    });
  });

  group('growth', () {
    test('tier changes at levels 25, 100 and 300', () {
      expect([1, 24, 25, 99, 100, 299, 300, 999].map(TownWorld.tier), [
        0,
        0,
        1,
        1,
        2,
        2,
        3,
        3,
      ]);
    });

    test('more carriers as a loom grows, but never a crowd', () {
      expect(TownWorld.carriers(const LoomState()), 0);
      expect(TownWorld.carriers(const LoomState(level: 1)), 1);
      expect(TownWorld.carriers(const LoomState(level: 50)), 2);
      expect(TownWorld.carriers(const LoomState(level: 5000)), 3);
    });

    test('sleepwalkers grow with the town', () {
      var g = quietGame();
      final one = TownWorld.sleepwalkers(g);
      for (var i = 0; i < 8; i++) {
        g = g.withLoom(i, const LoomState(level: 1));
      }
      expect(TownWorld.sleepwalkers(g), greaterThan(one));
      expect(TownWorld.sleepwalkers(g), lessThanOrEqualTo(5));
    });

    test('next plot is the first locked loom', () {
      final g = quietGame();
      expect(TownWorld.nextPlot(g), 1);
      var all = g;
      for (var i = 0; i < 8; i++) {
        all = all.withLoom(i, const LoomState(level: 1));
      }
      expect(TownWorld.nextPlot(all), isNull);
    });
  });

  group('walking', () {
    test('carrier rounds follow the path, one tile at a time, and close', () {
      for (var i = 0; i < 8; i++) {
        for (var k = 0; k < 3; k++) {
          final loop = TownWorld.carrierLoop(i, k);
          final tiles = loop.tiles;
          expect(tiles.first, tiles.last, reason: 'loom $i carrier $k');
          for (var j = 1; j < tiles.length; j++) {
            final a = tiles[j - 1];
            final b = tiles[j];
            expect((a.c - b.c).abs() + (a.r - b.r).abs(), 1);
            expect(TownWorld.isPath(b.c, b.r), isTrue);
          }
          expect(tiles, contains(TownWorld.plots[i]));
          expect(tiles, contains(TownWorld.well));
          expect(loop.atShop, lessThan(loop.atWell));
          expect(loop.atWell, lessThan(1));
        }
      }
    });

    test('walkers move, face where they go, and repeat exactly', () {
      final loop = TownWorld.carrierLoop(0, 0).tiles;
      final a = TownWorld.walk(loop, 0, 0.5, 0);
      final b = TownWorld.walk(loop, 1, 0.5, 0);
      expect(a.pos, isNot(b.pos));
      expect(TownWorld.walk(loop, 1, 0.5, 0).pos, b.pos);
      final period = (loop.length - 1) / 0.5;
      final again = TownWorld.walk(loop, period, 0.5, 0);
      expect((again.pos - a.pos).distance, lessThan(0.01));
      // Facing matches the direction of travel.
      final soon = TownWorld.walk(loop, 1.05, 0.5, 0);
      final d = soon.pos - b.pos;
      expect(b.front, d.dy >= 0);
      expect(b.flip, d.dx < 0);
    });
  });

  group('camera', () {
    test('art pixels are whole physical pixels', () {
      for (final (size, dpr) in [
        (const Size(360, 295), 3.0),
        (const Size(411, 395), 2.625),
        (const Size(411, 395), 1.0),
        (const Size(360, 190), 3.0),
      ]) {
        final cam = TownWorld.camera(size, dpr);
        final physicalPerArt = cam.scale * dpr;
        expect(physicalPerArt, closeTo(physicalPerArt.roundToDouble(), 1e-9));
        expect(physicalPerArt, greaterThanOrEqualTo(1));
      }
    });

    test('on the Town tab every workshop is fully in view', () {
      for (final (size, dpr) in [
        (const Size(360, 295), 3.0),
        (const Size(411, 395), 2.625),
        (const Size(411, 360), 3.0),
        (const Size(360, 290), 2.0),
      ]) {
        final cam = TownWorld.camera(size, dpr);
        for (var i = 0; i < 8; i++) {
          final p = TownWorld.plotCenter(i);
          final s = townSprites['shop${i}_t3']!;
          final topLeft = cam.toScreen(p - Offset(s[4] + 0.0, s[5] + 0.0));
          final bottomRight = cam.toScreen(
            p + Offset(s[2] - s[4] + 0.0, s[3] - s[5] + 0.0),
          );
          final box = Offset.zero & size;
          expect(box.contains(topLeft), isTrue, reason: '$size loom $i');
          expect(
            box.inflate(0.01).contains(bottomRight),
            isTrue,
            reason: '$size loom $i',
          );
        }
      }
    });

    test('screen and world points map back and forth', () {
      final cam = TownWorld.camera(const Size(411, 395), 2.625);
      const p = Offset(12, -30);
      final back = cam.toWorld(cam.toScreen(p));
      expect((back - p).distance, lessThan(1e-9));
    });
  });

  group('tapping', () {
    test('a tap on a workshop finds its loom; the sky finds nothing', () {
      var g = quietGame();
      for (var i = 0; i < 8; i++) {
        g = g.withLoom(i, const LoomState(level: 1));
      }
      for (var i = 0; i < 8; i++) {
        final p = TownWorld.plotCenter(i) + const Offset(0, -6);
        expect(TownWorld.hitTest(p, g), i);
      }
      expect(TownWorld.hitTest(const Offset(0, -200), g), isNull);
    });

    test('locked plots can be tapped too', () {
      final g = quietGame();
      expect(TownWorld.hitTest(TownWorld.plotCenter(1), g), 1);
    });
  });

  group('effects', () {
    const none = LoomState();
    test('buying, milestones, hires and upgrades each celebrate', () {
      List<FxKind> kinds(LoomState a, LoomState b) =>
          TownFx.diff([a], [b], 0).map((f) => f.kind).toList();
      expect(kinds(none, const LoomState(level: 1)), [FxKind.build]);
      expect(kinds(const LoomState(level: 3), const LoomState(level: 4)), [
        FxKind.levelUp,
      ]);
      expect(kinds(const LoomState(level: 24), const LoomState(level: 25)), [
        FxKind.grow,
        FxKind.milestone,
      ], reason: 'level 25 builds a bigger workshop');
      expect(kinds(const LoomState(level: 49), const LoomState(level: 50)), [
        FxKind.milestone,
      ], reason: 'not every milestone changes the building');
      expect(
        kinds(
          const LoomState(level: 5),
          const LoomState(level: 5, hasHelper: true),
        ),
        [FxKind.helper],
      );
      expect(
        kinds(
          const LoomState(level: 5),
          const LoomState(level: 5, upgrades: 1),
        ),
        [FxKind.upgrade],
      );
    });

    test('a Dawn reset is not celebrated', () {
      expect(
        TownFx.diff(const [LoomState(level: 300)], const [none], 0),
        isEmpty,
      );
    });

    test('effects end', () {
      const f = TownFx(FxKind.build, 0, 10);
      expect(f.aliveAt(10.5), isTrue);
      expect(f.aliveAt(10 + f.duration + 0.01), isFalse);
    });
  });
}
