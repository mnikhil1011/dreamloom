import 'dart:async';

import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/islands/dunes/dunes_scene.dart';
import 'package:dreamloom/ui/islands/dunes/route_planner.dart';
import 'package:dreamloom/ui/islands/island_ride.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'dunes_test_utils.dart';

void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  Finder key(String k) => find.byKey(Key(k));
  DunesState dunes(AppHarness h) => DunesRules.of(h.game);

  Future<AppHarness> open(
    WidgetTester tester,
    DunesState? s, {
    double width = 411,
    double height = 860,
    double textScale = 1,
    int sky = 5,
    bool reduceMotion = false,
  }) async {
    final h = AppHarness(save: inDunes(s, sky: sky), asIs: true);
    await h.pump(
      tester,
      width: width,
      height: height,
      textScale: textScale,
      reduceMotion: reduceMotion,
    );
    return h;
  }

  /// Time passes with the app open.
  Future<void> later(WidgetTester tester, AppHarness h, Duration d) async {
    for (var i = 0; i < d.inSeconds; i++) {
      h.clock.advance(const Duration(seconds: 1));
      h.c.advance();
    }
    await h.settle(tester, frames: 6);
  }

  /// Between the counters above and the buttons below.
  Future<void> bring(WidgetTester tester, String what) =>
      Scrollable.ensureVisible(tester.element(key(what)), alignment: 0.6);

  /// Lying down, only a part of an oasis may be in sight.
  Future<void> tapSeen(WidgetTester tester, String what) => tester.tapAt(
    tester
        .getRect(key(what))
        .intersect(tester.getRect(key('dunes-map')))
        .center,
  );

  Future<void> reach(WidgetTester tester, String what, String sheet) =>
      tester.scrollUntilVisible(
        key(what),
        120,
        scrollable: find
            .descendant(
              of: key('$sheet-sheet'),
              matching: find.byType(Scrollable),
            )
            .first,
      );

  testWidgets('the first caravan: plan, send, sell, send again', (
    tester,
  ) async {
    final h = await open(tester, null, sky: 1);
    expect(key('dunes-page'), findsOneWidget);
    expect(find.text('Send your first caravan'), findsOneWidget);
    // The big button plans the best route by itself.
    await h.tap(tester, 'dunes-main');
    await h.settle(tester);
    expect(key('planner'), findsOneWidget);
    expect(find.text('Teacup Spring'), findsOneWidget);
    expect(find.text('Shell Hollow'), findsOneWidget);
    await h.tap(tester, 'plan-send');
    await h.settle(tester);
    expect(key('planner'), findsNothing);
    expect(dunes(h).caravans.first.out, isTrue);
    await h.tap(tester, 'dunes-goal-claim');
    await h.settle(tester);
    expect(dunes(h).sand, 15);
    await later(tester, h, const Duration(seconds: 16));
    expect(find.text('Sell the load'), findsOneWidget);
    await h.tap(tester, 'dunes-main');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('+'), findsWidgets);
    expect(dunes(h).loads, 1);
    expect(dunes(h).sand, greaterThan(20));
    await h.settle(tester, frames: 40);
    await h.tap(tester, 'dunes-main'); // the same way again
    await h.settle(tester);
    expect(dunes(h).handTrips, 2);
    expect(dunes(h).caravans.first.out, isTrue);
  });

  testWidgets('a route by hand: tap two oases, take one back, add dreams', (
    tester,
  ) async {
    final h = await open(tester, dunesMid);
    await h.tap(tester, 'oasis-0');
    await h.settle(tester);
    expect(find.text('Tap two oases on the map'), findsOneWidget);
    await h.tap(tester, 'oasis-1');
    await h.settle(tester);
    expect(key('plan-words'), findsOneWidget);
    expect(find.text('Tap two oases on the map'), findsNothing);
    await h.tap(tester, 'oasis-1'); // no, not that one
    await h.settle(tester);
    expect(find.text('Tap two oases on the map'), findsOneWidget);
    await h.tap(tester, 'oasis-2');
    await h.settle(tester);
    await h.tap(tester, 'extra-dreams');
    await h.settle(tester);
    await h.tap(tester, 'plan-send');
    await h.settle(tester);
    expect(dunes(h).cratesUsed, 13);
    final sent = dunes(h).caravans[2];
    expect({sent.a, sent.b}, {0, 2});
    expect(sent.load.sleep, greaterThan(0));
  });

  test('a draft: a stop goes in, comes out, and a third takes the second', () {
    const none = RouteDraft();
    final one = none.tap(3);
    expect((one.a, one.b), (3, null));
    expect(one.tap(3).isEmpty, isTrue);
    final two = one.tap(5);
    expect((two.a, two.b), (3, 5));
    expect((two.tap(3).a, two.tap(3).b), (5, null));
    expect((two.tap(9).a, two.tap(9).b), (3, 9));
  });

  testWidgets('every caravan away: the route can be planned, not sent', (
    tester,
  ) async {
    final s = dunesMid.copyWith(
      caravans: [
        dunesMid.caravans[0],
        dunesMid.caravans[1],
        dunesMid.caravans[1].copyWith(a: 0, b: 1),
      ],
    );
    final h = await open(tester, s);
    await h.tap(tester, 'oasis-0');
    await h.settle(tester);
    await h.tap(tester, 'oasis-1');
    await h.settle(tester);
    expect(find.text('All away'), findsOneWidget);
    await h.tap(tester, 'plan-send');
    await h.settle(tester);
    expect(dunes(h).handTrips, 60);
    await h.tap(tester, 'plan-close');
    await h.settle(tester);
    expect(key('dunes-main'), findsOneWidget);
  });

  testWidgets('a new oasis is opened from its card', (tester) async {
    final h = await open(tester, dunesMid);
    final stars = h.game.stars;
    await bring(tester, 'oasis-7');
    await h.settle(tester);
    await h.tap(tester, 'oasis-7');
    await h.settle(tester);
    await h.tap(tester, 'oasis-open');
    await h.settle(tester);
    expect(key('oasis-sheet'), findsNothing);
    expect(dunes(h).opened, contains(7));
    expect(h.game.stars, stars + 1);
    // One past the stars' reach says what it takes.
    await bring(tester, 'oasis-15');
    await h.settle(tester);
    await h.tap(tester, 'oasis-15');
    await h.settle(tester);
    expect(find.textContaining('Finish 7 constellations'), findsOneWidget);
    expect(key('oasis-open'), findsNothing);
  });

  testWidgets('selling, then digging where the storm passed', (tester) async {
    final h = await open(tester, dunesMid);
    expect(find.text('Sell 2 loads'), findsOneWidget);
    await h.tap(tester, 'dunes-main');
    await h.settle(tester, frames: 40);
    expect(dunes(h).loads, 242);
    expect(find.text('Dig where the storm passed'), findsOneWidget);
    await h.tap(tester, 'dunes-main');
    await h.settle(tester);
    expect(key('find-dialog'), findsOneWidget);
    await h.tap(tester, 'find-ok');
    await h.settle(tester);
    expect(dunes(h).finds, 6);
    expect(key('dunes-find'), findsNothing);
  });

  testWidgets('the market: a contract is claimed', (tester) async {
    final h = await open(tester, dunesMid);
    await h.tap(tester, 'dunes-nav-market');
    await h.settle(tester);
    expect(find.textContaining('Everybody wants it'), findsOneWidget);
    await reach(tester, 'contract-claim-0', 'market');
    await h.settle(tester);
    await h.tap(tester, 'contract-claim-0');
    await h.settle(tester);
    expect(dunes(h).contractsDone, 12);
    expect(key('contract-claim-0'), findsNothing);
  });

  testWidgets('every upgrade that can be paid for can be bought', (
    tester,
  ) async {
    final h = await open(tester, dunesMid.copyWith(sand: 1e16));
    await h.tap(tester, 'dunes-nav-yard');
    await h.settle(tester);
    for (final u in DuneUpgrade.values) {
      final level = dunes(h).level(u);
      await reach(tester, 'dunes-buy-${u.name}', 'yard');
      await h.settle(tester, frames: 4);
      await h.tap(tester, 'dunes-buy-${u.name}');
      await h.settle(tester, frames: 4);
      expect(dunes(h).level(u), level + 1, reason: u.name);
    }
    expect(dunes(h).caravans.length, 4);
    expect(h.game.cards.keys, contains('dune_tomo'));
  });

  testWidgets('the Great Hourglass turns for every place', (tester) async {
    for (final place in ['town', 'sleepsea', 'stargarden', 'dunes']) {
      final h = await open(tester, dunesMid);
      final before = h.game;
      await h.tap(tester, 'dunes-nav-glass');
      await h.settle(tester);
      await tester.ensureVisible(key('flip-$place'));
      await h.settle(tester);
      await h.tap(tester, 'flip-$place');
      await h.settle(tester);
      expect(key('flip-dialog'), findsOneWidget, reason: place);
      expect(dunes(h).flips, 10);
      expect(dunes(h).bank, lessThan(2));
      if (place == 'town') {
        final rate = Economy.potentialIncome(before, boosted: false);
        expect(
          h.game.totalEarned - before.totalEarned,
          greaterThanOrEqualTo(rate * 64 * 60 * 0.99),
        );
      } else {
        expect(h.game.islands, isNot(before.islands), reason: place);
      }
      await h.tap(tester, 'flip-ok');
      await h.settle(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('sleep sand goes to every place', (tester) async {
    final h = await open(tester, dunesMid);
    await h.tap(tester, 'dunes-nav-sleep');
    await h.settle(tester);
    final town = DunesRules.townBonus(h.game);
    for (final l in Lull.values) {
      await tester.ensureVisible(key('lull-${l.name}'));
      await h.settle(tester, frames: 4);
      await h.tap(tester, 'lull-${l.name}');
      await h.settle(tester, frames: 4);
    }
    expect(DunesRules.townBonus(h.game), greaterThan(town));
    expect(h.game.islands.sea.sand, 1);
    expect(h.game.islands.garden.sand, 1);
  });

  testWidgets('the Sandman wakes, once, and then takes wishes', (tester) async {
    final h = await open(tester, dunesLate, sky: 20);
    final stars = h.game.stars;
    await h.tap(tester, 'dunes-nav-grain');
    await h.settle(tester);
    await reach(tester, 'sandman-wake', 'grain');
    await h.settle(tester);
    await h.tap(tester, 'sandman-wake');
    await h.settle(tester);
    expect(key('wake-show'), findsOneWidget);
    // Hands off: it goes on by itself.
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await h.tap(tester, 'wake-ok');
    await h.settle(tester, frames: 30);
    expect(key('wake-show'), findsNothing);
    expect(dunes(h).awake, isTrue);
    expect(h.game.stars, stars + Dunes.wakeStars);
    await h.tap(tester, 'dunes-nav-grain');
    await h.settle(tester);
    await reach(tester, 'sandman-wish', 'grain');
    await h.settle(tester);
    await h.tap(tester, 'sandman-wish');
    await h.settle(tester);
    expect(dunes(h).wishes, 1);
    expect(key('sandman-wake'), findsNothing);
  });

  testWidgets('Grain’s request is claimed', (tester) async {
    final h = await open(tester, dunesMid.copyWith(weekHave: 20));
    await h.tap(tester, 'dunes-grain');
    await h.settle(tester);
    await h.tap(tester, 'week-claim');
    await h.settle(tester);
    expect(dunes(h).weekPaid, isTrue);
    expect(dunes(h).letters, 2);
    expect(key('week-claim'), findsNothing);
  });

  testWidgets('welcome back sells what the caravans brought', (tester) async {
    final h = AppHarness(
      save: inDunes(dunesMid, there: false)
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
    await h.tap(tester, 'welcome-more');
    expect(find.text('Caravans'), findsOneWidget);
    await h.tap(tester, 'collect');
    await h.settle(tester);
    expect(dunes(h).loads, greaterThan(241));
    expect(dunes(h).sand, greaterThan(50000));
  });

  testWidgets('it is all there after closing the game', (tester) async {
    final h = await open(tester, dunesMid);
    await h.tap(tester, 'dunes-main');
    await h.settle(tester);
    await h.c.saveNow();
    final loaded = decodeSave(h.saveService.text!);
    expect(DunesRules.of(loaded), dunes(h));
  });

  test('oases never lie on each other, and none is too small to tap', () {
    for (final w in [308.0, 348.0, 399.0, 560.0, 720.0]) {
      for (final scale in [1.0, 2.0]) {
        final m = DuneMap(w, shown: Dunes.rings, textScale: scale);
        expect(m.cell, greaterThanOrEqualTo(48));
        final all = [
          for (var o = 0; o < Dunes.oases.length; o++)
            Rect.fromCenter(
              center: m.spot(o),
              width: m.cell,
              height: o == Dunes.sleepingDune ? m.top : m.row,
            ),
        ];
        for (var i = 0; i < all.length; i++) {
          expect(all[i].left, greaterThanOrEqualTo(-0.01), reason: '$i at $w');
          expect(all[i].right, lessThanOrEqualTo(w + 0.01), reason: '$i at $w');
          for (var k = i + 1; k < all.length; k++) {
            final o = all[i].intersect(all[k]);
            // Their sands may touch, their middles never.
            expect(
              o.width > m.cell * 0.2 && o.height > 1,
              isFalse,
              reason: '${Dunes.oases[i].name} on ${Dunes.oases[k].name} at $w',
            );
          }
        }
      }
    }
  });

  testWidgets('the ride can be skipped, and it never gets stuck', (
    tester,
  ) async {
    for (final skip in [true, false]) {
      final base = inDunes(null);
      final h = AppHarness(
        save: base.copyWith(
          islands: base.islands.copyWith(
            visited: const {IslandId.sleepsea, IslandId.stargarden},
            place: IslandId.stargarden,
            dunes: const DunesState(),
          ),
        ),
        asIs: true,
      );
      await h.pump(tester);
      await h.tap(tester, 'islands-button');
      await h.settle(tester);
      await h.tap(tester, 'place-dunes');
      await h.settle(tester);
      if (skip) {
        await h.tap(tester, 'journey-skip');
      } else {
        final ride = tester.state<IslandRideState>(find.byType(IslandRide));
        for (var i = 0; i < 3; i++) {
          ride.tap();
        }
        for (var i = 0; i < 320; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await h.settle(tester, frames: 20);
      expect(h.game.islands.place, IslandId.dunes, reason: 'skip $skip');
      expect(dunes(h).caravans, hasLength(1));
      expect(key('dunes-page'), findsOneWidget);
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

    Future<void> scan(WidgetTester tester, String where) async {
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
            dunesMid,
            width: w,
            height: hgt,
            textScale: scale,
          );
          await scan(tester, 'page');
          Future<void> look(String sheet) async {
            await tester.tap(key('dunes-nav-$sheet'));
            await h.settle(tester, frames: 10);
            for (var i = 0; i < 7; i++) {
              await scan(tester, sheet);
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

          for (final s in ['market', 'yard', 'glass', 'sleep', 'grain']) {
            await look(s);
          }
          await bring(tester, 'oasis-2');
          await h.settle(tester, frames: 4);
          await tester.tap(key('oasis-2'));
          await h.settle(tester, frames: 10);
          await scan(tester, 'planner');
          await bring(tester, 'oasis-1');
          await h.settle(tester, frames: 4);
          await tapSeen(tester, 'oasis-1');
          await h.settle(tester, frames: 10);
          await scan(tester, 'planner, full');
          await tester.tap(key('plan-send'));
          await h.settle(tester, frames: 10);
          expect(dunes(h).handTrips, 61);
          await bring(tester, 'oasis-7');
          await h.settle(tester, frames: 4);
          await tapSeen(tester, 'oasis-7');
          await h.settle(tester, frames: 10);
          await scan(tester, 'oasis');
        });
      }
    }

    testWidgets('waking the Sandman on a small phone with large text', (
      tester,
    ) async {
      final h = await open(
        tester,
        dunesLate,
        sky: 20,
        width: 320,
        height: 570,
        textScale: 2,
      );
      await h.tap(tester, 'dunes-nav-grain');
      await h.settle(tester);
      await reach(tester, 'sandman-wake', 'grain');
      await h.settle(tester);
      await h.tap(tester, 'sandman-wake');
      await h.settle(tester);
      await scan(tester, 'wake 1');
      for (var i = 0; i < 2; i++) {
        await tester.tap(key('wake-show'));
        await h.settle(tester, frames: 15);
        await scan(tester, 'wake ${i + 2}');
      }
      await h.tap(tester, 'wake-ok');
      await h.settle(tester, frames: 20);
      expect(key('dunes-page'), findsOneWidget);
    });

    testWidgets('every currency’s card fits a small phone with large text', (
      tester,
    ) async {
      final h = await open(
        tester,
        dunesMid,
        width: 320,
        height: 570,
        textScale: 2,
      );
      for (final r in Resource.values) {
        final here = tester.element(key('dunes-page'));
        unawaited(ResourceSheet.open(here, r));
        await h.settle(tester, frames: 10);
        await scan(tester, r.name);
        await tester.drag(find.text('What is it for?'), const Offset(0, -300));
        await h.settle(tester, frames: 6);
        await scan(tester, r.name);
        Navigator.of(here).pop();
        await h.settle(tester, frames: 10);
      }
    });

    testWidgets('reduced motion: the map stands still', (tester) async {
      final h = await open(tester, dunesMid, reduceMotion: true);
      await scan(tester, 'page');
      expect(tester.binding.transientCallbackCount, lessThan(3));
      // The caravans still get home.
      await later(tester, h, const Duration(minutes: 8));
      expect(find.text('Sell 4 loads'), findsOneWidget);
    });
  });
}
