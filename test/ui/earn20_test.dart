// 2.0, rounds 2 to 4: gems are rare and always a way to pay, ads stand where
// the player looks, and every construction carries its own clock.
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/night_pass.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/taps.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/launch.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/screens/night_pass_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

Finder key(String k) => find.byKey(Key(k));

GameState jobs(GameState g, Map<String, Duration> left) => g.copyWith(
  growth: g.growth.copyWith(
    jobs: [
      for (final e in left.entries)
        BuildJob(
          id: e.key,
          kind: BuildKind.look,
          startMs: appStart.millisecondsSinceEpoch,
          endMs: appStart.add(e.value).millisecondsSinceEpoch,
        ),
    ],
  ),
);

GameState _working() => quietGame().copyWith(
  looms: [
    const LoomState(level: 5, hasHelper: true),
    for (var i = 1; i < Balance.looms.length; i++) const LoomState(),
  ],
);

/// The town at work; its mission is half an hour of saving away.
GameState saving() {
  final g = playedFor(const Duration(minutes: 13));
  final goal = Goals.chain.indexWhere((d) => d.text == 'Build a fifth loom');
  return g.copyWith(
    dreamlight: 0,
    growth: const GrowthState(town: 9),
    venues: g.venues.copyWith(goal: goal, small: -1, nextSmall: 0),
  );
}

void main() {
  group('free gems are rare', () {
    test('a week of chests holds ten, on the last day', () {
      expect(Balance.dailyChestStars, [0, 0, 0, 0, 0, 0, 10]);
      expect(Balance.dailyChestMinutes, hasLength(7));
      expect(Balance.dailyChestShards, hasLength(7));
      // Every day holds something.
      for (var i = 0; i < 7; i++) {
        expect(
          Balance.dailyChestStars[i] +
              Balance.dailyChestMinutes[i] +
              Balance.dailyChestShards[i],
          greaterThan(0),
        );
      }
    });

    test('a level of the town brings none', () {
      var g = quietGame();
      for (var i = 0; i < 30; i++) {
        g = GrowthRules.addLevels(g, 1);
      }
      expect(g.stars, 0);
    });

    test('the first game has fifty', () {
      expect(GameState.initial(0).stars, 50);
    });
  });

  group('the dream jar', () {
    test('its price buys all of it: only full it opens', () {
      final g = quietGame();
      expect(
        DreamJarRules.canOpen(g.copyWith(jarStars: DreamJar.capacity - 1)),
        isFalse,
      );
      expect(
        DreamJarRules.canOpen(g.copyWith(jarStars: DreamJar.capacity)),
        isTrue,
      );
    });
  });

  group('the clocks on the buildings', () {
    for (final (w, ht, sc) in [(360.0, 800.0, 1.0), (320.0, 568.0, 1.6)]) {
      testWidgets('one with its buttons, none over another, $w', (
        tester,
      ) async {
        final h = AppHarness(
          save: jobs(quietGame().copyWith(stars: 500), {
            'well': const Duration(minutes: 50),
            'loom_0': const Duration(hours: 2),
          }),
        );
        await h.pump(tester, width: w, height: ht, textScale: sc);
        await h.settle(tester);
        expect(key('job-ad-loom_0'), findsOneWidget);
        expect(key('job-gems-loom_0'), findsOneWidget);
        expect(key('job-ad-well'), findsNothing, reason: 'one at a time');
        final rects = [
          for (final id in ['well', 'loom_0'])
            if (key('job-$id').evaluate().isNotEmpty)
              tester.getRect(key('job-$id')),
        ];
        for (final a in rects) {
          for (final b in rects) {
            if (a != b) expect(a.overlaps(b), isFalse);
          }
        }
        for (final k in ['job-ad-loom_0', 'job-gems-loom_0']) {
          expect(tester.getSize(key(k)).height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('an ad takes half an hour off, right there', (tester) async {
      final h = AppHarness(
        save: jobs(quietGame(), {'loom_0': const Duration(hours: 2)}),
      );
      await h.pump(tester);
      await h.settle(tester);
      final before = h.game.growth.jobs.single.endMs;
      await tester.tap(key('job-ad-loom_0'));
      await h.settle(tester);
      expect(h.ads.shown, [AdPlacement.buildCut]);
      expect(
        before - h.game.growth.jobs.single.endMs,
        Builders.adSeconds * 1000,
      );
    });

    testWidgets('gems finish it; without them the gems open', (tester) async {
      final h = AppHarness(
        save: jobs(quietGame().copyWith(stars: 500), {
          'loom_0': const Duration(minutes: 5),
        }),
      );
      await h.pump(tester);
      await h.settle(tester);
      final price = GrowthRules.skipGems(h.game, 'loom_0', h.c.now)!;
      expect(price, 3);
      h.c.debugSetGame(h.game.copyWith(stars: 2));
      await h.settle(tester);
      await tester.tap(key('job-gems-loom_0'));
      await h.settle(tester);
      expect(key('get-sheet'), findsOneWidget);
      expect(h.game.growth.jobs, hasLength(1));
      Navigator.of(tester.element(key('get-sheet'))).pop();
      await h.settle(tester);
      h.c.debugSetGame(h.game.copyWith(stars: 500));
      await h.settle(tester);
      await tester.tap(key('job-gems-loom_0'));
      await h.settle(tester);
      if (key('spend-yes').evaluate().isNotEmpty) {
        await h.tap(tester, 'spend-yes');
        await h.settle(tester);
      }
      expect(h.game.growth.jobs, isEmpty);
      expect(h.game.stars, 500 - price);
    });
  });

  group('back in town', () {
    testWidgets('three times as much for gems', (tester) async {
      final h = AppHarness(save: _working().copyWith(stars: 25));
      await h.pump(tester);
      h.c.onPause();
      h.clock.advance(const Duration(hours: 3));
      h.c.onResume();
      await h.settle(tester, frames: 30);
      final had = h.game.dreamlight;
      final made = h.container.read(gameProvider).welcomeBack!.earned;
      await h.tap(tester, 'collect-x3');
      await h.settle(tester);
      expect(h.game.stars, 25 - Balance.offlineGems);
      expect(
        h.game.dreamlight - had,
        closeTo(made * Balance.offlineGemMultiplier, made * 0.02 + 1),
      );
      expect(h.container.read(gameProvider).welcomeBack, isNull);
    });

    testWidgets('not offered without the gems', (tester) async {
      final h = AppHarness(save: _working());
      await h.pump(tester);
      h.c.onPause();
      h.clock.advance(const Duration(hours: 3));
      h.c.onResume();
      await h.settle(tester, frames: 30);
      expect(key('collect'), findsOneWidget);
      expect(key('collect-x3'), findsNothing);
    });
  });

  group('the Night Pass', () {
    testWidgets('an ad brings points, three times a day', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 1));
      expect(PassRules.running(h.game), isTrue);
      NightPassSheet.open(tester.element(key('open-boost'))).ignore();
      await h.settle(tester);
      final had = h.game.launch.pass.points;
      for (var i = 0; i < 3; i++) {
        await h.tap(tester, 'pass-ad');
        await h.settle(tester);
      }
      expect(h.game.launch.pass.points, had + 3 * Offers.passPoints);
      expect(key('pass-ad'), findsNothing);
      expect(h.ads.shown, List.filled(3, AdPlacement.passPoints));
    });

    test('its card: once at the start, once near the end for owners', () {
      final now = appStart.add(const Duration(hours: 1));
      final g = Engine.tick(
        quietGame(),
        1,
        appStart,
        const FixedRandomSource(0.5),
      ).copyWith(hintsSeen: const {}, growth: const GrowthState(town: 9));
      final hint = PassRules.card(g, now)!;
      expect(hint, startsWith('pass-new'));
      expect(PassRules.card(Engine.markHint(g, hint), now), isNull);
      // Beginners first find their feet.
      expect(
        PassRules.card(g.copyWith(growth: const GrowthState(town: 3)), now),
        isNull,
      );
      // Nothing in the middle, and nothing at the end without the pass.
      expect(PassRules.card(g, now.add(const Duration(days: 10))), isNull);
      final late = DateTime.fromMillisecondsSinceEpoch(
        PassRules.endMs(g.launch.pass),
      ).subtract(const Duration(days: NightPass.lastDays - 1));
      expect(PassRules.card(g, late), isNull);
      final owner = g.copyWith(
        launch: g.launch.copyWith(pass: g.launch.pass.copyWith(bought: true)),
      );
      expect(PassRules.card(owner, now), isNull);
      expect(PassRules.card(owner, late), startsWith('pass-end'));
    });

    testWidgets('the card shows after something was done, and stays away', (
      tester,
    ) async {
      final g = quietGame();
      final h = AppHarness(
        save: g.copyWith(growth: const GrowthState(town: 9)),
        passCard: true,
      );
      await h.pump(tester);
      await h.settle(tester);
      expect(key('pass-card'), findsNothing);
      h.c.steps++;
      await h.play(tester, const Duration(seconds: 1));
      await h.settle(tester);
      expect(key('pass-card'), findsOneWidget);
      await h.tap(tester, 'pass-card-see');
      await h.settle(tester, frames: 20);
      expect(key('pass-card'), findsNothing);
      expect(key('pass-sheet'), findsOneWidget);
      expect(h.game.hintsSeen, contains('pass-new-1'));
      expect(tester.takeException(), isNull);
    });
  });

  group('always something to do', () {
    GameState tick(GameState g, [double dt = 1]) =>
        Engine.tick(g, dt, appStart, const FixedRandomSource(0.5));

    test('a long wait brings a small mission; the story waits behind it', () {
      final g = tick(saving());
      expect(GoalRules.waitSeconds(g, appStart), greaterThan(180));
      final view = GoalRules.current(g)!;
      expect(view.small, isTrue);
      expect(view.number, GoalRules.mission(g)!.number);
      expect(view.done, isFalse);
      // It is saved and loaded.
      final back = GameState.fromJson(g.toJson());
      expect(back.venues.small, g.venues.small);
      expect(back.venues.smallMark, g.venues.smallMark);
    });

    test('done it pays, and leaves the story where it was', () {
      var g = tick(saving());
      final number = GoalRules.mission(g)!.number;
      g = g.copyWith(
        venues: g.venues.copyWith(
          cheers: g.venues.cheers + 10,
          drops: g.venues.drops + 10,
        ),
        stats: g.stats.copyWith(levelsBought: g.stats.levelsBought + 10),
      );
      expect(GoalRules.current(g)!.done, isTrue);
      final pay = GoalRules.reward(g, appStart);
      expect(pay, greaterThan(0));
      final paid = GoalRules.claim(g, appStart);
      expect(paid.dreamlight, closeTo(g.dreamlight + pay, 1e-6));
      expect(GoalRules.current(paid)!.small, isFalse);
      expect(GoalRules.current(paid)!.number, number);
      // Not one after the other without a breath.
      expect(GoalRules.fill(paid, appStart).venues.small, -1);
    });

    test('one nobody began goes when the mission can go on', () {
      var g = tick(saving());
      expect(g.venues.small, greaterThanOrEqualTo(0));
      g = GoalRules.fill(g.copyWith(dreamlight: 1e30), appStart);
      expect(g.venues.small, -1);
      expect(GoalRules.current(g)!.small, isFalse);
    });

    test('a short wait is left alone', () {
      final g = tick(
        saving().copyWith(dreamlight: GoalRules.cost(saving())! * 0.999),
      );
      expect(g.venues.small, -1);
    });
  });

  test('a mote of light pays a minute of income', () {
    final g = quietGame().withLoom(
      0,
      const LoomState(level: 5, hasHelper: true),
    );
    expect(Taps.moteLightSeconds, 60);
    expect(TapRules.moteLight(g, appStart), greaterThan(0));
  });
}
