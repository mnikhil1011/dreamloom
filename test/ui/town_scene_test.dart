import 'dart:ui' as ui;

import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/town/town_fx.dart';
import 'package:dreamloom/ui/town/town_art.dart';
import 'package:dreamloom/ui/town/town_painter.dart';
import 'package:dreamloom/ui/town/town_world.dart';
import 'package:dreamloom/ui/widgets/town_scene.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The living town on screen: tapping buildings, and every purchase
/// showing up as a change in town.
void main() {
  setUpAll(() async {
    await TownArt.bake(6);
  });

  Offset onScreen(WidgetTester tester, Offset world) {
    final scene = find.byType(TownScene);
    final size = tester.getSize(scene);
    final cam = TownWorld.camera(size, tester.view.devicePixelRatio);
    return tester.getTopLeft(scene) + cam.toScreen(world);
  }

  List<FxKind> effects(WidgetTester tester) => tester
      .state<TownSceneState>(find.byType(TownScene))
      .effects
      .map((f) => f.kind)
      .toList();

  testWidgets('tapping a workshop spins its loom', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    expect(h.game.looms[0].running, isFalse);
    await tester.tapAt(
      onScreen(tester, TownWorld.plotCenter(0) + const Offset(0, -8)),
    );
    await tester.pump();
    expect(h.game.looms[0].running, isTrue);
    expect(effects(tester), contains(FxKind.tap));
  });

  testWidgets('tapping the next plot buys it when you can afford it', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(dreamlight: 10));
    await h.pump(tester);
    final plot = onScreen(tester, TownWorld.plotCenter(1));
    await tester.tapAt(plot);
    await tester.pump();
    expect(h.game.looms[1].owned, isFalse, reason: 'too poor');

    h.c.debugSetGame(h.game.copyWith(dreamlight: 1000));
    await tester.pump();
    await tester.tapAt(plot);
    await h.settle(tester);
    expect(h.game.looms[1].owned, isTrue);
    expect(effects(tester), contains(FxKind.build));
  });

  testWidgets('a far plot cannot be bought out of order', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 1e9));
    await h.pump(tester);
    await tester.tapAt(onScreen(tester, TownWorld.plotCenter(5)));
    await tester.pump();
    expect(h.game.looms[5].owned, isFalse);
  });

  testWidgets('buying, hiring and upgrading all show in town', (tester) async {
    final h = AppHarness(
      save: quietGame(dreamlight: 1e7).withLoom(0, const LoomState(level: 24)),
    );
    await h.pump(tester);
    await h.tap(tester, 'buy-0');
    expect(effects(tester), containsAll([FxKind.grow, FxKind.milestone]));
    await h.tap(tester, 'buy-0');
    expect(effects(tester), contains(FxKind.levelUp));
    await h.openTab(tester, 'Helpers');
    await h.tap(tester, 'hire-0');
    expect(effects(tester), contains(FxKind.helper));
    await h.openTab(tester, 'Upgrades');
    await h.tap(tester, 'up-0-buy');
    expect(effects(tester), contains(FxKind.upgrade));
  });

  testWidgets('reduced motion: the town changes, without the show', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(save: quietGame(dreamlight: 1000));
    await h.pump(tester);
    await h.tap(tester, 'buy-1');
    expect(h.game.looms[1].owned, isTrue);
    expect(effects(tester), isEmpty);
  });

  testWidgets('the town is big on the Town tab, smaller elsewhere', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    final big = tester.getSize(find.byType(TownScene)).height;
    await h.openTab(tester, 'Upgrades');
    await h.settle(tester);
    final small = tester.getSize(find.byType(TownScene)).height;
    expect(big, greaterThan(small * 1.8));
  });

  testWidgets('the town paints at any size and keeps moving', (tester) async {
    var g = quietGame();
    for (var i = 0; i < 8; i++) {
      g = g.withLoom(
        i,
        LoomState(
          level: [1, 30, 120, 400][i % 4],
          hasHelper: i.isEven,
          upgrades: i % 4,
        ),
      );
    }
    final clock = ValueNotifier<double>(0);
    addTearDown(clock.dispose);
    final snapshot = TownSnapshot(
      game: g,
      boosted: true,
      aurora: true,
      litFraction: 0.6,
      affordableNext: false,
      fx: [for (final k in FxKind.values) TownFx(k, k.index % 8, 0)],
    );
    Future<ui.Image> render(Size size, double t) async {
      clock.value = t;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      TownPainter(
        snapshot: snapshot,
        clock: clock,
        art: TownArt.current,
        dpr: 3,
      ).paint(canvas, size);
      return recorder.endRecording().toImage(size.width ~/ 1, size.height ~/ 1);
    }

    await tester.runAsync(() async {
      for (final size in const [
        Size(360, 295),
        Size(411, 395),
        Size(360, 150),
      ]) {
        for (final t in [0.0, 0.4, 1.3, 7.0]) {
          (await render(size, t)).dispose();
        }
      }
      // Two moments a second apart differ: things are moving.
      final a = await render(const Size(200, 160), 1);
      final b = await render(const Size(200, 160), 2);
      final pa = await a.toByteData();
      final pb = await b.toByteData();
      var diff = 0;
      for (var i = 0; i < pa!.lengthInBytes; i += 4) {
        if (pa.getUint32(i) != pb!.getUint32(i)) diff++;
      }
      expect(diff, greaterThan(200));
      a.dispose();
      b.dispose();
    });
  });

  testWidgets('the town animates, and stops asking for frames with reduced '
      'motion, then carries on where it stopped', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester, animateScene: true);
    TownSceneState scene() =>
        tester.state<TownSceneState>(find.byType(TownScene));
    expect(scene().ticking, isTrue);
    await tester.pump(const Duration(seconds: 2));
    final before = scene().clock;
    expect(before, greaterThan(1));

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    expect(scene().ticking, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(scene().clock, before, reason: 'the town holds still');

    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await tester.pump();
    expect(scene().ticking, isTrue);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(scene().clock, greaterThan(before + 0.5), reason: 'no freeze');
    // Leave no frame callbacks behind.
    await tester.pumpWidget(const SizedBox());
  });
}
