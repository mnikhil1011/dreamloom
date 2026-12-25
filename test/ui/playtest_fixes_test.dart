import 'dart:async';

import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/game/model/launch_state.dart';
import 'package:dreamloom/ui/screens/tabs.dart';
import 'package:dreamloom/ui/widgets/home_overlay.dart';
import 'package:dreamloom/ui/screens/night_pass_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Test build 1.2: fixes from the playtest of 9823f8c (PLAYTEST.md).
void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> expectStill(WidgetTester tester, String why) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.transientCallbackCount, 0, reason: why);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: why);
  }

  Finder ring(String around) =>
      find.descendant(of: key(around), matching: key('pulse-ring'));

  testWidgets('Luma guides on the Town tab only', (tester) async {
    final g = GameState.initial(appStart.millisecondsSinceEpoch);
    final h = AppHarness(
      save: Engine.claimChest(g, appStart).copyWith(hintsSeen: {'intro'}),
      asIs: true,
    );
    await h.pump(tester);
    expect(key('guide-finger'), findsOneWidget);
    // (The step holds the rest of the screen, nav bar included, so jump
    // tabs the way a lesson's "go there" would.)
    h.c.setTab(4);
    await h.settle(tester);
    expect(key('guide-finger'), findsNothing);
    h.c.setTab(0);
    await h.settle(tester);
    expect(key('guide-finger'), findsOneWidget);
  });

  group('rare dream', () {
    GameState aboutToDrop() => quietGame()
        .withLoom(0, const LoomState(level: 5, hasHelper: true))
        .copyWith(rareNextAt: 50, rareMeter: 49.9);

    testWidgets('folds into a chip that opens on tap', (tester) async {
      final h = AppHarness(save: aboutToDrop());
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 1));
      await h.settle(tester, frames: 4);
      expect(key('reveal-dream'), findsOneWidget);
      expect(key('reveal-chip'), findsNothing);
      await tester.pump(RevealToast.showFor);
      await h.settle(tester, frames: 4);
      // The pop-up no longer covers the town: a small chip instead.
      expect(key('reveal-dream'), findsNothing);
      expect(key('reveal-chip'), findsOneWidget);
      // Half the screen at most (readable 14 sp text since 1.5).
      expect(tester.getSize(key('reveal-chip')).width, lessThan(411 * 0.55));
      await tester.tap(key('reveal-chip'));
      await h.settle(tester, frames: 2);
      expect(key('reveal-dream'), findsOneWidget);
      // Folds again by itself, or on a tap.
      await tester.tap(key('reveal-chip-open'));
      await h.settle(tester, frames: 2);
      expect(key('reveal-chip'), findsOneWidget);
      await tester.tap(key('reveal-chip'));
      await tester.pump(RevealToast.showFor);
      await h.settle(tester, frames: 2);
      expect(key('reveal-chip'), findsOneWidget);
      // And goes after a while.
      await tester.pump(RevealToast.chipFor);
      await h.settle(tester, frames: 2);
      expect(key('reveal-chip'), findsNothing);
    });

    testWidgets('with reduced motion too', (tester) async {
      final h = AppHarness(save: aboutToDrop());
      await h.pump(tester, reduceMotion: true);
      await h.play(tester, const Duration(seconds: 1));
      expect(key('reveal-dream'), findsOneWidget);
      await tester.pump(RevealToast.showFor);
      await h.settle(tester, frames: 2);
      expect(key('reveal-chip'), findsOneWidget);
      await expectStill(tester, 'rare dream chip');
    });
  });

  group('achievements', () {
    testWidgets('a toast when one becomes claimable; the Journal pulses', (
      tester,
    ) async {
      final g = quietGame(dreamlight: 1e6);
      final h = AppHarness(
        save: g.copyWith(
          claimedAchievements: {
            for (final a in Engine.claimableAchievements(g)) a.id,
          },
        ),
      );
      await h.pump(tester);
      expect(Engine.claimableAchievements(h.game), isEmpty);
      expect(ring('journal-pulse'), findsNothing);
      expect(key('achievement-toast'), findsNothing);
      await h.buildLoom(tester, 1);
      expect(Engine.claimableAchievements(h.game), isNotEmpty);
      expect(key('achievement-toast'), findsOneWidget);
      expect(find.textContaining('Sugar rush'), findsOneWidget);
      expect(ring('journal-pulse'), findsOneWidget);
      // A short toast; the pulse stays until claimed.
      await tester.pump(AchievementToast.showFor);
      await h.settle(tester, frames: 6);
      expect(key('achievement-toast'), findsNothing);
      expect(ring('journal-pulse'), findsOneWidget);
      for (final a in Engine.claimableAchievements(h.game)) {
        h.c.claimAchievement(a.id);
      }
      await h.settle(tester, frames: 2);
      expect(ring('journal-pulse'), findsNothing);
    });

    testWidgets('tapping the toast opens the Journal', (tester) async {
      final g = quietGame(dreamlight: 1e6);
      final h = AppHarness(
        save: g.copyWith(
          claimedAchievements: {
            for (final a in Engine.claimableAchievements(g)) a.id,
          },
        ),
      );
      await h.pump(tester);
      await h.buildLoom(tester, 1);
      await tester.tap(key('achievement-toast'));
      await h.settle(tester);
      expect(key('journal-achievements'), findsOneWidget);
    });

    testWidgets('no toast for those already waiting at launch', (tester) async {
      final h = AppHarness(save: quietGame(dreamlight: 1e6));
      await h.pump(tester);
      expect(Engine.claimableAchievements(h.game), isNotEmpty);
      expect(key('achievement-toast'), findsNothing);
      expect(ring('journal-pulse'), findsOneWidget);
    });

    testWidgets('the pulse holds still with reduced motion', (tester) async {
      final h = AppHarness(save: quietGame(dreamlight: 1e6));
      await h.pump(tester, reduceMotion: true);
      expect(ring('journal-pulse'), findsOneWidget);
      await expectStill(tester, 'journal pulse');
    });
  });

  group('bold text', () {
    testWidgets('makes the game font heavier', (tester) async {
      final h = AppHarness(
        save: quietGame().withLoom(
          0,
          const LoomState(level: 5, hasHelper: true),
        ),
      );
      await h.pump(tester, boldText: true);
      expect(BoldText.on, isTrue);
      final style = tester.widget<Text>(find.byKey(const Key('income'))).style!;
      // 500 + 300: Flutter's own bold (FontWeight.bold) is overridden by
      // the variable font's explicit weight axis.
      expect(style.fontVariations, [const FontVariation.weight(800)]);
    });

    testWidgets('normal weight without it', (tester) async {
      final h = AppHarness(
        save: quietGame().withLoom(
          0,
          const LoomState(level: 5, hasHelper: true),
        ),
      );
      await h.pump(tester);
      expect(BoldText.on, isFalse);
      final style = tester.widget<Text>(find.byKey(const Key('income'))).style!;
      expect(style.fontVariations, [const FontVariation.weight(600)]);
    });
  });

  group('shop', () {
    testWidgets('without the store it says so and offers a retry', (
      tester,
    ) async {
      final h = AppHarness(
        save: quietGame().copyWith(
          launch: LaunchState(
            pass: PassState(
              season: 1,
              startMs: appStart.millisecondsSinceEpoch,
            ),
          ),
        ),
        billing: FakeBilling(isAvailable: false),
      );
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      // Known at once: nobody waits for prices that can't come.
      expect(key('store-unavailable'), findsOneWidget);
      expect(find.text('Store unavailable'), findsOneWidget);
      expect(find.text('…'), findsNothing);
      await h.tap(tester, 'store-retry');
      expect(key('store-unavailable'), findsOneWidget);
      // Said again beside the prices further down, and in the pass.
      await tester.scrollUntilVisible(
        key('prices-note'),
        200,
        scrollable: AppHarness.pageList.first,
      );
      unawaited(NightPassSheet.open(tester.element(key('shop-list'))));
      await h.settle(tester, frames: 20);
      expect(
        find.descendant(
          of: find.byType(NightPassSheet),
          matching: key('prices-note'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a store that never answers is called after a while', (
      tester,
    ) async {
      final h = AppHarness(
        save: quietGame().copyWith(dawnCount: 1),
        billing: _SilentStore(),
      );
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 1));
      await h.openTab(tester, 'Shop');
      expect(find.text('…'), findsWidgets);
      expect(key('store-unavailable'), findsNothing);
      await tester.pump(ShopTab.storeTimeout);
      await h.settle(tester, frames: 2);
      expect(key('store-unavailable'), findsOneWidget);
      expect(find.text('…'), findsNothing);
    });

    testWidgets('with prices there is no warning', (tester) async {
      final h = AppHarness();
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await tester.pump(ShopTab.storeTimeout);
      await h.settle(tester, frames: 2);
      expect(key('store-unavailable'), findsNothing);
    });
  });
}

class _SilentStore extends FakeBilling {
  @override
  Future<bool> get available => Completer<bool>().future;
}
