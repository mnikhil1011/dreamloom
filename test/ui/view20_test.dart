// 2.0, round 1: the game in view. The three steps with their speed, the plus
// signs, pass, starter pack and festival right after the lessons, the mission
// above the dock with its parcel, and one line of news at a time.
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/launch.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/flow_strip.dart';
import 'package:dreamloom/ui/home/side_icons.dart';
import 'package:dreamloom/ui/widgets/banners.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

Finder key(String k) => find.byKey(Key(k));

NewsQueue news(AppHarness h) => h.container.read(newsProvider.notifier);

int banners() => find
    .byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('news-'),
    )
    .evaluate()
    .length;

/// The first mission, its loom at the level it asks for.
GameState missionDone(GameState g) => g.copyWith(
  venues: g.venues.copyWith(goal: 0),
  looms: [
    for (final (i, l) in g.looms.indexed) i == 0 ? l.copyWith(level: 5) : l,
  ],
);

void main() {
  test('each step comes in when it first makes something', () {
    var g = GameState.initial(appStart.millisecondsSinceEpoch);
    bool met(StationId id) => FlowStrip.met(g, id);
    expect(MoneyFlow.steps.where(met), isEmpty);
    g = g.withStation(StationId.well, g.well.copyWith(stock: 1));
    expect(MoneyFlow.steps.where(met), [StationId.well]);
    g = g.copyWith(porch: 1);
    expect(MoneyFlow.steps.where(met), [StationId.well, StationId.looms]);
    g = g.copyWith(totalEarned: 1);
    expect(MoneyFlow.steps.where(met), MoneyFlow.steps);
  });

  test('pass, starter pack and Opening Night begin with the lessons over', () {
    var g = GameState.initial(appStart.millisecondsSinceEpoch);
    g = Engine.tick(g, 1, appStart, const FixedRandomSource(0.5));
    expect(PassRules.running(g), isFalse);
    expect(g.launch.openingMs, 0);
    g = Engine.skipTutorial(g, appStart);
    g = Engine.tick(g, 1, appStart, const FixedRandomSource(0.5));
    expect(PassRules.running(g), isTrue);
    expect(Engine.starterPackOffered(g, appStart), isTrue);
    expect(g.launch.openingMs, greaterThan(0));
    expect(Engine.activeEvent(appStart, g), isNotNull);
  });

  for (final (w, ht, sc) in [(360.0, 800.0, 1.0), (320.0, 568.0, 1.6)]) {
    testWidgets('right after the lessons everything is in view at $w', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester, width: w, height: ht, textScale: sc);
      h.c.markIntroSeen();
      h.c.finishTutorial(skipped: true);
      h.c.debugSetGame(Engine.skipTutorial(h.game, h.clock.now()));
      await h.play(tester, const Duration(seconds: 1));
      await h.settle(tester, frames: 20);
      for (final k in [
        'flow-well',
        'flow-looms',
        'flow-post',
        'info-stars',
        'open-pass',
        'open-free',
        'open-starter',
        'week-button',
        'journal',
      ]) {
        expect(key(k), findsOneWidget, reason: k);
      }
      expect(
        find.descendant(of: key('nav'), matching: find.text('Shop')),
        findsOneWidget,
      );
      expect(banners(), lessThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
      // Nothing at the sides lies over the mission or over each other.
      final left = tester.getRect(key('side-left'));
      final right = tester.getRect(key('side-right'));
      expect(left.overlaps(right), isFalse);
      if (key('goal-card').evaluate().isNotEmpty) {
        final goal = tester.getRect(key('goal-card'));
        expect(goal.overlaps(left), isFalse);
        expect(goal.overlaps(right), isFalse);
        expect(goal.bottom, lessThanOrEqualTo(tester.getRect(key('nav')).top));
      }
    });
  }

  testWidgets('a step of the strip leads to its building', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    for (final (step, sprite) in [('well', 'well'), ('looms', 'loom_0')]) {
      await h.tap(tester, 'flow-tap-$step');
      await h.settle(tester);
      expect(h.world.widget.home.selected?.spriteId, sprite);
      h.world.widget.home.select(null);
      await h.settle(tester);
    }
  });

  testWidgets('the plus at the dreamlight has its bags first', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.tap(tester, 'get-light');
    await h.settle(tester);
    expect(key('get-sheet'), findsOneWidget);
    expect(key('bag-0-go').hitTestable(), findsOneWidget);
  });

  testWidgets('news: one at a time, answers first, none over a finger', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.settle(tester);
    news(h).clear();
    await tester.pump(const Duration(seconds: 7));
    news(h)
      ..say(const News('a', 'First'))
      ..say(const News('b', 'Second'));
    await h.settle(tester);
    expect(key('a'), findsOneWidget);
    expect(key('b'), findsNothing);
    news(h).say(const News('c', 'Answer', answer: true));
    await h.settle(tester);
    expect(key('c'), findsOneWidget);
    expect(banners(), 1);
    await tester.pump(const Duration(seconds: 3));
    await h.settle(tester);
    expect(key('b'), findsOneWidget);
    // Luma points at something: the news makes way and stays away.
    final hold = h.container.read(newsHoldProvider.notifier);
    hold.hold('luma', on: true);
    news(h).say(const News('d', 'Later'));
    await h.settle(tester);
    expect(banners(), 0);
    hold.hold('luma', on: false);
    await h.settle(tester);
    expect(key('d'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await h.settle(tester);
    expect(banners(), 0);
  });

  test('old news is dropped, an answer never is', () {
    final box = ProviderContainer();
    addTearDown(box.dispose);
    final queue = box.read(newsProvider.notifier);
    for (var i = 0; i < 6; i++) {
      queue.say(News('n$i', '$i'));
    }
    queue.say(const News('yes', 'Yes', answer: true));
    expect(box.read(newsProvider).map((n) => n.id), ['yes', 'n3', 'n4']);
  });

  testWidgets('a mission done drops a parcel; a tap takes the reward', (
    tester,
  ) async {
    final h = AppHarness(save: missionDone(quietGame()));
    await h.pump(tester, width: 360, height: 640);
    await h.settle(tester, frames: 30);
    final goal = GoalRules.current(h.game)!;
    expect(goal.done, isTrue);
    expect(key('mission-parcel').hitTestable(), findsOneWidget);
    // Wherever the map is moved, it stays in reach.
    h.world.widget.home.camera.panBy(const Offset(900, 700));
    await h.settle(tester);
    expect(key('mission-parcel').hitTestable(), findsOneWidget);
    await tester.tap(key('mission-parcel'));
    await h.settle(tester);
    expect(GoalRules.current(h.game)?.number, isNot(goal.number));
  });

  test('short times for small labels', () {
    expect(formatShortTime(const Duration(days: 3)), '3d');
    expect(formatShortTime(const Duration(hours: 5, minutes: 9)), '5h');
    expect(formatShortTime(const Duration(seconds: 5)), '1m');
  });
}
