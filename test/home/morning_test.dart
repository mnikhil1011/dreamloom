import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/welcome_show.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// 1.8: coming back is a small show about the helpers, a wait says how
/// long, and a long one is a good moment to rest.
void main() {
  for (final (w, h, text) in [(360.0, 780.0, 1.0), (320.0, 568.0, 2.0)]) {
    testWidgets('the helpers hop in, ${w.round()} at $text', (tester) async {
      await tester.runAsync(loadFonts);
      final app = AppHarness(save: playedFor(const Duration(hours: 3)));
      app.clock.advance(const Duration(hours: 7));
      await app.pump(tester, width: w, height: h, textScale: text);
      app.c.dismissChest();
      await app.settle(tester, frames: 30);
      expect(find.byKey(const Key('welcome-parade')), findsOneWidget);
      final who = HelperParade.who(app.game);
      expect(who.length, greaterThan(4));
      // The full number is there at the end of the count.
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      // The night jar isn't full yet.
      expect(find.byKey(const Key('welcome-cap')), findsNothing);
      await capture(tester, const Key('screen'), 'morning_${w.round()}');
    });
  }

  testWidgets('a wait says how long, and a long one is time to rest', (
    tester,
  ) async {
    // Thirteen minutes in: only the dear last loom to go.
    final q = playedFor(const Duration(minutes: 13));
    final goal = Goals.chain.indexWhere((d) => d.text == 'Build a fifth loom');
    final g = q.copyWith(
      dreamlight: 0,
      growth: const GrowthState(town: 9),
      venues: q.venues.copyWith(goal: goal),
      seenLessons: {for (final l in Lessons.all) l.id},
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    final wait = GoalRules.waitSeconds(h.game, h.clock.now());
    expect(wait, isNotNull);
    expect(wait, greaterThan(GoalRules.restSeconds));
    expect(find.textContaining(RegExp(r'^in \d+ (min|h)$')), findsOneWidget);
    final rest = find.byKey(const Key('rest-well'));
    expect(rest, findsNothing);
    for (var i = 0; i < 20 && rest.evaluate().isEmpty; i++) {
      h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
      await h.play(tester, const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(rest, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('time to rest', () {
    // The last loom is ten minutes of saving away.
    GameState saving(double light) {
      final q = playedFor(const Duration(minutes: 13));
      final goal = Goals.chain.indexWhere(
        (d) => d.text == 'Build a fifth loom',
      );
      return q.copyWith(
        dreamlight: light,
        growth: const GrowthState(town: 9),
        venues: q.venues.copyWith(goal: goal),
        seenLessons: {for (final l in Lessons.all) l.id},
      );
    }

    final rest = find.byKey(const Key('rest-well'));

    Future<bool> said(
      WidgetTester tester,
      AppHarness h,
      double light,
      int rounds,
    ) async {
      for (var i = 0; i < rounds; i++) {
        h.c.debugSetGame(h.game.copyWith(dreamlight: light));
        await h.play(tester, const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 500));
        if (rest.evaluate().isNotEmpty) return true;
      }
      return false;
    }

    testWidgets('not while the hand has something to buy', (tester) async {
      const light = 1e6;
      final h = AppHarness(save: saving(light));
      await h.pump(tester);
      h.c.dismissChest();
      await h.settle(tester);
      expect(GoalRules.bestBuy(h.game, h.clock.now()), isNotNull);
      expect(
        GoalRules.waitSeconds(h.game, h.clock.now()),
        greaterThan(GoalRules.restSeconds),
      );
      expect(await said(tester, h, light, 60), isFalse);
    });

    testWidgets('and not at once after a night away', (tester) async {
      final h = AppHarness(save: saving(0));
      await h.pump(tester);
      h.c.dismissChest();
      await h.settle(tester);
      expect(await said(tester, h, 0, 60), isTrue);
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(rest, findsNothing);
      // The game goes to the background overnight, still running.
      h.c.onPause();
      h.clock.advance(const Duration(hours: 9));
      h.c.onResume();
      h.c.dismissChest();
      await h.c.collectWelcomeBack(doubled: false);
      await h.settle(tester);
      expect(await said(tester, h, 0, 24), isFalse, reason: 'two minutes');
      expect(await said(tester, h, 0, 30), isTrue, reason: 'a new visit');
    });
  });
}
