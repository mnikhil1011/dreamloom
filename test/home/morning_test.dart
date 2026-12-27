import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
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
      app.clock.advance(const Duration(hours: 9));
      await app.pump(tester, width: w, height: h, textScale: text);
      app.c.dismissChest();
      await app.settle(tester, frames: 30);
      expect(find.byKey(const Key('welcome-parade')), findsOneWidget);
      final who = HelperParade.who(app.game);
      expect(who.length, greaterThan(4));
      // The full number is there at the end of the count.
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      // A day's shift was not used up: nothing about a limit.
      expect(find.byKey(const Key('welcome-cap')), findsNothing);
      await capture(tester, const Key('screen'), 'morning_${w.round()}');
    });
  }

  testWidgets('a wait says how long, and a long one is time to rest', (
    tester,
  ) async {
    // Fifteen minutes in, everyone hired: only the dear last loom to go.
    final q = playedFor(const Duration(minutes: 15));
    final goal = Goals.chain.indexWhere((d) => d.text == 'Build the last loom');
    final g = q.copyWith(
      dreamlight: 0,
      venues: q.venues.copyWith(goal: goal),
      seenLessons: {for (final l in Lessons.all) l.id},
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    final wait = GoalRules.waitSeconds(h.game, h.clock.now());
    expect(wait, isNotNull);
    expect(wait, greaterThan(GoalRules.restSeconds));
    expect(find.textContaining(RegExp(r'^in \d+ (min|h)$')), findsOneWidget);
    final rest = find.byKey(const Key('rest-well'));
    expect(rest, findsNothing);
    for (var i = 0; i < 20 && rest.evaluate().isEmpty; i++) {
      h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
      await h.play(tester, const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(rest, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the longest wait of the first night, for the Moon Gate, says '
      'how long too', (tester) async {
    final q = playedFor(const Duration(minutes: 90));
    final gate = Goals.chain.indexWhere((d) => d.id == 'gate');
    final g = q.copyWith(
      dreamlight: 0,
      totalEarned: 2e9,
      venues: q.venues.copyWith(goal: gate),
      seenLessons: {for (final l in Lessons.all) l.id},
      unlocked: {...q.unlocked}..remove('gate'),
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    final now = h.clock.now();
    final wait = GoalRules.waitSeconds(h.game, now);
    expect(GoalRules.current(h.game)!.done, isFalse);
    expect(wait, greaterThan(60));
    expect(find.textContaining(RegExp(r'^in \d+ (min|h)$')), findsOneWidget);
    // And it is right: so much more light opens the gate, a bit less not.
    final income = Engine.stationRates(h.game, now, automatedOnly: true).income;
    GoalView after(double share) => GoalRules.current(
      h.game.copyWith(totalEarned: h.game.totalEarned + income * wait! * share),
    )!;
    expect(after(0.95).done, isFalse);
    expect(after(1.05).have, greaterThanOrEqualTo(after(1.05).need));
  });
}
