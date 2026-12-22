import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/ui/screens/tabs.dart';
import 'package:dreamloom/ui/widgets/home_overlay.dart';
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

  group('tutorial step 1', () {
    testWidgets('a ring pulses round the loom to tap, then goes', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester);
      expect(ring('tap-ring-0'), findsOneWidget);
      // It animates: frames keep coming.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await h.tap(tester, 'tap-0');
      await h.play(tester, const Duration(seconds: 2));
      expect(h.game.tutorialStep, 1);
      expect(ring('tap-ring-0'), findsNothing);
    });

    testWidgets('with reduced motion the ring is drawn but holds still', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester, reduceMotion: true, animateScene: true);
      expect(ring('tap-ring-0'), findsOneWidget);
      await expectStill(tester, 'tutorial ring');
    });

    testWidgets('steps show on their tab and point there from others', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester);
      String text() => tester.widget<Text>(key('tutorial-text')).data!;
      expect(text(), contains('Tap Flying dreams'));
      expect(key('tutorial-hand'), findsOneWidget);
      await h.openTab(tester, 'Shop');
      expect(text(), 'Next step is on the Town tab. Tap to go there.');
      expect(key('tutorial-pointer'), findsOneWidget);
      expect(key('tutorial-progress'), findsNothing);
      await h.tap(tester, 'tutorial');
      expect(h.c.state.tab, 0);
      expect(text(), contains('Tap Flying dreams'));
    });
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
      expect(tester.getSize(key('reveal-chip')).width, lessThan(200));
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
      await h.tap(tester, 'buy-1');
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
      await h.tap(tester, 'buy-1');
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
      final h = AppHarness(save: quietGame());
      await h.pump(tester, boldText: true);
      expect(BoldText.on, isTrue);
      final style = tester.widget<Text>(find.byKey(const Key('income'))).style!;
      // 500 + 300: Flutter's own bold (FontWeight.bold) is overridden by
      // the variable font's explicit weight axis.
      expect(style.fontVariations, [const FontVariation.weight(800)]);
    });

    testWidgets('normal weight without it', (tester) async {
      final h = AppHarness(save: quietGame());
      await h.pump(tester);
      expect(BoldText.on, isFalse);
      final style = tester.widget<Text>(find.byKey(const Key('income'))).style!;
      expect(style.fontVariations, [const FontVariation.weight(500)]);
    });
  });

  group('shop', () {
    testWidgets('without the store it says so and offers a retry', (
      tester,
    ) async {
      final h = AppHarness(billing: FakeBilling(isAvailable: false));
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      expect(find.text('…'), findsWidgets);
      expect(key('store-unavailable'), findsNothing);
      await tester.pump(ShopTab.storeTimeout);
      await h.settle(tester, frames: 2);
      expect(key('store-unavailable'), findsOneWidget);
      expect(find.text('Store unavailable'), findsOneWidget);
      expect(find.text('…'), findsNothing);
      await h.tap(tester, 'store-retry');
      expect(key('store-unavailable'), findsNothing);
      expect(find.text('…'), findsWidgets);
      await tester.pump(ShopTab.storeTimeout);
      await h.settle(tester, frames: 2);
      expect(key('store-unavailable'), findsOneWidget);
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
