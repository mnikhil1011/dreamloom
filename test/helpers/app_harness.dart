import 'dart:async';
import 'dart:math' as math;
import 'dart:io' show FileSystemException;

import 'package:dreamloom/app/app.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/stations.dart';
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
import 'package:dreamloom/services/music_service.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:dreamloom/services/push_service.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/services/review_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dreamloom/ui/guide/guide_overlay.dart';
import 'package:dreamloom/ui/home/simple_card.dart';
import 'package:dreamloom/ui/home/sprite_source.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/home/calm.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:dreamloom/ui/world/sprite_manifest.dart';

import '../world/world_test_utils.dart' show loadManifest;
import 'fixtures.dart' show withTown;

final DateTime appStart = DateTime(2027, 3, 10, 12);

/// A game past the tutorial with the daily chest already claimed today, so
/// no pop-up covers the screen unless a test wants one.
GameState quietGame({double dreamlight = 0, DateTime? now}) {
  final t = now ?? appStart;
  final g = Engine.skipTutorial(GameState.initial(t.millisecondsSinceEpoch), t);
  // The chest is claimed only to keep its pop-up away; its helper card
  // (content depth) is dropped so loom output stays at the base numbers.
  // With its place in the missions, as after the first tick (1.8).
  return GoalRules.tick(Engine.claimChest(g, t)).copyWith(
    dreamlight: dreamlight,
    stars: 0,
    shards: 0,
    cards: const {},
    // Luma's first word on each resource is heard too (1.4).
    hintsSeen: {
      'upgrade',
      'shop',
      'intro',
      // Luma's hour of 2x is taken (1.9).
      'gift-2x',
      // How the town earns, too (1.9.1).
      'flow',
      for (final r in Resource.values) r.hint,
    },
    // Luma's lessons are heard: none covers the town unless a test asks.
    seenLessons: {for (final l in Lessons.all) l.id},
  );
}

/// A sprite bank whose pictures never arrive: the world runs on its
/// layout alone, as on a phone with slow storage (and no real image
/// decoding inside fake async).
SpriteBank slowSpriteBank() => SpriteBank(
  manifest: _manifest(),
  loader: (_) => Completer<Uint8List>().future,
  budgetBytes: 64 << 20,
);

/// The repo's sprite manifest; on a device (integration tests) the files
/// are not there and the world runs with no sprites at all.
SpriteManifest _manifest() {
  try {
    return loadManifest();
  } on FileSystemException {
    return SpriteManifest(const {});
  }
}

/// Runs the whole app with fake services inside a widget test.
class AppHarness {
  AppHarness({
    GameState? save,
    this.adOutcome = AdOutcome.earned,
    FakeInviteService? invites,
    FakeConsent? consent,
    FakeBilling? billing,
    PracticeSocial? social,
    this.cloud = const NoCloudSave(),
    this.nudges = const NoNudges(),
    this.push = const NoPush(),
    SpriteBank Function()? sprites,
    this.music,

    /// Building cards show every number and button ("More").
    this.cardMore = false,

    /// The Journal and the card album show, however new the save; by
    /// default for every save a test brings.
    bool? showAll,

    /// Keep [save] exactly (no [withTown] fitting).
    bool asIs = false,

    /// The Night Pass shows its card when a season begins (2.0).
    bool passCard = false,

    /// When the game is opened; [appStart] by default.
    DateTime? now,
  }) : showAll = showAll ?? save != null,
       sprites = sprites ?? slowSpriteBank,
       waitForTown = sprites != null,
       clock = FakeClock(now ?? appStart),
       billing = billing ?? FakeBilling(),
       // Saves written by tests get the stations their looms need (see
       // withTown), so helper looms earn as they did before stations.
       saveService = MemorySaveService(
         save == null
             ? null
             : encodeSave(
                 (asIs ? save : withTown(save)).copyWith(
                   hintsSeen: {
                     ...save.hintsSeen,
                     if (!passCard)
                       for (var i = 1; i < 9; i++) 'pass-new-$i',
                   },
                 ),
               ),
       ),
       invites = invites ?? FakeInviteService(),
       consent = consent ?? FakeConsent(),
       social = social ?? PracticeSocial();

  final AdOutcome adOutcome;
  final FakeClock clock;
  final MemorySaveService saveService;
  final FakeInviteService invites;
  final FakeConsent consent;
  final PracticeSocial social;
  late final ads = FakeAds(outcome: adOutcome);
  final FakeBilling billing;
  final CloudSave cloud;
  final NudgeService nudges;
  final PushService push;

  /// Builds the world's sprite bank (see [slowSpriteBank]).
  final SpriteBank Function() sprites;

  /// Luma waits for the pictures (only when a test brings some: the slow
  /// bank's never come).
  final bool waitForTown;
  final MusicService? music;
  final bool cardMore;
  final bool showAll;
  final analytics = FakeAnalytics();
  final audio = FakeAudio();
  final share = FakeShare();
  final review = FakeReview();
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
            social: social,
            nudges: nudges,
            push: push,
            review: review,
            music: music,
          ),
        ),
        spriteBankLoaderProvider.overrideWithValue(() async => sprites()),
        cardMoreProvider.overrideWith(() => CardMore(cardMore)),
      ],
    );
    addTearDown(container.dispose);
    WorldHomeState.debugArrived = !waitForTown;
    addTearDown(() => WorldHomeState.debugArrived = false);
    Calm.debugAll = showAll;
    addTearDown(() => Calm.debugAll = false);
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
  /// A goal chip that is not the one on the map is tapped in the goals
  /// sheet instead.
  /// The running event, through the event button.
  Future<void> openEvent(WidgetTester tester) async {
    await tap(tester, 'week-button');
    await settle(tester, frames: 16);
    await tap(tester, 'week-play');
    await settle(tester, frames: 16);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await scrollTo(tester, finder);
    await _centre(tester, finder.first);
    await tester.tap(finder.first);
    await settle(tester, frames: 8);
  }

  /// Scrolling lists and sheets, without the ones inside text fields.
  static Finder get pageList => find.byWidgetPredicate(
    (w) => w is Scrollable && w.axis == Axis.vertical,
    description: 'vertical list',
  );

  /// Scrolls the visible list until [finder] is built (lazy lists only
  /// build what is on screen). Tries downwards, then upwards.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isNotEmpty) {
      await _centre(tester, finder.first);
      return;
    }
    final list = pageList.last;
    for (final delta in [300.0, -300.0]) {
      try {
        await tester.scrollUntilVisible(
          finder,
          delta,
          scrollable: list,
          maxScrolls: 40,
        );
        await _centre(tester, finder.first);
        return;
      } on StateError {
        // Not found in this direction; try the other one.
      } on TestFailure {
        // Same.
      }
    }
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    // A place the dock doesn't show yet (Calm.dock) opens all the same.
    const places = ['Town', 'Build', 'Upgrades', 'Helpers', 'Shop'];
    final i = places.indexOf(label);
    final bar = find.byKey(const Key('nav'));
    if (i >= 0 &&
        find
            .descendant(of: bar, matching: find.text(label))
            .evaluate()
            .isEmpty) {
      c.setTab(i);
      await settle(tester, frames: 4);
      return;
    }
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

  // ------------------------------------------------------------ the map

  WorldHomeState get world => _world!;
  WorldHomeState? get _world => find.byType(WorldHome).evaluate().isEmpty
      ? null
      : (find.byType(WorldHome).evaluate().first as StatefulElement).state
            as WorldHomeState;

  /// Taps map sprite [id] like a player: pans so it sits in the upper
  /// middle of the map, then taps it. False when it is not on the map.
  Future<bool> tapMap(WidgetTester tester, String id) async {
    final w = _world;
    if (w == null) return false;
    final s = w.town.scene.byId(id);
    if (s == null) return false;
    final home = w.widget.home;
    if (container.read(gameProvider).tab != 0) await openTab(tester, 'Town');
    final at = w.screenOf(id);
    final view = tester.getSize(find.byType(WorldHome));
    final topLeft = tester.getTopLeft(find.byType(WorldHome));
    // The clear band of map: below the top bar and HUD chips, above an
    // open station card.
    final top = view.height * 0.3;
    var bottom = view.height * 0.55;
    // Above the mission.
    final mission = find.byKey(const Key('goal-card'));
    if (mission.evaluate().isNotEmpty) {
      bottom = math.min(
        bottom,
        tester.getRect(mission.last).top - topLeft.dy - 36,
      );
    }
    final panel = find.byKey(const Key('station-panel'));
    if (panel.evaluate().isNotEmpty) {
      bottom = math.min(
        bottom,
        tester.getRect(panel.last).top - topLeft.dy - 36,
      );
    }
    if (bottom < top + 24) bottom = top + 24;
    final safe =
        at != null &&
        // Clear of the icons at the sides.
        at.dx > 88 &&
        at.dx < view.width - 88 &&
        at.dy > top &&
        at.dy < bottom;
    if (!safe) {
      // A drag that brings it to the middle of that band (clamped at the
      // edges of the town).
      final want = Offset(view.width / 2, (top + bottom) / 2);
      home.camera.panBy(want - (at ?? want));
      await tester.pump();
    }
    final p = w.screenOf(id)!;
    await tester.tapAt(topLeft + p);
    await tester.pump();
    return true;
  }

  /// Opens map sprite [id]'s card like a player (1.4): brings it into
  /// view, then taps its upgrade badge (a long press when its art is not
  /// loaded). False when it is not on the map.
  Future<bool> openCard(WidgetTester tester, String id) async {
    final w = _world;
    if (w == null || w.town.scene.byId(id) == null) return false;
    // Bring it into the clear band first (tapMap's pan) without tapping.
    final home = w.widget.home;
    if (container.read(gameProvider).tab != 0) await openTab(tester, 'Town');
    final view = tester.getSize(find.byType(WorldHome));
    final topLeft = tester.getTopLeft(find.byType(WorldHome));
    // The badge in the clear band of map: below the HUD, above an open
    // card.
    final top = view.height * 0.25;
    var bottom = view.height * 0.6;
    // Above the mission.
    final mission = find.byKey(const Key('goal-card'));
    if (mission.evaluate().isNotEmpty) {
      bottom = math.min(
        bottom,
        tester.getRect(mission.last).top - topLeft.dy - 30,
      );
    }
    final panel = find.byKey(const Key('station-panel'));
    if (panel.evaluate().isNotEmpty) {
      bottom = math.min(
        bottom,
        tester.getRect(panel.last).top - topLeft.dy - 30,
      );
    }
    if (bottom < top + 24) bottom = top + 24;
    final at = w.badgeOf(id) ?? w.screenOf(id);
    if (at != null) {
      home.camera.panBy(Offset(view.width / 2, (top + bottom) / 2) - at);
      await tester.pump();
    }
    final badge = w.badgeOf(id);
    // The clock of a construction hangs over it then.
    if (badge != null && find.byKey(Key('job-$id')).evaluate().isEmpty) {
      await tester.tapAt(topLeft + badge);
    }
    await tester.pump();
    // A building with a price tag opens from its "…" (2.0).
    final more = find.byKey(Key('chip-more-$id'));
    if (more.hitTestable().evaluate().isNotEmpty) {
      await tester.tap(more);
    } else if (home.selected == null) {
      w.openCard(id);
    }
    await tester.pump();
    await settle(tester);
    return true;
  }

  /// Plays Luma's guide like a player who follows the finger: taps the
  /// circled thing when she waits for it, else taps to read on. Returns
  /// whether a guide step was showing.
  Future<bool> followLuma(WidgetTester tester, {int taps = 6}) async {
    var any = false;
    for (var i = 0; i < taps; i++) {
      // The story comes after the first loom's dream (1.9).
      if (find.byKey(const Key('intro-skip')).evaluate().isNotEmpty) {
        await skipIntro(tester);
        any = true;
        continue;
      }
      final f = find.byType(GuideOverlay);
      if (f.evaluate().isEmpty) return any;
      final o = tester.state<GuideOverlayState>(f.first);
      if (o.widget.step == null) return any;
      any = true;
      final origin = tester.getTopLeft(f.first);
      if (o.waitingForTarget && o.target != null) {
        // Let the circle come to rest (a card still sliding up) first.
        for (var k = 0; k < 20; k++) {
          final was = o.target;
          await tester.pump(const Duration(milliseconds: 50));
          if (o.target == was) break;
        }
        if (o.target == null) continue;
        await tester.tapAt(origin + o.target!.center);
      } else {
        // Anywhere outside the circle reads on (top left is always clear
        // of the target, the skip button and Luma).
        await tester.tapAt(origin + const Offset(30, 260));
      }
      await settle(tester, frames: 3);
    }
    return any;
  }

  /// Builds loom [i] on its plot in the town (its card's Build button).
  Future<void> buildLoom(WidgetTester tester, int i) async {
    world.goPlot('loom_$i');
    await settle(tester);
    await scrollTo(tester, find.byKey(Key('build-loom_$i')));
    await tap(tester, 'build-loom_$i');
    Navigator.of(tester.element(find.byKey(const Key('build-sheet')))).pop();
    await settle(tester);
  }

  /// One level for loom [i] from its card on the map.
  Future<void> levelLoom(WidgetTester tester, int i) async {
    await openCard(tester, 'loom_$i');
    if (container.read(gameProvider).game != null &&
        find.byKey(const Key('card-up-x1')).evaluate().isEmpty) {
      await tap(tester, 'peek-up');
    } else {
      await tap(tester, 'card-up-x1');
    }
  }

  /// Skips the opening story when it shows.
  /// Two small deeds in the town: the next card waits for them (1.9).
  Future<void> playSteps(WidgetTester tester) async {
    for (var i = 0; i < 2; i++) {
      c.tapWell();
      await tester.pump(const Duration(milliseconds: 50));
    }
    c.steps += 2;
    await play(tester, const Duration(seconds: 1));
    await settle(tester);
  }

  Future<void> skipIntro(WidgetTester tester) async {
    final skip = find.byKey(const Key('intro-skip'));
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await settle(tester);
    }
  }
}
