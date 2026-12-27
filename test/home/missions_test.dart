import 'dart:io';

import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/goal_card.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart' show t0;
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

GameState beginner({double light = 0, int goal = 0}) {
  final g = quietGame();
  return g.copyWith(
    dreamlight: light,
    totalEarned: 500,
    venues: VenuesState(goal: goal),
  );
}

void main() {
  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.5), (800.0, 1.0)]) {
    testWidgets('every mission fits the town at $width dp x$scale', (
      tester,
    ) async {
      final h = AppHarness(save: beginner(light: 3), asIs: true);
      await h.pump(tester, width: width, textScale: scale);
      for (final goal in [0, 2, 3, 6, 7, 16, 24, 36, 37, 38, 39]) {
        h.container
            .read(gameProvider.notifier)
            .debugSetGame(
              h.game.copyWith(venues: h.game.venues.copyWith(goal: goal)),
            );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(GoalCard), findsWidgets, reason: '$goal');
        expect(tester.takeException(), isNull, reason: 'mission $goal');
      }
    });
  }

  testWidgets('a mission leads to its card; done, a tap takes the reward', (
    tester,
  ) async {
    final h = AppHarness(save: beginner(light: 500), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(find.byKey(const Key('card-loom_0')), findsOneWidget);
    h.world.widget.home.select(null);
    final g = h.game;
    h.container
        .read(gameProvider.notifier)
        .debugSetGame(
          g.copyWith(
            looms: [g.looms[0].copyWith(level: 5), ...g.looms.skip(1)],
          ),
        );
    await h.settle(tester);
    expect(find.byKey(const Key('goal-take')), findsOneWidget);
    expect(find.text('Done! Tap to collect'), findsOneWidget);
    final before = h.game.dreamlight;
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(h.game.venues.goal, 1);
    expect(h.game.dreamlight, greaterThan(before));
  });

  testWidgets('only one building carries the big arrow', (tester) async {
    final h = AppHarness(save: beginner(light: 500), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final best = [
      for (final s in h.world.town.scene.sprites)
        if (s.fx?.best ?? false) s.id,
    ];
    expect(best, ['loom_0']);
  });

  testWidgets('the theater: build, curtain up, wait, collect', (tester) async {
    final h = AppHarness(save: beginner(light: 5000, goal: 7), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(find.byType(VenueSheet), findsOneWidget);
    await tester.tap(find.byKey(const Key('venue-buy')));
    await h.settle(tester);
    expect(h.game.venues.venue('theater').level, 1);
    expect(find.byType(VenueSheet), findsNothing);
    // One tap opens the curtain, and a crowd comes.
    await h.tapMap(tester, 'venue_theater');
    expect(h.game.venues.venue('theater').playing, isTrue);
    await h.play(tester, const Duration(seconds: 1));
    expect(h.world.town.scene.byId('guest_theater_0'), isNotNull);
    await h.play(tester, Duration(seconds: Venues.theater.shows.first.seconds));
    final before = h.game.dreamlight;
    await h.tapMap(tester, 'venue_theater');
    expect(h.game.venues.shows, 1);
    expect(h.game.dreamlight, greaterThan(before));
    // Its badge shows the picture list with what comes later.
    h.world.openCard('venue_theater');
    await h.settle(tester);
    expect(find.text('Nightmare play'), findsOneWidget);
    expect(find.text('At level 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the first Dawn: the hand is on the gate, on nothing to buy', (
    tester,
  ) async {
    final at = Goals.chain.indexWhere((d) => d.kind == GoalKind.dawn);
    final base = beginner(light: 1e9);
    final h = AppHarness(
      save: base.copyWith(
        totalEarned: 1e13,
        venues: base.venues.copyWith(goal: at),
      ),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 800);
    await h.settle(tester);
    expect(GoalRules.current(h.game)!.done, isFalse);
    expect(GoalRules.bestBuy(h.game, h.clock.now()), isNull);
    expect(h.world.town.scene.handOn, 'gate');
    expect(h.world.town.scene.byId('gate'), isNotNull);
    expect(tester.takeException(), isNull);
  });

  test('a mission promises the same when the buns are eaten', () {
    final g = beginner();
    final now = t0;
    final hurrying = g.copyWith(
      venues: g.venues.copyWith(
        hurryMs: now.millisecondsSinceEpoch + 60 * 1000,
      ),
    );
    expect(GoalRules.reward(hurrying, now), GoalRules.reward(g, now));
  });

  testWidgets('fountain, bakery, bandstand, clock tower: build and use', (
    tester,
  ) async {
    final all = beginner(light: 1e16).copyWith(dawnCount: 20);
    for (final d in Venues.all.where((d) => d.kind != VenueKind.show)) {
      await tester.pumpWidget(const SizedBox());
      // The plots come one after another.
      final earlier = Venues.all.takeWhile((v) => v != d);
      final h = AppHarness(
        save: all.copyWith(
          venues: VenuesState(
            venues: {for (final v in earlier) v.id: const VenueState(level: 1)},
          ),
        ),
        asIs: true,
      );
      await h.pump(tester, width: 360, height: 800);
      h.world.openCard('venue_${d.id}');
      await h.settle(tester);
      expect(find.byType(VenueSheet), findsOneWidget, reason: d.id);
      await tester.tap(find.byKey(const Key('venue-buy')));
      await h.settle(tester);
      expect(h.game.venues.venue(d.id).level, 1, reason: d.id);
      if (d.kind.steady) {
        // Nothing to tap for: a tap opens its card.
        await h.tapMap(tester, 'venue_${d.id}');
        await h.settle(tester);
        expect(find.byType(VenueSheet), findsOneWidget, reason: d.id);
        expect(tester.takeException(), isNull, reason: d.id);
        continue;
      }
      // Ready the moment it stands; then it takes its time.
      final before = h.game;
      await h.tapMap(tester, 'venue_${d.id}');
      expect(h.game.venues.venue(d.id).times, 1, reason: d.id);
      expect(VenueRules.ready(h.game, d, h.clock.now()), isFalse);
      if (d.kind == VenueKind.treat) {
        expect(
          VenueRules.hurrying(h.game, h.clock.now().millisecondsSinceEpoch),
          isTrue,
        );
      } else {
        final after = h.game;
        expect(
          switch (d.kind) {
            VenueKind.stars => after.stars > before.stars,
            VenueKind.shards => after.shards > before.shards,
            _ => after.dreamlight > before.dreamlight,
          },
          isTrue,
          reason: d.id,
        );
      }
      expect(tester.takeException(), isNull, reason: d.id);
    }
  });

  for (final (width, height, scale) in [
    (320.0, 568.0, 2.0),
    (360.0, 800.0, 1.0),
    (800.0, 1280.0, 1.0),
  ]) {
    testWidgets('every place card fits, $width dp x$scale', (tester) async {
      for (final level in [0, 1, 30]) {
        await tester.pumpWidget(const SizedBox());
        final h = AppHarness(
          save: beginner(light: 1e9).copyWith(
            dawnCount: 2,
            venues: VenuesState(
              venues: {
                for (final d in Venues.all)
                  if (level > 0) d.id: VenueState(level: level),
              },
            ),
          ),
          asIs: true,
        );
        await h.pump(tester, width: width, height: height, textScale: scale);
        for (final d in Venues.all) {
          // Not yet to be seen: its plot comes after the ones before.
          if (!VenueRules.seen(h.game, d)) continue;
          h.world.openCard('venue_${d.id}');
          await h.settle(tester);
          expect(find.byType(VenueSheet), findsOneWidget, reason: d.id);
          expect(tester.takeException(), isNull, reason: '${d.id} $level');
          Navigator.of(tester.element(find.byType(VenueSheet))).pop();
          await h.settle(tester);
        }
      }
    });
  }

  test('every look of every place is a real picture', () {
    for (final d in Venues.all) {
      for (final level in [0, 1, 3, 6]) {
        for (final on in [false, true]) {
          final name = TownMap.venueSprite(d, level, null, on: on);
          expect(
            File('assets/3d/webp/venues/$name.webp').existsSync(),
            isTrue,
            reason: name,
          );
        }
      }
      expect(File('assets/3d/webp/props/${d.icon}.webp').existsSync(), isTrue);
    }
    for (final c in Goals.chapters) {
      expect(
        Directory('assets/3d/webp')
            .listSync(recursive: true)
            .any((f) => f.path.endsWith('/${c.picture.split('/').last}.webp')),
        isTrue,
        reason: c.picture,
      );
    }
  });

  testWidgets('someone at work is cheered on; their building opens its card', (
    tester,
  ) async {
    final g = beginner(goal: 3);
    final h = AppHarness(
      save: g.copyWith(
        looms: [
          g.looms[0].copyWith(hasHelper: true, running: true),
          ...g.looms.skip(1),
        ],
      ),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final before = h.game.dreamlight;
    h.world.cheer('helper_0');
    expect(h.game.venues.cheers, 1);
    expect(h.game.dreamlight, greaterThan(before));
    expect(h.world.town.scene.crew.any((c) => c.cheered), isTrue);
    await h.tapMap(tester, 'loom_0');
    await h.settle(tester);
    expect(find.byKey(const Key('station-panel')), findsOneWidget);
    expect(h.game.venues.cheers, 1);
  });

  testWidgets('a tap on a rested helper is their special move too', (
    tester,
  ) async {
    // Luma's lesson says "Tap a helper to use it"; since taps cheer (1.8)
    // nothing came of it.
    final g = beginner(goal: 5);
    final h = AppHarness(
      save: g.withStation(StationId.well, g.well.copyWith(keeper: true)),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final can = StationRules.canUseSkill(h.game, StationId.well, h.clock.now());
    expect(can, isTrue);
    h.world.cheer('keeper_well');
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      h.game.well.skillEndMs,
      greaterThan(h.clock.now().millisecondsSinceEpoch),
    );
    expect(h.world.popTexts, contains('Well surge!'));
    expect(h.game.venues.cheers, 1);
    // Tired: only a cheer.
    final ends = h.game.well.skillEndMs;
    await h.play(tester, const Duration(seconds: 2));
    h.world.cheer('keeper_well');
    expect(h.game.well.skillEndMs, ends);
  });

  testWidgets('a tap on the well-keeper beside Luma cheers, not Ask Luma', (
    tester,
  ) async {
    final g = beginner(goal: 3);
    final save = g.withStation(StationId.well, g.well.copyWith(keeper: true));
    // Real pictures: a tap on Luma's own shape is what took it.
    final bank = testBank(decodeScale: 0.5);
    await preloadTown(tester, bank, save);
    final h = AppHarness(save: save, asIs: true, sprites: () => bank);
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final scene = h.world.town.scene;
    final luma = scene.byId('luma')!;
    final cam = h.world.widget.home.camera;
    final who = scene.crew.firstWhere((m) => m.id == 'keeper_well');
    // Their round brings them right past her.
    for (var i = 0; i < 400; i++) {
      final a = cam.toScreen(WorldPoint(who.pos.x, who.pos.z, 0.45));
      final b = cam.toScreen(
        WorldPoint(luma.pos.x, luma.pos.z, luma.pos.y + 0.45),
      );
      if ((a - b).distance < 11) break;
      scene.update(0.05);
    }
    final at = cam.toScreen(WorldPoint(who.pos.x, who.pos.z, 0.45));
    await tester.tapAt(tester.getTopLeft(find.byType(WorldHome)) + at);
    await h.settle(tester);
    expect(find.byKey(const Key('ask-luma')), findsNothing);
    expect(h.game.venues.cheers, 1);
  });
  for (final (width, scale) in [(411.0, 1.0), (360.0, 1.0), (320.0, 2.0)]) {
    testWidgets('a done mission fits at $width dp x$scale', (tester) async {
      await tester.runAsync(loadFonts);
      final g = beginner(goal: 9);
      final h = AppHarness(
        save: g.copyWith(
          looms: [
            g.looms[0],
            g.looms[1].copyWith(level: 1, hasHelper: true),
            ...g.looms.skip(2),
          ],
        ),
        asIs: true,
      );
      await h.pump(tester, width: width, height: 800, textScale: scale);
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byType(GoalCard).first);
      for (final k in ['goal-done', 'goal-text', 'goal-take']) {
        final r = tester.getRect(find.byKey(Key(k)));
        expect(card.inflate(0.5).contains(r.topLeft), isTrue, reason: k);
        expect(card.inflate(0.5).contains(r.bottomRight), isTrue, reason: k);
      }
      expect(card.height, lessThan(130));
    });
  }

  testWidgets('the hand is where the mission wants a tap', (tester) async {
    // Rich enough that there is always something to buy as well.
    final g = beginner(light: 104, goal: 3);
    final h = AppHarness(
      save: g
          .copyWith(
            looms: [
              g.looms[0].copyWith(level: 5, hasHelper: true),
              ...g.looms.skip(1),
            ],
            unlocked: {...g.unlocked, 'post'},
          )
          .withStation(StationId.well, g.well.copyWith(level: 3, keeper: true)),
      asIs: true,
    );
    await h.pump(tester, width: 411, height: 860);
    void at(int goal) => h.container
        .read(gameProvider.notifier)
        .debugSetGame(
          h.game.copyWith(venues: h.game.venues.copyWith(goal: goal)),
        );
    Set<String> hands() {
      final scene = h.world.town.scene;
      return {
        for (final c in scene.crew)
          if (c.point) c.id,
        for (final s in scene.sprites)
          if ((s.fx?.best ?? false) || (s.fx?.point ?? false)) s.id,
        ?scene.handOn,
      };
    }

    await h.play(tester, const Duration(seconds: 1));
    expect(GoalRules.bestBuy(h.game, h.clock.now()), isNotNull);
    expect(hands(), hasLength(1));
    expect(hands().single, anyOf('helper_0', 'keeper_well'));

    at(Goals.chain.indexWhere((d) => d.kind == GoalKind.drops));
    await h.play(tester, const Duration(seconds: 1));
    expect(hands().single, startsWith('drop_'));

    // A buying mission: the arrow and its hand, as before.
    at(1);
    await h.play(tester, const Duration(seconds: 1));
    expect(hands(), hasLength(1));
    expect(h.world.town.scene.handOn, isNull);
  });

  testWidgets('a long wait has something to do: the hand shows it', (
    tester,
  ) async {
    final q = playedFor(const Duration(minutes: 15));
    final far = Goals.chain.indexWhere((d) => d.text == 'Build the last loom');
    final h = AppHarness(
      save: q.copyWith(
        dreamlight: 0,
        venues: q.venues.copyWith(
          goal: far,
          dropMs: const [],
          venues: {'theater': const VenueState(level: 1)},
        ),
      ),
    );
    await h.pump(tester);
    final scene = h.world.town.scene;
    Future<List<String>> hands() async {
      // The helpers earn a little all the time: still nothing to buy.
      h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
      await tester.pump(const Duration(milliseconds: 50));
      expect(GoalRules.bestBuy(h.game, h.clock.now()), isNull);
      return [
        for (final s in scene.sprites)
          if ((s.fx?.best ?? false) || (s.fx?.point ?? false)) s.id,
        ?scene.handOn,
      ];
    }

    expect(GoalRules.waitSeconds(h.game, h.clock.now()), greaterThan(60));
    expect(await hands(), ['venue_theater']);
    // The show is on: next, a little star.
    h.c.debugSetGame(
      VenueRules.start(h.game, Venues.theater, 0, h.clock.now()),
    );
    expect((await hands()).single, startsWith('drop_'));
  });

  test('a mission about someone shows them, not a building', () {
    final g = quietGame();
    for (final d in [...Goals.chain, ...Goals.endless]) {
      final someone = switch (d.kind) {
        GoalKind.helper || GoalKind.keeper || GoalKind.cheer => true,
        _ => false,
      };
      expect(
        GoalCard.picture(g, d),
        someone
            ? anyOf(startsWith('folk/'), startsWith('portraits/'))
            : isNot(anyOf(startsWith('folk/'), startsWith('portraits/'))),
        reason: d.text,
      );
    }
  });
}
