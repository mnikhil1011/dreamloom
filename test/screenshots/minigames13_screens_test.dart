import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/companions/active_companion_overlay.dart';
import 'package:dreamloom/ui/companions/companion_nook.dart';
import 'package:dreamloom/ui/companions/hatch_animation.dart';
import 'package:dreamloom/ui/guide/luma_bubble.dart';
import 'package:dreamloom/ui/minigames/bottle_logic.dart';
import 'package:dreamloom/ui/minigames/bottle_screen.dart';
import 'package:dreamloom/ui/minigames/mini_art.dart';
import 'package:dreamloom/ui/minigames/minigame_play.dart';
import 'package:dreamloom/ui/minigames/minigames_sheet.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_logic.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dreamloom/game/model/game_state.dart';

import '../helpers/fixtures.dart';
import '../minigames/mini_harness.dart';
import '../world/world_test_utils.dart';

/// The 1.3 minigames and Companion Nook at phone size (1080x2400 at 3x).
/// Writes docs/screens13/minigames_*.png and nook_*.png with
/// CAPTURE_SCREENSHOTS=1; without it every shot still renders.
void main() {
  setUpAll(loadFonts);

  late MiniArt art;
  setUp(() {
    art = MiniArt(loader: fileLoader);
    MiniArt.instance = art;
  });

  Future<void> preload(WidgetTester tester, Iterable<String> sprites) =>
      tester.runAsync(() => art.ensure(sprites));

  Future<void> precache(WidgetTester tester, List<String> assets) async {
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      for (final a in assets) {
        await precacheImage(AssetImage(a), ctx);
      }
    });
  }

  /// Wraps the app in a capture boundary.
  Future<MiniHarness> app(
    WidgetTester tester,
    Widget home, {
    GameState? game,
  }) async {
    final h = MiniHarness(game ?? edgeGame());
    addTearDown(h.dispose);
    await h.pump(tester, home, size: const Size(360, 800));
    return h;
  }

  testWidgets('minigames sheet', (tester) async {
    var g = edgeGame();
    g = Engine.startMinigame(g, 'nightmare_run', t0);
    g = Engine.finishMinigame(g, 'nightmare_run', 640, t0).state;
    g = Engine.startMinigame(g, 'bottle', t0);
    g = Engine.finishMinigame(g, 'bottle', 7, t0).state;
    final h = await app(
      tester,
      Opener((c, r) => showMinigamesSheet(c, r)),
      game: g,
    );
    h.clock.advance(const Duration(seconds: 75));
    await precache(tester, [
      for (var t = 1; t <= 3; t++) ...[
        'assets/3d/webp/edge/watchtower_$t.webp',
        'assets/3d/webp/edge/nightmare_lab_$t.webp',
      ],
      'assets/3d/webp/hill/luma_perch.webp',
      'assets/3d/webp/hill/observatory_closed.webp',
      'assets/3d/webp/market/market_awning.webp',
      'assets/3d/webp/loomworks/machine_bottler.webp',
      lumaPortraitHappyAsset,
    ]);
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester, n: 12);
    await tester.tap(find.byKey(const Key('mg-how-nightmare_run')));
    await frames(tester, n: 8);
    await settleReal(tester);
    await capture(tester, const Key('shot'), 'minigames_sheet');
  });

  testWidgets('Nightmare Run mid-game', (tester) async {
    await preload(tester, MiniSprites.run);
    await app(tester, NightmareRunScreen(random: DartRandomSource(4)));
    final s = tester.state<NightmareRunState>(find.byType(NightmareRunScreen));
    // Play 22 seconds with a steady hand, then pose a near miss.
    var t = 0.0;
    while (t < 22) {
      final next = s.run.objects
          .where((o) => o.kind == RunThing.mote && o.y < s.run.playerY)
          .fold<RunObject?>(null, (a, o) => a == null || o.y > a.y ? o : a);
      if (next != null) s.run.steer(next.x);
      s.advance(1 / 60);
      t += 1 / 60;
    }
    s.run.invulnerable = 0;
    await tester.pump();
    await capture(tester, const Key('shot'), 'minigames_run');
  });

  testWidgets('Nightmare Run result', (tester) async {
    await preload(tester, MiniSprites.run);
    await app(tester, NightmareRunScreen(random: DartRandomSource(4)));
    final s = tester.state<NightmareRunState>(find.byType(NightmareRunScreen));
    for (var i = 0; i < 120; i++) {
      s.advance(1 / 60);
    }
    s.run.score = 940;
    s.finishNow();
    await frames(tester, n: 6);
    await capture(tester, const Key('shot'), 'minigames_run_result');
  });

  testWidgets('Bottle the Nightmare', (tester) async {
    await preload(tester, MiniSprites.bottle);
    await app(tester, BottleScreen(random: DartRandomSource(3)));
    final s = tester.state<BottleState>(find.byType(BottleScreen));
    var t = 0.0;
    var caught = 0;
    // Bottle five on the beat, then wait for three to drift about.
    while (t < 30) {
      for (final d in s.game.drifters.toList()) {
        if (d.state != DrifterState.drifting) continue;
        final r = s.game.ringOf(d);
        if (r <= 1.05 && r >= 0.95 && caught < 5) {
          s.game.tap(d.x, d.y);
          caught++;
        }
      }
      s.advance(1 / 60);
      t += 1 / 60;
      final drifting = s.game.drifters
          .where((d) => d.state == DrifterState.drifting)
          .toList();
      if (caught >= 5 &&
          drifting.length >= 3 &&
          drifting.any((d) {
            final r = s.game.ringOf(d);
            return r > 0.9 && r < 1.3;
          })) {
        break;
      }
    }
    await frames(tester, n: 10);
    await capture(tester, const Key('shot'), 'minigames_bottle');
  });

  GameState nookGame() {
    var g = edgeGame();
    g = g.copyWith(
      skills: {...g.skills, 'help_kin'},
      companions: g.companions.copyWith(
        levels: {'boo_hum': 3, 'puddlemoth': 1, 'starwing': 2, 'snorebat': 1},
        active: ['boo_hum', 'starwing'],
        essence: 42,
        nook: [
          t0.millisecondsSinceEpoch - 1000,
          t0.add(const Duration(hours: 5)).millisecondsSinceEpoch,
        ],
      ),
    );
    return g;
  }

  List<String> portraits() => [
    for (final c in Companions.all) MiniSprites.companionPortraitAsset(c.id),
  ];

  testWidgets('Companion Nook grid', (tester) async {
    await preload(tester, [
      for (final c in Companions.all) ...MiniSprites.companionFloat(c.id),
    ]);
    await app(
      tester,
      Stack(
        children: [
          Opener((c, r) => showCompanionNook(c, r)),
          const Positioned.fill(child: ActiveCompanionOverlay(animate: false)),
        ],
      ),
      game: nookGame(),
    );
    await precache(tester, portraits());
    await capture(tester, const Key('shot'), 'nook_overlay');
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester, n: 12);
    await settleReal(tester);
    await capture(tester, const Key('shot'), 'nook_grid');
  });

  testWidgets('companion detail', (tester) async {
    await app(
      tester,
      Opener((c, r) => showCompanionDetail(c, 'boo_hum')),
      game: nookGame(),
    );
    await precache(tester, portraits());
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester, n: 12);
    await settleReal(tester);
    await capture(tester, const Key('shot'), 'nook_detail');
  });

  testWidgets('hatch moment', (tester) async {
    final g = nookGame();
    await app(
      tester,
      Opener(
        (c, r) => showHatchReveal(c, HatchResult(g, const ['halo_drift'])),
      ),
      game: g,
    );
    await precache(tester, portraits());
    await tester.tap(find.byKey(const Key('open')));
    // The egg shaking, cracks glowing.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1620));
    await settleReal(tester, ms: 100);
    await capture(tester, const Key('shot'), 'nook_hatch');
    await tester.pump(const Duration(seconds: 2));
    await frames(tester, n: 10);
    await capture(tester, const Key('shot'), 'nook_hatch_reveal');
  });

  testWidgets('result panel medal sizes stay readable', (tester) async {
    await app(
      tester,
      const Scaffold(
        body: Center(child: TierMedal(tier: MinigameTier.gold, size: 90)),
      ),
    );
    expect(find.byType(TierMedal), findsOneWidget);
  });
}
