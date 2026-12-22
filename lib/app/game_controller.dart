import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/balance.dart';
import '../game/engine/economy.dart';
import '../game/engine/engine.dart';
import '../game/model/game_state.dart';
import '../services/ads_service.dart';
import '../services/analytics_service.dart';
import '../services/audio_service.dart';
import '../services/billing_service.dart';
import '../services/invite_service.dart';
import '../services/cloud_save.dart';
import '../services/save_service.dart';
import '../services/services.dart';

/// Short, player-facing messages.
abstract final class Messages {
  static const noAd = 'No ad available right now, try again soon';
  static const purchaseDone = 'Thank you! Your purchase is ready.';
  static const purchasePending =
      'Waiting for payment. We’ll add it as soon as it completes.';
  static const purchaseCancelled = 'Purchase cancelled.';
  static const purchaseFailed = 'The purchase didn’t go through.';
  static const billingUnavailable =
      'Purchases aren’t available right now. Please try again later.';
  static const restored = 'Purchases restored.';
  static const nothingToRestore = 'Restore checked: nothing missing.';
  static const saveFailed = 'Couldn’t save just now; we’ll try again.';
  static const codeOk =
      'Code accepted! Reach your first Dawn to unlock your gift.';
  static const codeQueued =
      'You’re offline. We’ll send your code when you’re back online.';
  static const codeInvalid = 'That code doesn’t look right.';
  static const codeOwn = 'That’s your own code. Share it with a friend!';
  static const codeAlready = 'You’ve already used an invite code.';
  static const codeClosed =
      'Invite codes can only be entered in your first 7 days.';
}

/// Everything the UI shows: the saved game plus this session's UI state.
class AppModel {
  const AppModel({
    this.game,
    this.welcomeBack,
    this.showChest = false,
    this.buyMode = BuyMode.x1,
    this.message,
    this.messageId = 0,
    this.products = const {},
    this.pendingProducts = const {},
    this.nightmareAdOffer = false,
    this.tab = 0,
    this.lastNightmareReward = 0,
  });

  /// Null while the save is loading.
  final GameState? game;

  /// Set when the Welcome back pop-up should show.
  final OfflineReport? welcomeBack;
  final bool showChest;
  final BuyMode buyMode;
  final String? message;

  /// Changes with every new message so the same text can show twice.
  final int messageId;
  final Map<String, ProductInfo> products;

  /// Purchases waiting for payment (e.g. UPI).
  final Set<String> pendingProducts;
  final bool nightmareAdOffer;
  final int tab;
  final double lastNightmareReward;

  bool get loaded => game != null;

  AppModel copyWith({
    GameState? game,
    OfflineReport? welcomeBack,
    bool clearWelcomeBack = false,
    bool? showChest,
    BuyMode? buyMode,
    String? message,
    int? messageId,
    Map<String, ProductInfo>? products,
    Set<String>? pendingProducts,
    bool? nightmareAdOffer,
    int? tab,
    double? lastNightmareReward,
  }) => AppModel(
    game: game ?? this.game,
    welcomeBack: clearWelcomeBack ? null : welcomeBack ?? this.welcomeBack,
    showChest: showChest ?? this.showChest,
    buyMode: buyMode ?? this.buyMode,
    message: message ?? this.message,
    messageId: messageId ?? this.messageId,
    products: products ?? this.products,
    pendingProducts: pendingProducts ?? this.pendingProducts,
    nightmareAdOffer: nightmareAdOffer ?? this.nightmareAdOffer,
    tab: tab ?? this.tab,
    lastNightmareReward: lastNightmareReward ?? this.lastNightmareReward,
  );
}

/// Overridden in main.dart and in tests.
final servicesProvider = Provider<Services>(
  (ref) => throw UnimplementedError('servicesProvider must be overridden'),
);

final gameProvider = NotifierProvider<GameController, AppModel>(
  GameController.new,
);

class GameController extends Notifier<AppModel> {
  late Services _s;
  Timer? _ticker;
  StreamSubscription<PurchaseEvent>? _purchases;
  DateTime? _lastTick;
  DateTime? _lastSave;
  bool _started = false;
  bool _syncingInvites = false;

  /// A rewarded ad is loading or on screen. Further ad requests (a double
  /// tap, or a second button while the first ad loads) are ignored, so the
  /// player never sits through an ad that can't pay out.
  bool _adInFlight = false;

  /// The share sheet is open.
  bool _sharing = false;

  /// Counts Welcome back pop-ups. An absence added to an open pop-up keeps
  /// the number, so Collect can tell "grown while the ad played" from
  /// "already collected".
  int _welcomeBackSerial = 0;

  @override
  AppModel build() {
    _s = ref.watch(servicesProvider);
    ref.onDispose(_dispose);
    return const AppModel();
  }

  GameState get game => state.game!;
  DateTime get _now => _s.clock.now();

  /// The injected clock's time; widgets use this rather than
  /// DateTime.now() so tests can control time.
  DateTime get now => _now;

  void _set(GameState g) => state = state.copyWith(game: g);

  void _say(String text) =>
      state = state.copyWith(message: text, messageId: state.messageId + 1);

  // ------------------------------------------------------------ lifecycle

  /// Loads the save, credits time away, starts services and the ticker.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final now = _now;
    LoadResult result;
    try {
      result = await _s.save.load();
    } catch (e) {
      result = LoadResult(null, SaveSource.none, errors: [e]);
    }
    for (final e in result.errors) {
      unawaited(_s.analytics.recordError(e, null, reason: 'save_load'));
    }
    var g = result.state ?? GameState.initial(now.millisecondsSinceEpoch);
    g = Engine.rollAdDay(g, now);
    state = state.copyWith(game: g);
    _s.audio.enabled = g.settings.sound;
    _returnFromAway(now);
    _lastTick = now;
    _lastSave = now;
    state = state.copyWith(showChest: _chestReady());
    if (result.state == null) await _save();

    _purchases = _s.billing.events.listen(_onPurchase);
    unawaited(_startServices());
    _startTicker();
  }

  void _startTicker() {
    if (!_s.autoTick || _ticker != null) return;
    _ticker = Timer.periodic(
      Duration(milliseconds: 1000 ~/ Balance.ticksPerSecond),
      (_) => advance(),
    );
  }

  /// Stopped in the background: saves battery, and time away is credited
  /// (with the offline cap) when the app comes back.
  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// Whether the 10 Hz game ticker is running (tests).
  @visibleForTesting
  bool get tickerRunning => _ticker != null;

  Future<void> _startServices() async {
    try {
      await _s.consent.gather();
      if (_s.consent.canRequestAds) await _s.ads.init();
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'ads_init'));
    }
    try {
      if (await _s.billing.available) {
        final products = await _s.billing.loadProducts(Engine.allProducts);
        state = state.copyWith(products: {for (final p in products) p.id: p});
        await _s.billing.restore();
      }
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'billing_init'));
    }
    await syncInvites(firstLaunch: true);
  }

  void _dispose() {
    _stopTicker();
    _purchases?.cancel();
  }

  /// Called by the ticker (10 Hz) or by tests. Long gaps (the app was
  /// suspended without a pause event) are credited as offline time.
  void advance() {
    if (!state.loaded) return;
    final now = _now;
    final last = _lastTick ?? now;
    _lastTick = now;
    final dt = now.difference(last).inMicroseconds / 1e6;
    if (dt > Engine.maxTickSeconds) {
      _returnFromAway(now);
    } else {
      final before = game;
      final after = Engine.tick(before, dt, now, _s.random);
      _set(after);
      if (after.tutorialStep != before.tutorialStep) _logTutorial(after);
      if (_manualSpinFinished(before, after)) {
        // The payoff of a tap: a soft chime, no buzz.
        unawaited(_s.audio.play(Sfx.collect));
      }
    }
    final lastSave = _lastSave ?? now;
    if (now.difference(lastSave) >= Balance.autosaveInterval) {
      unawaited(_save());
    }
  }

  static bool _manualSpinFinished(GameState before, GameState after) {
    for (var i = 0; i < after.looms.length; i++) {
      final a = after.looms[i];
      if (!a.hasHelper && before.looms[i].running && !a.running) return true;
    }
    return false;
  }

  /// App went to the background: save right away.
  Future<void> onPause() async {
    if (!state.loaded) return;
    _stopTicker();
    _set(Engine.touch(game, _now));
    await _save();
    // Keep the cloud copy fresh when the player leaves.
    final save = _s.save;
    if (save is CloudBackedSaveService) unawaited(save.flush());
  }

  /// App came back: credit the time away.
  void onResume() {
    if (!state.loaded) return;
    final now = _now;
    _returnFromAway(now);
    _lastTick = now;
    _startTicker();
    if (_chestReady()) state = state.copyWith(showChest: true);
    unawaited(syncInvites());
  }

  void _returnFromAway(DateTime now) {
    final report = Engine.computeOffline(game, now);
    if (report.worthShowing) {
      // Credited when the player taps Collect or Collect x2. A report
      // still waiting to be collected is added to, never replaced.
      final open = state.welcomeBack;
      if (open == null) _welcomeBackSerial++;
      _set(game.copyWith(lastSeenMs: now.millisecondsSinceEpoch));
      state = state.copyWith(
        welcomeBack: open == null ? report : open.plus(report),
      );
    } else {
      _set(Engine.applyOffline(game, report, now));
    }
  }

  /// What goes to disk: the game, plus an uncollected Welcome back at x1.
  /// The pop-up's earnings live only in memory and last-seen has already
  /// moved on, so without this a player who leaves (or whose app is
  /// killed) before tapping Collect would lose them for good.
  GameState get _gameToSave {
    final report = state.welcomeBack;
    // Same as tapping Collect: dreamlight, commission progress and the
    // rare-dream meter.
    return report == null ? game : Engine.collectOffline(game, report);
  }

  Future<void> _save() async {
    if (!state.loaded) return;
    _lastSave = _now;
    try {
      await _s.save.save(_gameToSave);
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'save_write'));
    }
  }

  /// Replaces the game state directly. Tests only.
  @visibleForTesting
  void debugSetGame(GameState g) => _set(g);

  /// Saves now (used after purchases and tests).
  Future<void> saveNow() => _save();

  // ------------------------------------------------------------------- UI

  void setTab(int tab) => state = state.copyWith(tab: tab);

  void setBuyMode(BuyMode mode) => state = state.copyWith(buyMode: mode);

  void clearMessage() => state = state.copyWith(message: '');

  bool _chestReady() =>
      state.loaded &&
      game.tutorialStep >= GameState.tutorialDone &&
      Engine.chestStatus(game, _now).available;

  void _feedback(Sfx sfx, {bool strong = false}) {
    unawaited(_s.audio.play(sfx));
    if (game.settings.haptics) {
      unawaited(strong ? _s.haptics.medium() : _s.haptics.light());
    }
  }

  void _logTutorial(GameState g) {
    unawaited(
      _s.analytics.logEvent(Events.tutorialStep, {
        'step': g.tutorialStep,
        'skipped': 0,
      }),
    );
    if (g.tutorialStep >= GameState.tutorialDone) unawaited(_save());
  }

  /// Applies an engine action and logs the tutorial if it moved.
  bool _apply(GameState Function(GameState) action) {
    final before = game;
    final after = action(before);
    if (identical(after, before)) return false;
    _set(after);
    if (after.tutorialStep != before.tutorialStep) _logTutorial(after);
    return true;
  }

  // ---------------------------------------------------------------- looms

  void tapLoom(int i) {
    if (_apply((g) => Engine.tapLoom(g, i, _now))) _feedback(Sfx.tap);
  }

  /// Buys levels with the current buy mode, or [mode] if given (the
  /// Unlock button always buys one).
  void buyLoom(int i, {BuyMode? mode}) {
    final before = game.looms[i].level;
    final milestoneBefore = Economy.previousMilestone(before);
    final m = mode ?? state.buyMode;
    if (!_apply((g) => Engine.buyLevels(g, i, m, _now))) return;
    final after = game.looms[i].level;
    final hitMilestone = Economy.previousMilestone(after) != milestoneBefore;
    _feedback(hitMilestone ? Sfx.milestone : Sfx.buy, strong: hitMilestone);
    unawaited(
      _s.analytics.logEvent(Events.loomBuy, {
        'loom_id': Balance.looms[i].id,
        'new_level': after,
        'amount': after - before,
      }),
    );
  }

  void hireHelper(int i) {
    if (!_apply((g) => Engine.hireHelper(g, i, _now))) return;
    _feedback(Sfx.helper, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.helperHire, {
        'loom_id': Balance.looms[i].id,
      }),
    );
  }

  void buyLoomUpgrade(int i) {
    final n = game.looms[i].upgrades + 1;
    if (!_apply((g) => Engine.buyLoomUpgrade(g, i, _now))) return;
    _feedback(Sfx.buy);
    unawaited(
      _s.analytics.logEvent(Events.upgradeBuy, {
        'upgrade_id': '${Balance.looms[i].id}_$n',
      }),
    );
  }

  void buyGlobalUpgrade() {
    final n = game.globalUpgrades + 1;
    if (!_apply(Engine.buyGlobalUpgrade)) return;
    _feedback(Sfx.milestone, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.upgradeBuy, {'upgrade_id': 'global_$n'}),
    );
  }

  void buyOfflineCapUpgrade() {
    final n = game.offlineCapLevel + 1;
    if (!_apply(Engine.buyOfflineCapUpgrade)) return;
    _feedback(Sfx.buy);
    unawaited(
      _s.analytics.logEvent(Events.upgradeBuy, {'upgrade_id': 'offline_$n'}),
    );
  }

  void skipTutorial() {
    if (!_apply((g) => Engine.skipTutorial(g, _now))) return;
    unawaited(
      _s.analytics.logEvent(Events.tutorialStep, {
        'step': game.tutorialStep,
        'skipped': 1,
      }),
    );
    unawaited(_save());
  }

  void markHint(String hint) => _apply((g) => Engine.markHint(g, hint));

  // ----------------------------------------------------------------- dawn

  Future<void> dawn() async {
    final before = game;
    final gain = Economy.dawnGain(before);
    final now = _now;
    if (!_apply((g) => Engine.dawn(g, now))) return;
    _feedback(Sfx.dawn, strong: true);
    final minutes = (now.millisecondsSinceEpoch - before.lastDawnMs) / 60000;
    unawaited(
      _s.analytics.logEvent(Events.dawn, {
        'moonstones_gained': gain,
        'dawn_count': game.dawnCount,
        'minutes_since_last': minutes.round(),
      }),
    );
    unawaited(_s.analytics.setUserProperty('dawn_count', '${game.dawnCount}'));
    _apply((g) => Engine.grantInviteeGift(g, now));
    await _save();
    unawaited(syncInvites());
  }

  // ------------------------------------------------------------------ ads

  /// Shows a rewarded ad unless remove_ads is owned. Returns true only
  /// when the reward should be granted.
  Future<bool> _rewardedAd(AdPlacement placement) async {
    if (game.removeAds) return true;
    if (_adInFlight) return false;
    _adInFlight = true;
    try {
      return await _showRewardedAd(placement);
    } finally {
      _adInFlight = false;
    }
  }

  Future<bool> _showRewardedAd(AdPlacement placement) async {
    final p = {'placement': placement.name};
    unawaited(_s.analytics.logEvent(Events.adOfferShown, p));
    AdOutcome outcome;
    try {
      outcome = _s.consent.canRequestAds
          ? await _s.ads.showRewarded(placement)
          : AdOutcome.unavailable;
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'ad_show'));
      outcome = AdOutcome.unavailable;
    }
    switch (outcome) {
      case AdOutcome.earned:
        unawaited(_s.analytics.logEvent(Events.adRewardEarned, p));
        return true;
      case AdOutcome.unavailable:
        unawaited(_s.analytics.logEvent(Events.adFailed, p));
        _say(Messages.noAd);
        return false;
      case AdOutcome.dismissed:
        return false;
    }
  }

  /// Collect (x1) or Collect x2 (rewarded ad) on the Welcome back screen.
  /// If the ad isn't available the player still collects x1.
  Future<void> collectWelcomeBack({required bool doubled}) async {
    final report = state.welcomeBack;
    if (report == null || _adInFlight) return;
    final serial = _welcomeBackSerial;
    var multiplier = 1.0;
    if (doubled && await _rewardedAd(AdPlacement.welcomeBack)) {
      multiplier = Balance.offlineDoubleMultiplier;
    }
    final current = state.welcomeBack;
    if (current == null || serial != _welcomeBackSerial) return; // collected
    // If the player was away again while the ad played, that time was
    // added to this pop-up: it is paid too, at x1.
    final later = math.max(0.0, current.earned - report.earned);
    _set(
      Engine.addEarnings(
        Engine.collectOffline(game, report, multiplier: multiplier),
        later,
      ),
    );
    state = state.copyWith(clearWelcomeBack: true);
    _feedback(Sfx.buy);
    unawaited(
      _s.analytics.logEvent(Events.offlineCollect, {
        'hours_away': (report.awaySeconds / 3600).floor(),
        'doubled': multiplier > 1 ? 1 : 0,
      }),
    );
    unawaited(_save());
  }

  Future<void> boostWithAd() async {
    if (!Engine.canAddBoost(game, _now)) return;
    if (await _rewardedAd(AdPlacement.boost)) {
      _set(Engine.addBoost(game, _now, Balance.boostHours));
      _feedback(Sfx.purchase);
    }
  }

  void boostWithStars() {
    if (_apply((g) => Engine.buyBoostWithStars(g, _now))) {
      _feedback(Sfx.purchase);
    }
  }

  void timeWarp({required bool long}) {
    final ok = _apply(
      (g) => Engine.timeWarp(
        g,
        _now,
        hours: long ? Balance.timeWarpLongHours : Balance.timeWarpShortHours,
        stars: long ? Balance.timeWarpLongStars : Balance.timeWarpShortStars,
      ),
    );
    if (ok) _feedback(Sfx.purchase, strong: true);
  }

  Future<void> freeStarsWithAd() async {
    if (Engine.freeStarAdsLeft(game, _now) <= 0) return;
    if (await _rewardedAd(AdPlacement.freeStars)) {
      _apply((g) => Engine.grantFreeStars(g, _now));
      _feedback(Sfx.purchase);
    }
  }

  void tapNightmare() {
    final r = Engine.tapNightmare(game, _now);
    if (identical(r.state, game)) return;
    // One update, so listeners see the reward and the new count together.
    state = state.copyWith(
      game: r.state,
      nightmareAdOffer: r.offerAd,
      lastNightmareReward: r.reward,
    );
    _feedback(Sfx.tap, strong: true);
  }

  Future<void> watchNightmareAd() async {
    state = state.copyWith(nightmareAdOffer: false);
    if (await _rewardedAd(AdPlacement.nightmare)) {
      _apply((g) => Engine.grantNightmareAd(g, _now));
      _feedback(Sfx.purchase);
    }
  }

  void dismissNightmareAd() => state = state.copyWith(nightmareAdOffer: false);

  // ------------------------------------------------------- chest and goals

  void claimChest() {
    final day = Engine.chestStatus(game, _now).day;
    if (_apply((g) => Engine.claimChest(g, _now))) {
      _feedback(Sfx.purchase);
      unawaited(
        _s.analytics.logEvent(Events.dailyChestClaim, {'streak_day': day}),
      );
      unawaited(_save());
    }
    state = state.copyWith(showChest: false);
  }

  void dismissChest() => state = state.copyWith(showChest: false);

  void claimAchievement(String id) {
    if (_apply((g) => Engine.claimAchievement(g, id))) {
      _feedback(Sfx.purchase);
    }
  }

  // ------------------------------------------------------------ purchases

  Future<void> buyProduct(String id) async {
    unawaited(_s.analytics.logEvent(Events.purchaseStart, {'product_id': id}));
    bool started;
    try {
      started =
          await _s.billing.available &&
          await _s.billing.buy(
            id,
            consumable: Balance.consumableProducts.contains(id),
          );
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'purchase_start'));
      started = false;
    }
    if (!started) {
      _say(Messages.billingUnavailable);
      unawaited(
        _s.analytics.logEvent(Events.purchaseFailed, {
          'product_id': id,
          'reason': 'unavailable',
        }),
      );
    }
  }

  Future<void> restorePurchases() async {
    try {
      final before = game;
      await _s.billing.restore();
      // Restored events arrive on the stream; give them a moment.
      await Future<void>.delayed(Duration.zero);
      _say(
        identical(before, game) ? Messages.nothingToRestore : Messages.restored,
      );
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'restore'));
      _say(Messages.billingUnavailable);
    }
  }

  Future<void> _onPurchase(PurchaseEvent e) async {
    if (!state.loaded) return;
    final pending = {...state.pendingProducts}..remove(e.productId);
    switch (e.status) {
      case PurchaseStatus.purchased:
        final before = game;
        _set(Engine.grantPurchase(before, e.productId, e.token, _now));
        state = state.copyWith(pendingProducts: pending);
        if (!identical(before, game)) {
          await _save();
          _feedback(Sfx.purchase, strong: true);
          _say(Messages.purchaseDone);
          unawaited(
            _s.analytics.logEvent(Events.purchaseDone, {
              'product_id': e.productId,
            }),
          );
          _updatePayerProperties();
        }
        // Acknowledge or consume straight away, even for a repeat token,
        // so Play never refunds a purchase the player received.
        await _complete(e);
      case PurchaseStatus.restored
          when Balance.consumableProducts.contains(e.productId) ||
              !e.acknowledged:
        // An unconsumed consumable (e.g. the app died before consuming
        // it), or a one-time product Play hasn't acknowledged yet (paid
        // while the app was closed), comes back from restore: it was never
        // granted, so grant it in full once by token, then complete it.
        final before = game;
        _set(Engine.grantPurchase(before, e.productId, e.token, _now));
        if (!identical(before, game)) {
          await _save();
          _say(Messages.purchaseDone);
        }
        await _complete(e);
      case PurchaseStatus.restored:
        final before = game;
        _set(Engine.restoreOwned(before, [e.productId]));
        if (!identical(before, game)) {
          await _save();
          _say(Messages.restored);
          _updatePayerProperties();
        }
        await _complete(e);
      case PurchaseStatus.pending:
        state = state.copyWith(
          pendingProducts: {...state.pendingProducts, e.productId},
        );
        _say(Messages.purchasePending);
      case PurchaseStatus.cancelled:
        state = state.copyWith(pendingProducts: pending);
        _say(Messages.purchaseCancelled);
        unawaited(
          _s.analytics.logEvent(Events.purchaseFailed, {
            'product_id': e.productId,
            'reason': 'cancelled',
          }),
        );
      case PurchaseStatus.error:
        state = state.copyWith(pendingProducts: pending);
        _say(Messages.purchaseFailed);
        unawaited(
          _s.analytics.logEvent(Events.purchaseFailed, {
            'product_id': e.productId,
            'reason': e.message ?? 'error',
          }),
        );
        unawaited(
          _s.analytics.recordError(
            PurchaseFailure(e.productId, e.message),
            null,
            reason: 'purchase',
          ),
        );
    }
  }

  Future<void> _complete(PurchaseEvent e) async {
    try {
      await _s.billing.complete(e);
    } catch (err, st) {
      unawaited(_s.analytics.recordError(err, st, reason: 'purchase_ack'));
    }
  }

  void _updatePayerProperties() {
    unawaited(_s.analytics.setUserProperty('is_payer', 'true'));
    unawaited(
      _s.analytics.setUserProperty('has_remove_ads', '${game.removeAds}'),
    );
  }

  // -------------------------------------------------------------- invites

  /// Applies queued invite actions and pulls friend progress. Safe to call
  /// any time; does nothing while offline and retries on the next call.
  Future<void> syncInvites({bool firstLaunch = false}) async {
    if (!state.loaded || _syncingInvites) return;
    _syncingInvites = true;
    try {
      final inv = _s.invites;
      if (game.invite.myCode == null) {
        final code = await inv.ensureCode();
        if (code != null) {
          _set(game.copyWith(invite: game.invite.copyWith(myCode: code)));
        }
      }
      if (firstLaunch &&
          game.invite.appliedCode == null &&
          Engine.canEnterInviteCode(game, _now)) {
        final ref = await inv.installReferrerCode();
        final code = ref == null ? null : normaliseInviteCode(ref);
        if (code != null && code != game.invite.myCode) {
          _set(game.copyWith(invite: game.invite.copyWith(appliedCode: code)));
          unawaited(
            _s.analytics.logEvent(Events.inviteCodeApplied, {'source': 'link'}),
          );
        }
      }
      final pending = game.invite.appliedCode;
      if (pending != null && !game.invite.codeConfirmed) {
        final r = await inv.applyCode(pending, InviteSource.link);
        _handleApplyResult(r, quiet: true);
      }
      if (game.dawnCount >= 1 && !game.invite.firstDawnReported) {
        await inv.reportFirstDawn();
        _set(
          game.copyWith(invite: game.invite.copyWith(firstDawnReported: true)),
        );
      }
      final status = await inv.status();
      if (status != null) {
        final serverClaimed = math.min(
          status.claimedOnServer,
          Balance.inviteMaxFriends,
        );
        if (serverClaimed > game.invite.friendsRewarded) {
          // Rewards were granted before (e.g. the save came from an older
          // backup): keep the ladder perks but don't pay stars twice.
          _set(
            game.copyWith(
              invite: game.invite.copyWith(friendsRewarded: serverClaimed),
            ),
          );
        }
        final before = game.invite.friendsRewarded;
        _set(Engine.applyInviteProgress(game, status.friendsQualified, _now));
        final after = game.invite.friendsRewarded;
        if (after > before) {
          for (var n = before + 1; n <= after; n++) {
            unawaited(_s.analytics.logEvent(Events.inviteQualified));
            final tier = Balance.inviteLadder.where((t) => t.friends == n);
            if (tier.isNotEmpty) {
              unawaited(
                _s.analytics.logEvent(Events.inviteRewardClaimed, {'tier': n}),
              );
            }
          }
          await _save();
        }
        // Tell the server what was granted; retried on later syncs if this
        // call fails, because the server count stays behind.
        if (game.invite.friendsRewarded > status.claimedOnServer) {
          await inv.claimRewards(game.invite.friendsRewarded);
        }
      }
    } on OfflineException {
      // Queued; retried on the next sync.
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'invites'));
    } finally {
      _syncingInvites = false;
    }
  }

  void _handleApplyResult(ApplyCodeResult r, {bool quiet = false}) {
    final inv = game.invite;
    switch (r) {
      case ApplyCodeResult.ok:
        _set(game.copyWith(invite: inv.copyWith(codeConfirmed: true)));
        if (!quiet) _say(Messages.codeOk);
      case ApplyCodeResult.queued:
        if (!quiet) _say(Messages.codeQueued);
      case ApplyCodeResult.invalid:
      case ApplyCodeResult.ownCode:
      case ApplyCodeResult.alreadyApplied:
      case ApplyCodeResult.windowClosed:
        _set(game.copyWith(invite: inv.copyWith(clearAppliedCode: true)));
        if (!quiet) {
          _say(switch (r) {
            ApplyCodeResult.ownCode => Messages.codeOwn,
            ApplyCodeResult.alreadyApplied => Messages.codeAlready,
            ApplyCodeResult.windowClosed => Messages.codeClosed,
            _ => Messages.codeInvalid,
          });
        }
    }
  }

  /// A code typed in Settings (first 7 days only).
  Future<void> enterInviteCode(String text) async {
    if (!Engine.canEnterInviteCode(game, _now)) {
      _say(Messages.codeClosed);
      return;
    }
    final code = normaliseInviteCode(text);
    if (code == null) {
      _say(Messages.codeInvalid);
      return;
    }
    if (code == game.invite.myCode) {
      _say(Messages.codeOwn);
      return;
    }
    _set(game.copyWith(invite: game.invite.copyWith(appliedCode: code)));
    unawaited(
      _s.analytics.logEvent(Events.inviteCodeApplied, {'source': 'typed'}),
    );
    ApplyCodeResult r;
    try {
      r = await _s.invites.applyCode(code, InviteSource.typed);
    } catch (_) {
      r = ApplyCodeResult.queued;
    }
    _handleApplyResult(r);
    await _save();
  }

  String inviteMessage() {
    final code = game.invite.myCode ?? '';
    final url = '${_s.storeUrl}&referrer=$code';
    return 'I’m spinning dreams for a sleeping town in Dreamloom. Join with '
        'my code $code and we both get a gift when you reach your first '
        'Dawn: $url';
  }

  Future<void> shareInvite() async {
    if (game.invite.myCode == null) {
      await syncInvites();
      if (game.invite.myCode == null) {
        _say(
          'You’re offline. Your invite code will appear when you’re back online.',
        );
        return;
      }
    }
    // One share sheet at a time: on Android a second call while the sheet
    // is open throws ("prior share-sheet did not call back").
    if (_sharing) return;
    _sharing = true;
    try {
      final ok = await _s.share.share(inviteMessage());
      if (ok) unawaited(_s.analytics.logEvent(Events.inviteShared));
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'share'));
    } finally {
      _sharing = false;
    }
  }

  void logInviteScreen() =>
      unawaited(_s.analytics.logEvent(Events.inviteScreenOpen));

  // ------------------------------------------------------------- settings

  void updateSettings(Settings Function(Settings) change) {
    final next = change(game.settings);
    _set(game.copyWith(settings: next));
    _s.audio.enabled = next.sound;
    unawaited(_save());
  }

  bool get privacyOptionsRequired => _s.consent.privacyOptionsRequired;

  Future<void> showPrivacyOptions() => _s.consent.showPrivacyOptions();

  /// Deletes the save and starts a brand-new game. Purchases come back
  /// through restore.
  Future<void> deleteSave() async {
    // Switch to the new game first: an autosave that runs while the files
    // are being deleted must not write the old town back.
    final fresh = GameState.initial(_now.millisecondsSinceEpoch);
    state = AppModel(game: fresh, products: state.products);
    await _s.save.deleteAll();
    await _save();
    try {
      await _s.billing.restore();
    } catch (_) {}
  }
}

class PurchaseFailure implements Exception {
  PurchaseFailure(this.productId, this.message);

  final String productId;
  final String? message;

  @override
  String toString() => 'Purchase of $productId failed: ${message ?? 'error'}';
}
