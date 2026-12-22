import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/town/town_art.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Renders the content screens (towns, Journal, Moon Tree, missions,
/// collections, Harbour, event) to docs/screens/ for reviews, only with
/// CAPTURE_SCREENSHOTS=1. Without it every shot still renders.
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
    await TownArt.bake(6);
  });

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    double pixelRatio = 3,
  }) async {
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
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    expect(bytes, isNotNull);
    if (write) {
      Directory('docs/screens').createSync(recursive: true);
      File('docs/screens/$name.png').writeAsBytesSync(bytes!);
    }
  }

  GameState veteran({int town = 0}) {
    final installed = appStart.subtract(const Duration(days: 9));
    var g = quietGame(dreamlight: 4.2e9).copyWith(
      town: town,
      stars: 230,
      moonstones: 40,
      dawnCount: 32,
      shards: 140,
      installMs: installed.millisecondsSinceEpoch,
      totalEarned: 5e12,
      skills: {for (final n in MoonTree.nodes.where((n) => n.tier <= 1)) n.id},
      collection: {for (final d in Collections.allDreams.take(9)) d.id},
      looms: [
        for (var i = 0; i < 8; i++)
          LoomState(
            level: 140 - i * 15,
            hasHelper: i < 6,
            upgrades: i < 3 ? 2 : 0,
            running: true,
            progress: 0.3,
          ),
      ],
    );
    g = Engine.refreshMissions(g, appStart);
    return g;
  }

  const w = 360.0;
  const hgt = 640.0;

  Future<AppHarness> open(
    WidgetTester tester,
    GameState g, {
    double width = w,
    double height = hgt,
    double textScale = 1,
  }) async {
    final h = AppHarness(save: g);
    await h.pump(tester, width: width, height: height, textScale: textScale);
    return h;
  }

  Future<void> journal(WidgetTester tester, AppHarness h, String tile) async {
    await tester.tap(find.byTooltip('Journal'));
    await h.settle(tester);
    if (tile.isNotEmpty) await h.tap(tester, tile);
  }

  testWidgets('dawn and the town picker', (tester) async {
    final h = await open(tester, veteran());
    await h.openTab(tester, 'Dawn');
    await shoot(tester, 'c1_dawn_towns');
  });

  testWidgets('journal', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, '');
    await shoot(tester, 'c2_journal');
  });

  testWidgets('moon tree', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, 'journal-tree');
    await shoot(tester, 'c3_moon_tree');
  });

  testWidgets('missions', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, 'journal-missions');
    await shoot(tester, 'c4_missions');
  });

  testWidgets('collections', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, 'journal-collections');
    await shoot(tester, 'c5_collections');
  });

  testWidgets('achievements', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, 'journal-achievements');
    await shoot(tester, 'c6_achievements');
  });

  testWidgets('harbour home', (tester) async {
    await open(tester, veteran(town: 1));
    await shoot(tester, 'c7_harbour_home');
  });

  testWidgets('helpers with cards', (tester) async {
    final h = await open(tester, veteran());
    await h.openTab(tester, 'Helpers');
    await shoot(tester, 'c8_helpers_cards');
  });

  testWidgets('event preview', (tester) async {
    final h = await open(tester, veteran());
    await journal(tester, h, 'event-preview');
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester);
    await h.tap(tester, 'event-banner');
    await shoot(tester, 'c9_event');
  });

  // Large screens ignore the portrait lock (Android 16+, 600 dp and up),
  // and split screen can make any window short and wide.
  testWidgets('landscape tablet', (tester) async {
    await open(tester, veteran(), width: 1280, height: 800);
    await shoot(tester, 'c10_landscape_tablet', pixelRatio: 1.5);
  });

  testWidgets('unfolded foldable', (tester) async {
    final h = await open(tester, veteran(), width: 884, height: 1104);
    await h.openTab(tester, 'Helpers');
    await shoot(tester, 'c11_foldable_helpers', pixelRatio: 1.5);
  });

  testWidgets('landscape phone window', (tester) async {
    await open(tester, veteran(), width: 915, height: 412);
    await shoot(tester, 'c12_landscape_phone', pixelRatio: 2);
  });

  testWidgets('small phone at 2x text', (tester) async {
    await open(tester, veteran(), width: 320, height: 568, textScale: 2);
    await shoot(tester, 'c13_small_phone_2x');
  });
}
