import 'dart:async';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/ui/islands/sea/dive_screen.dart';
import 'package:dreamloom/ui/islands/scene/scenery.dart';
import 'package:dreamloom/ui/islands/sea/sea_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'sea_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));
  SeaState sea(AppHarness h) => SeaRules.of(h.game);

  Future<AppHarness> open(
    WidgetTester tester,
    SeaState s, {
    double width = 411,
    double height = 860,
    double textScale = 1,
    bool there = true,
    bool reduceMotion = false,
  }) async {
    final h = AppHarness(save: atSea(s, there: there), asIs: true);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: reduceMotion,
    );
    return h;
  }

  DiveScreenState dive(WidgetTester t) =>
      t.state<DiveScreenState>(find.byType(DiveScreen));

  /// Grabs whatever shows until the hold has [n] finds.
  void fill(DiveScreenState d, int n) {
    for (var i = 0; i < 2000 && d.run.held.length < n && !d.run.over; i++) {
      if (d.run.canPing) d.ping();
      for (final f in d.run.water.toList()) {
        if (d.run.reaching == null && d.run.visible(f)) d.grab(f);
      }
      d.advance(0.1);
    }
  }

  testWidgets('the first dive: ping, grab, surface, plant, collect', (
    tester,
  ) async {
    final h = await open(tester, seaNew);
    expect(key('sea-page'), findsOneWidget);
    expect(find.text('Make your first dive'), findsOneWidget);
    expect(key('dive-layers'), findsNothing); // only one layer yet
    await h.tap(tester, 'dive');
    await h.settle(tester);
    expect(key('dive-screen'), findsOneWidget);
    expect(find.text('Tap the water to send a ping'), findsOneWidget);
    final d = dive(tester);
    d.advance(3);
    // A tap on empty water pings.
    await tester.tapAt(const Offset(30, 700));
    await tester.pump();
    expect(d.run.pingAt, greaterThan(0));
    fill(d, 5);
    expect(d.run.held.length, greaterThanOrEqualTo(5));
    await tester.pump();
    await h.tap(tester, 'dive-surface');
    await h.settle(tester, frames: 25);
    expect(key('dive-screen'), findsNothing);
    expect(key('haul'), findsOneWidget);
    // The first dream always lies close by.
    expect(sea(h).dreams, contains(Sleepsea.dreams.first.id));
    expect(sea(h).dives, 1);
    expect(sea(h).bagCount, greaterThan(0));
    await h.tap(tester, 'haul-plant');
    await h.settle(tester);
    expect(sea(h).bagCount, 0);
    expect(sea(h).plantedCount, greaterThan(0));
    await h.play(tester, const Duration(seconds: 6));
    expect(sea(h).tank, greaterThan(0));
    final before = sea(h).deepglow;
    await h.tap(tester, 'sea-collect');
    expect(sea(h).deepglow, greaterThan(before));
    await h.tap(tester, 'sea-goal-claim');
    await h.settle(tester);
    expect(sea(h).goal, 1);
  });

  testWidgets('a tap on a find sends the claw to that find', (tester) async {
    final h = await open(tester, seaMid);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    final d = dive(tester)..ping();
    d.advance(1);
    await tester.pump();
    final view = DiveView(tester.getSize(key('dive-screen')), d.run);
    final f = d.run.water.firstWhere(
      (f) => d.run.visible(f) && view.screen(f.x, f.y).dy > 160,
    );
    await tester.tapAt(view.screen(f.x, f.y));
    await tester.pump();
    expect(d.run.reaching, same(f));
    d.surface();
    await h.settle(tester, frames: 25);
  });

  testWidgets('Back surfaces, with the haul', (tester) async {
    final h = await open(tester, seaMid);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    fill(dive(tester), 3);
    await tester.binding.handlePopRoute();
    await h.settle(tester, frames: 25);
    expect(key('haul'), findsOneWidget);
    expect(sea(h).dives, seaMid.dives + 1);
  });

  testWidgets('out of air: home alone, and it says so', (tester) async {
    final h = await open(tester, seaNew);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    dive(tester).advance(500);
    await h.settle(tester, frames: 25);
    expect(find.text('Out of air!'), findsOneWidget);
    await h.tap(tester, 'dialog-close');
    await h.settle(tester);
    expect(find.textContaining('Filling the tank'), findsOneWidget);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    expect(key('dive-screen'), findsNothing);
  });

  testWidgets('killed in the middle of a dive: the hold is in the save', (
    tester,
  ) async {
    final h = await open(tester, seaNew);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    fill(dive(tester), 4);
    await h.c.saveNow();
    final loaded = decodeSave(h.saveService.text!);
    expect(SeaRules.of(loaded).dives, 1);
    expect(SeaRules.of(loaded).dreams, isNotEmpty);
    // The dive itself goes on untouched.
    expect(sea(h).dives, 0);
    dive(tester).surface();
    await h.settle(tester, frames: 25);
    expect(sea(h).dives, 1);
  });

  for (final kind in DiveEventKind.values) {
    testWidgets('event on a dive: ${kind.name}', (tester) async {
      final h = await open(tester, seaLate);
      // Find a dive that has one, then play it on the real screen.
      DiveRun? run;
      for (var seed = 1; seed < 4000 && run == null; seed++) {
        final r = DiveRun(
          DiveSetup(
            layer: 4,
            record: 0,
            tankSeconds: 300,
            startAir: 300,
            sight: 0.5,
            pingReach: 1,
            pingSeconds: 1.2,
            clawSeconds: 0.4,
            hold: 30,
            luck: 0,
            seed: seed,
            friends: kind == DiveEventKind.rescue ? ['tidewing'] : const [],
          ),
        );
        if (r.events.first.kind == kind) run = r;
      }
      final nav = Navigator.of(tester.element(key('sea-page')));
      unawaited(nav.push(DiveScreen.route(run!)));
      await h.settle(tester);
      final d = dive(tester);
      final e = run.events.first;
      d.advance(e.at - run.time + 0.5);
      await tester.pump();
      expect(find.text(DiveScreenState.eventAsk(kind)), findsOneWidget);
      if (kind == DiveEventKind.chest) {
        // The big shell first is wrong and starts the lock again.
        await tester.tap(key('shell-2'));
        await tester.pump();
        expect(e.tapped, 0);
        for (final i in [0, 1, 2]) {
          await tester.tap(key('shell-$i'));
          await tester.pump();
        }
      } else {
        for (var i = 0; i < e.taps; i++) {
          await tester.tap(key('dive-event'), warnIfMissed: false);
          await tester.pump();
        }
      }
      expect(e.done, isTrue);
      expect(tester.takeException(), isNull);
      d.surface();
      await h.settle(tester);
    });
  }

  testWidgets('the layer picker sends the Bell where asked', (tester) async {
    final h = await open(tester, seaMid);
    expect(find.text('Dive: Midnight'), findsOneWidget);
    await h.tap(tester, 'dive-layers');
    await h.settle(tester);
    expect(key('layer-3'), findsNothing); // the hull can't stand it
    await h.tap(tester, 'layer-0');
    await h.settle(tester);
    expect(find.text('Dive: Shallows'), findsOneWidget);
    await h.tap(tester, 'dive');
    await h.settle(tester);
    expect(dive(tester).run.setup.layer, 0);
    dive(tester).surface();
    await h.settle(tester);
  });

  testWidgets('the reef sheet: plant one, send one, send all', (tester) async {
    final h = await open(tester, seaMid);
    await h.tap(tester, 'sea-nav-reef');
    await h.settle(tester);
    await h.tap(tester, 'plant-3');
    expect(sea(h).planted[3], 4);
    await h.tap(tester, 'send-home-1');
    expect(sea(h).pearls[1], 8);
    expect(sea(h).inlay, 700 + 4);
    await h.tap(tester, 'send-all');
    await h.tap(tester, 'send-home-1');
    expect(sea(h).pearls[1], 0);
    expect(sea(h).inlay, 700 + 9 * 4);
  });

  testWidgets('a new diver brings no “0% more”', (tester) async {
    final h = await open(tester, seaMid);
    await h.tap(tester, 'sea-nav-station');
    await h.settle(tester);
    expect(SeaRules.crewBonus(h.game, 0), 1);
    expect(find.text('Common'), findsWidgets);
    expect(find.textContaining('brings 0%'), findsNothing);
  });

  testWidgets('the station: unpack, send, polish', (tester) async {
    final h = await open(tester, seaMid);
    await h.tap(tester, 'sea-nav-station');
    await h.settle(tester);
    final had = sea(h).bagCount;
    await h.tap(tester, 'unpack-0');
    await h.settle(tester);
    expect(find.text('Pim is back'), findsOneWidget);
    expect(sea(h).bagCount, greaterThanOrEqualTo(had + 12));
    expect(sea(h).trips[0], isNull);
    await h.tap(tester, 'dialog-close');
    await h.settle(tester);
    await h.tap(tester, 'send-0-30');
    expect(sea(h).trips[0]!.minutes, 30);
    final p = sea(h).pearls;
    await h.tap(tester, 'polish-0');
    expect(sea(h).pearls[0], p[0] - 3);
    expect(sea(h).pearls[1], p[1] + 1);
  });

  testWidgets('upgrades: buy what is affordable, nothing else', (tester) async {
    final h = await open(
      tester,
      seaNew.copyWith(deepglow: 400, dives: 3, reached: 0),
    );
    await h.tap(tester, 'sea-nav-bell');
    await h.settle(tester);
    await h.tap(tester, 'sea-buy-hull');
    expect(sea(h).level(SeaUpgrade.hull), 1);
    expect(sea(h).deepglow, lessThan(100));
    await h.tap(tester, 'sea-buy-sonar');
    expect(sea(h).level(SeaUpgrade.sonar), 0);
  });

  testWidgets('one Welcome back for every place, on the island too', (
    tester,
  ) async {
    final h = AppHarness(
      save: atSea(seaMid.copyWith(tank: 0))
          .withLoom(0, const LoomState(level: 1, hasHelper: true))
          .copyWith(
            lastSeenMs: appStart
                .subtract(const Duration(hours: 3))
                .millisecondsSinceEpoch,
            islands: atSea(seaMid).islands.copyWith(
              sea: seaMid.copyWith(
                tank: 0,
                lastMs: appStart
                    .subtract(const Duration(hours: 3))
                    .millisecondsSinceEpoch,
              ),
            ),
          ),
    );
    await h.pump(tester);
    expect(key('welcome-back'), findsOneWidget);
    await h.tap(tester, 'welcome-more');
    expect(find.text('The reef'), findsOneWidget);
    expect(find.text('Divers'), findsOneWidget);
    final glow = sea(h).deepglow;
    await h.tap(tester, 'collect');
    await h.settle(tester);
    expect(key('welcome-back'), findsNothing);
    expect(sea(h).deepglow, greaterThan(glow));
    // Only Odile, who is still down there.
    expect(sea(h).trips.map((t) => t?.minutes), [null, 30, null, null]);
  });

  test('the whole reef shows on every phone, clear of the edges', () {
    for (final size in const [
      Size(320, 570),
      Size(360, 740),
      Size(360, 800),
      Size(411, 860),
    ]) {
      final v = SceneView('sleepsea', size, aspect: 0.6);
      final left = (v.size.width - size.width) / 2;
      final all = SeaScene.places(v, 24);
      expect(all, hasLength(24));
      for (final (foot, _) in all) {
        expect(foot.dx - left, inInclusiveRange(0, size.width));
        expect(foot.dy, inInclusiveRange(size.height * .4, size.height * .86));
      }
    }
    // Planted pearls fill plots finest first, and none is lost.
    final plots = ReefPlot.of(seaMid);
    expect(plots.length, 14);
    expect(plots.first.grade, 3);
    expect(plots.fold(0, (a, p) => a + p.count), seaMid.plantedCount);
  });

  group('every size', () {
    setUpAll(() async {
      final loader = FontLoader('Baloo2')
        ..addFont(rootBundle.load('assets/fonts/Baloo2.ttf'));
      await loader.load();
    });

    Future<void> scan(WidgetTester tester, AppHarness h, String where) async {
      final cut = <String>{};
      final small = <String>{};
      for (final el in find.byType(RichText).hitTestable().evaluate()) {
        final p = el.renderObject! as RenderParagraph;
        if (p.didExceedMaxLines) cut.add('$where: ${p.text.toPlainText()}');
        final size = p.text.style?.fontSize ?? 14;
        if (size < 14 && p.text.toPlainText().length > 2) {
          small.add('$where: ${p.text.toPlainText()}');
        }
      }
      expect(cut, isEmpty);
      expect(small, isEmpty);
      expect(tester.takeException(), isNull, reason: where);
    }

    for (final (w, hgt) in const [
      (320.0, 570.0),
      (360.0, 740.0),
      (411.0, 860.0),
      (800.0, 1280.0),
      (860.0, 400.0),
    ]) {
      for (final scale in [1.0, 1.3, 1.6, 2.0]) {
        testWidgets('${w.round()}x${hgt.round()}, text x$scale', (
          tester,
        ) async {
          final h = await open(
            tester,
            seaMid,
            width: w,
            height: hgt,
            textScale: scale,
          );
          await scan(tester, h, 'page');
          for (final id in ['bell', 'reef', 'station', 'finds']) {
            await tester.tap(key('sea-nav-$id'));
            await h.settle(tester, frames: 10);
            for (var i = 0; i < 6; i++) {
              await scan(tester, h, id);
              await tester.drag(
                key('$id-sheet'),
                const Offset(0, -260),
                warnIfMissed: false,
              );
              await h.settle(tester, frames: 4);
            }
            Navigator.of(tester.element(key('$id-sheet'))).pop();
            await h.settle(tester, frames: 10);
          }
          await tester.tap(key('sea-rank'));
          await h.settle(tester, frames: 10);
          await scan(tester, h, 'rank');
          Navigator.of(tester.element(key('rank-card'))).pop();
          await h.settle(tester, frames: 10);
          await tester.tap(key('dive-layers'));
          await h.settle(tester, frames: 10);
          await scan(tester, h, 'layers');
          Navigator.of(tester.element(key('layer-sheet'))).pop();
          await h.settle(tester, frames: 10);
          await tester.tap(key('dive'));
          await h.settle(tester, frames: 10);
          final d = dive(tester);
          for (var i = 0; i < 60; i++) {
            d.advance(0.5);
            await tester.pump();
            if (i % 10 == 0) await scan(tester, h, 'dive');
          }
          d.surface();
          await h.settle(tester, frames: 25);
          await scan(tester, h, 'haul');
        });
      }
    }

    testWidgets('reduced motion: the page stands still', (tester) async {
      final h = await open(tester, seaMid, reduceMotion: true);
      await scan(tester, h, 'page');
      expect(tester.binding.transientCallbackCount, lessThan(3));
    });
  });
}
