import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:dreamloom/ui/companions/companion_nook.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/ui/islands/sea/dive_screen.dart';
import 'package:dreamloom/ui/minigames/mini_art.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:dreamloom/ui/widgets/murmur_ticker.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../home/home_test_utils.dart';
import '../islands/dunes_test_utils.dart';
import '../islands/garden_test_utils.dart';
import '../islands/sea_test_utils.dart';
import '../world/world_test_utils.dart';

/// The eight store pictures (1080 x 1920): the running game with its real
/// font, and a caption above it. Written to store/screenshots/ only with
///   CAPTURE_SCREENSHOTS=1 flutter test test/screenshots/store_screenshots_test.dart
/// Without it, the test still renders every one and checks its size.
void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  // The game's part of the picture: 984 x 1624 px.
  const screen = Size(410, 676);
  const caption = 236.0;

  Future<AppHarness> open(WidgetTester tester, GameState save) async {
    await tester.runAsync(loadFonts);
    final bank = testBank();
    await preloadTown(tester, bank, save);
    final h = AppHarness(save: save, asIs: true, sprites: () => bank);
    await h.pump(tester, width: screen.width, height: screen.height);
    h.c.dismissChest();
    h.c.clearMessage();
    // The news line is closed, as a player would.
    final news = find.descendant(
      of: find.byType(MurmurTicker),
      matching: find.byIcon(Icons.close_rounded),
    );
    if (news.evaluate().isNotEmpty) {
      await tester.tap(news.first, warnIfMissed: false);
    }
    await settleReal(tester, ms: 500);
    await h.settle(tester, frames: 20);
    return h;
  }

  Future<void> shoot(WidgetTester tester, String name, String words) async {
    for (var i = 0; i < 4; i++) {
      await settleReal(tester, ms: 300);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(tester.takeException(), isNull);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('screen')),
    );
    await tester.runAsync(() async {
      final game = await boundary.toImage(pixelRatio: 2.4);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      const all = Rect.fromLTWH(0, 0, 1080, 1920);
      c.drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A2E7A), Color(0xFF1A1440)],
          ).createShader(all),
      );
      final p = TextPainter(
        text: TextSpan(
          text: words,
          style: const TextStyle(
            fontFamily: 'Baloo2',
            fontWeight: FontWeight.w700,
            fontSize: 74,
            height: 1.05,
            color: Color(0xFFFFF1CF),
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 960);
      expect(p.height, lessThan(caption - 20), reason: words);
      p.paint(c, Offset((1080 - p.width) / 2, (caption - p.height) / 2 + 8));
      const frame = Rect.fromLTWH(48, caption, 984, 1624);
      final round = RRect.fromRectAndRadius(frame, const Radius.circular(44));
      c.drawRRect(
        round.inflate(6),
        Paint()..color = const Color(0xFFFFD98A).withValues(alpha: 0.75),
      );
      c.save();
      c.clipRRect(round);
      c.drawImageRect(
        game,
        Rect.fromLTWH(0, 0, game.width * 1.0, game.height * 1.0),
        frame,
        Paint()..filterQuality = FilterQuality.medium,
      );
      c.restore();
      final out = await rec.endRecording().toImage(1080, 1920);
      if (captureScreens) {
        final data = await out.toByteData(format: ui.ImageByteFormat.png);
        File('store/screenshots/$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      }
      game.dispose();
      out.dispose();
    });
  }

  /// Some days in: every keeper hired, buildings well on their way.
  GameState town({int level = 60}) {
    final g = atSea(seaMid, there: false);
    return withTown(
      g.copyWith(
        dreamlight: 8.42e9,
        totalEarned: 3.1e11,
        stars: 145,
        moonstones: 214,
        launch: const LaunchState(surveys: {3, 10}),
        dawnCount: 4,
        looms: [
          for (var i = 0; i < 8; i++)
            LoomState(
              level: level + 40 - i * 9,
              hasHelper: true,
              upgrades: i < 4 ? 2 : 1,
              running: true,
              progress: i * 0.7,
            ),
        ],
        companions: const CompanionsState(
          levels: {'boo_hum': 3, 'puddlemoth': 2, 'starwing': 2},
          active: ['boo_hum', 'starwing'],
        ),
      ),
      keepers: true,
    );
  }

  testWidgets('1 the town', (tester) async {
    await open(tester, town());
    await shoot(tester, '1_town', 'Spin dreams for\na sleeping town');
  });

  testWidgets('2 a dive', (tester) async {
    final h = await open(tester, atSea(seaMid));
    await h.tap(tester, 'dive');
    await h.settle(tester, frames: 10);
    final d = tester.state<DiveScreenState>(find.byType(DiveScreen));
    // Down until a whale comes by.
    for (var i = 0; i < 4000 && !d.run.over; i++) {
      d.advance(0.1);
      for (final f in d.run.water) {
        if (d.run.visible(f)) d.run.grab(f);
      }
      final e = d.run.event;
      if (e?.kind == DiveEventKind.whale && d.run.time > e!.at + 2) break;
    }
    d.ping();
    await tester.pump();
    await shoot(tester, '2_sleepsea', 'Dive to the bottom\nof all dreams');
  });

  testWidgets('3 the garden', (tester) async {
    await open(tester, inGarden(gardenLate));
    await shoot(tester, '3_stargarden', 'Grow wishing stars\nabove the clouds');
  });

  testWidgets('4 the dunes', (tester) async {
    await open(tester, inDunes(dunesMid));
    await shoot(tester, '4_dunes', 'Send caravans\nthrough the sleep sand');
  });

  testWidgets('5 the companions', (tester) async {
    final g = town().copyWith(
      companions: CompanionsState(
        levels: {
          for (final (i, c) in Companions.all.indexed)
            if (i % 5 != 4) c.id: 1 + i % Companions.maxLevel,
        },
        active: const ['boo_hum', 'starwing'],
        essence: 42,
      ),
    );
    await open(tester, g);
    final ctx = tester.element(find.byType(WorldHome));
    await tester.runAsync(() async {
      for (final c in Companions.all) {
        await precacheImage(
          AssetImage(MiniSprites.companionPortraitAsset(c.id)),
          ctx,
        );
      }
    });
    unawaited(showGameSheet<void>(ctx, (_) => const CompanionNookSheet()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(
      find.byType(CompanionNookSheet),
      const Offset(0, -330),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(seconds: 1));
    await shoot(tester, '5_companions', 'Take in companions\nof every kind');
  });

  testWidgets('6 a new look', (tester) async {
    final h = await open(tester, town());
    tester.state<WorldHomeState>(find.byType(WorldHome)).openCard('well');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'card-album');
    await settleReal(tester, ms: 600);
    await h.settle(tester);
    await shoot(tester, '6_new_look', 'Watch every\nbuilding grow up');
  });

  testWidgets('7 welcome back', (tester) async {
    await open(
      tester,
      town().copyWith(
        lastSeenMs: appStart
            .subtract(const Duration(hours: 7, minutes: 12))
            .millisecondsSinceEpoch,
      ),
    );
    await shoot(
      tester,
      '7_welcome_back',
      'It keeps dreaming\nwhile you’re away',
    );
  });

  testWidgets('8 the world map', (tester) async {
    final g = inDunes(dunesMid, there: false);
    final h = await open(
      tester,
      town().copyWith(
        islands: g.islands.copyWith(boatRepaired: true, bottleRead: true),
      ),
    );
    final ctx = tester.element(find.byType(WorldHome));
    await tester.runAsync(() async {
      for (final n in ['town', 'sleepsea', 'stargarden', 'dunes']) {
        await precacheImage(AssetImage(IslandPic.asset('map_$n')), ctx);
      }
    });
    await h.tap(tester, 'islands-button');
    await h.settle(tester, frames: 20);
    await shoot(tester, '8_world_map', 'One town,\nthree islands');
  });
}
