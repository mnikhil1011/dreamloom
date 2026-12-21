import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The feel of the first minutes: what a tap, a payout, a milestone and an
/// unlock look and sound like.
void main() {
  final floats = find.byKey(const Key('payout-float'));
  Iterable<String> floatTexts(WidgetTester tester) =>
      tester.widgetList<Text>(floats).map((t) => t.data ?? '');

  GameState oneLoom({int level = 3, bool helper = false, double dl = 0}) =>
      quietGame(dreamlight: dl).withLoom(
        0,
        LoomState(level: level, hasHelper: helper, running: helper),
      );

  testWidgets('a manual spin floats up what it earned, then fades', (
    tester,
  ) async {
    final h = AppHarness(save: oneLoom());
    await h.pump(tester);
    await h.tap(tester, 'tap-0');
    expect(floats, findsNothing, reason: 'nothing until it pays out');
    await h.play(tester, const Duration(milliseconds: 1200));
    final payout = Economy.format(
      Economy.payoutPerCycle(h.game, 0, boosted: false),
      h.game,
    );
    expect(floatTexts(tester), contains('+$payout'));
    await h.settle(tester, frames: 30); // 1.5 s
    expect(floats, findsNothing, reason: 'floats clean themselves up');
  });

  testWidgets('a tap squishes the icon and springs back', (tester) async {
    final h = AppHarness(save: oneLoom());
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('tap-0')));
    await tester.pump(); // the animation starts on this frame
    await tester.pump(const Duration(milliseconds: 110)); // mid-squish
    final scales = tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byKey(const Key('tap-0')),
            matching: find.byType(Transform),
          ),
        )
        .map((t) => t.transform.entry(0, 0));
    expect(scales.any((s) => s < 0.95), isTrue);
    await h.settle(tester, frames: 10);
    final after = tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byKey(const Key('tap-0')),
            matching: find.byType(Transform),
          ),
        )
        .map((t) => t.transform.entry(0, 0));
    expect(after.every((s) => s > 0.99), isTrue);
  });

  testWidgets('a helper-run loom floats its earnings, but not every tick', (
    tester,
  ) async {
    final h = AppHarness(save: oneLoom(level: 10, helper: true));
    await h.pump(tester);
    var seen = 0;
    for (var i = 0; i < 30; i++) {
      // 3 s of play in 100 ms steps, counting new floats.
      final before = floats.evaluate().length;
      h.clock.advance(const Duration(milliseconds: 100));
      h.c.advance();
      await tester.pump(const Duration(milliseconds: 100));
      if (floats.evaluate().length > before) seen++;
    }
    expect(seen, inInclusiveRange(1, 2), reason: 'one per 1.5 s');
  });

  testWidgets('reaching a milestone pops a label', (tester) async {
    final first = Balance.milestoneLevels.first;
    final h = AppHarness(save: oneLoom(level: first - 1, dl: 1e6));
    await h.pump(tester);
    await h.tap(tester, 'buy-0');
    expect(h.game.looms[0].level, first);
    expect(
      floatTexts(tester).any((t) => t == 'Faster!' || t.startsWith('Output')),
      isTrue,
    );
    expect(h.audio.played.last, Sfx.milestone);
  });

  testWidgets('a newly unlocked loom pops in', (tester) async {
    final h = AppHarness(save: oneLoom(level: 10, dl: 1e6));
    await h.pump(tester);
    await h.scrollTo(tester, find.byKey(const Key('buy-1')));
    await tester.tap(find.byKey(const Key('buy-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(h.game.looms[1].owned, isTrue);
    double cardScale() => tester
        .widgetList<Transform>(
          find.ancestor(
            of: find.byKey(const Key('loom-1')),
            matching: find.byType(Transform),
          ),
        )
        .map((t) => t.transform.entry(0, 0))
        .reduce((a, b) => a < b ? a : b);
    // Early in the pop the card is still small.
    expect(cardScale(), lessThan(0.95));
    await h.settle(tester, frames: 20);
    expect(cardScale(), closeTo(1, 1e-3));
  });

  testWidgets('reduced motion: no floats, no squish', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(save: oneLoom());
    await h.pump(tester);
    await h.tap(tester, 'tap-0');
    await h.play(tester, const Duration(milliseconds: 1200));
    expect(floats, findsNothing);
    expect(h.game.dreamlight, greaterThan(0), reason: 'the game still pays');
  });

  group('sound', () {
    testWidgets('tap, then a soft chime when the spin pays out', (
      tester,
    ) async {
      final h = AppHarness(save: oneLoom());
      await h.pump(tester);
      await h.tap(tester, 'tap-0');
      expect(h.audio.played, [Sfx.tap]);
      await h.play(tester, const Duration(milliseconds: 1200));
      expect(h.audio.played, [Sfx.tap, Sfx.collect]);
    });

    testWidgets('helper-run looms stay quiet', (tester) async {
      final h = AppHarness(save: oneLoom(level: 10, helper: true));
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 5));
      expect(h.audio.played, isEmpty);
    });
  });

  group('tutorial progress', () {
    testWidgets('saving up shows how close the goal is', (tester) async {
      // Step 3: unlock Sweet dreams (needs the loom's base cost).
      final g = GameState.initial(appStart.millisecondsSinceEpoch).copyWith(
        tutorialStep: 2,
        dreamlight: 30,
        looms: [
          const LoomState(level: 2),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      expect(find.byKey(const Key('tutorial-progress')), findsOneWidget);
      expect(
        find.text('30 / ${Balance.looms[1].baseCost.toInt()}'),
        findsOneWidget,
      );
      // Enough saved: the bar goes away and the step is simply doable.
      h.c.debugSetGame(h.game.copyWith(dreamlight: 100));
      await h.settle(tester);
      expect(find.byKey(const Key('tutorial-progress')), findsNothing);
    });

    testWidgets('the first tap step has no bar', (tester) async {
      final h = AppHarness();
      await h.pump(tester);
      expect(find.byKey(const Key('tutorial-text')), findsOneWidget);
      expect(find.byKey(const Key('tutorial-progress')), findsNothing);
    });
  });
}
