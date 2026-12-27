import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// The system's "remove animations" setting: nothing animates, no ticker
/// keeps asking for frames, and everything still works.
void main() {
  int ms(DateTime t) => t.millisecondsSinceEpoch;

  /// Settles, then checks that nothing asks for another frame.
  Future<void> expectStill(WidgetTester tester, String why) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.transientCallbackCount, 0, reason: why);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: why);
  }

  testWidgets('a new player: town, tutorial pointer and numbers hold still', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester, reduceMotion: true, animateScene: true);
    expect(find.byKey(const Key('intro-story')), findsOneWidget);
    await expectStill(tester, 'the opening story');
    await h.skipIntro(tester);
    expect(find.byKey(const Key('guide-finger')), findsOneWidget);
    await expectStill(tester, 'the town with Luma pointing');
    // A spin and a delivery pay out and the dreamlight count changes: no
    // count-up tween.
    h.c.tapWell();
    await h.play(tester, const Duration(seconds: 2));
    h.c.tapLoom(0);
    await h.play(tester, const Duration(seconds: 2));
    h.c.debugSetGame(h.game.copyWith(unlocked: {...h.game.unlocked, 'post'}));
    h.c.tapPost();
    await h.play(tester, const Duration(seconds: 5));
    expect(h.game.dreamlight, greaterThan(0));
    await expectStill(tester, 'after a payout');
  });

  testWidgets('the lucid bubble and the nightmare hold still and work', (
    tester,
  ) async {
    final g = quietGame().copyWith(
      lucid: LucidState(
        nextMs: ms(appStart.add(const Duration(minutes: 9))),
        visibleUntilMs: ms(appStart.add(const Duration(seconds: 15))),
      ),
      nightmareLeft: 10,
      nightmareCount: 1,
    );
    final h = AppHarness(save: g);
    await h.pump(tester, reduceMotion: true, animateScene: true);
    expect(find.byKey(const Key('lucid-bubble')), findsOneWidget);
    await expectStill(tester, 'lucid bubble and nightmare');
    await h.tapMap(tester, 'moment_${MomentView.nightmareSeq}');
    await h.settle(tester);
    expect(h.game.stats.nightmaresChased, 1);
    await tester.tap(find.byKey(const Key('lucid-bubble')));
    await h.settle(tester);
    expect(Engine.lucidActive(h.game, h.c.now), isTrue);
  });

  testWidgets('a reveal stays up for its full time, without a ticker', (
    tester,
  ) async {
    // AnimationController shortens animations 20x when the system removes
    // animations: the toast's 3.2 s life became 0.16 s.
    final t = appStart;
    final h = AppHarness(
      // Day 3: cards are in the chest.
      save: Engine.skipTutorial(
        GameState.initial(ms(t)),
        t,
      ).copyWith(installMs: ms(t.subtract(const Duration(days: 2)))),
    );
    await h.pump(tester, reduceMotion: true);
    await h.tap(tester, 'claim-chest');
    expect(h.container.read(gameProvider).reveals, isNotEmpty);
    await expectStill(tester, 'a reveal showing');
    expect(find.byKey(const Key('reveal-card')), findsOneWidget);
    // 0.4 s of taps and 1 s of settling so far.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.byKey(const Key('reveal-card')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byKey(const Key('reveal-card')), findsNothing);
    expect(h.container.read(gameProvider).reveals, isEmpty);
  });

  testWidgets('buttons, tabs and the Moon Tree work without motion', (
    tester,
  ) async {
    final g = quietGame(dreamlight: 1e15).copyWith(
      dawnCount: 2,
      shards: 100,
      looms: [for (var i = 0; i < 8; i++) const LoomState(level: 30)],
    );
    final h = AppHarness(save: g);
    await h.pump(tester, reduceMotion: true);
    await h.openCard(tester, 'loom_0');
    await h.tap(tester, 'card-up-x1');
    // The best next step: tonight's boost or a level.
    expect(h.game.looms[0].level + h.game.looms[0].upgrades, 31);
    await expectStill(tester, 'after a purchase');
    await h.openTab(tester, 'Dawn');
    await h.tap(tester, 'open-tree');
    await h.tap(tester, 'node-inc_warm');
    await h.tap(tester, 'skill-buy');
    expect(h.game.skills, contains('inc_warm'));
    await expectStill(tester, 'after growing a node');
    expect(Balance.looms, isNotEmpty);
  });
}
