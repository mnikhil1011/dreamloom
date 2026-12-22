import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/ads_service.dart';
import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/services/consent_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/ui/screens/settings_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('loading screen, then the town', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    expect(
      find.textContaining('Flying dreams', findRichText: true),
      findsWidgets,
    );
    expect(find.byKey(const Key('dreamlight')), findsOneWidget);
  });

  testWidgets('tapping the loom name or text spins it, not just the icon', (
    tester,
  ) async {
    // QA device run: the tutorial says "Tap Flying dreams"; a player who
    // taps the name or "tap to spin" text got nothing for minutes.
    final h = AppHarness();
    await h.pump(tester);
    await h.tap(tester, 'level-0');
    await h.play(tester, const Duration(seconds: 2));
    expect(h.game.dreamlight, 1);
    await tester.tap(find.textContaining('tap to spin').first);
    await h.settle(tester, frames: 8);
    await h.play(tester, const Duration(seconds: 2));
    expect(h.game.dreamlight, 2);
  });

  testWidgets('the tutorial guides through all five steps', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    String step() =>
        tester.widget<Text>(find.byKey(const Key('tutorial-text'))).data!;
    expect(step(), contains('Tap Flying dreams'));
    await h.tap(tester, 'tap-0');
    await h.play(tester, const Duration(seconds: 2));
    expect(h.game.dreamlight, 1);
    expect(step(), contains('second level'));
    // Earn by tapping until a level is affordable.
    while (!Engine.canBuy(h.game, 0, BuyMode.x1)) {
      await h.tap(tester, 'tap-0');
      await h.play(tester, const Duration(milliseconds: 1100));
    }
    await h.tap(tester, 'buy-0');
    expect(h.game.looms[0].level, 2);
    expect(step(), contains('Sweet dreams'));
    // Give enough dreamlight to finish the remaining steps quickly.
    await _grant(h, tester, 20000);
    await h.tap(tester, 'buy-1');
    // A step on another tab points there (PLAYTEST #5).
    expect(step(), 'Next step is on the Helpers tab. Tap to go there.');
    await h.openTab(tester, 'Helpers');
    expect(step(), contains('Hire Pip'));
    await h.tap(tester, 'hire-0');
    expect(h.game.looms[0].hasHelper, isTrue);
    expect(step(), contains('Upgrades tab'));
    await h.tap(tester, 'tutorial');
    expect(h.c.state.tab, 1);
    expect(step(), contains('Open Upgrades and buy one'));
    await h.tap(tester, 'up-0-buy');
    expect(h.game.tutorialStep, GameState.tutorialDone);
    expect(find.byKey(const Key('tutorial')), findsNothing);
    expect(h.analytics.named(Events.tutorialStep).length, 5);
  });

  testWidgets('skip ends the tutorial and starts the starter pack offer', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester);
    await h.tap(tester, 'tutorial-close');
    expect(h.game.tutorialStep, GameState.tutorialDone);
    await h.openTab(tester, 'Shop');
    expect(find.byKey(const Key('product-starter_pack')), findsOneWidget);
  });

  testWidgets('buy-mode toggle buys ten at once', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 1e6));
    await h.pump(tester);
    await tester.tap(find.text('x10'));
    await h.settle(tester);
    await h.tap(tester, 'buy-0');
    expect(h.game.looms[0].level, 11);
    await tester.drag(
      find.byKey(const Key('town-list')),
      const Offset(0, 3000),
    );
    await h.settle(tester);
    await h.settle(tester, frames: 2);
    await tester.tap(find.text('Max'));
    await h.settle(tester);
    await h.tap(tester, 'buy-0');
    expect(Engine.canBuy(h.game, 0, BuyMode.x1), isFalse);
  });

  testWidgets('Welcome back: Collect x2 with an ad', (tester) async {
    final g = quietGame().withLoom(
      0,
      const LoomState(level: 1, hasHelper: true),
    );
    final h = AppHarness(
      save: g.copyWith(
        lastSeenMs: appStart
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      ),
    );
    await h.pump(tester);
    expect(find.byKey(const Key('welcome-back')), findsOneWidget);
    await h.tap(tester, 'collect-x2');
    expect(find.byKey(const Key('welcome-back')), findsNothing);
    expect(h.game.dreamlight, closeTo(7200, 2));
  });

  testWidgets('Welcome back: no ad means x1 and a message', (tester) async {
    final g = quietGame().withLoom(
      0,
      const LoomState(level: 1, hasHelper: true),
    );
    final h = AppHarness(
      adOutcome: AdOutcome.unavailable,
      save: g.copyWith(
        lastSeenMs: appStart
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      ),
    );
    await h.pump(tester);
    await h.tap(tester, 'collect-x2');
    expect(h.game.dreamlight, closeTo(3600, 1));
    expect(find.text(Messages.noAd), findsOneWidget);
  });

  testWidgets('daily chest claims stars', (tester) async {
    final t = appStart;
    final g = Engine.skipTutorial(
      GameState.initial(t.millisecondsSinceEpoch),
      t,
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    await h.tap(tester, 'claim-chest');
    expect(h.game.stars, 5);
    expect(find.byKey(const Key('chest')), findsNothing);
  });

  testWidgets('a nightmare can be tapped away', (tester) async {
    final g = quietGame()
        .withLoom(0, const LoomState(level: 10, hasHelper: true))
        .copyWith(nightmareLeft: 15, nightmareCount: 1);
    final h = AppHarness(save: g);
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('nightmare')));
    await h.settle(tester);
    expect(h.game.nightmareVisible, isFalse);
    expect(h.game.dreamlight, closeTo(300, 0.01));
    expect(find.textContaining('Nightmare chased away'), findsOneWidget);
  });

  testWidgets('Dawn needs confirmation', (tester) async {
    final g = quietGame().copyWith(totalEarned: Balance.moonstoneDivisor * 144);
    final h = AppHarness(save: g);
    await h.pump(tester);
    await h.openTab(tester, 'Dawn');
    expect(find.text('+12 moonstones'), findsOneWidget);
    await h.tap(tester, 'dawn-button');
    await tester.tap(find.text('Not yet'));
    await h.settle(tester);
    expect(h.game.dawnCount, 0);
    await h.tap(tester, 'dawn-button');
    await h.tap(tester, 'dawn-confirm');
    expect(h.game.dawnCount, 1);
    expect(h.game.moonstones, 12);
    expect(h.audio.played, contains(Sfx.dawn));
  });

  testWidgets('Dawn button is disabled below the minimum', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.openTab(tester, 'Dawn');
    await h.tap(tester, 'dawn-button');
    expect(find.text('End the night?'), findsNothing);
  });

  testWidgets('shop: buy stars, success message, restore', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.openTab(tester, 'Shop');
    expect(find.text('₹249'), findsOneWidget);
    expect(find.text('Best value'), findsOneWidget);
    await h.tap(tester, 'buy-stars_300');
    await h.settle(tester);
    expect(h.game.stars, 300);
    expect(find.text(Messages.purchaseDone), findsOneWidget);
    // Let the floating message time out so it doesn't cover the button.
    await tester.pump(const Duration(seconds: 5));
    await h.settle(tester);
    await h.tap(tester, 'restore');
    await h.settle(tester);
    expect(h.billing.restores, greaterThanOrEqualTo(2));
  });

  testWidgets('shop: no buying before Play sends the price', (tester) async {
    final h = AppHarness(
      save: quietGame(),
      billing: FakeBilling(prices: const {'stars_80': '₹79'}),
    );
    await h.pump(tester);
    await h.openTab(tester, 'Shop');
    await h.tap(tester, 'buy-stars_300'); // shows "…", disabled
    await h.settle(tester);
    expect(h.billing.bought, isEmpty);
    expect(h.game.stars, 0);
    await h.tap(tester, 'buy-stars_80');
    await h.settle(tester);
    expect(h.billing.bought, ['stars_80']);
    expect(h.game.stars, 80);
  });

  testWidgets('shop: pending payment shows waiting', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.billing.autoResult = PurchaseStatus.pending;
    await h.openTab(tester, 'Shop');
    await h.tap(tester, 'buy-golden_loom');
    await h.settle(tester);
    expect(find.text('Waiting…'), findsOneWidget);
    expect(find.text(Messages.purchasePending), findsOneWidget);
  });

  testWidgets('shop: spend stars on a boost and a time warp', (tester) async {
    final g = quietGame()
        .withLoom(0, const LoomState(level: 1, hasHelper: true))
        .copyWith(stars: 100);
    final h = AppHarness(save: g);
    await h.pump(tester);
    await h.openTab(tester, 'Shop');
    await h.tap(tester, 'boost-stars-go');
    expect(h.game.stars, 70);
    expect(Engine.isBoosted(h.game, h.clock.now()), isTrue);
    await h.tap(tester, 'warp-short-go');
    expect(h.game.stars, 50);
    expect(h.game.dreamlight, closeTo(7200, 1), reason: 'boosted 1 h');
    await h.tap(tester, 'stars-ad-go');
    expect(h.game.stars, 53);
  });

  testWidgets('settings: toggles, credits, invite code, delete save', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(dreamlight: 500));
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    await h.tap(tester, 'set-sound');
    expect(h.game.settings.sound, isFalse);
    await h.tap(tester, 'set-scientific');
    expect(h.game.settings.scientific, isTrue);
    await tester.enterText(find.byKey(const Key('invite-field')), 'dream-7k2q');
    await h.tap(tester, 'invite-apply');
    expect(h.game.invite.codeConfirmed, isTrue);
    await h.tap(tester, 'credits');
    expect(find.textContaining('Baloo 2'), findsOneWidget);
    await tester.pageBack();
    await h.settle(tester);
    await h.tap(tester, 'delete-save');
    await tester.enterText(find.byKey(const Key('delete-field')), 'delete');
    await h.settle(tester, frames: 2);
    await h.tap(tester, 'delete-confirm');
    expect(h.game.dreamlight, 500, reason: 'wrong word: nothing deleted');
    await tester.enterText(find.byKey(const Key('delete-field')), 'DELETE');
    await h.settle(tester, frames: 2);
    await h.tap(tester, 'delete-confirm');
    expect(h.game.dreamlight, 0);
    expect(h.game.tutorialStep, 0);
  });

  testWidgets('Music and Sound are separate saved switches', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    expect(find.byKey(const Key('set-sound')), findsOneWidget);
    if (!hasMusic) {
      // Hidden until music is wired in.
      expect(find.byKey(const Key('set-music')), findsNothing);
      return;
    }
    expect(find.byKey(const Key('set-music')), findsOneWidget);
    await tester.tap(find.byKey(const Key('set-music')));
    await h.settle(tester);
    expect(h.game.settings.music, isFalse);
    expect(h.game.settings.sound, isTrue);
  });

  testWidgets('privacy choices appear only where consent applies', (
    tester,
  ) async {
    final h = AppHarness(
      save: quietGame(),
      consent: FakeConsent(privacyOptionsRequired: true),
    );
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    await h.tap(tester, 'privacy-choices');
    expect(h.consent.optionsShown, 1);
  });

  testWidgets('no privacy choices where consent does not apply', (
    tester,
  ) async {
    final h2 = AppHarness(save: quietGame());
    await h2.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h2.settle(tester);
    expect(find.byKey(const Key('privacy-choices')), findsNothing);
  });

  testWidgets('achievements: claim from the sheet', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Journal'));
    await h.settle(tester);
    await h.tap(tester, 'journal-achievements');
    await h.tap(tester, 'claim-own_flying');
    expect(h.game.stars, 5);
  });

  testWidgets('friends: share the invite', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Friends'));
    await h.settle(tester);
    expect(find.text('DREAM-ME42'), findsOneWidget);
    await h.tap(tester, 'share-invite');
    expect(h.share.shared.single, contains('DREAM-ME42'));
    expect(h.analytics.named(Events.inviteScreenOpen).length, 1);
  });

  testWidgets('hints appear when something new unlocks', (tester) async {
    final g = quietGame(dreamlight: 1e6).copyWith(hintsSeen: {});
    final h = AppHarness(save: g);
    await h.pump(tester);
    expect(find.textContaining('An upgrade is ready'), findsOneWidget);
    await h.tap(tester, 'tutorial-close');
    expect(h.game.hintsSeen, contains('upgrade'));
    expect(find.byKey(const Key('tutorial')), findsNothing);
  });

  testWidgets('the app saves when it goes to the background', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 42));
    await h.pump(tester);
    final before = h.saveService.saves;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await h.settle(tester);
    expect(h.saveService.saves, greaterThan(before));
    expect(decodeSave(h.saveService.text!).dreamlight, 42);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(tester);
  });
}

/// Test-only shortcut: earn dreamlight through the engine's own path.
Future<void> _grant(AppHarness h, WidgetTester tester, double amount) async {
  h.container
      .read(gameProvider.notifier)
      .debugSetGame(Engine.addEarnings(h.game, amount));
  await h.settle(tester, frames: 2);
}
