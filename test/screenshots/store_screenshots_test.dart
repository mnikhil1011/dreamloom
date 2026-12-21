import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/town/town_painter.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Renders the six store screenshots (1080 x 1920) from the real game
/// with the real font. Files are written to store/screenshots/ only when
/// CAPTURE_SCREENSHOTS=1, e.g.
///   CAPTURE_SCREENSHOTS=1 flutter test test/screenshots
/// Without it, the test still renders every shot and checks its size.
void main() {
  final write = Platform.environment['CAPTURE_SCREENSHOTS'] == '1';

  setUpAll(() async {
    for (final (family, asset) in [
      ('Baloo2', 'assets/fonts/Baloo2.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)..addFont(rootBundle.load(asset));
      await loader.load();
    }
    await TownAtlas.load();
  });

  Future<void> shoot(WidgetTester tester, String name) async {
    // SVGs decode asynchronously; give them real time to finish.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('screen')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      expect(image.width, 1080);
      expect(image.height, 1920);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    expect(bytes, isNotNull);
    if (write) {
      File('store/screenshots/$name.png').writeAsBytesSync(bytes!);
    }
  }

  GameState midGame() {
    var g = quietGame(dreamlight: 8.42e9).copyWith(
      stars: 145,
      moonstones: 14,
      dawnCount: 1,
      totalEarned: 3.1e10,
      looms: const [
        LoomState(level: 182, hasHelper: true, upgrades: 3, running: true),
        LoomState(
          level: 96,
          hasHelper: true,
          upgrades: 2,
          running: true,
          progress: 0.2,
        ),
        LoomState(
          level: 88,
          hasHelper: true,
          upgrades: 2,
          running: true,
          progress: 0.5,
        ),
        LoomState(
          level: 61,
          hasHelper: true,
          upgrades: 1,
          running: true,
          progress: 3,
        ),
        LoomState(
          level: 52,
          hasHelper: true,
          upgrades: 1,
          running: true,
          progress: 9,
        ),
        LoomState(level: 33, hasHelper: true, running: true, progress: 20),
        LoomState(level: 14, running: true, progress: 40),
        LoomState(),
      ],
    );
    return Engine.addBoost(g, appStart, 3.5);
  }

  const size = (width: 360.0, height: 640.0);

  testWidgets('1 town at night', (tester) async {
    final h = AppHarness(
      save: midGame().copyWith(nightmareLeft: 14, nightmareCount: 3),
    );
    await h.pump(tester, width: size.width, height: size.height);
    await shoot(tester, '1_town');
  });

  testWidgets('2 first minutes', (tester) async {
    final t = appStart;
    var g = GameState.initial(t.millisecondsSinceEpoch).copyWith(
      dreamlight: 61,
      looms: const [
        LoomState(level: 6, running: true, progress: 0.6),
        LoomState(),
        LoomState(),
        LoomState(),
        LoomState(),
        LoomState(),
        LoomState(),
        LoomState(),
      ],
      stats: const Stats(taps: 30),
    );
    g = g.copyWith(tutorialStep: 2);
    final h = AppHarness(save: g);
    await h.pump(tester, width: size.width, height: size.height);
    await shoot(tester, '2_first_minutes');
  });

  testWidgets('3 helpers', (tester) async {
    final h = AppHarness(save: midGame());
    await h.pump(tester, width: size.width, height: size.height);
    await h.openTab(tester, 'Helpers');
    await shoot(tester, '3_helpers');
  });

  testWidgets('4 upgrades', (tester) async {
    final h = AppHarness(save: midGame());
    await h.pump(tester, width: size.width, height: size.height);
    await h.openTab(tester, 'Upgrades');
    await shoot(tester, '4_upgrades');
  });

  testWidgets('5 dawn', (tester) async {
    final h = AppHarness(save: midGame().copyWith(totalEarned: 7e7 * 32 * 32));
    await h.pump(tester, width: size.width, height: size.height);
    await h.openTab(tester, 'Dawn');
    await shoot(tester, '5_dawn');
  });

  testWidgets('6 welcome back', (tester) async {
    final h = AppHarness(
      save: midGame().copyWith(
        lastSeenMs: appStart
            .subtract(const Duration(hours: 3, minutes: 12))
            .millisecondsSinceEpoch,
      ),
    );
    await h.pump(tester, width: size.width, height: size.height);
    await shoot(tester, '6_welcome_back');
  });
}
