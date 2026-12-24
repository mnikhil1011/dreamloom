import 'dart:async';

import '../config/balance.dart';

enum AdOutcome {
  /// The earned-reward callback fired: grant the reward.
  earned,

  /// The ad showed but was closed before the reward was earned.
  dismissed,

  /// No ad could be loaded in time (offline, no fill, consent missing).
  unavailable,
}

/// Rewarded ads. Rewards are granted only on [AdOutcome.earned], which the
/// real implementation returns only from the earned-reward callback.
abstract interface class AdsService {
  /// Starts the SDK (after consent) and preloads a rewarded ad.
  Future<void> init();

  bool get isReady;

  /// Loads an ad for [placement] ahead of time: its offer just appeared.
  void warm(AdPlacement placement);

  /// Shows a rewarded ad, waiting up to [timeout] for one to load.
  Future<AdOutcome> showRewarded(
    AdPlacement placement, {
    Duration timeout = Balance.adReadyTimeout,
  });
}

/// Scriptable fake for tests and for running without an ads SDK.
class FakeAds implements AdsService {
  FakeAds({this.outcome = AdOutcome.earned});

  AdOutcome outcome;
  final shown = <AdPlacement>[];
  bool initialised = false;

  @override
  Future<void> init() async => initialised = true;

  final warmed = <AdPlacement>[];

  @override
  void warm(AdPlacement placement) => warmed.add(placement);

  @override
  bool get isReady => outcome != AdOutcome.unavailable;

  @override
  Future<AdOutcome> showRewarded(
    AdPlacement placement, {
    Duration timeout = Balance.adReadyTimeout,
  }) async {
    if (outcome != AdOutcome.unavailable) shown.add(placement);
    return outcome;
  }
}
