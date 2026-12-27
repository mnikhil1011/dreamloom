import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/ui/islands/garden/garden_scene.dart';
import 'package:dreamloom/ui/islands/scene/scenery.dart';
import 'package:dreamloom/ui/islands/island_ride.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'garden_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));
  GardenState garden(AppHarness h) => GardenRules.of(h.game);

  Future<AppHarness> open(
    WidgetTester tester,
    GardenState? s, {
    double width = 411,
    double height = 860,
    double textScale = 1,
    bool there = true,
    bool reduceMotion = false,
  }) async {
    final h = AppHarness(save: inGarden(s, there: there), asIs: true);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: reduceMotion,
    );
    return h;
  }

  /// Hours pass with the app open.
  Future<void> later(WidgetTester tester, AppHarness h, Duration d) async {
    for (var i = 0; i < d.inSeconds; i++) {
      h.clock.advance(const Duration(seconds: 1));
      h.c.advance();
    }
    await h.settle(tester, frames: 6);
  }

  testWidgets('the first stars: plant, mist, harvest, cross, a new kind', (
    tester,
  ) async {
    final h = await open(tester, null);
    expect(key('garden-page'), findsOneWidget);
    expect(find.text('Plant your first star'), findsOneWidget);
    // The big button plants every empty bed at once.
    await h.tap(tester, 'garden-main');
    await h.settle(tester);
    await h.tap(tester, 'seed-0');
    await h.settle(tester);
    expect(garden(h).plots.map((p) => p.kind), everyElement(0));
    // One bed grows an Ember instead: hold it to change it.
    await tester.longPress(key('plot-1'));
    await h.settle(tester);
    await h.tap(tester, 'seed-12');
    await h.settle(tester);
    expect(garden(h).plots[1].kind, 12);
    await h.tap(tester, 'garden-goal-claim');
    await h.settle(tester);
    // A tap on a growing star mists it.
    await h.tap(tester, 'plot-0');
    await h.settle(tester);
    expect(garden(h).plots[0].misted, isTrue);
    await h.tap(tester, 'garden-main'); // and the button mists the rest
    await h.settle(tester);
    expect(garden(h).plots.every((p) => p.misted), isTrue);
    await later(tester, h, const Duration(minutes: 6));
    await h.tap(tester, 'plot-0');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('stardust'), findsWidgets);
    expect(garden(h).harvests, 1);
    await h.tap(tester, 'garden-main');
    await h.settle(tester, frames: 30);
    expect(garden(h).harvests, 4);
    expect(garden(h).dust, greaterThan(0));
    // Cross a Dewdrop and an Ember.
    await h.tap(tester, 'garden-nav-cross');
    await h.settle(tester);
    expect(key('tip-1'), findsOneWidget);
    await h.tap(tester, 'try-1');
    await h.settle(tester);
    expect(find.textContaining('Something new!'), findsOneWidget);
    await h.tap(tester, 'cross-go');
    await h.settle(tester);
    expect(garden(h).crosses.first, isNotNull);
    await later(tester, h, const Duration(seconds: 21));
    final stars = h.game.stars;
    await h.tap(tester, 'basin-open-0');
    await h.settle(tester, frames: 40);
    expect(key('reveal'), findsOneWidget);
    expect(find.text('First Blink'), findsWidgets);
    expect(garden(h).known, contains(1));
    expect(h.game.stars, stars + 2);
    await h.tap(tester, 'reveal-ok');
    await h.settle(tester);
    expect(key('reveal'), findsNothing);
  });

  testWidgets('the Pollinator says why two stars don’t mix', (tester) async {
    final h = await open(tester, gardenMid);
    await h.tap(tester, 'garden-nav-cross');
    await h.settle(tester);
    String words() => tester.widget<Text>(key('cross-words')).data!;
    expect(words(), 'Pick two stars to cross');
    Future<void> pick(int k) async {
      await tester.ensureVisible(key('pick-$k'));
      await h.settle(tester, frames: 4);
      await h.tap(tester, 'pick-$k');
      await h.settle(tester, frames: 4);
    }

    await pick(0);
    await pick(24);
    expect(words(), contains('make eyes'));
    await pick(24); // out again
    // The words are at the top of the list.
    await tester.drag(key('pick-24'), const Offset(0, 400));
    await h.settle(tester);
    expect(words(), 'Pick two stars to cross');
  });

  testWidgets('placing the last star finishes a constellation', (tester) async {
    final h = await open(tester, gardenMid);
    final before = GardenRules.townBonus(h.game);
    await h.tap(tester, 'garden-nav-sky');
    await h.settle(tester);
    // The Kite has two of four, and both others are in hand.
    await h.tap(tester, 'sky-place-2');
    await h.settle(tester);
    expect(GardenRules.finished(garden(h), 2), isTrue);
    expect(GardenRules.townBonus(h.game), greaterThan(before));
    expect(key('sky-2'), findsNothing);
  });

  testWidgets('Ondo: unpack, send again, and starfruit for a loom', (
    tester,
  ) async {
    final h = await open(tester, gardenMid);
    await h.tap(tester, 'garden-ondo');
    await h.settle(tester);
    await h.tap(tester, 'ondo-unpack');
    await h.settle(tester);
    expect(key('ondo-haul'), findsOneWidget);
    expect(garden(h).fruit, 36);
    await h.tap(tester, 'ondo-haul-ok');
    await h.settle(tester);
    await h.tap(tester, 'ondo-240');
    await h.settle(tester);
    expect(garden(h).run?.minutes, 240);
    await tester.ensureVisible(key('fruit-loom'));
    await h.settle(tester);
    await h.tap(tester, 'fruit-loom');
    await h.settle(tester);
    expect(garden(h).starLooms, 4);
    expect(find.text('All awake'), findsOneWidget);
  });

  testWidgets('every upgrade that can be paid for can be bought', (
    tester,
  ) async {
    final h = await open(tester, gardenMid.copyWith(dust: 1e13));
    await h.tap(tester, 'garden-nav-garden');
    await h.settle(tester);
    for (final u in GardenUpgrade.values) {
      final level = garden(h).level(u);
      await tester.scrollUntilVisible(
        key('garden-buy-${u.name}'),
        120,
        scrollable: find
            .descendant(
              of: key('garden-sheet'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await h.settle(tester, frames: 4);
      await h.tap(tester, 'garden-buy-${u.name}');
      await h.settle(tester, frames: 4);
      expect(garden(h).level(u), level + 1, reason: u.name);
    }
    expect(garden(h).plots.length, 12);
    expect(h.game.cards.keys, contains('gard_bo'));
  });

  testWidgets('a moth is shooed for stardust, then another comes', (
    tester,
  ) async {
    final h = await open(tester, gardenMid);
    expect(key('garden-visitor'), findsOneWidget);
    await h.tap(tester, 'garden-visitor');
    await h.settle(tester, frames: 3);
    expect(garden(h).moths, 41);
    expect(key('garden-visitor'), findsNothing);
    await later(tester, h, const Duration(seconds: 62));
    expect(key('garden-visitor'), findsOneWidget);
  });

  testWidgets('the Starbook and a star’s card', (tester) async {
    final h = await open(tester, gardenMid);
    await h.tap(tester, 'garden-nav-book');
    await h.settle(tester);
    await h.tap(tester, 'book-1');
    await h.settle(tester);
    expect(find.text('First Blink'), findsOneWidget);
    expect(find.text('Grows from Dewdrop + Ember'), findsOneWidget);
    await h.tap(tester, 'dialog-close');
    await h.settle(tester);
    await h.tap(tester, 'book-9');
    await h.settle(tester);
    expect(find.text('Not found yet'), findsOneWidget);
    expect(find.text('Its parents are still to be found.'), findsOneWidget);
  });

  testWidgets('welcome back collects the garden with everything else', (
    tester,
  ) async {
    final h = AppHarness(
      save: inGarden(gardenMid, there: false)
          .withLoom(0, const LoomState(level: 1, hasHelper: true))
          .copyWith(
            lastSeenMs: appStart
                .subtract(const Duration(hours: 3))
                .millisecondsSinceEpoch,
          ),
    );
    await h.pump(tester);
    await h.settle(tester);
    expect(key('welcome-back'), findsOneWidget);
    if (find.byKey(const Key('welcome-more')).evaluate().isNotEmpty) {
      await h.tap(tester, 'welcome-more');
    }
    expect(find.text('The Stargarden'), findsOneWidget);
    await h.tap(tester, 'collect');
    await h.settle(tester);
    expect(garden(h).harvests, greaterThan(210));
    expect(garden(h).run, isNull);
    expect(garden(h).runsDone, 6);
  });

  testWidgets('it is all there after closing the game', (tester) async {
    final h = await open(tester, gardenMid);
    await h.tap(tester, 'garden-main');
    await h.settle(tester);
    await h.c.saveNow();
    final loaded = decodeSave(h.saveService.text!);
    expect(GardenRules.of(loaded), garden(h));
  });

  test('beds stand in the picture, big enough to tap', () {
    for (final size in const [
      Size(320, 570),
      Size(360, 740),
      Size(360, 800),
      Size(411, 860),
      Size(860, 400),
    ]) {
      final v = SceneView('stargarden', size, aspect: 0.6);
      for (var n = 4; n <= 24; n += 2) {
        for (var i = 0; i < n; i++) {
          final r = GardenSceneState.bedBox(v, i, n);
          expect(r.shortestSide, greaterThanOrEqualTo(48));
          expect((Offset.zero & v.size).contains(r.center), isTrue);
        }
      }
    }
  });

  testWidgets('the ride can be skipped, and it never gets stuck', (
    tester,
  ) async {
    for (final skip in [true, false]) {
      final base = inGarden(null, there: false);
      final h = AppHarness(
        save: base.copyWith(
          islands: base.islands.copyWith(
            visited: const {IslandId.sleepsea},
            garden: const GardenState(),
          ),
        ),
        asIs: true,
      );
      await h.pump(tester);
      await h.tap(tester, 'islands-button');
      await h.settle(tester);
      await h.tap(tester, 'place-stargarden');
      await h.settle(tester);
      if (skip) {
        await h.tap(tester, 'journey-skip');
      } else {
        final ride = tester.state<IslandRideState>(find.byType(IslandRide));
        for (var i = 0; i < 3; i++) {
          ride.tap();
        }
        // Hands off: it goes on by itself.
        for (var i = 0; i < 320; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await h.settle(tester, frames: 20);
      expect(h.game.islands.place, IslandId.stargarden, reason: 'skip $skip');
      expect(garden(h).seedsOf(0), 3);
      expect(key('garden-page'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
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
            gardenMid,
            width: w,
            height: hgt,
            textScale: scale,
          );
          await scan(tester, h, 'page');
          Future<void> look(String opener, String sheet) async {
            await tester.tap(key(opener));
            await h.settle(tester, frames: 10);
            for (var i = 0; i < 6; i++) {
              await scan(tester, h, sheet);
              await tester.drag(
                key('$sheet-sheet'),
                const Offset(0, -260),
                warnIfMissed: false,
              );
              await h.settle(tester, frames: 4);
            }
            Navigator.of(tester.element(key('$sheet-sheet'))).pop();
            await h.settle(tester, frames: 10);
          }

          await look('garden-nav-cross', 'cross');
          await look('garden-nav-book', 'starbook');
          await look('garden-nav-sky', 'sky');
          await look('garden-nav-garden', 'garden');
          await look('garden-nav-ondo', 'ondo');
          await look('garden-week', 'week');
          if (hgt < 500) {
            // Lying down, the garden is pulled into sight.
            final at = tester.getCenter(key('plot-7')).dy;
            await tester.dragFrom(Offset(w / 2, 130), Offset(0, 130 - at));
            await h.settle(tester, frames: 4);
          }
          await look('plot-7', 'plot');
          await tester.tap(key('garden-nav-cross'));
          await h.settle(tester, frames: 10);
          await tester.tap(key('basin-open-0'));
          await h.settle(tester, frames: 40);
          await scan(tester, h, 'reveal');
        });
      }
    }

    testWidgets('reduced motion: the garden stands still', (tester) async {
      final h = await open(tester, gardenMid, reduceMotion: true);
      await scan(tester, h, 'page');
      expect(tester.binding.transientCallbackCount, lessThan(3));
    });
  });

  testWidgets('a full garden keeps labels only where the player is needed', (
    tester,
  ) async {
    await open(tester, gardenLate);
    int tags() => find
        .byWidgetPredicate((w) => w.key.toString().contains('bed-tag-'))
        .evaluate()
        .length;
    expect(tags(), inInclusiveRange(1, 12));
    final w = tester.getSize(find.byKey(const Key('screen'))).width;
    for (final e
        in find
            .byWidgetPredicate((w) => w.key.toString().contains('bed-tag-'))
            .evaluate()) {
      final r = tester.getRect(find.byElementPredicate((x) => x == e));
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(w));
    }
  });

  testWidgets('a full barn: one ripe label for each family of stars', (
    tester,
  ) async {
    // As QA saw it: every bed ripe, thirteen in each.
    final late = gardenLate;
    final h = await open(
      tester,
      late.copyWith(
        plots: [
          for (final (i, p) in late.plots.indexed)
            GardenPlot(
              kind: Stargarden.kind(5 + i % 3, i ~/ 3),
              stored: 12,
              startMs: 1,
              misted: p.misted,
            ),
        ],
      ),
    );
    final tags = find.byWidgetPredicate(
      (w) => w.key.toString().contains('bed-tag-'),
    );
    expect(tags, findsNWidgets(3));
    expect(find.text('x13'), findsNWidgets(3));
    await capture(tester, const Key('screen'), 'garden_full_barn');
    // A label is about its own bed: a tap takes those, and the next speaks.
    final first = tester.widget(tags.first).key.toString();
    final plot = RegExp(r'\d+').firstMatch(first)!.group(0);
    await tester.tap(find.byKey(Key('plot-$plot')));
    await h.settle(tester, frames: 6);
    expect(tags, findsNWidgets(3));
    expect(find.byKey(Key('bed-tag-$plot')), findsNothing);
  });
}
