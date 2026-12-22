import 'package:dreamloom/app/app.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/ads_service.dart';
import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/app/theme.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/services/cloud_save.dart';
import 'package:dreamloom/services/consent_service.dart';
import 'package:dreamloom/services/device_services.dart';
import 'package:dreamloom/services/invite_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart' show withTown;

final DateTime appStart = DateTime(2027, 3, 10, 12);

/// A game past the tutorial with the daily chest already claimed today, so
/// no pop-up covers the screen unless a test wants one.
GameState quietGame({double dreamlight = 0, DateTime? now}) {
  final t = now ?? appStart;
  final g = Engine.skipTutorial(GameState.initial(t.millisecondsSinceEpoch), t);
  // The chest is claimed only to keep its pop-up away; its helper card
  // (content depth) is dropped so loom output stays at the base numbers.
  return Engine.claimChest(g, t).copyWith(
    dreamlight: dreamlight,
    stars: 0,
    cards: const {},
    hintsSeen: {'upgrade', 'dawn', 'shop'},
  );
}

/// Runs the whole app with fake services inside a widget test.
class AppHarness {
  AppHarness({
    GameState? save,
    this.adOutcome = AdOutcome.earned,
    FakeInviteService? invites,
    FakeConsent? consent,
    FakeBilling? billing,
    this.cloud = const NoCloudSave(),
  }) : clock = FakeClock(appStart),
       billing = billing ?? FakeBilling(),
       // Saves written by tests get the stations their looms need (see
       // withTown), so helper looms earn as they did before stations.
       saveService = MemorySaveService(
         save == null ? null : encodeSave(withTown(save)),
       ),
       invites = invites ?? FakeInviteService(),
       consent = consent ?? FakeConsent();

  final AdOutcome adOutcome;
  final FakeClock clock;
  final MemorySaveService saveService;
  final FakeInviteService invites;
  final FakeConsent consent;
  late final ads = FakeAds(outcome: adOutcome);
  final FakeBilling billing;
  final CloudSave cloud;
  final analytics = FakeAnalytics();
  final audio = FakeAudio();
  final share = FakeShare();
  late ProviderContainer container;

  GameController get c => container.read(gameProvider.notifier);
  GameState get game => container.read(gameProvider).game!;

  /// Pumps the app at [width] dp wide (portrait phone height) and the given
  /// text scale.
  Future<void> pump(
    WidgetTester tester, {
    double width = 411,
    double height = 860,
    double textScale = 1,
    bool animateScene = false,
    bool boldText = false,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    if (boldText || reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(
            boldText: boldText,
            disableAnimations: reduceMotion,
          );
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      // baloo() reads the bold setting the home screen last saw.
      addTearDown(() => BoldText.sync(false));
    }
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          Services.fake(
            clock: clock,
            save: saveService,
            analytics: analytics,
            ads: ads,
            billing: billing,
            audio: audio,
            share: share,
            invites: invites,
            consent: consent,
            cloud: cloud,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('screen'),
        child: UncontrolledProviderScope(
          container: container,
          child: DreamloomApp(animateScene: animateScene),
        ),
      ),
    );
    await settle(tester);
  }

  /// Lets async start-up, microtasks and short animations run. The app has
  /// gentle looping animations, so pumpAndSettle would never return.
  Future<void> settle(WidgetTester tester, {int frames = 12}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Advances game time in 100 ms ticks (the controller's ticker).
  Future<void> play(WidgetTester tester, Duration d) async {
    final steps = d.inMilliseconds ~/ 100;
    for (var i = 0; i < steps; i++) {
      clock.advance(const Duration(milliseconds: 100));
      c.advance();
    }
    await settle(tester, frames: 3);
  }

  /// Taps a widget by key after scrolling it into view.
  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await scrollTo(tester, finder);
    await _centre(tester, finder.first);
    await tester.tap(finder.first);
    await settle(tester, frames: 8);
  }

  /// Scrolls the visible list until [finder] is built (lazy lists only
  /// build what is on screen). Tries downwards, then upwards.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isNotEmpty) {
      await _centre(tester, finder.first);
      return;
    }
    final list = find.byType(Scrollable).last;
    for (final delta in [300.0, -300.0]) {
      try {
        await tester.scrollUntilVisible(
          finder,
          delta,
          scrollable: list,
          maxScrolls: 40,
        );
        return;
      } on StateError {
        // Not found in this direction; try the other one.
      } on TestFailure {
        // Same.
      }
    }
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await settle(tester, frames: 4);
  }

  /// Scrolls [finder] to the middle of its list, clear of the town scene
  /// above the list and the navigation bar below it.
  Future<void> _centre(WidgetTester tester, Finder finder) async {
    final element = finder.evaluate().single;
    if (Scrollable.maybeOf(element) != null) {
      await Scrollable.ensureVisible(element, alignment: 0.5);
    }
    await tester.pump();
  }
}
