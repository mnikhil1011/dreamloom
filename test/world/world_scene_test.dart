import 'package:dreamloom/ui/world/frame_budget.dart';
import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_scene.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

void main() {
  test('depth sort draws far things first, near things last', () {
    final items = [
      WorldSprite(id: 'near', sprite: 'rock', pos: const WorldPoint(3, 3)),
      WorldSprite(id: 'far', sprite: 'rock', pos: const WorldPoint(-3, -3)),
      WorldSprite(id: 'mid', sprite: 'rock', pos: const WorldPoint(0, 0)),
      // Hovering high above the far corner still sorts by its ground spot.
      WorldSprite(
        id: 'hover',
        sprite: 'rock',
        pos: const WorldPoint(-2, -2, 5),
      ),
      // Same depth: left-to-right on screen, then by id.
      WorldSprite(id: 'left', sprite: 'rock', pos: const WorldPoint(-1, 1)),
      WorldSprite(id: 'right', sprite: 'rock', pos: const WorldPoint(1, -1)),
    ];
    expect(depthSorted(items).map((s) => s.id), [
      'far',
      'hover',
      'left',
      'mid',
      'right',
      'near',
    ]);
    // A bias nudges a sprite in front.
    items.firstWhere((s) => s.id == 'far').depthBias = 100;
    expect(depthSorted(items).last.id, 'far');
  });

  test('walkers follow their path, pause, and face where they go', () {
    final w = Walker(
      id: 'w',
      walk: SpriteAnims.villagerWalk('blue'),
      idle: SpriteAnims.villagerIdle('blue'),
      path: const [WorldPoint(0, 0), WorldPoint(0, 2), WorldPoint(2, 2)],
      speed: 1,
      pauseSeconds: 0,
    );
    // Heading +z: down-left on screen, the frames' own facing.
    w.update(0.5);
    expect(w.pos.z, closeTo(0.5, 1e-9));
    expect(w.flip, isFalse);
    // Heading +x: down-right, mirrored.
    w.update(2);
    expect(w.pos.x, closeTo(0.5, 1e-9));
    expect(w.flip, isTrue);
    expect(w.nameAt(0), startsWith('villager_blue_walk_'));

    final p = Walker(
      id: 'p',
      walk: SpriteAnims.villagerWalk('pink'),
      idle: SpriteAnims.villagerIdle('pink'),
      path: const [WorldPoint(0, 0), WorldPoint(1, 0)],
      speed: 1,
      pauseSeconds: 1,
    );
    p.update(1.01); // reaches the end of segment 0 -> waypoint 1, walks on
    p.update(1.0); // reaches waypoint 0 (even): pauses
    expect(p.paused, isTrue);
    expect(p.nameAt(0), 'villager_pink_idle');
    p.update(1.1);
    expect(p.paused, isFalse);
  });

  test('glow flickers within its range; squash settles', () {
    final s = WorldSprite(
      id: 'lamp',
      sprite: 'rock',
      pos: const WorldPoint(0, 0),
    );
    for (var t = 0.0; t < 5; t += 0.05) {
      final g = s.glowAt(t);
      expect(g, inInclusiveRange(1 - s.flicker - 1e-9, 1));
    }
    s.squashAt = 1;
    final (sx, sy) = s.squashScale(1.08);
    expect(sx, greaterThan(1));
    expect(sy, lessThan(1));
    expect(s.squashScale(1.5), (1.0, 1.0));
  });

  test('revealing a district rolls the mist back and lifts silhouettes', () {
    final scene = lanternSquareDemo();
    final hall = scene.byId('lw_hall')!;
    expect(hall.silhouette, isTrue);
    expect(scene.byId('lw_sign'), isNotNull);
    scene.revealDistrict('loomworks');
    expect(hall.silhouette, isFalse);
    expect(scene.byId('lw_sign'), isNull, reason: 'the "?" sign goes');
    final mist = scene.mists.single;
    expect(mist.revealing, isTrue);
    scene.update(0.8);
    expect(mist.opacity, inExclusiveRange(0, 0.85));
    scene.update(1.0);
    expect(mist.opacity, 0);
    expect(mist.revealing, isFalse);
  });

  test('the frame budget sheds load on slow frames and recovers', () {
    final b = FrameBudget();
    expect(b.level, 3);
    final full = (b.walkerCap, b.particleCap);
    for (var i = 0; i < 60; i++) {
      b.record(30);
    }
    expect(b.level, lessThan(3));
    expect(b.walkerCap, lessThan(full.$1));
    expect(b.particleCap, lessThan(full.$2));
    for (var i = 0; i < 200; i++) {
      b.record(40);
    }
    expect(b.level, 0);
    expect(b.softGlow, isFalse);
    // A single hiccup does not change anything.
    final c = FrameBudget()..record(80);
    expect(c.level, 3);
    for (var i = 0; i < 2000; i++) {
      b.record(5);
    }
    expect(b.level, 3);
  });

  group('hit-testing the world', () {
    testWidgets('finds the front-most sprite, the mist, or the ground', (
      tester,
    ) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      final scene = lanternSquareDemo();
      await tester.runAsync(() => bank.ensure(scene.spriteNames));
      final cam = WorldCamera(centre: const WorldPoint(0, 0))
        ..viewport = const Size(360, 800);
      WorldHit at(WorldPoint p, {double lift = 0.3}) => hitTestWorld(
        scene: scene,
        bank: bank,
        camera: cam,
        p: cam.toScreen(WorldPoint(p.x, p.z, lift)),
      );

      final well = at(const WorldPoint(0, 0));
      expect(well, isA<SpriteHit>());
      expect((well as SpriteHit).sprite.id, 'well');

      final loom = at(hex(-1, -1), lift: 1.0);
      expect((loom as SpriteHit).sprite.id, 'loom_0');

      // The "?" sign sits over the mist and answers taps.
      final sign = at(
        WorldPoint(demoLockedCentre.x + 0.25, demoLockedCentre.z + 0.25),
        lift: 0.9,
      );
      expect((sign as SpriteHit).sprite.id, 'lw_sign');

      // Elsewhere in the mist: the zone (silhouettes are not tappable).
      final mist = at(
        WorldPoint(demoLockedCentre.x - 1.6, demoLockedCentre.z + 1.6),
        lift: 0,
      );
      expect(mist, isA<MistHit>());

      final ground = at(const WorldPoint(-9, 9), lift: 0);
      expect(ground, isA<GroundHit>());
      expect(ground.world.x, closeTo(-9, 1e-6));
    });

    testWidgets('a sprite in front wins over the one behind', (tester) async {
      final bank = testBank();
      addTearDown(bank.dispose);
      final scene = WorldScene(
        sprites: [
          WorldSprite(
            id: 'back',
            sprite: 'tree_pine',
            pos: const WorldPoint(0, 0),
          ),
          WorldSprite(
            id: 'front',
            sprite: 'tree_pine',
            pos: const WorldPoint(0.2, 0.2),
          ),
        ],
      );
      await tester.runAsync(() => bank.ensure(scene.spriteNames));
      final cam = WorldCamera()..viewport = const Size(360, 800);
      final hit = hitTestWorld(
        scene: scene,
        bank: bank,
        camera: cam,
        p: cam.toScreen(const WorldPoint(0.1, 0.1, 0.8)),
      );
      expect((hit as SpriteHit).sprite.id, 'front');
    });
  });
}
