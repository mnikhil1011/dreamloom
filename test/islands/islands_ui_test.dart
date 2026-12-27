import 'dart:math' as math;

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/ui/islands/boat_journey.dart';
import 'package:dreamloom/ui/islands/travel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// 1.6, the shared base on screen: the wreck, the bottle, the first ride,
/// the world map and the way back.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  /// A game installed [days] - 1 days ago.
  GameState game(
    int days, {
    int level = 0,
    double light = 0,
    IslandsState islands = const IslandsState(),
  }) => quietGame().copyWith(
    installMs: appStart
        .subtract(Duration(days: days - 1))
        .millisecondsSinceEpoch,
    growth: GrowthState(town: math.max(1.0, level.toDouble())),
    dreamlight: light,
    islands: islands,
  );
  const sailed = IslandsState(
    boatRepaired: true,
    bottleRead: true,
    visited: {IslandId.sleepsea},
  );

  testWidgets('an island that is not built never shows', (tester) async {
    Islands.previewUnbuilt = false;
    final h = AppHarness(
      save: quietGame().copyWith(
        dawnCount: 9,
        islands: const IslandsState(
          boatRepaired: true,
          bottleRead: true,
          visited: {IslandId.sleepsea},
        ),
      ),
    );
    await h.pump(tester);
    await h.tap(tester, 'islands-button');
    await h.settle(tester, frames: 20);
    expect(find.text('The Sleepsea'), findsOneWidget);
    for (final d in Islands.all.where((d) => !d.built)) {
      expect(find.text(d.name), findsNothing);
      expect(find.text(d.teaser), findsNothing);
    }
  });

  testWidgets('day 1: a wreck that says what it needs', (tester) async {
    final h = AppHarness(save: game(1, level: 9), asIs: true);
    await h.pump(tester);
    expect(h.world.town.scene.byId('cove')!.sprite, 'cove_wreck');
    expect(h.world.town.scene.byId('bottle'), isNull);
    h.world.tapSprite('cove');
    await h.settle(tester, frames: 20);
    expect(key('cove-sheet'), findsOneWidget);
    expect(find.text('Town Level 12 (now 9)'), findsOneWidget);
    await h.tap(tester, 'repair-boat');
    expect(h.game.islands.boatRepaired, isFalse);
  });

  testWidgets('day 2: Luma reads the bottle, once', (tester) async {
    final h = AppHarness(save: game(2, level: 10));
    await h.pump(tester);
    expect(h.world.town.scene.byId('bottle'), isNotNull);
    h.world.tapSprite('bottle');
    await h.settle(tester, frames: 20);
    expect(key('bottle-letter'), findsOneWidget);
    expect(h.game.islands.bottleRead, isTrue);
    expect(h.world.town.scene.byId('bottle'), isNull);
  });

  testWidgets('day 3: repair, set sail, ride, arrive, and home again', (
    tester,
  ) async {
    final h = AppHarness(save: game(3, level: 12, light: 1e30));
    await h.pump(tester);
    expect(key('islands-button'), findsNothing);
    h.world.tapSprite('cove');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'repair-boat');
    await h.settle(tester, frames: 20);
    expect(h.game.islands.boatRepaired, isTrue);
    expect(h.world.town.scene.byId('cove')!.sprite, 'cove_pier');
    await h.tap(tester, 'set-sail');
    await h.settle(tester, frames: 20);
    expect(key('journey'), findsOneWidget);
    expect(h.game.islands.place, isNull);

    final ride = tester.state<BoatJourneyState>(find.byType(BoatJourney));
    // Taps fill the sail and shorten the way.
    for (var i = 0; i < 60 && ride.scene == JourneyScene.sail; i++) {
      await tester.tapAt(const Offset(200, 500));
      for (var f = 0; f < 10; f++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    expect(ride.scene, JourneyScene.station);
    for (final line in BoatJourney.mossback) {
      expect(find.text(line), findsOneWidget);
      await tester.tapAt(const Offset(200, 300));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(ride.scene, JourneyScene.dive);
    for (var f = 0; f < 130; f++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // The dark waits for the player's own tap.
    expect(ride.scene, JourneyScene.dark);
    await tester.pump(const Duration(seconds: 5));
    expect(ride.scene, JourneyScene.dark);
    await tester.tapAt(const Offset(200, 300));
    for (var f = 0; f < 40; f++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await h.settle(tester, frames: 20);
    expect(key('journey'), findsNothing);
    expect(key('island-sleepsea'), findsOneWidget);
    expect(key('nav'), findsNothing);
    expect(h.game.islands.visited, {IslandId.sleepsea});

    // Home: one tap on the map and a two-second wipe.
    await h.tap(tester, 'islands-button');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'place-town');
    await tester.pump(TravelWipe.length ~/ 4);
    expect(key('travel-wipe'), findsOneWidget);
    await h.play(tester, TravelWipe.length);
    await h.settle(tester, frames: 20);
    expect(key('travel-wipe'), findsNothing);
    expect(key('world-map'), findsNothing);
    expect(h.game.islands.place, isNull);
    expect(key('nav'), findsOneWidget);
  });

  testWidgets('without a tap the boat still arrives in under a minute', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    final h = AppHarness(
      save: game(
        3,
        level: 12,
        islands: const IslandsState(boatRepaired: true, bottleRead: true),
      ),
    );
    await h.pump(tester);
    h.world.tapSprite('cove');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'set-sail');
    await h.settle(tester, frames: 10);
    final ride = tester.state<BoatJourneyState>(find.byType(BoatJourney));
    for (var f = 0; f < 420; f++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(ride.scene, JourneyScene.station);
    // Skip arrives too.
    await h.tap(tester, 'journey-skip');
    await h.settle(tester, frames: 20);
    expect(h.game.islands.place, IslandId.sleepsea);
  });

  testWidgets('Back leaves an island for the town', (tester) async {
    final h = AppHarness(
      save: game(
        9,
        level: 12,
        islands: sailed.copyWith(place: IslandId.sleepsea),
      ),
    );
    await h.pump(tester);
    expect(key('island-sleepsea'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await h.play(tester, const Duration(seconds: 3));
    await h.settle(tester, frames: 20);
    expect(h.game.islands.place, isNull);
  });

  testWidgets('the map: misty places say only their teaser', (tester) async {
    final h = AppHarness(save: game(15, level: 15, islands: sailed));
    await h.pump(tester);
    await h.tap(tester, 'islands-button');
    await h.settle(tester, frames: 20);
    expect(find.text('Dream town'), findsOneWidget);
    expect(find.text('The Sleepsea'), findsOneWidget);
    expect(find.text('The Stargarden'), findsNothing);
    expect(find.text(Islands.of(IslandId.stargarden).teaser), findsOneWidget);
    expect(find.text(Islands.of(IslandId.dunes).teaser), findsNothing);
    await h.tap(tester, 'place-stargarden');
    await h.settle(tester, frames: 20);
    expect(h.game.islands.place, isNull);
    // The first ride again, from the station, changes nothing.
    await h.tap(tester, 'map-station');
    await h.settle(tester, frames: 10);
    await h.tap(tester, 'replay-ride');
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'journey-skip');
    await h.settle(tester, frames: 20);
    expect(key('world-map'), findsOneWidget);
    expect(h.game.islands.place, isNull);
  });

  for (final (w, ht, scale) in const [
    (320.0, 568.0, 1.0),
    (320.0, 568.0, 2.0),
    (360.0, 780.0, 1.6),
    (411.0, 860.0, 1.3),
    (800.0, 1280.0, 1.3),
  ]) {
    testWidgets('all of it fits ${w.round()}x${ht.round()} at $scale', (
      tester,
    ) async {
      final h = AppHarness(
        save: game(
          15,
          level: 15,
          light: 1e30,
          islands: const IslandsState(bottleRead: true),
        ),
      );
      await h.pump(tester, width: w, height: ht, textScale: scale);
      h.world.tapSprite('cove');
      await h.settle(tester, frames: 20);
      expect(tester.takeException(), isNull);
      await h.scrollTo(tester, key('repair-boat'));
      await h.tap(tester, 'repair-boat');
      await h.settle(tester, frames: 20);
      await h.scrollTo(tester, key('set-sail'));
      await h.tap(tester, 'set-sail');
      await h.settle(tester, frames: 20);
      final ride = tester.state<BoatJourneyState>(find.byType(BoatJourney));
      for (final s in JourneyScene.values) {
        if (s == JourneyScene.sail) ride.sailed = 0.999;
        for (var f = 0; f < 25; f++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull, reason: '$s');
        if (ride.scene == JourneyScene.station) break;
      }
      expect(
        tester.getRect(key('journey-says')).top,
        greaterThan(0),
        reason: 'the words fit',
      );
      await h.tap(tester, 'journey-skip');
      await h.settle(tester, frames: 20);
      expect(tester.takeException(), isNull);
      await h.tap(tester, 'islands-button');
      await h.settle(tester, frames: 20);
      expect(tester.takeException(), isNull);
      expect(key('world-map'), findsOneWidget);
    });
  }
}
