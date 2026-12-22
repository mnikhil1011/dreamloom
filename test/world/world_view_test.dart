import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_painter.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

void main() {
  Future<(WorldCamera, List<WorldHit>, GlobalKey<WorldViewState>)> pumpWorld(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bank = testBank();
    addTearDown(bank.dispose);
    final scene = lanternSquareDemo();
    await preloadScene(tester, bank, scene);
    final cam = WorldCamera(centre: const WorldPoint(0, 0));
    addTearDown(cam.dispose);
    final hits = <WorldHit>[];
    final key = GlobalKey<WorldViewState>();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 800),
          disableAnimations: reduceMotion,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: WorldView(
            key: key,
            scene: scene,
            bank: bank,
            camera: cam,
            onTap: hits.add,
          ),
        ),
      ),
    );
    await settleReal(tester);
    return (cam, hits, key);
  }

  testWidgets('tapping the well reports it at once and squashes it', (
    tester,
  ) async {
    final (cam, hits, key) = await pumpWorld(tester);
    await tester.tapAt(cam.toScreen(const WorldPoint(0, 0, 0.3)));
    await tester.pump();
    expect(hits, hasLength(1));
    final hit = hits.single as SpriteHit;
    expect(hit.sprite.id, 'well');
    expect(hit.sprite.squashAt, isNotNull);
    expect(key.currentState!.particles.particles, isNotEmpty);
    for (var i = 0; i < 75; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(key.currentState!.particles.particles, isEmpty);
  });

  testWidgets('poke squashes a sprite and sparks without a tap', (
    tester,
  ) async {
    final (_, hits, key) = await pumpWorld(tester);
    key.currentState!.poke('post', count: 6);
    await tester.pump();
    expect(hits, isEmpty);
    expect(key.currentState!.widget.scene.byId('post')!.squashAt, isNotNull);
    expect(key.currentState!.particles.particles, hasLength(6));
  });

  testWidgets('dragging pans; double-tapping the ground recentres', (
    tester,
  ) async {
    final (cam, hits, _) = await pumpWorld(tester);
    const p = WorldPoint(-2, 3);
    final before = cam.toScreen(p);
    await tester.dragFrom(const Offset(180, 700), const Offset(-60, -40));
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final moved = cam.toScreen(p) - before;
    expect(moved.dx, lessThan(-25));
    expect(moved.dy, lessThan(-15));
    // Two quick taps on empty meadow fly back home.
    const empty = Offset(30, 780);
    await tester.tapAt(empty);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(empty);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(hits.whereType<GroundHit>(), hasLength(2));
    expect(cam.centre.distanceTo(cam.home), lessThan(1e-6));
  });

  testWidgets('pinch zooms within 0.6..1.6', (tester) async {
    final (cam, _, _) = await pumpWorld(tester);
    final a = await tester.startGesture(const Offset(150, 400));
    final b = await tester.startGesture(const Offset(210, 400));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-20, 0));
      await b.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await tester.pump();
    expect(cam.zoom, 1.6);
  });

  testWidgets('reduced motion keeps the world still and calm', (tester) async {
    final (cam, hits, key) = await pumpWorld(tester, reduceMotion: true);
    await tester.tapAt(cam.toScreen(const WorldPoint(0, 0, 0.3)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(hits.single, isA<SpriteHit>());
    // The painter ignores squash with reduced motion.
    final painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byKey(key),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as WorldPainter;
    expect(painter.reducedMotion, isTrue);
  });
}
