// The 1.4 changes from the owner's feedback: a tap does the station's
// job (the card opens from its badge or a long press, in three sizes),
// queued taps and ready bubbles, edge arrows, closable chips, the
// resource explainers, the building looks, and the QA fixes, checked at
// 320 dp, in landscape, at 2x text and with reduced motion.
import 'dart:io';

import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/world/world_scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

WorldHomeState _w(WidgetTester tester) =>
    tester.state<WorldHomeState>(find.byType(WorldHome));

HomeController _home(WidgetTester tester) => _w(tester).widget.home;

final _panel = find.byKey(const Key('station-panel'));

/// Six minutes in: the Post is open and there is something to upgrade.
GameState _early({double dreamlight = 0}) {
  final g = playedFor(const Duration(minutes: 6));
  // The daily chest is claimed: no pop-up over the town. Everything is
  // still worked by hand (the harness hires keepers for helper looms).
  return Engine.claimChest(g, appStart).copyWith(
    dreamlight: dreamlight,
    stars: g.stars,
    looms: [for (final l in g.looms) l.copyWith(hasHelper: false)],
  );
}

void main() {
  group('M1: a tap does the job, the card opens on purpose', () {
    testWidgets('a station tap draws moonlight and opens no card', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(h.game.well.running, isFalse);
      await h.tapMap(tester, 'well');
      expect(h.game.well.running, isTrue);
      expect(_panel, findsNothing);
    });

    testWidgets('the badge opens the card; gold when affordable', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame(dreamlight: 1e6));
      await h.pump(tester);
      final fx = _w(tester).town.scene.byId('well')!.fx!;
      expect(fx.badge, isTrue);
      expect(fx.badgeGold, isTrue);
      await h.openCard(tester, 'well');
      expect(_panel, findsOneWidget);
      // Opening the card did not draw.
      expect(h.game.well.running, isFalse);
    });

    testWidgets('a hold offers the card; with a keeper it opens at once', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final w = _w(tester);
      final top = tester.getTopLeft(find.byType(WorldHome));
      _home(tester).camera.panBy(const Offset(205, 430) - w.screenOf('well')!);
      await tester.pump();
      final spot = top + w.screenOf('well')!;
      await tester.longPressAt(spot);
      await h.settle(tester, frames: 4);
      expect(h.game.well.running, isTrue);
      expect(find.byKey(const Key('hold-open-card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('hold-open-card')));
      await h.settle(tester);
      expect(_panel, findsOneWidget);
      _home(tester).select(null);
      h.c.debugSetGame(
        h.game.withStation(StationId.well, h.game.well.copyWith(keeper: true)),
      );
      await h.settle(tester);
      await tester.longPressAt(top + w.screenOf('well')!);
      await h.settle(tester);
      expect(_panel, findsOneWidget);
    });

    testWidgets('holding the well fills the queue, then stops on lift', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final w = _w(tester);
      final top = tester.getTopLeft(find.byType(WorldHome));
      _home(tester).camera.panBy(const Offset(205, 430) - w.screenOf('well')!);
      await tester.pump();
      final finger = await tester.startGesture(top + w.screenOf('well')!);
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(h.game.well.queued, 3);
      final taps = h.game.stats.taps;
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      expect(h.game.stats.taps, taps);
      // The offer goes away by itself.
      await tester.pump(const Duration(seconds: 3));
      await h.settle(tester);
      expect(find.byKey(const Key('hold-open-card')), findsNothing);
    });

    testWidgets('full, peek and closed; the size is remembered', (
      tester,
    ) async {
      // 1080x2400 at 2.625: 411x914 dp.
      final h = AppHarness(save: _early());
      await h.pump(tester, width: 411, height: 914);
      final w = _w(tester);
      w.openCard('well');
      await h.settle(tester);
      expect(find.byKey(const Key('panel-peek')), findsOneWidget);
      await h.tap(tester, 'panel-peek');
      expect(_home(tester).panelSize, PanelSize.peek);
      expect(find.byKey(const Key('card-peek-well')), findsOneWidget);
      final peek = tester.getRect(_panel.last);
      expect(peek.height, lessThanOrEqualTo(914 * 0.15));
      expect(peek.height, greaterThan(60));
      // The map still takes taps above the strip.
      expect(h.game.well.running, isFalse);
      await h.tapMap(tester, 'well');
      expect(h.game.well.running, isTrue);
      // Closed, then another card opens at peek again.
      await h.tap(tester, 'card-close');
      expect(_panel, findsNothing);
      w.openCard('post');
      await h.settle(tester);
      expect(find.byKey(const Key('card-peek-post')), findsOneWidget);
      // Back to full with the chevron.
      await h.tap(tester, 'panel-full');
      expect(_home(tester).panelSize, PanelSize.full);
      expect(find.byKey(const Key('panel-peek')), findsOneWidget);
    });

    testWidgets('a swipe down shrinks the card, a swipe up grows it', (
      tester,
    ) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      _w(tester).openCard('well');
      await h.settle(tester);
      // From the grab handle, and from inside the card's text.
      await tester.fling(
        find.byKey(const Key('panel-peek')),
        const Offset(0, 300),
        1200,
      );
      await h.settle(tester);
      expect(_home(tester).panelSize, PanelSize.peek);
      await tester.fling(_panel.last, const Offset(0, -300), 1200);
      await h.settle(tester);
      expect(_home(tester).panelSize, PanelSize.full);
      await tester.fling(
        find.byKey(const Key('station-panel-scroll')),
        const Offset(0, 300),
        1200,
      );
      await h.settle(tester);
      expect(_home(tester).panelSize, PanelSize.peek);
      await tester.fling(_panel.last, const Offset(0, -300), 1200);
      await h.settle(tester);
      expect(_home(tester).panelSize, PanelSize.full);
    });
  });

  group('M2: queued taps, bubbles, arrows', () {
    testWidgets('three taps queue while the loom spins, shown as pips', (
      tester,
    ) async {
      final g = quietGame()
          .withStation(StationId.well, quietGame().well.copyWith(stock: 50))
          .copyWith(
            looms: [
              const LoomState(level: 1, running: true, progress: 0.1),
              for (var i = 1; i < 8; i++) const LoomState(),
            ],
          );
      final h = AppHarness(save: g);
      await h.pump(tester);
      for (var i = 0; i < 4; i++) {
        h.c.tapLoom(0);
      }
      await tester.pump();
      expect(h.game.looms[0].queued, 3);
      expect(_w(tester).town.scene.byId('loom_0')!.fx!.queued, 3);
    });

    testWidgets('ready, blocked with its source, and quiet under a keeper', (
      tester,
    ) async {
      final q = quietGame();
      final g = q
          .withStation(StationId.well, q.well.copyWith(stock: 0))
          .copyWith(
            looms: [
              const LoomState(level: 1),
              for (var i = 1; i < 8; i++) const LoomState(),
            ],
          );
      final t = withTown(g);
      final h = AppHarness(
        save: t.withStation(StationId.well, t.well.copyWith(stock: 0)),
        asIs: true,
      );
      await h.pump(tester);
      final scene = _w(tester).town.scene;
      // No moonlight yet: the loom names what it needs and points at it.
      final loom = scene.byId('loom_0')!.fx!;
      expect(loom.ready, ReadyKind.blocked);
      expect(loom.need, 'Needs moonlight');
      expect(loom.needFrom, TownMap.well);
      // The well is free: its bubble is up.
      final well = scene.byId('well')!.fx!;
      expect(well.ready, ReadyKind.ready);
      // Once moonlight is there the loom's bubble turns ready at once.
      h.c.debugSetGame(
        h.game.withStation(StationId.well, h.game.well.copyWith(stock: 5)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(scene.byId('loom_0')!.fx!.ready, ReadyKind.ready);
      // A keeper: no bubble.
      h.c.debugSetGame(
        h.game.withStation(StationId.well, h.game.well.copyWith(keeper: true)),
      );
      await tester.pump();
      expect(scene.byId('well')!.fx!.ready, ReadyKind.none);
      expect(scene.byId('well')!.fx!.keeper, isTrue);
    });

    test('a new bubble restarts its bounce clock', () {
      final fx = StationFx(StationFxKind.well)..ready = ReadyKind.ready;
      fx.syncBubble(4);
      expect(fx.readyAt, 4);
      fx.syncBubble(5);
      expect(fx.readyAt, 4);
      fx
        ..ready = ReadyKind.none
        ..syncBubble(6);
      fx
        ..ready = ReadyKind.ready
        ..syncBubble(7);
      expect(fx.readyAt, 7);
    });

    testWidgets('an off-screen ready station gets an edge arrow', (
      tester,
    ) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      final home = _home(tester);
      // Far from the square.
      home.camera.panBy(const Offset(-1400, -900));
      await tester.pump();
      final arrow = find.byKey(const Key('edge-arrow-0'));
      expect(arrow, findsOneWidget);
      expect(tester.getSize(arrow), const Size(48, 48));
      await tester.tap(arrow);
      await h.settle(tester, frames: 40);
      expect(find.byKey(const Key('edge-arrow-0')), findsNothing);
    });
  });

  group('M5: chips close', () {
    testWidgets('X folds a chip into the goals button; it comes back', (
      tester,
    ) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      expect(find.byKey(const Key('next-unlock')), findsOneWidget);
      final close = find.descendant(
        of: find.byKey(const Key('next-unlock')),
        matching: find.byKey(const Key('chip-close')),
      );
      expect(tester.getSize(close).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(close);
      await h.settle(tester);
      expect(find.byKey(const Key('next-unlock')), findsNothing);
      expect(find.byKey(const Key('goals-button')), findsOneWidget);
      await h.tap(tester, 'goals-button');
      expect(find.byKey(const Key('goals-sheet')), findsOneWidget);
      await h.tap(tester, 'goals-restore');
      expect(find.byKey(const Key('next-unlock')), findsOneWidget);
    });

    testWidgets('a swipe closes a chip too', (tester) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      await tester.fling(
        find.byKey(const Key('next-unlock')),
        const Offset(-400, 0),
        1500,
      );
      await h.settle(tester, frames: 30);
      expect(find.byKey(const Key('next-unlock')), findsNothing);
    });

    testWidgets('a closed chip returns when its goal changes', (tester) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      final before = Engine.nextUnlock(h.game)!.def.id;
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('next-unlock')),
          matching: find.byKey(const Key('chip-close')),
        ),
      );
      await h.settle(tester);
      expect(find.byKey(const Key('next-unlock')), findsNothing);
      h.c.debugSetGame(h.game.copyWith(unlocked: {...h.game.unlocked, before}));
      await h.settle(tester);
      expect(Engine.nextUnlock(h.game)!.def.id, isNot(before));
      expect(find.byKey(const Key('next-unlock')), findsOneWidget);
    });

    testWidgets('the settings switch hides the chips', (tester) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      h.c.updateSettings((s) => s.copyWith(goalChips: false));
      await h.settle(tester);
      expect(find.byKey(const Key('next-unlock')), findsNothing);
      expect(find.byKey(const Key('goals-button')), findsOneWidget);
    });

    testWidgets("Luma's bubble closes in the tutorial; her finger stays", (
      tester,
    ) async {
      final g = GameState.initial(appStart.millisecondsSinceEpoch)
          .copyWith(hintsSeen: {'intro'});
      final h = AppHarness(save: g);
      await h.pump(tester);
      await tester.pump(const Duration(seconds: 3));
      await h.settle(tester);
      expect(find.byKey(const Key('guide-bubble-close')), findsOneWidget);
      await h.tap(tester, 'guide-bubble-close');
      expect(find.byKey(const Key('guide-bubble-open')), findsOneWidget);
      expect(find.byKey(const Key('guide-finger')), findsOneWidget);
      await h.tap(tester, 'guide-bubble-open');
      expect(find.byKey(const Key('guide-bubble-close')), findsOneWidget);
    });
  });

  group('M6: resources explained', () {
    testWidgets('the flow strip opens the explainer', (tester) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      expect(find.byKey(const Key('flow-strip')), findsOneWidget);
      await h.tap(tester, 'flow-strip');
      expect(find.byKey(const Key('flow-explainer')), findsOneWidget);
      expect(find.byKey(const Key('spin-a-house')), findsOneWidget);
    });

    testWidgets('the top bar opens the dreamlight and star sheets', (
      tester,
    ) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      await h.tap(tester, 'info-dreamlight');
      expect(find.byKey(const Key('resource-dreamlight')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await h.settle(tester);
      await h.tap(tester, 'info-stars');
      expect(find.byKey(const Key('resource-stars')), findsOneWidget);
    });

    testWidgets('every resource has a sheet and a glossary line', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: Glossary())),
        ),
      );
      for (final r in Resource.values) {
        expect(find.textContaining(r.title), findsWidgets, reason: r.name);
        expect(r.what, isNotEmpty);
        expect(r.luma, isNotEmpty);
      }
    });

    testWidgets('Luma explains moonlight the first time it is earned', (
      tester,
    ) async {
      final g = quietGame();
      final h = AppHarness(
        save: g.copyWith(
          hintsSeen: {...g.hintsSeen}..remove(Resource.moonlight.hint),
        ),
      );
      await h.pump(tester);
      expect(h.game.hintsSeen, isNot(contains(Resource.moonlight.hint)));
      await h.tapMap(tester, 'well');
      await h.play(tester, const Duration(seconds: 5));
      expect(h.game.well.stock, greaterThan(0));
      expect(h.game.hintsSeen, contains(Resource.moonlight.hint));
      expect(find.textContaining('Luma:'), findsOneWidget);
    });

    testWidgets('the cards say what they take and make', (tester) async {
      final h = AppHarness(save: _early());
      await h.pump(tester);
      for (final id in ['well', 'loom_0', 'post']) {
        _w(tester).openCard(id);
        await h.settle(tester);
        if (_home(tester).panelSize != PanelSize.full) {
          await h.tap(tester, 'panel-full');
        }
        await h.scrollTo(tester, find.byKey(const Key('card-takes-makes')));
        expect(find.byKey(const Key('card-takes-makes')), findsOneWidget);
        expect(find.byKey(const Key('card-next-look')), findsOneWidget);
      }
    });

    test('every pop with a number names its resource', () {
      final src = File('lib/ui/home/world_home.dart').readAsStringSync();
      final calls =
          RegExp(r'(?<![.\w])pop\(\s*([\s\S]*?),\s*(?:WorldPoint\(|lift\b)')
              .allMatches(src)
              .map((m) => m.group(1)!)
              .toList()
            // The method itself.
            ..removeWhere((t) => t.startsWith('String '));
      expect(calls.length, greaterThan(15));
      final words = RegExp('moonlight|dream|delivery|dreamlight');
      for (final text in calls) {
        final counts =
            text.contains('+') ||
            text.contains('formatNumber') ||
            text.contains('Economy.format') ||
            text.contains('queued');
        if (counts) expect(text, matches(words), reason: text);
      }
    });
  });

  group('M7: building looks', () {
    test('the next look line', () {
      expect(
        NextLook.text(StationId.well, 6),
        'Next look at Lv 10 (4 to go), x2 moonlight',
      );
      expect(NextLook.text(StationId.looms, 25), contains('Lv 50'));
      expect(NextLook.text(StationId.post, 100), startsWith('Final look'));
    });

    test('tier art from the manifest, or the old sprite a bit bigger', () {
      final manifest = loadManifest();
      for (final id in [StationId.well, StationId.looms, StationId.post]) {
        for (var t = 1; t <= 5; t++) {
          final level = Tiers.levels[t - 1];
          final real = TownMap.tierLook(
            id,
            level,
            fallback: 'old',
            manifest: manifest,
          );
          expect(real.sprite, '${Tiers.spriteBase[id]}_t$t');
          expect(manifest.contains(real.sprite), isTrue, reason: real.sprite);
          if (id == StationId.post) expect(real.turning, isNull);
          final fallback = TownMap.tierLook(id, level, fallback: 'old');
          expect(fallback.sprite, 'old');
          expect(fallback.scale, closeTo(1 + 0.08 * (t - 1), 1e-9));
        }
      }
      // The turning layers of the well and the looms.
      final well = TownMap.tierLook(
        StationId.well,
        30,
        fallback: 'old',
        manifest: manifest,
      );
      expect(well.turning, 'moon_well_t3_crank');
      expect(manifest.sprites['moon_well_t3_crank']!.pivot, isNotNull);
      // Wider for every tier.
      double width(int level) {
        final l = TownMap.tierLook(
          StationId.looms,
          level,
          fallback: 'old',
          manifest: manifest,
        );
        return manifest.sprites[l.sprite]!.width * l.scale;
      }

      for (var t = 1; t < 5; t++) {
        expect(width(Tiers.levels[t]), greaterThan(width(Tiers.levels[t - 1])));
      }
    });

    testWidgets('a tier-up plays its show and Luma says it once', (
      tester,
    ) async {
      final g = quietGame();
      final h = AppHarness(
        save: g.withStation(StationId.well, g.well.copyWith(level: 9)),
      );
      await h.pump(tester);
      h.c.debugSetGame(
        h.game.withStation(StationId.well, h.game.well.copyWith(level: 10)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('tier-up')), findsOneWidget);
      expect(find.textContaining('Stone Well, x2 moonlight'), findsOneWidget);
      await h.play(tester, const Duration(seconds: 8));
      expect(h.game.hintsSeen, contains('tier_up'));
    });
  });

  group('M8: QA', () {
    testWidgets('welcome back comes before a lesson', (tester) async {
      final away = appStart.subtract(const Duration(hours: 2));
      final played = playedFor(const Duration(minutes: 15), end: away);
      final g = played.copyWith(
        seenLessons: {...played.seenLessons}..remove('works'),
      );
      final h = AppHarness(save: g, asIs: true);
      await h.pump(tester);
      expect(find.byKey(const Key('welcome-back')), findsOneWidget);
      final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
      expect(guide.playing, isNot('lesson-works'));
      await h.tap(tester, 'collect');
      await tester.pump(const Duration(seconds: 2));
      await h.settle(tester);
      expect(guide.playing, 'lesson-works');
    });

    testWidgets('settings open from the tutorial', (tester) async {
      final g = GameState.initial(appStart.millisecondsSinceEpoch)
          .copyWith(hintsSeen: {'intro'});
      final h = AppHarness(save: g);
      await h.pump(tester);
      await tester.pump(const Duration(seconds: 3));
      await h.settle(tester);
      await h.tap(tester, 'guide-settings');
      expect(find.byKey(const Key('set-sound')), findsOneWidget);
      await h.scrollTo(tester, find.byKey(const Key('set-goal-chips')));
      expect(find.byKey(const Key('set-goal-chips')), findsOneWidget);
    });

    testWidgets('no ad offer before ten minutes', (tester) async {
      final g = quietGame().copyWith(
        installMs: appStart.millisecondsSinceEpoch,
        nightmareLeft: 10,
        nightmareCount: 5,
      );
      final r = Engine.tapNightmare(g, appStart);
      expect(r.offerAd, isFalse);
    });
  });

  group('sizes, text and motion', () {
    for (final (name, w, ht, scale, reduce) in [
      ('320 dp', 320.0, 640.0, 1.0, false),
      ('landscape', 860.0, 411.0, 1.0, false),
      ('2x text', 360.0, 800.0, 2.0, false),
      ('reduced motion', 411.0, 860.0, 1.0, true),
    ]) {
      testWidgets('the 1.4 pieces fit at $name', (tester) async {
        final h = AppHarness(save: _early(dreamlight: 1e5));
        await h.pump(
          tester,
          width: w,
          height: ht,
          textScale: scale,
          reduceMotion: reduce,
        );
        expect(find.byKey(const Key('flow-strip')), findsOneWidget);
        // A spin, its ring and the bubbles.
        await h.tapMap(tester, 'well');
        await h.play(tester, const Duration(seconds: 2));
        // The card, full and at peek.
        _w(tester).openCard('well');
        await h.settle(tester);
        expect(_panel, findsOneWidget);
        await h.tap(tester, 'panel-peek');
        expect(find.byKey(const Key('card-peek-well')), findsOneWidget);
        expect(tester.getRect(_panel.last).height, lessThan(ht * 0.4));
        await h.tap(tester, 'card-close');
        // A tier-up show.
        _w(tester).tierUp('well', StationId.well, 2);
        await h.play(tester, const Duration(seconds: 3));
        // The explainer.
        await h.tap(tester, 'flow-strip');
        expect(find.byKey(const Key('flow-explainer')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
