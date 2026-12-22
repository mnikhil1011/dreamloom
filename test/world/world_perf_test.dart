import 'dart:ui' as ui;

import 'package:dreamloom/ui/world/frame_budget.dart';
import 'package:dreamloom/ui/world/lantern_square_demo.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:dreamloom/ui/world/sprite_catalog.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:dreamloom/ui/world/world_effects.dart';
import 'package:dreamloom/ui/world/world_painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'world_test_utils.dart';

/// Memory per district and frame time of the demo scene. The numbers are
/// printed for the 1.3 report; the asserts are generous ceilings.
void main() {
  testWidgets('memory per district fits a 2 GB phone', (tester) async {
    final rows = <String>[];
    for (final scale in [1.0, 0.8, 0.625]) {
      final common = testBank(decodeScale: scale);
      await tester.runAsync(() => common.ensure(commonSprites));
      final base = common.bytesInUse;
      common.dispose();
      rows.add('scale $scale  common: ${_mb(base)}');
      for (final d in WorldDistrict.values) {
        final bank = testBank(decodeScale: scale);
        await tester.runAsync(() => bank.ensure(districtSprites[d]!));
        rows.add('scale $scale  ${d.name}: ${_mb(bank.bytesInUse)}');
        if (scale == SpriteQuality.low.decodeScale) {
          // Low-memory budget: the common set plus every sprite (all
          // tiers) of any one district.
          expect(
            base + bank.bytesInUse,
            lessThan(SpriteQuality.low.budgetBytes),
            reason: d.name,
          );
        }
        bank.dispose();
      }
    }
    // ignore: avoid_print
    print('Sprite memory (atlases, decoded RGBA):\n  ${rows.join('\n  ')}');
  });

  testWidgets('demo scene frame time', (tester) async {
    final bank = testBank();
    addTearDown(bank.dispose);
    final scene = lanternSquareDemo();
    await preloadScene(tester, bank, scene);
    final mist = await tester.runAsync(
      () => bank.loadStandalone('fx_mist_tile'),
    );
    final cam = WorldCamera(centre: const WorldPoint(1.7, 1.1), zoom: 1.15);
    final stats = WorldPaintStats();
    const size = Size(360, 800);
    const dpr = 3.0;
    final budget = FrameBudget();
    final fireflies = Fireflies(radius: 11);
    final particles = ParticleSystem()
      ..burst(const WorldPoint(0, 0), count: 40);
    var t = 0.0;
    final painter = WorldPainter(
      scene: scene,
      bank: bank,
      camera: cam,
      clock: () => t,
      budget: budget,
      fireflies: fireflies,
      particles: particles,
      mistTile: mist,
      stats: stats,
    );
    var record = 0.0, raster = 0.0;
    const frames = 30;
    await tester.runAsync(() async {
      for (var i = 0; i < frames + 3; i++) {
        t += 1 / 60;
        scene.update(1 / 60);
        particles.update(1 / 60);
        final sw = Stopwatch()..start();
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec)..scale(dpr);
        painter.paint(canvas, size);
        final pic = rec.endRecording();
        final r = sw.elapsedMicroseconds / 1000;
        sw.reset();
        final img = await pic.toImage(1080, 2400);
        final ras = sw.elapsedMicroseconds / 1000;
        img.dispose();
        pic.dispose();
        if (i >= 3) {
          record += r;
          raster += ras;
        }
      }
    });
    mist?.dispose();
    final rec = record / frames, ras = raster / frames;
    // ignore: avoid_print
    print(
      'Demo scene 1080x2400: record ${rec.toStringAsFixed(2)} ms, '
      'CPU raster ${ras.toStringAsFixed(1)} ms (software Skia, no GPU), '
      '${stats.sprites} sprites, ${stats.culled} culled, '
      '${stats.drawCalls} draw calls, bank ${_mb(bank.bytesInUse)}',
    );
    expect(rec, lessThan(8), reason: 'building the frame stays cheap');
    expect(stats.drawCalls, lessThan(120));
  });
}

String _mb(int bytes) => '${(bytes / 1048576).toStringAsFixed(1)} MB';
