// The launch's goals on screen: the Night Pass, What's next, island packs
// and Opening Night (pictures with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/config/surveys.dart';

import 'dart:async';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/night_pass.dart';
import 'package:dreamloom/config/packs.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/ui/islands/pack_look.dart';
import 'package:dreamloom/ui/screens/event_screen.dart';
import 'package:dreamloom/ui/screens/journal_sheet.dart';
import 'package:dreamloom/ui/screens/night_pass_sheet.dart';
import 'package:dreamloom/ui/screens/whats_next_sheet.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../home/home_test_utils.dart';
import '../world/world_test_utils.dart';

final int _ms = appStart.millisecondsSinceEpoch;

GameState _with(LaunchState l) => quietGame().copyWith(launch: l);

void main() {
  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  testWidgets('the Night Pass: take one, then all, then nothing', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(
        LaunchState(
          pass: PassState(
            season: 1,
            startMs: _ms,
            points: 7 * NightPass.stepPoints + 8,
            taken: const {1, 2},
            bought: true,
          ),
        ),
      ),
    );
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'journal-pass');
    await h.settle(tester);
    expect(find.byType(NightPassSheet), findsOneWidget);
    await shot(tester, 'night_pass');
    await h.tap(tester, 'pass-3');
    await h.settle(tester);
    expect(h.game.launch.pass.taken, {1, 2, 3});
    final stars = h.game.stars;
    await h.tap(tester, 'pass-claim-all');
    await h.settle(tester);
    expect(h.game.launch.pass.taken, {for (var i = 1; i <= 7; i++) i});
    expect(h.game.stars, greaterThan(stars));
    expect(find.text('Nothing to take yet'), findsOneWidget);
    expect(h.analytics.named('pass_claim'), hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Night Pass is bought from the Shop, once seen', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(
        LaunchState(
          pass: PassState(
            season: 1,
            startMs: _ms,
            points: 3 * NightPass.stepPoints,
          ),
        ),
      ),
    );
    await h.pump(tester, width: 360, height: 760);
    // Nobody is told about gifts they can't take.
    expect(find.byKey(const Key('pass-chip')), findsNothing);
    await h.openTab(tester, 'Shop');
    await tester.scrollUntilVisible(
      find.byKey(const Key('see-night_pass')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('shop-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await h.settle(tester);
    await h.tap(tester, 'see-night_pass');
    await h.settle(tester);
    expect(h.billing.bought, isEmpty, reason: 'looking is not buying');
    expect(find.byKey(const Key('pass-odds')), findsOneWidget);
    await h.scrollTo(tester, find.byKey(const Key('buy-night_pass')));
    expect(find.text('₹149').hitTestable(), findsOneWidget);
    await shot(tester, 'night_pass_offer');
    await h.tap(tester, 'pass-1');
    expect(h.game.launch.pass.taken, isEmpty);
    await h.tap(tester, 'buy-night_pass');
    await h.settle(tester);
    expect(h.billing.bought, ['night_pass']);
    h.billing.emit(
      const PurchaseEvent(
        productId: 'night_pass',
        status: PurchaseStatus.purchased,
        token: 'pass-token',
      ),
    );
    await h.settle(tester);
    expect(h.game.launch.pass.bought, isTrue);
    expect(find.byKey(const Key('offer-night_pass')), findsNothing);
    await shot(tester, 'night_pass_owned');
    await h.tap(tester, 'pass-claim-all');
    await h.settle(tester);
    expect(h.game.launch.pass.taken, {1, 2, 3});
    expect(h.game.launch.pass.midnightTaken, isEmpty);
    await h.tap(tester, 'got-cards-ok');
    await h.settle(tester);
    // The upgrade is a product of its own, for the difference.
    await h.tap(tester, 'buy-midnight_upgrade');
    await h.settle(tester);
    expect(h.billing.bought, ['night_pass', 'midnight_upgrade']);
    h.billing.emit(
      const PurchaseEvent(
        productId: 'midnight_upgrade',
        status: PurchaseStatus.purchased,
        token: 'upgrade-token',
      ),
    );
    await h.settle(tester);
    expect(find.byKey(const Key('pass-offer')), findsNothing);
    await shot(tester, 'midnight_pass');
    await h.tap(tester, 'pass-claim-all');
    await h.settle(tester);
    expect(h.game.launch.pass.midnightTaken, {1, 2, 3});
    expect(tester.takeException(), isNull);
  });

  testWidgets('What’s next opens from the Journal', (tester) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: quietGame());
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'journal-next');
    await h.settle(tester);
    expect(find.byType(WhatsNextSheet), findsOneWidget);
    await shot(tester, 'whats_next');
    expect(tester.takeException(), isNull);
  });

  test('What’s next has something at every point of the game', () {
    var g = quietGame();
    for (final day in [0, 5, 30, 90, 400]) {
      final things = WhatsNext.of(g, appStart.add(Duration(days: day)));
      expect(things.length, greaterThanOrEqualTo(3), reason: 'day $day');
      for (final t in things) {
        expect(t.value, inInclusiveRange(0, 1), reason: t.id);
      }
      expect({for (final t in things) t.id}, hasLength(things.length));
      g = g.copyWith(dawnCount: g.dawnCount + 12);
    }
  });

  for (final (w, ht, scale) in [
    (320.0, 568.0, 1.0),
    (360.0, 640.0, 2.0),
    (411.0, 891.0, 1.0),
    (800.0, 1280.0, 1.3),
  ]) {
    testWidgets('the card odds come before a pass can be bought, '
        '${w.round()}x${ht.round()} at $scale', (tester) async {
      await tester.runAsync(loadFonts);
      final h = AppHarness(
        save: _with(
          LaunchState(pass: PassState(season: 1, startMs: _ms, points: 150)),
        ),
      );
      await h.pump(tester, width: w, height: ht, textScale: scale);
      await h.openTab(tester, 'Shop');
      await tester.scrollUntilVisible(
        find.byKey(const Key('see-night_pass')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('shop-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await h.settle(tester);
      await h.tap(tester, 'see-night_pass');
      await h.settle(tester);
      final odds = find.byKey(const Key('pass-odds'));
      final offer = find.byKey(const Key('offer-night_pass'));
      expect(
        tester.getBottomLeft(odds).dy,
        lessThanOrEqualTo(tester.getTopLeft(offer).dy),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a pack is in the Shop for two days, and dresses the boat', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(
        LaunchState(
          packUntil: {
            for (final id in IslandId.values)
              id: _ms + const Duration(hours: 40).inMilliseconds,
          },
        ),
      ),
    );
    await h.pump(tester, width: 360, height: 760);
    await h.openTab(tester, 'Shop');
    await h.settle(tester);
    await h.scrollTo(tester, find.byKey(const Key('product-pack_sleepsea')));
    for (final id in IslandId.values) {
      expect(find.byKey(Key('product-${IslandPacks.ids[id]}')), findsOneWidget);
    }
    // Each shows the money it pays (QA: the Dunes' showed sleep sand).
    for (final (id, coin) in [
      (IslandId.sleepsea, 'cur_deepglow'),
      (IslandId.stargarden, 'cur_stardust'),
      (IslandId.dunes, 'cur_glimmer'),
    ]) {
      expect(
        find.descendant(
          of: find.byKey(Key('product-${IslandPacks.ids[id]}')),
          matching: find.byWidgetPredicate(
            (w) => w is GameIcon && w.name == coin,
          ),
        ),
        findsOneWidget,
        reason: id.name,
      );
    }
    await shot(tester, 'shop_packs');
    h.billing.autoResult = PurchaseStatus.purchased;
    await h.tap(tester, 'buy-pack_sleepsea');
    await h.settle(tester);
    expect(h.game.launch.packs, {IslandId.sleepsea});
    expect(find.byKey(const Key('product-pack_sleepsea')), findsNothing);
    expect(PackLook.of('nautilus_bell_3'), IslandId.sleepsea);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Opening Night runs from its start, with its lantern', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final bank = testBank(decodeScale: 0.5);
    final g = _with(LaunchState(openingMs: _ms - 1000, keepsake: true));
    await preloadTown(tester, bank, withTown(g));
    final h = AppHarness(save: g, sprites: () => bank);
    await h.pump(tester, width: 360, height: 760);
    await settleReal(tester, ms: 400);
    await h.settle(tester, frames: 20);
    await shot(tester, 'opening_town');
    await h.openEvent(tester);
    await h.settle(tester);
    expect(find.byType(EventScreen), findsOneWidget);
    expect(find.text('Opening Night'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byKey(const Key('event-keepsake')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await shot(tester, 'opening_event');
    expect(tester.takeException(), isNull);
  });

  testWidgets('five taps for Luma, then her thanks', (tester) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: quietGame().copyWith(
        installMs: _ms - const Duration(days: 3).inMilliseconds,
      ),
    );
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'journal-survey');
    await h.settle(tester);
    await shot(tester, 'survey');
    final stars = h.game.stars;
    for (var q = 0; q < 5; q++) {
      await h.tap(tester, 'survey-$q-1');
    }
    await shot(tester, 'survey_done');
    await h.tap(tester, 'survey-claim');
    await h.settle(tester);
    expect(h.game.stars, stars + Surveys.stars);
    expect(h.analytics.named('survey_answer'), hasLength(5));
    expect(h.game.launch.surveys, {3});
    expect(tester.takeException(), isNull);
  });

  testWidgets('the review waits for a quiet town', (tester) async {
    final h = AppHarness(save: _with(const LaunchState(reviewDue: true)));
    await h.pump(tester);
    Future<void> wait(int seconds) async {
      for (var i = 0; i < seconds; i++) {
        h.clock.advance(const Duration(seconds: 1));
        h.c.advance();
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    h.c.setTab(1);
    await wait(40);
    expect(h.review.asked, 0, reason: 'not over the upgrades');
    h.c.setTab(0);
    await wait(10);
    expect(h.review.asked, 0);
    await wait(10);
    expect(h.review.asked, 1);
    await wait(60);
    expect(h.review.asked, 1);
    expect(h.game.launch.reviewDue, isFalse);
  });

  testWidgets('milestones and the length of a stay are logged once', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(), asIs: true);
    await h.pump(tester);
    for (var i = 0; i < 12; i++) {
      h.clock.advance(const Duration(milliseconds: 100));
      h.c.advance();
    }
    expect(h.analytics.named('milestone'), isEmpty);
    final g = h.game;
    h.c.debugSetGame(g.copyWith(growth: const GrowthState(town: 5)));
    for (var i = 0; i < 25; i++) {
      h.clock.advance(const Duration(milliseconds: 100));
      h.c.advance();
    }
    expect(h.analytics.named('milestone').single.params['step'], 'town_5');
    h.c.setTab(4);
    await h.c.onPause();
    await h.c.onPause();
    final end = h.analytics.named('session_end').single.params;
    expect(end['screen'], 'shop');
    expect(end['seconds'], greaterThan(2));
  });

  testWidgets('Take all shows every card that came, the best first', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(
        LaunchState(
          pass: PassState(
            season: 1,
            startMs: _ms,
            points: 10 * NightPass.stepPoints,
            bought: true,
            midnight: true,
          ),
        ),
      ),
    );
    await h.pump(tester, width: 360, height: 760);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'journal-pass');
    await h.settle(tester);
    final before = h.game.cards;
    await h.tap(tester, 'pass-claim-all');
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('got-cards')), findsOneWidget);
    final names = [
      for (final e in find.byType(Container).evaluate())
        if (e.widget.key case final ValueKey<String> k
            when k.value.startsWith('got-'))
          k.value,
    ];
    // Steps 5 and 10 of the lower row are epic cards, of the upper row rare.
    expect(names.first, endsWith('-epic'));
    expect(names.last, endsWith('-common'));
    final got = {for (final n in names) n.substring(4, n.lastIndexOf('-'))};
    expect(got, {
      for (final e in h.game.cards.entries)
        if (e.value != before[e.key]) e.key,
    });
    await shot(tester, 'pass_got_cards');
    await h.tap(tester, 'got-cards-ok');
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('got-cards')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'in the last three days the next season is sold, and it says so',
    (tester) async {
      await tester.runAsync(loadFonts);
      const day = Duration.millisecondsPerDay;
      final h = AppHarness(
        save: _with(
          LaunchState(
            pass: PassState(
              season: 1,
              startMs: _ms - 28 * day,
              points: 3 * NightPass.stepPoints,
              bought: true,
            ),
          ),
        ),
      );
      await h.pump(tester, width: 360, height: 760);
      unawaited(
        NightPassSheet.open(tester.element(find.byKey(const Key('journal')))),
      );
      await h.settle(tester, frames: 20);
      expect(find.byKey(const Key('pass-for-next')), findsOneWidget);
      expect(find.textContaining('are yours at once'), findsNothing);
      expect(find.byKey(const Key('buy-midnight_upgrade')), findsNothing);
      await shot(tester, 'pass_next_season');
      Future<void> paid(String id) async {
        await h.tap(tester, 'buy-$id');
        await h.settle(tester);
      }

      await paid('night_pass');
      expect(h.game.launch.pass.ahead, 1);
      expect(find.byKey(const Key('buy-night_pass')), findsNothing);
      // From a sheet that shows older offers: nothing is bought.
      await h.c.buyProduct('night_pass');
      expect(h.billing.bought, ['night_pass']);
      await paid('midnight_upgrade');
      expect(h.game.launch.pass.aheadMidnight, 1);
      expect(find.byKey(const Key('pass-next-paid')), findsOneWidget);
      // This season's gifts can still be taken.
      await h.tap(tester, 'pass-claim-all');
      expect(h.game.launch.pass.taken, {1, 2, 3});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the Journal and the pass find their pictures loaded', (
    tester,
  ) async {
    imageCache
      ..clear()
      ..clearLiveImages();
    final h = AppHarness(save: quietGame());
    await h.pump(tester, width: 360, height: 760);
    final dpr = tester.view.devicePixelRatio;
    for (var i = 0; i < 40; i++) {
      await settleReal(tester, ms: 50);
    }
    Future<bool> there((String, double) p) async {
      final key = await tester.runAsync(
        () => IslandPic.provider(
          p.$1,
          IslandPic.decodedHeight(p.$2, dpr),
        ).obtainKey(ImageConfiguration.empty),
      );
      return imageCache.statusForKey(key!).live;
    }

    // Kept even when the phone asks for memory back.
    imageCache.clear();
    for (final p in [...JournalSheet.pics, ...NightPassSheet.pics]) {
      expect(await there(p), isTrue, reason: '$p');
    }
    // And the lists name every picture those pages show.
    const loaded = [...JournalSheet.pics, ...NightPassSheet.pics];
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 20);
    for (final e
        in find
            .descendant(
              of: find.byKey(const Key('journal-list')),
              matching: find.byType(IslandPic),
            )
            .evaluate()) {
      final pic = e.widget as IslandPic;
      expect(loaded, contains((pic.name, pic.height)));
    }
    expect(tester.takeException(), isNull);
  });
}
