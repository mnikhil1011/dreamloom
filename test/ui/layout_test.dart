import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Every screen at 360, 411 and 600 dp, at normal and 1.5x font size. A
/// RenderFlex overflow throws, which fails the test.
void main() {
  const widths = [320.0, 360.0, 411.0, 600.0];
  const scales = [1.0, 1.3, 1.6, 2.0];

  /// A busy mid-game state that fills every card with long numbers.
  GameState busy() {
    var g = quietGame(dreamlight: 4.56e27);
    g = g.copyWith(
      stars: 12345,
      moonstones: 987,
      totalEarned: 9.9e40,
      dawnCount: 12,
      looms: [
        for (var i = 0; i < 8; i++)
          LoomStateFactory.make(
            level: 150 + i * 30,
            helper: i.isEven,
            upgrades: i % 4,
          ),
      ],
      invite: g.invite.copyWith(
        myCode: 'DREAM-ABCDEFGH',
        appliedCode: 'DREAM-7K2Q',
        friendsQualified: 27,
        friendsRewarded: 27,
      ),
    );
    return Engine.addBoost(g, appStart, 5);
  }

  for (final w in widths) {
    for (final s in scales) {
      final label = '${w.toInt()} dp at ${s}x font';

      testWidgets('Town tab, new player, $label', (tester) async {
        final h = AppHarness();
        await h.pump(tester, width: w, textScale: s);
        expect(find.byKey(const Key('intro-story')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await h.skipIntro(tester);
        expect(find.byKey(const Key('world-home')), findsOneWidget);
        expect(find.byKey(const Key('guide-finger')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('every tab, busy game, $label', (tester) async {
        final h = AppHarness(save: busy());
        await h.pump(tester, width: w, textScale: s);
        // Every kind of station card lays out.
        for (final id in ['well', 'loom_0', 'post', 'loom_7']) {
          await h.openCard(tester, id);
          final panel = find.byKey(const Key('station-panel-scroll'));
          if (panel.evaluate().isNotEmpty) {
            await tester.drag(panel.last, const Offset(0, -2000));
            await h.settle(tester, frames: 2);
          }
          expect(tester.takeException(), isNull, reason: id);
        }
        for (final tab in ['Upgrades', 'Keepers', 'Dawn', 'Shop']) {
          await h.openTab(tester, tab);
          final list = find.byType(Scrollable);
          if (list.evaluate().isNotEmpty) {
            await tester.drag(list.first, const Offset(0, -3000));
            await h.settle(tester, frames: 2);
          }
          expect(tester.takeException(), isNull, reason: tab);
        }
      });

      testWidgets('sheets and dialogs, $label', (tester) async {
        final h = AppHarness(save: busy());
        await h.pump(tester, width: w, textScale: s);
        for (final tooltip in ['Settings', 'Journal']) {
          await tester.tap(find.byTooltip(tooltip));
          await h.settle(tester);
          expect(tester.takeException(), isNull, reason: tooltip);
          await tester.tap(find.byTooltip('Close').last);
          await h.settle(tester);
        }
        await tester.tap(find.byTooltip('Journal'));
        await h.settle(tester);
        await h.tap(tester, 'journal-friends');
        expect(tester.takeException(), isNull, reason: 'friends');
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byTooltip('Close').last);
          await h.settle(tester);
        }
        // Welcome back.
        h.clock.advance(const Duration(hours: 5));
        h.c.onResume();
        await h.settle(tester);
        expect(find.byKey(const Key('welcome-back')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('daily chest pop-up fits at 360 dp and 1.5x', (tester) async {
    final t = appStart;
    final g = Engine.skipTutorial(
      GameState.initial(t.millisecondsSinceEpoch),
      t,
    );
    final h = AppHarness(save: g);
    await h.pump(tester, width: 360, textScale: 1.5);
    expect(find.byKey(const Key('chest')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nightmare bonus pop-up fits at 360 dp and 1.5x', (tester) async {
    final g = quietGame().copyWith(
      nightmareLeft: 10,
      nightmareCount: Balance.nightmareAdEvery,
      // Past the first ten minutes (no ad offers before, 1.4).
      installMs: appStart
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch,
    );
    final h = AppHarness(save: g);
    await h.pump(tester, width: 360, textScale: 1.5);
    await h.tapMap(tester, 'moment_${MomentView.nightmareSeq}');
    await h.settle(tester);
    expect(find.byKey(const Key('nightmare-ad')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Small helper so the busy() state reads clearly.
abstract final class LoomStateFactory {
  static LoomState make({
    required int level,
    bool helper = false,
    int upgrades = 0,
  }) => LoomState(level: level, hasHelper: helper, upgrades: upgrades);
}
