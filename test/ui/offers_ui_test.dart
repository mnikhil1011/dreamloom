// The optional offers on screen (pictures with CAPTURE_SCREENSHOTS=1).
import 'dart:async';
import 'dart:io';

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/engine/sea_haul.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/offers_state.dart';
import 'package:dreamloom/ui/islands/world_map.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/ui/islands/sea/haul_view.dart';
import 'package:dreamloom/ui/widgets/offer_strip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../islands/sea_test_utils.dart';
import '../world/world_test_utils.dart';

final _until = appStart.add(const Duration(seconds: 60)).millisecondsSinceEpoch;

GameState _with(
  GameState g,
  AdPlacement kind,
  Map<String, double> gift, [
  IslandId? island,
]) => g.copyWith(
  stats: g.stats.copyWith(playSeconds: 7200),
  offers: OffersState(
    nextVisit: 1e9,
    open: [Offer(kind: kind, island: island, untilMs: _until, gift: gift)],
  ),
);

/// The dream visitor waits in a bubble over the square (2.0): a tap on it
/// brings the choice.
Future<void> meet(WidgetTester tester) async {
  final bubble = find.byKey(const Key('visitor-bubble'));
  if (bubble.evaluate().isEmpty) return;
  await tester.tap(bubble);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  final town = {
    AdPlacement.dreamVisitor: Offers.visitorGifts[0],
    AdPlacement.dailyChest: const {'stars': 20.0, 'rare': 1.0},
    AdPlacement.nightmare: const {'minutes': 10.0},
  };

  for (final MapEntry(key: kind, value: gift) in town.entries) {
    testWidgets('${kind.name} in the town', (tester) async {
      await tester.runAsync(loadFonts);
      final h = AppHarness(save: _with(quietGame(), kind, gift));
      await h.pump(tester, width: 360, height: 760);
      await meet(tester);
      expect(find.byKey(Key('offer-${kind.name}')), findsOneWidget);
      await shot(tester, 'offer_${kind.name}');
      final no = tester.getSize(find.byKey(const Key('offer-no')));
      final yes = tester.getSize(find.byKey(const Key('offer-yes')));
      expect(no, yes, reason: 'Not now is as big as Watch');
      await h.tap(tester, 'offer-yes');
      await h.settle(tester);
      expect(h.ads.shown, [kind]);
      expect(find.byKey(Key('offer-${kind.name}')), findsNothing);
      expect(h.analytics.named('offer_seen'), hasLength(1));
      expect(h.analytics.named('offer_taken'), hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Not now closes it without an ad', (tester) async {
    final h = AppHarness(
      save: _with(quietGame(), AdPlacement.dreamVisitor, const {'shards': 2}),
    );
    await h.pump(tester, width: 320, height: 568, textScale: 2);
    await meet(tester);
    expect(tester.takeException(), isNull);
    final shards = h.game.shards;
    await h.tap(tester, 'offer-no');
    await h.settle(tester);
    expect(find.byType(OfferButtons), findsNothing);
    expect(h.ads.shown, isEmpty);
    expect(h.game.shards, shards);
  });

  testWidgets('with Remove ads the gift comes at once', (tester) async {
    final h = AppHarness(
      save: _with(
        quietGame().copyWith(removeAds: true),
        AdPlacement.dreamVisitor,
        const {'shards': 2},
      ),
    );
    await h.pump(tester);
    await meet(tester);
    expect(find.text('Take it'), findsOneWidget);
    final shards = h.game.shards;
    await h.tap(tester, 'offer-yes');
    await h.settle(tester);
    expect(h.ads.shown, isEmpty);
    expect(h.game.shards, shards + 2);
  });

  for (final owned in [true, false]) {
    testWidgets('quick taps are paid once, Remove ads $owned', (tester) async {
      final h = AppHarness(
        save: _with(
          quietGame().copyWith(removeAds: owned),
          AdPlacement.dreamVisitor,
          const {'shards': 12},
        ),
      );
      await h.pump(tester);
      await meet(tester);
      final had = h.game.shards;
      final at = tester.getCenter(find.byKey(const Key('offer-yes')));
      // The strip still takes taps while it fades away.
      for (var i = 0; i < 4; i++) {
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 60));
      }
      await h.settle(tester);
      expect(h.game.shards, had + 12);
      expect(h.ads.shown, hasLength(owned ? 0 : 1));
    });
  }

  for (final button in ['offer-yes', 'offer-no']) {
    for (final still in [false, true]) {
      testWidgets('more quick taps on $button never reach what lies behind, '
          'reduced motion $still', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: still);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final h = AppHarness(
          save: _with(
            quietGame().copyWith(removeAds: true),
            AdPlacement.dreamVisitor,
            const {'shards': 12},
          ),
        );
        await h.pump(tester);
        await meet(tester);
        final at = tester.getCenter(find.byKey(Key(button)));
        await tester.tapAt(at);
        await tester.pump();
        final strip = tester.renderObject(find.byType(OfferStrip));
        for (var ms = 0; ms < 300; ms += 50) {
          final hit = tester.hitTestOnBinding(at).path.map((e) => e.target);
          expect(hit, contains(strip), reason: 'a tap after $ms ms');
          await tester.pump(const Duration(milliseconds: 50));
        }
        await h.settle(tester, frames: 20);
        expect(find.byType(OfferButtons), findsNothing);
      });
    }
  }

  testWidgets('on an island: the harvest again, and 30 minutes less', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(atSea(seaMid), AdPlacement.islandHarvest, const {
        'pearl0': 3,
        'pearl1': 2,
      }, IslandId.sleepsea),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 760);
    await meet(tester);
    expect(find.byKey(const Key('offer-islandHarvest')), findsOneWidget);
    await shot(tester, 'offer_sea');
    await h.tap(tester, 'offer-yes');
    await h.settle(tester, frames: 20);
    if (OfferRules.speedHelps(h.game, IslandId.sleepsea, h.c.now)) {
      await h.tap(tester, 'speed-sleepsea');
      await h.settle(tester, frames: 15);
      await shot(tester, 'offer_speed');
      await h.tap(tester, 'ask-yes');
      await h.settle(tester, frames: 15);
      expect(h.ads.shown.last, AdPlacement.islandSpeed);
    }
    expect(tester.takeException(), isNull);
  });

  test('every offer has a picture', () {
    for (final k in AdPlacement.values) {
      for (final i in [null, ...IslandId.values]) {
        final o = Offer(kind: k, island: i, untilMs: 1, gift: const {});
        final file = IslandPic.asset(OfferText.picture(o));
        expect(File(file).existsSync(), isTrue, reason: file);
      }
    }
  });

  testWidgets('the same again waits until the haul is closed', (tester) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: _with(atSea(seaMid), AdPlacement.islandHarvest, const {
        'pearl0': 3,
      }, IslandId.sleepsea),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 760);
    await meet(tester);
    final strip = find.byKey(const Key('offer-islandHarvest'));
    expect(strip, findsOneWidget);
    unawaited(
      showHaul(
        tester.element(strip),
        SeaHaul.between(h.game, h.game),
        title: 'Back at the station',
      ),
    );
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('haul')), findsOneWidget);
    expect(strip, findsNothing);
    h.clock.advance(const Duration(seconds: 40));
    h.c.renewHarvestOffer(IslandId.sleepsea);
    expect(
      h.game.offers.open.single.untilMs - h.c.now.millisecondsSinceEpoch,
      Offers.openSeconds[AdPlacement.islandHarvest]! * 1000,
      reason: 'all of its time, however long the haul was read',
    );
    Navigator.of(tester.element(find.byKey(const Key('haul')))).pop();
    await h.settle(tester, frames: 20);
    expect(strip, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (w, h, text) in [
    (320.0, 568.0, 1.0),
    (320.0, 568.0, 2.0),
    (360.0, 760.0, 1.0),
    (411.0, 891.0, 1.3),
    (800.0, 1280.0, 1.0),
  ]) {
    testWidgets('a late tap on an offer finds no goal or island behind it, '
        '${w.round()}x${h.round()} at $text', (tester) async {
      final app = AppHarness(
        save: _with(quietGame(), AdPlacement.dreamVisitor, const {
          'shards': 12,
        }),
      );
      await app.pump(tester, width: w, height: h, textScale: text);
      await meet(tester);
      final was = [
        for (final k in ['offer-no', 'offer-yes'])
          tester.getRect(find.byKey(Key(k))),
      ];
      await shot(tester, 'offer_buttons_${w.round()}_$text');
      await app.tap(tester, 'offer-no');
      await app.settle(tester, frames: 12);
      expect(find.byType(OfferButtons), findsNothing);
      // The mission comes back only when no late tap can be meant.
      expect(find.byKey(const Key('goal-card')), findsNothing);
      final behind = [
        for (final f in [
          find.byType(IslandsButton),
          find.byKey(const Key('open-minigames')),
        ])
          for (final e in f.evaluate())
            tester.getRect(find.byElementPredicate((x) => x == e)),
      ];
      for (final r in behind) {
        for (final b in was) {
          expect(r.overlaps(b), isFalse, reason: '$r under $b');
        }
      }
      await tester.pump(const Duration(seconds: 2));
      await app.settle(tester);
      expect(find.byKey(const Key('goal-card')), findsOneWidget);
      await shot(tester, 'offer_gone_${w.round()}_$text');
      expect(tester.takeException(), isNull);
    });
  }
}
