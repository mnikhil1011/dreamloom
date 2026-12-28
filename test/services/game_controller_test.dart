import 'package:dreamloom/game/model/offers_state.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/roster.dart';

import 'dart:async';
import 'dart:io';

import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/ads_service.dart';
import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/services/consent_service.dart';
import 'package:dreamloom/services/device_services.dart';
import 'package:dreamloom/services/invite_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart' show grown, home, withTown;

/// Builds a controller with fakes and gives tests handles on each.
class Harness {
  Harness({
    GameState? save,
    AdOutcome adOutcome = AdOutcome.earned,
    AdsService? ads,
    bool billingAvailable = true,
    FakeBilling? store,
    FakeInviteService? invites,
    FakeConsent? consent,
    bool autoTick = false,
    bool asIs = false,
  }) : clock = FakeClock(DateTime(2027, 3, 10, 12)),
       // Saves written by tests get the stations their looms need (see
       // withTown), so helper looms earn as they did before stations.
       saveService = MemorySaveService(
         save == null ? null : encodeSave(asIs ? save : withTown(save)),
       ),
       adsService = ads ?? FakeAds(outcome: adOutcome),
       billing = store ?? FakeBilling(isAvailable: billingAvailable),
       invites = invites ?? FakeInviteService(),
       consent = consent ?? FakeConsent() {
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          Services.fake(
            clock: clock,
            save: saveService,
            analytics: analytics,
            ads: adsService,
            billing: billing,
            audio: audio,
            haptics: haptics,
            share: share,
            invites: this.invites,
            consent: this.consent,
            autoTick: autoTick,
          ),
        ),
      ],
    );
  }

  final FakeClock clock;
  final MemorySaveService saveService;
  final AdsService adsService;
  FakeAds get ads => adsService as FakeAds;
  final FakeBilling billing;
  final FakeInviteService invites;
  final FakeConsent consent;
  final analytics = FakeAnalytics();
  final audio = FakeAudio();
  final haptics = FakeHaptics();
  final share = FakeShare();
  late final ProviderContainer container;

  GameController get c => container.read(gameProvider.notifier);
  AppModel get model => container.read(gameProvider);
  GameState get game => model.game!;
  DateTime get now => clock.now();

  Future<void> start() async {
    await c.start();
    await pump();
  }

  /// Lets queued microtasks and stream events run.
  Future<void> pump() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Advances the fake clock in 100 ms ticks.
  void play(Duration d) {
    final steps = d.inMilliseconds ~/ 100;
    for (var i = 0; i < steps; i++) {
      clock.advance(const Duration(milliseconds: 100));
      c.advance();
    }
  }

  void dispose() => container.dispose();
}

/// An ad that takes as long as the test wants to load and play.
class SlowAds implements AdsService {
  int requests = 0;
  Completer<AdOutcome>? _pending;

  void finish(AdOutcome outcome) => _pending!.complete(outcome);

  @override
  Future<void> init() async {}

  @override
  void warm(AdPlacement placement) {}

  @override
  bool get isReady => true;

  @override
  Future<AdOutcome> showRewarded(
    AdPlacement placement, {
    Duration timeout = Balance.adReadyTimeout,
  }) {
    requests++;
    return (_pending = Completer<AdOutcome>()).future;
  }
}

GameState readyGame(DateTime now, {double dreamlight = 0}) =>
    Engine.skipTutorial(
      GameState.initial(now.millisecondsSinceEpoch),
      now,
    ).copyWith(
      dreamlight: dreamlight,
      stars: 0,
      // Luma's hour of 2x is taken.
      hintsSeen: {Offers.giftHint},
    );

void main() {
  final start = DateTime(2027, 3, 10, 12);

  group('start-up', () {
    test('a new player gets a fresh game, saved at once', () async {
      final h = Harness();
      await h.start();
      expect(h.model.loaded, isTrue);
      expect(h.game.looms[0].level, 1);
      expect(h.saveService.saves, greaterThanOrEqualTo(1));
      expect(h.consent.gathered, 1);
      // The ads wait until the new player has seen the town a while.
      expect(h.ads.initialised, isFalse);
      for (var i = 0; i < GameController.adsWaitTicks; i++) {
        h.c.advance();
      }
      await Future<void>.delayed(Duration.zero);
      expect(h.ads.initialised, isTrue);
      expect(h.model.products.length, 15);
      expect(h.billing.restores, 1);
      expect(h.game.invite.myCode, 'DREAM-ME42');
      h.dispose();
    });

    test('a returning player has ads ready from the start', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      expect(h.ads.initialised, isTrue);
      h.dispose();
    });

    test('ads are not started without consent', () async {
      final h = Harness(consent: FakeConsent(canRequestAds: false));
      await h.start();
      expect(h.ads.initialised, isFalse);
      h.dispose();
    });

    test('long absence shows Welcome back, short absence is silent', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: saved);
      await h.start();
      expect(h.model.welcomeBack, isNotNull);
      expect(
        h.model.welcomeBack!.earned,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
      );
      expect(h.game.dreamlight, 0, reason: 'not credited until Collect');

      final short = saved.copyWith(
        lastSeenMs: start
            .subtract(const Duration(seconds: 30))
            .millisecondsSinceEpoch,
      );
      final h2 = Harness(save: short);
      await h2.start();
      expect(h2.model.welcomeBack, isNull);
      expect(
        h2.game.dreamlight,
        closeTo(30 * Balance.offlineShare * home * grown, 0.001),
      );
      h.dispose();
      h2.dispose();
    });

    test('a second absence adds to an uncollected Welcome back', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: saved);
      await h.start();
      expect(
        h.model.welcomeBack!.earned,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
      );
      // The player leaves again without collecting.
      await h.c.onPause();
      h.clock.advance(const Duration(minutes: 30));
      h.c.onResume();
      expect(
        h.model.welcomeBack!.earned,
        closeTo((3600 + 1800) * Balance.offlineShare * home * grown, 1),
      );
      expect(h.model.welcomeBack!.awaySeconds, closeTo(5400, 1));
      await h.c.collectWelcomeBack(doubled: false);
      expect(
        h.game.dreamlight,
        closeTo(5400 * Balance.offlineShare * home * grown, 1),
      );
      h.dispose();
    });

    test('killed before Collect: the away time also counts for the '
        'rare-dream meter', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: saved);
      await h.start();
      final report = h.model.welcomeBack!;
      final collected = Engine.collectOffline(h.game, report);
      expect(collected.rareMeter, greaterThan(h.game.rareMeter));
      await h.c.onPause();
      final text = h.saveService.text!;
      h.dispose();

      final h2 = Harness(save: decodeSave(text));
      await h2.start();
      expect(h2.game.dreamlight, closeTo(collected.dreamlight, 1));
      expect(h2.game.rareMeter, closeTo(collected.rareMeter, 1e-6));
      h2.dispose();
    });

    test('an uncollected Welcome back survives the app being killed', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: saved);
      await h.start();
      expect(
        h.model.welcomeBack!.earned,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
      );
      // The player leaves without tapping Collect and Android kills the
      // app in the background.
      await h.c.onPause();
      final text = h.saveService.text!;
      expect(h.game.dreamlight, 0, reason: 'still waiting in the pop-up');
      h.dispose();

      final h2 = Harness(save: decodeSave(text));
      await h2.start();
      expect(
        h2.game.dreamlight,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
        reason: 'the hour away is kept (at x1)',
      );
      expect(h2.model.welcomeBack, isNull, reason: 'not paid twice');
      h2.dispose();
    });

    test('Collect after a save in between pays once', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: saved);
      await h.start();
      await h.c.saveNow(); // e.g. the 30 s autosave while the pop-up is open
      await h.c.collectWelcomeBack(doubled: true);
      expect(
        h.game.dreamlight,
        closeTo(7200 * Balance.offlineShare * home * grown, 1),
      );
      await h.c.saveNow();
      expect(
        decodeSave(h.saveService.text!).dreamlight,
        closeTo(7200 * Balance.offlineShare * home * grown, 1),
      );
      h.dispose();
    });

    test('the ticker stops in the background and restarts on resume', () async {
      final h = Harness(save: readyGame(start), autoTick: true);
      await h.start();
      expect(h.c.tickerRunning, isTrue);
      await h.c.onPause();
      expect(h.c.tickerRunning, isFalse);
      h.c.onResume();
      final c = h.c;
      expect(c.tickerRunning, isTrue);
      h.dispose();
      expect(c.tickerRunning, isFalse, reason: 'no timer leaks');
    });

    test('a daily chest is offered after the tutorial', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      expect(h.model.showChest, isTrue);
      final shards = h.game.shards;
      h.c.claimChest();
      expect(h.game.stars, 0, reason: 'gems on the seventh day');
      expect(h.game.shards, shards + Balance.dailyChestShards[0]);
      expect(h.model.showChest, isFalse);
      expect(h.analytics.named(Events.dailyChestClaim).single.params, {
        'streak_day': 1,
      });
      h.dispose();
    });

    test('no chest during the tutorial', () async {
      final h = Harness();
      await h.start();
      expect(h.model.showChest, isFalse);
      h.dispose();
    });
  });

  group('play', () {
    test('tap, buy, hire and upgrade through the controller', () async {
      final h = Harness(save: readyGame(start, dreamlight: 1e6));
      await h.start();
      h.c.tapLoom(0);
      h.play(const Duration(seconds: 2));
      h.c.buyLoom(0);
      expect(h.game.looms[0].level, 2);
      h.c.setBuyMode(BuyMode.x10);
      h.c.buyLoom(1);
      // A new building: a builder puts it up.
      expect(h.game.growth.jobs.single.id, 'loom_1');
      expect(h.game.looms[1].level, 0);
      h.c.hireHelper(0);
      expect(h.game.looms[0].hasHelper, isTrue);
      expect(h.analytics.named(Events.loomBuy).single.params['amount'], 1);
      expect(
        h.analytics.named(Events.buildStart).single.params['building'],
        'loom_1',
      );
      expect(h.analytics.named(Events.helperHire).length, 1);
      expect(h.audio.played, contains(Sfx.helper));
      expect(h.haptics.light_ + h.haptics.medium_, greaterThan(0));
      h.dispose();
    });

    test('a milestone plays the milestone sound', () async {
      final g = readyGame(start, dreamlight: 1e12);
      final h = Harness(save: g.withLoom(0, const LoomState(level: 74)));
      await h.start();
      h.c.buyLoom(0);
      expect(h.audio.played.last, Sfx.milestone);
      h.dispose();
    });

    test('failed actions do nothing and log nothing', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.c.buyLoom(7);
      h.c.hireHelper(0);
      h.c.buildPlot(Roster.byId['works']!);
      h.c.finishBuild('works');
      h.c.hireBuilder();
      expect(h.analytics.named(Events.loomBuy), isEmpty);
      expect(h.audio.played, isEmpty);
      expect(h.game.growth.builders, 2);
      h.dispose();
    });

    test('ticks earn, and autosave runs every 30 s', () async {
      final g = readyGame(start)
          .withLoom(0, const LoomState(level: 1, hasHelper: true));
      final h = Harness(save: g);
      await h.start();
      final saves = h.saveService.saves;
      h.play(const Duration(seconds: 31));
      expect(h.game.dreamlight, closeTo(31 * home * grown, 1.2));
      await h.pump();
      expect(h.saveService.saves, greaterThan(saves));
      h.dispose();
    });

    test('pause saves; resume credits time away', () async {
      final g = readyGame(start)
          .withLoom(0, const LoomState(level: 1, hasHelper: true));
      final h = Harness(save: g);
      await h.start();
      final saves = h.saveService.saves;
      await h.c.onPause();
      expect(h.saveService.saves, saves + 1);
      h.clock.advance(const Duration(hours: 3));
      h.c.onResume();
      expect(h.model.welcomeBack!.creditedSeconds, 10800);
      await h.c.collectWelcomeBack(doubled: false);
      expect(
        h.game.dreamlight,
        closeTo(10800 * Balance.offlineShare * home * grown, 1),
      );
      expect(h.model.welcomeBack, isNull);
      h.dispose();
    });

    test('a long gap between ticks counts as time away', () async {
      final g = readyGame(start)
          .withLoom(0, const LoomState(level: 1, hasHelper: true));
      final h = Harness(save: g);
      await h.start();
      h.clock.advance(const Duration(minutes: 30));
      h.c.advance();
      expect(h.model.welcomeBack, isNotNull);
      h.dispose();
    });

    test('the keeper lesson is not told again after the first hire '
        '(QA: "Hire your first helper!" right after hiring one)', () async {
      final h = Harness(
        save:
            GameState.initial(
              DateTime(2027, 3, 10, 12).millisecondsSinceEpoch,
            ).copyWith(
              tutorialStep: 4,
              dreamlight: 100,
              unlocked: {'well', 'loom', 'post', 'loom_helper', 'well_keeper'},
            ),
      );
      await h.start();
      h.c.hireKeeper(StationId.well);
      expect(h.game.tutorialStep, GameState.tutorialDone);
      h.c.finishTutorial(skipped: false);
      expect(h.game.seenLessons, contains('well_keeper'));
      expect(Engine.lessonDue(h.game, h.clock.now())?.id, isNot('well_keeper'));

      // Skipped before anyone was hired: Luma still explains keepers.
      final skipped = Harness();
      await skipped.start();
      skipped.c.finishTutorial(skipped: true);
      expect(skipped.game.seenLessons, isNot(contains('well_keeper')));
      h.dispose();
      skipped.dispose();
    });

    test('tutorial steps and skip are logged', () async {
      final h = Harness();
      await h.start();
      h.c.tapWell();
      expect(h.analytics.named(Events.tutorialStep).single.params, {
        'step': 1,
        'skipped': 0,
      });
      h.c.skipTutorial();
      expect(h.analytics.named(Events.tutorialStep).last.params['skipped'], 1);
      expect(h.game.tutorialStep, GameState.tutorialDone);
      h.dispose();
    });
  });

  group('rewarded ads', () {
    test('away again during the x2 ad: x2 is kept and the rest paid', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final ads = SlowAds();
      final h = Harness(save: saved, ads: ads);
      await h.start();
      expect(
        h.model.welcomeBack!.earned,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
      );
      // The ad opens; the player leaves it for 30 minutes, comes back and
      // finishes it.
      final collect = h.c.collectWelcomeBack(doubled: true);
      await h.c.onPause();
      h.clock.advance(const Duration(minutes: 30));
      h.c.onResume();
      ads.finish(AdOutcome.earned);
      await collect;
      expect(h.model.welcomeBack, isNull, reason: 'the pop-up closes');
      expect(
        h.game.dreamlight,
        closeTo((3600 * 2 + 1800) * Balance.offlineShare * home * grown, 1),
      );
      h.dispose();
    });

    test('a double tap on Collect x2 shows one ad and pays once', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final ads = SlowAds();
      final h = Harness(save: saved, ads: ads);
      await h.start();
      final first = h.c.collectWelcomeBack(doubled: true);
      final second = h.c.collectWelcomeBack(doubled: true);
      // Collect (x1) tapped while the ad is still loading does nothing.
      final third = h.c.collectWelcomeBack(doubled: false);
      await h.pump();
      expect(ads.requests, 1, reason: 'one ad, not one per tap');
      ads.finish(AdOutcome.earned);
      await Future.wait([first, second, third]);
      expect(
        h.game.dreamlight,
        closeTo(7200 * Balance.offlineShare * home * grown, 1),
      );
      expect(h.model.welcomeBack, isNull);
      h.dispose();
    });

    test('a second ad button while an ad loads is ignored', () async {
      final ads = SlowAds();
      final h = Harness(save: readyGame(start), ads: ads);
      await h.start();
      final boost = h.c.boostWithAd();
      final stars = h.c.freeStarsWithAd();
      await h.pump();
      expect(ads.requests, 1);
      ads.finish(AdOutcome.earned);
      await Future.wait([boost, stars]);
      expect(Engine.isBoosted(h.game, h.now), isTrue);
      expect(h.game.stars, 0, reason: 'the second ad never showed');
      // Once the first ad is over, the next one works again.
      final again = h.c.freeStarsWithAd();
      await h.pump();
      ads.finish(AdOutcome.earned);
      await again;
      expect(h.game.stars, Balance.freeStarsPerAd);
      h.dispose();
    });

    test('Collect x2 doubles only when the ad reward is earned', () async {
      final g = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final h = Harness(save: g);
      await h.start();
      await h.c.collectWelcomeBack(doubled: true);
      expect(
        h.game.dreamlight,
        closeTo(7200 * Balance.offlineShare * home * grown, 2),
      );
      expect(h.ads.shown, [AdPlacement.welcomeBack]);
      expect(
        h.analytics.named(Events.offlineCollect).single.params['doubled'],
        1,
      );
      h.dispose();

      final h2 = Harness(save: g, adOutcome: AdOutcome.dismissed);
      await h2.start();
      await h2.c.collectWelcomeBack(doubled: true);
      expect(
        h2.game.dreamlight,
        closeTo(3600 * Balance.offlineShare * home * grown, 1),
        reason: 'closed early: x1',
      );
      h2.dispose();
    });

    test('no ad comes: three times a day the gift is on us', () async {
      final h = Harness(
        save: readyGame(start),
        adOutcome: AdOutcome.unavailable,
      );
      await h.start();
      for (var i = 0; i < Offers.onUsPerDay; i++) {
        await h.c.boostWithAd();
        expect(h.model.message, Messages.adOnUs);
      }
      final left = Engine.boostRemaining(h.game, h.now);
      expect(left, greaterThan(Duration.zero));
      // None of them counts as an ad watched.
      expect(h.game.offers.session, 0);
      await h.c.freeStarsWithAd();
      expect(h.game.stars, 0);
      expect(h.model.message, Messages.noAd);
      expect(h.analytics.named(Events.adFailed).length, Offers.onUsPerDay + 1);
      h.dispose();
    });

    test('the last ad of a sitting still pays what it promised', () async {
      final g = readyGame(start).copyWith(
        stats: const Stats(playSeconds: 3600),
        nightmareLeft: 10,
        offers: const OffersState(session: Offers.perSession - 1),
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
      );
      final h = Harness(save: g);
      await h.start();
      h.c.tapNightmare();
      final offer = OfferRules.showing(h.game, null, h.now)!;
      final before = h.game.dreamlight;
      expect(await h.c.takeOffer(offer), isTrue);
      expect(h.game.dreamlight, greaterThan(before));
      expect(OfferRules.enough(h.game, h.c.now), isTrue);
      h.dispose();
    });

    test('free gems: 3 per ad, 2 a day', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      for (var i = 0; i < 7; i++) {
        await h.c.freeStarsWithAd();
      }
      expect(h.game.stars, 6);
      expect(h.ads.shown.length, 2);
      h.dispose();
    });

    test('remove_ads skips the ad and still grants', () async {
      final h = Harness(
        save: readyGame(start).copyWith(removeAds: true),
        adOutcome: AdOutcome.unavailable,
      );
      await h.start();
      await h.c.freeStarsWithAd();
      await h.c.boostWithAd();
      expect(h.game.stars, 3);
      expect(Engine.isBoosted(h.game, h.now), isTrue);
      expect(h.ads.shown, isEmpty);
      expect(h.model.message, isNot(Messages.noAd));
      h.dispose();
    });

    test('boost by ad stacks to 4 h then stops offering', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      for (var i = 0; i < 5; i++) {
        await h.c.boostWithAd();
      }
      expect(Engine.boostRemaining(h.game, h.now), const Duration(hours: 4));
      expect(h.ads.shown.length, 4);
      h.dispose();
    });

    test('a chased nightmare offers its bonus on a strip', () async {
      final g = readyGame(start).copyWith(
        stats: const Stats(playSeconds: 3600),
        nightmareLeft: 10,
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
      );
      final h = Harness(save: g);
      await h.start();
      h.c.tapNightmare();
      final offer = OfferRules.showing(h.game, null, h.now)!;
      expect(offer.kind, AdPlacement.nightmare);
      expect(h.model.lastNightmareReward, closeTo(30 * grown, 1e-9));
      expect(await h.c.takeOffer(offer), isTrue);
      expect(OfferRules.showing(h.game, null, h.now), isNull);
      expect(h.game.dreamlight, closeTo(630 * grown, 0.01));
      h.dispose();
    });

    test('no consent means no ad but the game goes on', () async {
      final h = Harness(
        save: readyGame(start),
        consent: FakeConsent(canRequestAds: false),
      );
      await h.start();
      await h.c.freeStarsWithAd();
      expect(h.model.message, Messages.adOnUs);
      expect(h.ads.shown, isEmpty);
      h.dispose();
    });
  });

  group('stations', () {
    test('hand cycles at the well and the Post pay through the town', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.c.tapWell();
      h.c.tapWell(); // a double tap starts one draw
      expect(h.game.stats.wellDraws, 1);
      h.c.tapLoom(0);
      h.play(const Duration(seconds: 3));
      expect(h.game.porch, greaterThan(0));
      h.c.tapPost();
      h.play(const Duration(seconds: 5));
      expect(h.game.dreamlight, greaterThan(0));
      expect(h.game.stats.deliveries, 1);
      expect(h.audio.played, contains(Sfx.tap));
      // 1.4: the well and the Post have their own working sounds.
      expect(h.audio.played, containsAll([Sfx.wellSplash, Sfx.postSend]));
      h.dispose();
    });

    test(
      'keepers, levels, skills and lessons through the controller',
      () async {
        final h = Harness(save: readyGame(start, dreamlight: 1e6));
        await h.start();
        final saves = h.saveService.saves;
        h.c.hireKeeper(StationId.well);
        expect(h.game.well.keeper, isTrue);
        expect(h.saveService.saves, greaterThan(saves), reason: 'saved');
        h.c.hireKeeper(StationId.well); // twice: refused, no second charge
        expect(h.analytics.named(StationEvents.keeperHire).length, 1);
        final level = h.game.well.level;
        h.c.upgradeStation(StationId.well);
        expect(h.game.well.level, level + 1);
        h.c.debugSetGame(
          h.game.copyWith(stats: h.game.stats.copyWith(playSeconds: 3600)),
        );
        await h.c.rush(StationId.well);
        expect(h.game.stats.skillsUsed, 1);
        await h.c.rush(StationId.well); // cooling down
        expect(h.game.stats.skillsUsed, 1);
        h.c.trainKeeper(StationId.well);
        expect(h.game.well.keeperLevel, 2);
        final lesson = Engine.lessonDue(h.game, h.clock.now());
        expect(lesson, isNotNull);
        h.c.markLessonSeen(lesson!.id);
        expect(h.game.seenLessons, contains(lesson.id));
        expect(h.analytics.named(StationEvents.lessonSeen).length, 1);
        h.c.markLessonSeen(lesson.id);
        expect(h.analytics.named(StationEvents.lessonSeen).length, 1);
        h.dispose();
      },
    );

    test('a map moment is tapped once', () async {
      final h = Harness(save: readyGame(start, dreamlight: 1e9));
      await h.start();
      final now = h.clock.now().millisecondsSinceEpoch;
      h.c.debugSetGame(
        h.game.copyWith(
          moments: MomentBoard(
            active: [
              MapMoment(
                seq: 1,
                kind: MomentKind.sleepwalker,
                untilMs: now + 20000,
                sinceMs: now,
              ),
            ],
            nextMs: now + 60000,
            seq: 1,
          ),
        ),
      );
      final before = h.game.dreamlight;
      h.c.tapMoment(1);
      h.c.tapMoment(1);
      expect(h.game.dreamlight, greaterThan(before));
      expect(h.game.stats.momentsCaught, 1);
      expect(h.analytics.named(StationEvents.momentTap).length, 1);
      h.dispose();
    });
  });

  group('purchases', () {
    test('Retry loads the store again, once for a double tap', () async {
      final store = _FlakyBilling();
      final h = Harness(save: readyGame(start), store: store);
      await h.start();
      expect(h.model.products, isEmpty, reason: 'the store was down');
      store.up = true;
      final first = h.c.reloadProducts();
      final second = h.c.reloadProducts();
      await Future.wait([first, second]);
      expect(store.loads, 1, reason: 'one load for the double tap');
      expect(h.model.products.length, 15);
      // A store that is still down leaves the shop as it was.
      store.up = false;
      await h.c.reloadProducts();
      expect(store.loads, 1);
      expect(h.model.products.length, 15);
      h.dispose();
    });

    test('purchased: granted, saved, acknowledged, logged', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      await h.c.buyProduct('gems_400');
      await h.pump();
      expect(h.game.stars, 400);
      expect(h.model.message, Messages.purchaseDone);
      expect(h.billing.completed.single.productId, 'gems_400');
      expect(decodeSave(h.saveService.text!).stars, 400);
      expect(h.analytics.named(Events.purchaseStart).length, 1);
      expect(h.analytics.named(Events.purchaseDone).length, 1);
      expect(h.analytics.userProperties['is_payer'], 'true');
      h.dispose();
    });

    test('pending then purchased grants once', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.billing.autoResult = PurchaseStatus.pending;
      await h.c.buyProduct('golden_loom');
      await h.pump();
      expect(h.model.pendingProducts, {'golden_loom'});
      expect(h.model.message, Messages.purchasePending);
      expect(h.game.goldenLoom, isFalse);
      h.billing.emit(
        const PurchaseEvent(
          productId: 'golden_loom',
          status: PurchaseStatus.purchased,
          token: 'upi-1',
        ),
      );
      await h.pump();
      expect(h.game.goldenLoom, isTrue);
      expect(h.model.pendingProducts, isEmpty);
      h.dispose();
    });

    test('a repeated token never grants twice but is acknowledged', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      const e = PurchaseEvent(
        productId: 'gems_140',
        status: PurchaseStatus.purchased,
        token: 'same',
      );
      h.billing.emit(e);
      await h.pump();
      h.billing.emit(e);
      await h.pump();
      expect(h.game.stars, 140);
      expect(h.billing.completed.length, 2);
      h.dispose();
    });

    test('cancelled and error end with a message, never silently', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.billing.autoResult = PurchaseStatus.cancelled;
      await h.c.buyProduct('remove_ads');
      await h.pump();
      expect(h.model.message, Messages.purchaseCancelled);
      expect(h.game.removeAds, isFalse);
      h.billing.autoResult = PurchaseStatus.error;
      await h.c.buyProduct('remove_ads');
      await h.pump();
      expect(h.model.message, Messages.purchaseFailed);
      expect(h.analytics.errors.single, isA<PurchaseFailure>());
      expect(h.analytics.named(Events.purchaseFailed).length, 2);
      h.dispose();
    });

    test('billing unavailable shows a message', () async {
      final h = Harness(save: readyGame(start), billingAvailable: false);
      await h.start();
      await h.c.buyProduct('remove_ads');
      expect(h.model.message, Messages.billingUnavailable);
      h.dispose();
    });

    test('restore re-grants owned one-time products', () async {
      final h = Harness(save: readyGame(start));
      h.billing.owned = {'remove_ads', 'golden_loom'};
      await h.start();
      expect(h.game.removeAds, isTrue, reason: 'restored on launch');
      expect(h.game.goldenLoom, isTrue);
      expect(h.model.message, Messages.restored, reason: 'player is told');
      await h.c.restorePurchases();
      expect(h.model.message, Messages.nothingToRestore);
      h.dispose();
    });

    test(
      'an unconsumed star pack restored on launch is granted once',
      () async {
        final h = Harness(save: readyGame(start));
        await h.start();
        final stars = h.game.stars;
        const e = PurchaseEvent(
          productId: 'gems_400',
          status: PurchaseStatus.restored,
          token: 'tok-pack',
        );
        h.billing.emit(e);
        await h.pump();
        h.billing.emit(e);
        await h.pump();
        expect(h.game.stars, stars + Balance.starPacks['gems_400']!);
        expect(h.game.grantedTokens, contains('tok-pack'));
        expect(h.billing.completed.length, 2, reason: 'consumed both times');
        h.dispose();
      },
    );

    test('a star pack from before 1.9, paid for after the update', () async {
      // A slow UPI payment: bought as stars_80 in 1.8, through in 1.9. Play
      // must not hear "delivered" without the player getting it.
      for (final status in [
        PurchaseStatus.purchased,
        PurchaseStatus.restored,
      ]) {
        final h = Harness(save: readyGame(start));
        await h.start();
        final stars = h.game.stars;
        h.billing.emit(
          PurchaseEvent(
            productId: 'stars_80',
            status: status,
            token: 'tok-old-pack',
            acknowledged: false,
          ),
        );
        await h.pump();
        expect(h.game.stars, stars + 80, reason: status.name);
        expect(h.billing.completed, hasLength(1));
        expect(Balance.consumableProducts, contains('stars_80'));
        h.dispose();
      }
    });

    test(
      'a starter pack paid while the app was closed is granted in full',
      () async {
        // A slow payment (e.g. UPI) finishes after the app was closed, or
        // the app died before granting: on the next launch restore reports
        // it, not yet acknowledged.
        final h = Harness(save: readyGame(start));
        await h.start();
        final stars = h.game.stars;
        const e = PurchaseEvent(
          productId: 'starter_pack',
          status: PurchaseStatus.restored,
          token: 'tok-unacked',
          acknowledged: false,
        );
        h.billing.emit(e);
        await h.pump();
        h.billing.emit(e);
        await h.pump();
        expect(h.game.starterPackBought, isTrue);
        expect(h.game.stars, stars + Balance.starterPackStars);
        expect(h.game.boostEndMs, greaterThan(start.millisecondsSinceEpoch));
        expect(h.game.grantedTokens, {'tok-unacked'});
        expect(h.billing.completed.length, 2, reason: 'acknowledged');
        expect(decodeSave(h.saveService.text!).starterPackBought, isTrue);
        h.dispose();
      },
    );

    test('an acknowledged starter pack restored after a reinstall gives no '
        'stars again', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      final stars = h.game.stars;
      h.billing.emit(
        const PurchaseEvent(
          productId: 'starter_pack',
          status: PurchaseStatus.restored,
          token: 'tok-old',
        ),
      );
      await h.pump();
      expect(h.game.starterPackBought, isTrue);
      expect(h.game.stars, stars);
      h.dispose();
    });

    test('a pending purchase found by restore is not granted', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.billing.emit(
        const PurchaseEvent(
          productId: 'remove_ads',
          status: PurchaseStatus.pending,
          token: 'tok-waiting',
          acknowledged: false,
        ),
      );
      await h.pump();
      expect(h.game.removeAds, isFalse);
      expect(h.model.pendingProducts, {'remove_ads'});
      expect(h.billing.completed, isEmpty);
      h.dispose();
    });

    test('kill mid-purchase, reopen: granted once', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.billing.autoResult = null; // app "dies" before Play answers
      await h.c.buyProduct('remove_ads');
      await h.c.onPause();
      final saved = decodeSave(h.saveService.text!);
      h.dispose();

      final h2 = Harness(save: saved);
      await h2.start();
      // On the next launch Play redelivers the unacknowledged purchase.
      const e = PurchaseEvent(
        productId: 'remove_ads',
        status: PurchaseStatus.purchased,
        token: 'tok-redelivered',
      );
      h2.billing.emit(e);
      await h2.pump();
      h2.billing.emit(e);
      await h2.pump();
      expect(h2.game.removeAds, isTrue);
      expect(h2.game.grantedTokens, {'tok-redelivered'});
      h2.dispose();
    });
  });

  group('invites', () {
    test('the install link code is applied automatically', () async {
      final inv = FakeInviteService(referrer: 'dream-7k2q');
      final h = Harness(invites: inv);
      await h.start();
      expect(h.game.invite.appliedCode, 'DREAM-7K2Q');
      expect(h.game.invite.codeConfirmed, isTrue);
      expect(inv.applied, 'DREAM-7K2Q');
      expect(h.analytics.named(Events.inviteCodeApplied).single.params, {
        'source': 'link',
      });
      h.dispose();
    });

    test('a typed code works, own and bad codes are refused', () async {
      final h = Harness();
      await h.start();
      await h.c.enterInviteCode('dream-me42');
      expect(h.model.message, Messages.codeOwn);
      await h.c.enterInviteCode('???');
      expect(h.model.message, Messages.codeInvalid);
      await h.c.enterInviteCode('DREAM-ZZZZ');
      expect(h.model.message, Messages.codeInvalid);
      expect(h.game.invite.appliedCode, isNull);
      await h.c.enterInviteCode(' 7k2q ');
      expect(h.model.message, Messages.codeOk);
      expect(h.game.invite.codeConfirmed, isTrue);
      h.dispose();
    });

    test('the typing window closes after 7 days', () async {
      final h = Harness();
      await h.start();
      h.clock.advance(const Duration(days: 8));
      await h.c.enterInviteCode('DREAM-7K2Q');
      expect(h.model.message, Messages.codeClosed);
      h.dispose();
    });

    test('offline: queued, then sent when back online', () async {
      final inv = FakeInviteService(online: false);
      final h = Harness(invites: inv);
      await h.start();
      expect(h.game.invite.myCode, isNull);
      await h.c.enterInviteCode('DREAM-7K2Q');
      expect(h.model.message, Messages.codeQueued);
      expect(h.game.invite.codeConfirmed, isFalse);
      inv.online = true;
      await h.c.syncInvites();
      expect(h.game.invite.codeConfirmed, isTrue);
      expect(h.game.invite.myCode, 'DREAM-ME42');
      h.dispose();
    });

    test('rewards appear at their Town Level, for both players', () async {
      final inv = FakeInviteService(referrer: 'DREAM-7K2Q');
      final g = Engine.skipTutorial(
        GameState.initial(start.millisecondsSinceEpoch),
        start,
      );
      final h = Harness(save: g, invites: inv, asIs: true);
      await h.start();
      final had = h.game.stars;
      h.c.debugSetGame(
        h.game.copyWith(
          growth: h.game.growth.copyWith(
            town: Balance.inviteTownLevel.toDouble(),
          ),
        ),
      );
      await h.c.syncInvites();
      await h.pump();
      expect(h.game.stars, had + Balance.inviteeStars);
      expect(inv.firstDawnReported, isTrue);
      expect(h.game.invite.firstDawnReported, isTrue);

      // A friend of this player qualifies: inviter side.
      inv.friendsQualified = 3;
      await h.c.syncInvites();
      expect(h.game.stars, had + Balance.inviteeStars + 300);
      expect(inv.claimedUpTo, 3);
      expect(h.analytics.named(Events.inviteQualified).length, 3);
      expect(h.analytics.named(Events.inviteRewardClaimed).length, 2);
      h.dispose();
    });

    test('first Dawn reported offline is retried later', () async {
      final inv = FakeInviteService(online: false);
      final g = readyGame(start).copyWith(dawnCount: 1);
      final h = Harness(save: g, invites: inv);
      await h.start();
      await h.c.syncInvites();
      expect(h.game.invite.firstDawnReported, isFalse);
      inv.online = true;
      await h.c.syncInvites();
      expect(inv.firstDawnReported, isTrue);
      expect(h.game.invite.firstDawnReported, isTrue);
      h.dispose();
    });

    test('a failed reward claim is sent again on the next sync', () async {
      final inv = FakeInviteService();
      final h = Harness(save: readyGame(start), invites: inv);
      await h.start();
      inv.friendsQualified = 1;
      await h.c.syncInvites();
      expect(h.game.invite.friendsRewarded, 1);
      expect(inv.claimedUpTo, 1);
      inv.claimedUpTo = 0; // the claim never reached the server
      final stars = h.game.stars;
      await h.c.syncInvites();
      expect(inv.claimedUpTo, 1);
      expect(h.game.stars, stars, reason: 'no second grant');
      h.dispose();
    });

    test('rewards the server already granted are not paid twice', () async {
      final inv = FakeInviteService()
        ..friendsQualified = 5
        ..claimedUpTo = 3;
      final h = Harness(save: readyGame(start), invites: inv);
      await h.start();
      await h.c.syncInvites();
      // Friends 4 and 5 pay 100 each, plus the 5-friend tier's 500.
      expect(h.game.stars, 100 + 100 + 500);
      expect(h.game.invite.friendsRewarded, 5);
      expect(inv.claimedUpTo, 5);
      h.dispose();
    });

    test('share opens the share sheet with code and link', () async {
      final h = Harness();
      await h.start();
      await h.c.shareInvite();
      expect(h.share.shared.single, contains('DREAM-ME42'));
      expect(h.share.shared.single, contains('referrer=DREAM-ME42'));
      expect(h.analytics.named(Events.inviteShared).length, 1);
      h.dispose();
    });

    test('a double tap on Share opens one share sheet, no error', () async {
      final share = _OneAtATimeShare();
      final analytics = FakeAnalytics();
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(share: share, analytics: analytics),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      await c.start();
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      final first = c.shareInvite();
      final second = c.shareInvite();
      await Future<void>.delayed(Duration.zero);
      share.close();
      await expectLater(Future.wait([first, second]), completes);
      expect(share.opened, 1);
      expect(analytics.errors, isEmpty);
      container.dispose();
    });

    test('a share sheet that fails is reported, not thrown', () async {
      final share = _OneAtATimeShare()..fail = true;
      final analytics = FakeAnalytics();
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(share: share, analytics: analytics),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      await c.start();
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      await expectLater(c.shareInvite(), completes);
      expect(analytics.errors, hasLength(1));
      container.dispose();
    });

    test('everything works offline', () async {
      final inv = FakeInviteService(online: false);
      final h = Harness(invites: inv);
      await h.start();
      h.c.tapWell();
      h.play(const Duration(seconds: 5));
      h.c.tapLoom(0);
      h.play(const Duration(seconds: 2));
      expect(h.game.stats.woven, greaterThan(0));
      await h.c.shareInvite();
      expect(h.share.shared, isEmpty);
      expect(h.model.message, contains('offline'));
      h.dispose();
    });
  });

  group('settings and save', () {
    test('settings persist and mute sounds', () async {
      final h = Harness(save: readyGame(start, dreamlight: 100));
      await h.start();
      h.c.updateSettings((s) => s.copyWith(sound: false, haptics: false));
      await h.pump();
      expect(h.audio.enabled, isFalse);
      h.c.buyLoom(0);
      expect(h.audio.played, isEmpty);
      expect(h.haptics.light_, 0);
      expect(decodeSave(h.saveService.text!).settings.sound, isFalse);
      h.dispose();
    });

    test('delete save starts over and restores purchases', () async {
      final h = Harness(save: readyGame(start, dreamlight: 1e9));
      h.billing.owned = {'golden_loom'};
      await h.start();
      await h.c.deleteSave();
      await h.pump();
      expect(h.game.dreamlight, 0);
      expect(h.game.tutorialStep, 0);
      expect(h.game.goldenLoom, isTrue);
      h.dispose();
    });

    test('an autosave during Delete save never writes the old town', () async {
      final clock = FakeClock(start);
      final save = _GatedSave(
        encodeSave(readyGame(start, dreamlight: 1e9).copyWith(stars: 500)),
      );
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(clock: clock, save: save),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      await c.start();
      final deleting = c.deleteSave();
      await Future<void>.delayed(Duration.zero);
      expect(save.deleting, isTrue);
      // The 30 s autosave fires while the files are being deleted.
      clock.advance(Balance.autosaveInterval);
      c.advance();
      await Future<void>.delayed(Duration.zero);
      save.finishDelete();
      await deleting;
      expect(
        save.writtenAfterDeleteStarted.where((g) => g.stars == 500),
        isEmpty,
        reason: 'the deleted town must not be written back',
      );
      expect(decodeSave(save.text!).stars, Balance.startGems);
      container.dispose();
    });

    test('an unreadable save is reported and the game still starts', () async {
      final h = Harness();
      h.saveService.text = '{bad json';
      await h.start();
      expect(h.model.loaded, isTrue);
      expect(h.analytics.errors, hasLength(1));
      h.dispose();
    });

    test('privacy options pass through to the consent tool', () async {
      final h = Harness(consent: FakeConsent(privacyOptionsRequired: true));
      await h.start();
      expect(h.c.privacyOptionsRequired, isTrue);
      await h.c.showPrivacyOptions();
      expect(h.consent.optionsShown, 1);
      h.dispose();
    });
  });

  group('review: lifecycle and money paths', () {
    test('autosave keeps running after the clock moves backwards', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.play(const Duration(seconds: 31));
      await h.pump();
      final saves = h.saveService.saves;
      h.clock.advance(const Duration(hours: -2));
      h.play(const Duration(seconds: 31));
      await h.pump();
      expect(h.saveService.saves, greaterThan(saves));
      h.dispose();
    });

    test('ads start once consent is given later in Privacy choices', () async {
      final consent = FakeConsent(canRequestAds: false);
      final h = Harness(save: readyGame(start), consent: consent);
      await h.start();
      expect(h.ads.initialised, isFalse);
      consent.canRequestAds = true; // the player changed their choice
      await h.c.showPrivacyOptions();
      expect(h.ads.initialised, isTrue);
      h.dispose();
    });

    test(
      'ads start on first use if the consent check failed at launch',
      () async {
        final consent = _ThrowingConsent();
        final h = Harness(save: readyGame(start), consent: consent);
        await h.start();
        await h.c.boostWithAd();
        expect(h.ads.initialised, isTrue);
        expect(h.ads.shown, [AdPlacement.boost]);
        h.dispose();
      },
    );

    test(
      'a star pack is not consumed when its grant could not be saved',
      () async {
        final save = _FailingSave(encodeSave(readyGame(start)));
        final billing = FakeBilling();
        final container = ProviderContainer(
          overrides: [
            servicesProvider.overrideWithValue(
              Services.fake(
                clock: FakeClock(start),
                save: save,
                billing: billing,
              ),
            ),
          ],
        );
        final c = container.read(gameProvider.notifier);
        await c.start();
        save.fail = true;
        billing.emit(
          const PurchaseEvent(
            productId: 'gems_400',
            status: PurchaseStatus.purchased,
            token: 'tok-1',
          ),
        );
        for (var i = 0; i < 5; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(
          billing.completed,
          isEmpty,
          reason: 'consumed but not on disk: a kill now loses the stars',
        );
        // Once a save works, the next restore completes it.
        save.fail = false;
        await c.saveNow();
        billing.emit(
          const PurchaseEvent(
            productId: 'gems_400',
            status: PurchaseStatus.restored,
            token: 'tok-1',
          ),
        );
        for (var i = 0; i < 5; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(billing.completed, hasLength(1));
        expect(container.read(gameProvider).game!.stars, 400);
        container.dispose();
      },
    );

    test('disposed while the save loads: no ticker, no errors', () async {
      final save = _SlowLoad(encodeSave(readyGame(start)));
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(clock: FakeClock(start), save: save, autoTick: true),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      final starting = c.start();
      container.dispose();
      save.finish();
      await starting;
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(c.tickerRunning, isFalse, reason: 'a timer leaked');
    });

    test('sent to the background while loading: the ticker stays off and '
        'the game is saved', () async {
      final save = _SlowLoad(encodeSave(readyGame(start)));
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(clock: FakeClock(start), save: save, autoTick: true),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      final starting = c.start();
      await c.onPause();
      save.finish();
      await starting;
      expect(c.tickerRunning, isFalse, reason: 'ticking in the background');
      final saves = save.saves;
      c.onResume();
      expect(c.tickerRunning, isTrue);
      expect(saves, greaterThan(0), reason: 'the pause save was skipped');
      container.dispose();
    });

    test(
      'Restore with nothing missing says so, even while the game ticks',
      () async {
        final h = Harness(save: readyGame(start));
        await h.start();
        h.billing.onRestore = () => h.play(const Duration(seconds: 1));
        await h.c.restorePurchases();
        expect(h.model.message, Messages.nothingToRestore);
        h.dispose();
      },
    );

    test('Share while the code is still being fetched waits for it', () async {
      final invites = _SlowCodeInvites();
      final h = Harness(save: readyGame(start), invites: invites);
      await h.start(); // the launch sync is now waiting for the code
      final sharing = h.c.shareInvite();
      invites.release();
      await sharing;
      expect(h.share.shared, hasLength(1));
      h.dispose();
    });

    test('a double tap on Buy starts one purchase', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.billing.autoResult = null;
      await Future.wait([
        h.c.buyProduct('remove_ads'),
        h.c.buyProduct('remove_ads'),
      ]);
      expect(h.billing.bought, ['remove_ads']);
      h.dispose();
    });

    test('Delete save follows the fresh game\'s sound setting', () async {
      final h = Harness(save: readyGame(start));
      await h.start();
      h.c.updateSettings((s) => s.copyWith(sound: false));
      expect(h.audio.enabled, isFalse);
      await h.c.deleteSave();
      expect(h.game.settings.sound, isTrue);
      expect(h.audio.enabled, isTrue);
      h.dispose();
    });

    test('a failing Delete save is reported, not thrown', () async {
      final save = _FailingSave(encodeSave(readyGame(start)))
        ..failDelete = true;
      final analytics = FakeAnalytics();
      final container = ProviderContainer(
        overrides: [
          servicesProvider.overrideWithValue(
            Services.fake(
              clock: FakeClock(start),
              save: save,
              analytics: analytics,
            ),
          ),
        ],
      );
      final c = container.read(gameProvider.notifier);
      await c.start();
      await c.deleteSave();
      expect(analytics.errors, isNotEmpty);
      expect(container.read(gameProvider).game!.tutorialStep, 0);
      container.dispose();
    });

    test('every analytics event fits Firebase\'s limits', () async {
      final g = readyGame(start)
          .copyWith(stars: 500, growth: const GrowthState(town: 40));
      final h = Harness(save: g);
      await h.start();
      h.c.tapLoom(0);
      h.c.buyLoom(0);
      h.c.buyLoom(1);
      h.c.hireHelper(0);
      h.c.buildPlot(Roster.byId['works']!);
      await h.c.boostWithAd();
      await h.c.freeStarsWithAd();
      h.c.claimChest();
      h.c.logJournal('missions');
      h.c.logInviteScreen();
      await h.c.shareInvite();
      h.billing.autoResult = PurchaseStatus.error;
      await h.c.buyProduct('gems_140');
      h.billing.emit(
        PurchaseEvent(
          productId: 'remove_ads',
          status: PurchaseStatus.error,
          message:
              'PlatformException(BillingResponse.serviceUnavailable, '
              'The service is currently unavailable. ${'x' * 200})',
        ),
      );
      h.billing.autoResult = PurchaseStatus.purchased;
      await h.c.buyProduct('gems_140');
      await h.pump();
      await h.c.moveTown(1);
      await h.pump();
      expect(h.analytics.events, isNotEmpty);
      final name = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,39}$');
      for (final e in h.analytics.events) {
        expect(e.name, matches(name), reason: '$e');
        expect(e.name.startsWith(RegExp('firebase_|google_|ga_')), isFalse);
        expect(e.params.length, lessThanOrEqualTo(25), reason: '$e');
        e.params.forEach((k, v) {
          expect(k, matches(name), reason: '$e');
          expect(v is String || v is num, isTrue, reason: '$e: $k');
          if (v is String) {
            expect(v.length, lessThanOrEqualTo(100), reason: '$e: $k');
          }
        });
      }
      h.analytics.userProperties.forEach((k, v) {
        expect(k.length, lessThanOrEqualTo(24), reason: k);
        expect(v.length, lessThanOrEqualTo(36), reason: k);
      });
      h.dispose();
    });

    test('away again during the x2 ad: the later absence also fills the '
        'rare-dream meter', () async {
      final saved = readyGame(start).copyWith(
        looms: [
          const LoomState(level: 1, hasHelper: true),
          for (var i = 1; i < 8; i++) const LoomState(),
        ],
        lastSeenMs: start
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      );
      final ads = SlowAds();
      final h = Harness(save: saved, ads: ads);
      await h.start();
      final meter = h.game.rareMeter;
      final collect = h.c.collectWelcomeBack(doubled: true);
      await h.c.onPause();
      h.clock.advance(const Duration(minutes: 30));
      h.c.onResume();
      ads.finish(AdOutcome.earned);
      await collect;
      // Both absences, 90 minutes with one helper.
      expect(
        h.game.rareMeter - meter,
        closeTo(5400 * Collections.offlineMeterFactor, 1e-6),
      );
      h.dispose();
    });

    test(
      'a pending purchase that comes back from Restore stops waiting',
      () async {
        final h = Harness(save: readyGame(start));
        await h.start();
        h.billing.autoResult = PurchaseStatus.pending;
        await h.c.buyProduct('golden_loom');
        await h.pump();
        expect(h.model.pendingProducts, {'golden_loom'});
        // Paid by UPI meanwhile; the player taps Restore.
        h.billing.emit(
          const PurchaseEvent(
            productId: 'golden_loom',
            status: PurchaseStatus.restored,
            token: 'upi-2',
            acknowledged: false,
          ),
        );
        await h.pump();
        expect(h.game.goldenLoom, isTrue);
        expect(h.model.pendingProducts, isEmpty);
        h.dispose();
      },
    );
  });
}

/// A save whose deleteAll waits until the test lets it finish, and which
/// records every game written once deleting has started.
class _GatedSave extends MemorySaveService {
  _GatedSave(super.text);

  bool deleting = false;
  final writtenAfterDeleteStarted = <GameState>[];
  final _gate = Completer<void>();

  void finishDelete() => _gate.complete();

  @override
  Future<void> save(GameState state) async {
    if (deleting) writtenAfterDeleteStarted.add(state);
    await super.save(state);
  }

  @override
  Future<void> deleteAll() async {
    deleting = true;
    await _gate.future;
    await super.deleteAll();
  }
}

/// Behaves like share_plus on Android: while a share sheet is open, a
/// second share call fails with a PlatformException.
class _OneAtATimeShare implements ShareService {
  int opened = 0;
  bool fail = false;
  Completer<bool>? _open;

  void close() => _open?.complete(true);

  @override
  Future<bool> sharePicture(Uint8List png, String text) => share(text);

  @override
  Future<bool> share(String text) {
    if (fail) {
      return Future.error(PlatformException(code: 'no-activity'));
    }
    if (_open != null && !_open!.isCompleted) {
      return Future.error(
        PlatformException(
          code: 'Share callback error',
          message: 'prior share-sheet did not call back',
        ),
      );
    }
    opened++;
    return (_open = Completer<bool>()).future;
  }
}

/// A save that can be told to fail.
class _FailingSave extends MemorySaveService {
  _FailingSave(super.text);

  bool fail = false;
  bool failDelete = false;

  @override
  Future<void> save(GameState state) async {
    if (fail) throw const FileSystemException('disk full');
    await super.save(state);
  }

  @override
  Future<void> deleteAll() async {
    if (failDelete) throw const FileSystemException('busy');
    await super.deleteAll();
  }
}

/// A save whose load waits until the test lets it finish.
class _SlowLoad extends MemorySaveService {
  _SlowLoad(super.text);

  final _gate = Completer<void>();

  void finish() => _gate.complete();

  @override
  Future<LoadResult> load() async {
    await _gate.future;
    return super.load();
  }
}

/// UMP when the consent check fails (e.g. no connection at launch).
class _ThrowingConsent extends FakeConsent {
  _ThrowingConsent() : super(canRequestAds: true);

  @override
  Future<void> gather() async => throw StateError('no connection');
}

/// Invites whose code takes as long as the test wants.
class _SlowCodeInvites extends FakeInviteService {
  final _gate = Completer<void>();

  void release() => _gate.complete();

  @override
  Future<String?> ensureCode() async {
    await _gate.future;
    return super.ensureCode();
  }
}

/// A store that answers only once [up] (and counts product loads).
class _FlakyBilling extends FakeBilling {
  _FlakyBilling() : super(isAvailable: true);

  bool up = false;
  int loads = 0;

  @override
  Future<bool> get available async => up;

  @override
  Future<List<ProductInfo>> loadProducts(Set<String> ids) async {
    loads++;
    await Future<void>.delayed(Duration.zero);
    return super.loadProducts(ids);
  }
}
