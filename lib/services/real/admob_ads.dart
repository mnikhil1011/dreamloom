import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as gma;

import '../../config/balance.dart';
import '../ads_service.dart';

/// Rewarded ad unit IDs, passed in at build time with --dart-define. The
/// defaults are Google's public test IDs, so a debug build can never show
/// live ads. See config/release.env.example.
abstract final class AdUnitIds {
  static const _test = 'ca-app-pub-3940256099942544/5224354917';

  static const welcomeBack = String.fromEnvironment(
    'AD_UNIT_WELCOME_BACK',
    defaultValue: _test,
  );
  static const boost = String.fromEnvironment(
    'AD_UNIT_BOOST',
    defaultValue: _test,
  );
  static const freeStars = String.fromEnvironment(
    'AD_UNIT_FREE_STARS',
    defaultValue: _test,
  );
  static const nightmare = String.fromEnvironment(
    'AD_UNIT_NIGHTMARE',
    defaultValue: _test,
  );

  static const buildCut = String.fromEnvironment(
    'AD_UNIT_BUILD_CUT',
    defaultValue: _test,
  );
  static const dailyChest = String.fromEnvironment(
    'AD_UNIT_DAILY_CHEST',
    defaultValue: _test,
  );
  static const minigamePlay = String.fromEnvironment(
    'AD_UNIT_MINIGAME_PLAY',
    defaultValue: _test,
  );
  static const islandSpeed = String.fromEnvironment(
    'AD_UNIT_ISLAND_SPEED',
    defaultValue: _test,
  );
  static const islandHarvest = String.fromEnvironment(
    'AD_UNIT_ISLAND_HARVEST',
    defaultValue: _test,
  );
  static const dreamVisitor = String.fromEnvironment(
    'AD_UNIT_DREAM_VISITOR',
    defaultValue: _test,
  );

  static const nightShower = String.fromEnvironment(
    'AD_UNIT_NIGHT_SHOWER',
    defaultValue: _test,
  );
  static const nightTreat = String.fromEnvironment(
    'AD_UNIT_NIGHT_TREAT',
    defaultValue: _test,
  );

  static const festivalHaste = String.fromEnvironment(
    'AD_UNIT_FESTIVAL_HASTE',
    defaultValue: _test,
  );

  static const lightGift = String.fromEnvironment(
    'AD_UNIT_LIGHT_GIFT',
    defaultValue: _test,
  );
  static const cardGift = String.fromEnvironment(
    'AD_UNIT_CARD_GIFT',
    defaultValue: _test,
  );

  static const fillGap = String.fromEnvironment(
    'AD_UNIT_FILL_GAP',
    defaultValue: _test,
  );
  static const passPoints = String.fromEnvironment(
    'AD_UNIT_PASS_POINTS',
    defaultValue: _test,
  );

  static const rush = String.fromEnvironment(
    'AD_UNIT_RUSH',
    defaultValue: _test,
  );

  /// Debug and profile builds always use the test unit, whatever was
  /// passed in, so live ads only ever appear in release builds.
  static String forPlacement(AdPlacement p, {bool release = kReleaseMode}) =>
      release ? _configured(p) : _test;

  static String _configured(AdPlacement p) => switch (p) {
    AdPlacement.welcomeBack => welcomeBack,
    AdPlacement.boost => boost,
    AdPlacement.freeStars => freeStars,
    AdPlacement.nightmare => nightmare,
    AdPlacement.buildCut => buildCut,
    AdPlacement.dailyChest => dailyChest,
    AdPlacement.minigamePlay => minigamePlay,
    AdPlacement.islandSpeed => islandSpeed,
    AdPlacement.islandHarvest => islandHarvest,
    AdPlacement.dreamVisitor => dreamVisitor,
    AdPlacement.rush => rush,
    AdPlacement.nightShower => nightShower,
    AdPlacement.nightTreat => nightTreat,
    AdPlacement.festivalHaste => festivalHaste,
    AdPlacement.lightGift => lightGift,
    AdPlacement.cardGift => cardGift,
    AdPlacement.fillGap => fillGap,
    AdPlacement.passPoints => passPoints,
  };

  static bool get usingTestIds =>
      AdPlacement.values.every((p) => _configured(p) == _test);
}

/// AdMob rewarded ads. One ad is kept loaded per placement and the next
/// is loaded as soon as one is shown. The reward is granted only from the
/// earned-reward callback, never on close.
class AdMobAds implements AdsService {
  final Map<AdPlacement, gma.RewardedAd> _ready = {};
  final Map<AdPlacement, DateTime> _loadedAt = {};
  final Map<AdPlacement, Completer<void>> _loading = {};
  final Map<AdPlacement, int> _failures = {};
  bool _started = false;

  /// On some devices the earned-reward callback lands just after the
  /// dismissed callback; wait this long before calling it a dismissal.
  static const lateRewardGrace = Duration(milliseconds: 500);

  /// Retry delay after [failures] failed loads in a row: 30 s, doubling,
  /// at most 10 minutes (AdMob asks apps not to retry in a tight loop).
  /// AdMob ads expire an hour after loading; one kept longer is thrown
  /// away and a new one loaded, so a player back from a long break isn't
  /// shown an ad that can't play or pay.
  static const maxAge = Duration(minutes: 55);

  static bool isFresh(DateTime loadedAt, DateTime now) {
    final age = now.difference(loadedAt);
    return !age.isNegative && age < maxAge;
  }

  static Duration retryDelay(int failures) {
    final seconds = 30 * (1 << (failures - 1).clamp(0, 5));
    return Duration(seconds: seconds > 600 ? 600 : seconds);
  }

  @override
  Future<void> init() async {
    if (_started) return;
    _started = true;
    await gma.MobileAds.instance.initialize();
    // The two everyone meets first; the others load when their button or
    // strip appears, so a start never opens ten videos at once.
    _load(AdPlacement.welcomeBack);
    _load(AdPlacement.boost);
  }

  @override
  void warm(AdPlacement placement) {
    if (_started && !_ready.containsKey(placement)) unawaited(_load(placement));
  }

  @override
  bool get isReady => _ready.isNotEmpty;

  Future<void> _load(AdPlacement p) {
    final existing = _loading[p];
    if (existing != null) return existing.future;
    final done = Completer<void>();
    _loading[p] = done;
    gma.RewardedAd.load(
      adUnitId: AdUnitIds.forPlacement(p),
      request: const gma.AdRequest(),
      rewardedAdLoadCallback: gma.RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _ready[p] = ad;
          _loadedAt[p] = DateTime.now();
          _failures.remove(p);
          _loading.remove(p);
          done.complete();
        },
        onAdFailedToLoad: (error) {
          _loading.remove(p);
          done.complete();
          final failures = (_failures[p] ?? 0) + 1;
          _failures[p] = failures;
          // Retry later with backoff; the game never blocks on this.
          Timer(retryDelay(failures), () {
            if (!_ready.containsKey(p)) _load(p);
          });
        },
      ),
    );
    return done.future;
  }

  @override
  Future<AdOutcome> showRewarded(
    AdPlacement placement, {
    Duration timeout = Balance.adReadyTimeout,
  }) async {
    if (!_started) return AdOutcome.unavailable;
    final loadedAt = _loadedAt[placement];
    if (_ready.containsKey(placement) &&
        (loadedAt == null || !isFresh(loadedAt, DateTime.now()))) {
      _ready.remove(placement)?.dispose();
    }
    if (!_ready.containsKey(placement)) {
      await _load(placement).timeout(timeout, onTimeout: () {});
    }
    final ad = _ready.remove(placement);
    if (ad == null) return AdOutcome.unavailable;
    final result = Completer<AdOutcome>();
    var earned = false;
    ad.fullScreenContentCallback = gma.FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _load(placement);
        if (earned) {
          if (!result.isCompleted) result.complete(AdOutcome.earned);
          return;
        }
        Timer(lateRewardGrace, () {
          if (!result.isCompleted) {
            result.complete(earned ? AdOutcome.earned : AdOutcome.dismissed);
          }
        });
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!result.isCompleted) result.complete(AdOutcome.unavailable);
        _load(placement);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return result.future;
  }
}
