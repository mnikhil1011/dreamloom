import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/ui/guide/guide_overlay.dart';
import 'package:dreamloom/ui/guide/intro_story.dart';
import 'package:dreamloom/ui/guide/lesson_player.dart';
import 'package:dreamloom/ui/guide/luma_bubble.dart';
import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:dreamloom/ui/world/frame_budget.dart';
import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_painter.dart';
import 'package:dreamloom/ui/world/world_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../world/world_test_utils.dart';

/// The 1.3 world UI at phone size (1080x2400 at 3x). Writes
/// docs/screens14/*.png (1.4) with CAPTURE_SCREENSHOTS=1; without it every shot
/// still renders and is checked for size.
void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> precache(WidgetTester tester, List<String> assets) async {
    final ctx = tester.element(find.byKey(const Key('shot')));
    await tester.runAsync(() async {
      for (final a in assets) {
        await precacheImage(AssetImage(a), ctx);
      }
    });
  }

  testWidgets('world demo: Lantern Square with the Loomworks under mist', (
    tester,
  ) async {
    phone(tester);
    final bank = testBank();
    addTearDown(bank.dispose);
    final scene = lanternSquareDemo();
    // Step the walkers so they are mid-stride.
    scene.update(2.3);
    await preloadScene(tester, bank, scene);
    final camera = WorldCamera(centre: const WorldPoint(1.7, 1.1), zoom: 1.15);
    final stats = WorldPaintStats();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: const Key('shot'),
          child: WorldView(
            scene: scene,
            bank: bank,
            camera: camera,
            frozenTime: 2.3,
            stats: stats,
            budget: FrameBudget(),
          ),
        ),
      ),
    );
    await settleReal(tester);
    final size = await capture(tester, const Key('shot'), 'world_demo');
    expect(size, const Size(1080, 2400));
    expect(stats.sprites, greaterThan(25));
  });

  testWidgets('intro story frames', (tester) async {
    phone(tester);
    final key = GlobalKey<IntroStoryState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const Key('shot'),
          child: IntroStory(key: key, onDone: () {}),
        ),
      ),
    );
    await precache(tester, [
      for (var i = 0; i < storyFrames.length; i++) storyAsset(i),
      lumaPortraitAsset,
      lumaPortraitHappyAsset,
    ]);
    for (var i = 0; i < storyFrames.length; i++) {
      // Let the line type out and the picture drift a little.
      for (var k = 0; k < 30; k++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settleReal(tester, ms: 100);
      expect(key.currentState!.frame, i);
      final size = await capture(tester, const Key('shot'), 'intro_${i + 1}');
      expect(size, const Size(1080, 2400));
      if (i < storyFrames.length - 1) {
        await tester.tapAt(const Offset(180, 200));
        await tester.pump();
      }
    }
  });

  testWidgets('guide overlay pointing at the Moon Well', (tester) async {
    phone(tester);
    final bank = testBank();
    addTearDown(bank.dispose);
    final scene = lanternSquareDemo();
    scene.update(2.3);
    await preloadScene(tester, bank, scene);
    final camera = WorldCamera(centre: const WorldPoint(-0.4, -0.4), zoom: 1.2);
    final worldKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const Key('shot'),
          child: LessonPlayer(
            steps: lessonSteps(
              lessons['well']!,
              GuideTargets.world(
                worldKey: worldKey,
                camera: camera,
                point: const WorldPoint(0, 0),
                radius: 70,
                lift: 0.55,
              ),
            ),
            child: WorldView(
              key: worldKey,
              scene: scene,
              bank: bank,
              camera: camera,
              frozenTime: 2.3,
            ),
          ),
        ),
      ),
    );
    await precache(tester, [lumaPortraitAsset, lumaPortraitHappyAsset]);
    await settleReal(tester);
    for (var k = 0; k < 40; k++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settleReal(tester, ms: 100);
    await capture(tester, const Key('shot'), 'guide_well_1');
    // Second line, then the "now you try" prompt.
    await tester.tapAt(const Offset(180, 120));
    for (var k = 0; k < 40; k++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture(tester, const Key('shot'), 'guide_well_2');
  });
}
