// 1.9.1: the way of the money, gems and gifts in reach, a price just short.
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/night_pass.dart';
import 'package:dreamloom/config/planned_prices.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/flow_strip.dart';
import 'package:dreamloom/ui/shop/gifts.dart';
import 'package:dreamloom/ui/shop/short_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

GameState _job(GameState g, double minutes) {
  final ms = appStart.millisecondsSinceEpoch;
  return g.copyWith(
    growth: g.growth.copyWith(
      jobs: [
        BuildJob(
          id: 'loom_0',
          kind: BuildKind.look,
          startMs: ms,
          endMs: ms + (minutes * 60000).round(),
        ),
      ],
    ),
  );
}

void main() {
  testWidgets('a new player sees the three steps, and can not get lost', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester, width: 360, height: 740);
    for (final id in MoneyFlow.steps) {
      expect(find.byKey(Key('flow-${id.name}')), findsOneWidget);
    }
    expect(find.text('Moonlight'), findsOneWidget);
    // Luma leads: no gifts, no pass, no shop yet, and the strip rests.
    expect(find.byKey(const Key('open-free')), findsNothing);
    expect(find.byKey(const Key('info-stars')), findsNothing);
    await tester.tapAt(tester.getCenter(find.byKey(const Key('flow-strip'))));
    await h.settle(tester);
    expect(find.byKey(const Key('flow-sheet')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('the slowest step is named, and only when nobody works by hand', () {
    var g = quietGame();
    g = g.copyWith(
      looms: [
        for (final (i, l) in g.looms.indexed)
          i == 0 ? l.copyWith(level: 40, hasHelper: true) : l,
      ],
    );
    g = g
        .withStation(StationId.well, g.well.copyWith(level: 40, keeper: true))
        .withStation(StationId.post, g.post.copyWith(level: 1, keeper: true));
    final f = MoneyFlow.of(g, appStart);
    expect(f.hand, isEmpty);
    expect(f.slow, Engine.stationRates(g, appStart).bottleneck);
    expect(f.slow, isNotNull);
    final by = MoneyFlow.of(
      g.withStation(StationId.well, g.well.copyWith(keeper: false)),
      appStart,
    );
    expect(by.hand, {StationId.well});
    expect(by.slow, isNull);
  });

  testWidgets(
    'the dreamlight says where it comes from, and Go leads to a building',
    (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester, width: 320, height: 640, textScale: 1.6);
      await h.tap(tester, 'info-dreamlight');
      await h.settle(tester);
      expect(find.byKey(const Key('flow-sheet')), findsOneWidget);
      await h.tap(tester, 'flow-go-well');
      await h.settle(tester);
      expect(find.byKey(const Key('flow-sheet')), findsNothing);
      expect(find.byKey(const Key('station-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('gifts: each ad is asked for, pays once and is counted', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.tap(tester, 'open-free');
    await h.settle(tester);
    expect(h.ads.shown, isEmpty);
    final light = h.game.dreamlight;
    await h.tap(tester, 'light-ad-go');
    await h.settle(tester);
    expect(h.ads.shown, [AdPlacement.lightGift]);
    expect(h.game.dreamlight, greaterThan(light));
    final gems = h.game.stars;
    await h.tap(tester, 'stars-ad-go');
    await h.settle(tester);
    expect(h.game.stars, gems + Balance.freeStarsPerAd);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the builder on the map can be hurried by an ad', (tester) async {
    final h = AppHarness(save: _job(quietGame(), 25));
    await h.pump(tester);
    expect(find.byKey(const Key('job-loom_0')), findsOneWidget);
    await h.tap(tester, 'open-free');
    await h.settle(tester);
    // Less than an ad is worth is left: it will be done.
    expect(find.text('Finish now!'), findsOneWidget);
    await h.tap(tester, 'builder-ad-go');
    await h.settle(tester);
    expect(h.ads.shown, [AdPlacement.buildCut]);
    expect(h.game.growth.jobs, isEmpty);
  });

  testWidgets('the plus at the gems opens the six packs, over any place', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame().copyWith(stars: 0));
    await h.pump(tester);
    await h.tap(tester, 'info-stars');
    await h.settle(tester);
    expect(find.byKey(const Key('get-sheet')), findsOneWidget);
    expect(find.byKey(const Key('product-gems_60')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('bag-0')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('get-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });

  Future<bool Function()> short(
    WidgetTester tester,
    AppHarness h, {
    required double cost,
    bool gems = false,
  }) async {
    var bought = false;
    ShortSheet.open(
      h.world.context,
      cost: cost,
      gems: gems,
      onBuy: () => bought = true,
    ).ignore();
    await h.settle(tester);
    return () => bought;
  }

  testWidgets('short of dreamlight: gems fill it up and the buy goes on', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame().copyWith(stars: 40));
    await h.pump(tester);
    final cost = h.game.dreamlight + LightRules.bag(h.game, 0, appStart) / 4;
    final bought = await short(tester, h, cost: cost);
    expect(find.byKey(const Key('short-sheet')), findsOneWidget);
    await h.tap(tester, 'short-gems');
    await h.settle(tester);
    expect(bought(), isTrue);
    expect(h.game.stars, lessThan(40));
    expect(h.game.dreamlight, greaterThanOrEqualTo(cost));
    expect(find.byKey(const Key('short-sheet')), findsNothing);
  });

  testWidgets('no gems either: the packs open and nothing is spent', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame().copyWith(stars: 0));
    await h.pump(tester);
    final bought = await short(
      tester,
      h,
      cost: h.game.dreamlight + LightRules.bag(h.game, 0, appStart),
    );
    await h.tap(tester, 'short-gems');
    await h.settle(tester);
    expect(find.byKey(const Key('get-sheet')), findsOneWidget);
    expect(bought(), isFalse);
    expect(h.game.stars, 0);
  });

  testWidgets('closing it buys nothing', (tester) async {
    final h = AppHarness(save: quietGame().copyWith(stars: 40));
    await h.pump(tester);
    final bought = await short(tester, h, cost: h.game.dreamlight + 50);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await h.settle(tester);
    expect(bought(), isFalse);
    expect(h.game.stars, 40);
  });

  test('every product has a planned price', () {
    for (final id in [
      ...Balance.starPacks.keys,
      ...NightPass.products,
      'starter_pack',
      'remove_ads',
      'golden_loom',
      Balance.dreamJarProductId,
    ]) {
      expect(PlannedPrices.rupees[id], isNotNull, reason: id);
    }
  });

  test('a gift says what it is before any ad', () {
    final g = quietGame();
    for (final v in GiftView.all(g, appStart)) {
      expect(v.title, isNotEmpty);
      expect(v.line, isNotEmpty);
    }
    expect(GiftView.job(_job(g, 5), appStart)?.id, 'loom_0');
    expect(GiftView.job(g, appStart), isNull);
  });

  test('builds take minutes, then hours', () {
    double at(int level) => Builders.buildSeconds(level);
    expect(at(1), lessThan(60));
    expect(at(10), greaterThanOrEqualTo(300));
    expect(at(15), greaterThanOrEqualTo(1800));
    expect(at(30), greaterThanOrEqualTo(7200));
  });
}
