import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/venues.dart';
import '../config/balance.dart';
import '../config/collections.dart';
import '../config/minigames.dart';
import '../config/content.dart';
import '../game/engine/launch.dart';
import '../config/night_pass.dart';
import '../config/events.dart';
import '../config/moon_tree.dart';
import '../config/sleepsea.dart';
import '../config/folk.dart';
import '../config/trade.dart';
import '../config/dunes.dart';
import '../config/stargarden.dart';
import '../config/social.dart';
import '../config/stations.dart';
import '../config/test_tools.dart';
import '../config/towns.dart';
import '../config/growth.dart';
import '../config/homecoming.dart';
import '../config/islands.dart';
import '../config/week.dart';
import '../config/dream_market.dart';
import '../config/landmarks.dart';
import '../config/roster.dart';
import '../game/engine/dive.dart';
import '../game/engine/economy.dart';
import '../game/engine/garden_goals.dart';
import '../game/engine/sea_goals.dart';
import '../game/engine/offers.dart';
import '../game/engine/sea_haul.dart';
import '../game/engine/sleepsea.dart';
import '../game/engine/folk.dart';
import '../game/engine/saga.dart';
import '../game/engine/trade.dart';
import '../game/engine/dune_goals.dart';
import '../game/engine/dunes.dart';
import '../game/engine/stargarden.dart';
import '../game/model/dunes_state.dart';
import '../game/engine/islands.dart';
import '../game/engine/engine.dart';
import '../game/engine/nudges.dart';
import '../services/home_widget_service.dart';
import '../game/model/game_state.dart';
import '../game/model/offers_state.dart';
import '../services/ads_service.dart';
import '../services/analytics_service.dart';
import '../services/audio_service.dart';
import '../services/billing_service.dart';
import '../services/invite_service.dart';
import '../services/music_service.dart';
import '../services/cloud_save.dart';
import '../services/save_service.dart';
import '../services/services.dart';
import '../core/i18n.dart';

/// Short, player-facing messages.
abstract final class Messages {
  static const nudgesBlocked =
      'Android is blocking them. Turn on notifications for Dreamloom in your phone’s settings, then try again';
  static const noAd = 'No ad right now, try later';
  static const adOnUs = 'No video right now. This one is on us!';
  static const enoughAds = 'That’s plenty of ads for now. Go play!';
  static const enoughAdsToday =
      'You watched all of today’s ads. More tomorrow!';
  static const giftHour = 'A present from Luma: 2x dreamlight for 1 hour!';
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
  static const codeOk = 'Code accepted! Grow your town and your gift opens.';
  static const codeQueued =
      'You’re offline. We’ll send your code when you’re back online.';
  static const codeInvalid = 'That code doesn’t look right.';
  static const codeOwn = 'That’s your own code. Share it with a friend!';
  static const codeAlready = 'You’ve already used an invite code.';
  static const codeClosed =
      'Invite codes can only be entered in your first 7 days.';
}

/// Analytics events of the content systems (the service's own list lives
/// in lib/services and is left alone).
abstract final class ContentEvents {
  static const skillBuy = 'skill_buy';
  static const cardLevelUp = 'card_level_up';
  static const missionClaim = 'mission_claim';
  static const commissionClaim = 'commission_claim';
  static const lucidTap = 'lucid_tap';
  static const highTide = 'high_tide_collect';
  static const achievementClaim = 'achievement_claim';
  static const eventGoal = 'event_goal';
  static const journalOpen = 'journal_open';
}

/// Analytics events of the town's stations, districts, map moments and
/// lessons.
abstract final class SeaEvents {
  static const dive = 'sea_dive';
  static const upgrade = 'sea_upgrade';
}

abstract final class GardenEvents {
  static const cross = 'garden_cross';
  static const upgrade = 'garden_upgrade';
  static const constellation = 'garden_constellation';
}

abstract final class DuneEvents {
  static const caravan = 'dunes_caravan';
  static const oasis = 'dunes_oasis';
  static const upgrade = 'dunes_upgrade';
  static const flip = 'dunes_flip';
  static const sandman = 'dunes_sandman';
}

abstract final class StationEvents {
  static const stationLevel = 'station_level';
  static const keeperHire = 'keeper_hire';
  static const keeperTrain = 'keeper_train';
  static const keeperSkill = 'keeper_skill';
  static const carrierBuy = 'carrier_buy';
  static const machineBuy = 'machine_buy';
  static const lanternLight = 'lantern_light';
  static const marketFeature = 'market_feature';
  static const researchStart = 'research_start';
  static const researchRush = 'research_rush';
  static const momentTap = 'moment_tap';
  static const lessonSeen = 'lesson_seen';
  static const unlock = 'town_unlock';
  static const minigameBuild = 'minigame_build';
  static const minigameStart = 'minigame_start';
  static const minigameFinish = 'minigame_finish';
  static const companionHatch = 'companion_hatch';
  static const companionActive = 'companion_active';
  static const companionFeed = 'companion_feed';
}

enum RevealKind { card, dream, duplicate, goal }

/// Helper cards just won: [count] of [rarity] for the helper of loom [id].
class GotCard {
  const GotCard(this.id, this.rarity, this.count, {this.fresh = false});

  final String id;
  final Rarity rarity;
  final int count;

  /// The first card of this helper.
  final bool fresh;
}

/// A small pop-up that celebrates something the player just got: a helper
/// card, a rare dream, a festival goal.
class Reveal {
  const Reveal(
    this.kind,
    this.title,
    this.detail, {
    required this.serial,
    this.rarity,
    this.color,
    this.icon,
  });

  final RevealKind kind;
  final String title;
  final String detail;

  /// Unique per reveal, so the same text can show twice.
  final int serial;
  final Rarity? rarity;
  final int? color;
  final String? icon;
}

/// Everything the UI shows: the saved game plus this session's UI state.
class AppModel {
  const AppModel({
    this.game,
    this.welcomeBack,
    this.showChest = false,
    this.askNudges = false,
    this.diaryPage = -1,
    this.buyMode = BuyMode.x1,
    this.message,
    this.messageId = 0,
    this.messageAnswers = false,
    this.products = const {},
    this.storeDown = false,
    this.pendingProducts = const {},
    this.tab = 0,
    this.lastNightmareReward = 0,
    this.reveals = const [],
    this.eventPreview = false,
    this.followed = 0,
  });

  /// Null while the save is loading.
  final GameState? game;

  /// Set when the Welcome back pop-up should show.
  final OfflineReport? welcomeBack;
  final bool showChest;

  /// The card that offers notifications is due.
  final bool askNudges;

  /// The Dream Diary's new page to show, counted from 0; -1 = none.
  final int diaryPage;
  final BuyMode buyMode;
  final String? message;

  /// Changes with every new message so the same text can show twice.
  final int messageId;

  /// [message] answers something the player just did, so it shows on top of
  /// an open page and not behind it.
  final bool messageAnswers;
  final Map<String, ProductInfo> products;

  /// Google Play gave no prices when it was last asked.
  final bool storeDown;

  /// Purchases waiting for payment (e.g. UPI).
  final Set<String> pendingProducts;
  final int tab;
  final double lastNightmareReward;

  /// Pop-ups waiting to show, oldest first.
  final List<Reveal> reveals;

  /// Debug builds only: the event screen runs inside the next event's
  /// dates so it can be tried before the event starts.
  final bool eventPreview;

  /// Changes with every notification followed: what lies over the place it
  /// spoke of makes room.
  final int followed;

  bool get loaded => game != null;

  AppModel copyWith({
    GameState? game,
    OfflineReport? welcomeBack,
    bool clearWelcomeBack = false,
    bool? showChest,
    bool? askNudges,
    int? diaryPage,
    BuyMode? buyMode,
    String? message,
    int? messageId,
    bool? messageAnswers,
    Map<String, ProductInfo>? products,
    bool? storeDown,
    Set<String>? pendingProducts,
    int? tab,
    double? lastNightmareReward,
    List<Reveal>? reveals,
    bool? eventPreview,
    int? followed,
  }) => AppModel(
    game: game ?? this.game,
    welcomeBack: clearWelcomeBack ? null : welcomeBack ?? this.welcomeBack,
    showChest: showChest ?? this.showChest,
    askNudges: askNudges ?? this.askNudges,
    diaryPage: diaryPage ?? this.diaryPage,
    buyMode: buyMode ?? this.buyMode,
    message: message ?? this.message,
    messageId: messageId ?? this.messageId,
    messageAnswers: messageAnswers ?? this.messageAnswers,
    products: products ?? this.products,
    storeDown: storeDown ?? this.storeDown,
    pendingProducts: pendingProducts ?? this.pendingProducts,
    tab: tab ?? this.tab,
    lastNightmareReward: lastNightmareReward ?? this.lastNightmareReward,
    reveals: reveals ?? this.reveals,
    eventPreview: eventPreview ?? this.eventPreview,
    followed: followed ?? this.followed,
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

  /// The invite sync that is running, if any.
  Future<void>? _inviteSync;

  /// The provider was disposed: async work still running must not touch
  /// the state (Riverpod throws) or start timers.
  bool _disposed = false;

  /// The app is in the background (a pause came, no resume since). Also
  /// tracked before the save has loaded, so a pause during start-up isn't
  /// lost.
  bool _inBackground = false;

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

  /// The absences in the open Welcome back, oldest first. Collect pays the
  /// ones added while its ad played on their own, so each keeps its own
  /// commission deadlines and rare-dream meter.
  final List<OfflineReport> _welcomeBackParts = [];

  @override
  AppModel build() {
    _s = ref.watch(servicesProvider);
    ref.onDispose(_dispose);
    return const AppModel();
  }

  GameState get game => state.game!;
  int _skipped = 0;

  DateTime get _now {
    final now = _s.clock.now();
    // A tester's skipped days (never in the store build).
    return TestTools.enabled && _skipped > 0
        ? now.add(Duration(days: _skipped))
        : now;
  }

  /// The injected clock's time; widgets use this rather than
  /// DateTime.now() so tests can control time.
  DateTime get now => _now;

  void _set(GameState g) {
    final before = state.game?.growth.level;
    state = state.copyWith(game: g);
    if (before != null && g.growth.level > before) _grew(before);
  }

  /// The town reached a new level.
  void _grew(int before) {
    final now = _now;
    final g = game;
    unawaited(_s.audio.play(Sfx.milestone));
    thump();
    final gifted = Engine.grantInviteeGift(
      ReviewRules.happy(
        g.copyWith(growth: g.growth.copyWith(town: before.toDouble())),
        g,
        now,
      ),
      now,
    );
    state = state.copyWith(game: gifted);
    unawaited(
      _s.analytics.logEvent(Events.townLevel, {'level': g.growth.level}),
    );
    unawaited(_s.analytics.setUserProperty('town_level', '${g.growth.level}'));
    unawaited(_save());
    if (before < Balance.inviteTownLevel) unawaited(syncInvites());
  }

  void _say(String text, {bool answers = false}) => state = state.copyWith(
    message: text,
    messageId: state.messageId + 1,
    messageAnswers: answers,
  );

  /// A line for the player from another controller (the social side).
  void say(String text) {
    if (!_disposed && state.loaded) _say(text, answers: true);
  }

  /// A change the social side asks for, saved at once.
  Future<void> social(
    GameState Function(GameState) change, {
    bool reward = false,
  }) async {
    if (_disposed || !state.loaded) return;
    final next = change(game);
    if (identical(next, game)) return;
    _set(next);
    if (reward) _feedback(Sfx.claim, strong: true);
    await _save();
  }

  // ------------------------------------------------------------ lifecycle

  /// Loads the save, credits time away, starts services and the ticker.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    var now = _now;
    LoadResult result;
    try {
      result = await _s.save.load();
    } catch (e) {
      result = LoadResult(null, SaveSource.none, errors: [e]);
    }
    if (_disposed) return;
    for (final e in result.errors) {
      unawaited(_s.analytics.recordError(e, null, reason: 'save_load'));
    }
    var g = result.state ?? GameState.initial(now.millisecondsSinceEpoch);
    state = state.copyWith(game: g);
    // Read again: a tester's skipped days come with the save.
    _skipped = g.testSkipDays;
    now = _now;
    g = Engine.rollAdDay(g, now);
    state = state.copyWith(game: g);
    _applyAudio(g.settings);
    _returnFromAway(now);
    _refreshMissionsQuietly(now);
    _lastTick = now;
    _lastSave = now;
    state = state.copyWith(showChest: _chestPops());
    // Sent to the background while loading: that pause found nothing to
    // save, so save now, and leave the ticker off until the app returns.
    if (result.state == null || _inBackground) await _save();
    if (_disposed) return;

    _clearNudges();
    unawaited(_followNudge());
    _purchases = _s.billing.events.listen(_onPurchase);
    unawaited(_startMusic());
    unawaited(_startServices());
    if (!_inBackground) {
      _stayStart = _now;
      _startTicker();
    }
  }

  /// The lullaby layers the town has earned: one, plus the Loomworks,
  /// the Market and Stargazing Hill.
  static int musicLayers(GameState g) => musicLayersFor(
    loomworks: UnlockRules.isOpen(g, 'works'),
    market: UnlockRules.isOpen(g, 'market'),
    hill: UnlockRules.isOpen(g, 'library'),
  );

  /// Water under the lullaby in Harbour City. The islands bring their own.
  static bool _harbour(GameState g) =>
      g.islands.place == null && g.townDef.twist == TownTwist.tides;

  Future<void> _startMusic() async {
    try {
      await _s.music.start(
        layers: musicLayers(game),
        harbour: _harbour(game),
        place: game.islands.place?.name,
      );
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'music_start'));
    }
  }

  void _startTicker() {
    if (_disposed || !_s.autoTick || _ticker != null) return;
    _ticker = Timer.periodic(
      const Duration(milliseconds: 1000 ~/ Balance.ticksPerSecond),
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
    } catch (e, st) {
      // Consent from an earlier launch may still allow ads.
      unawaited(_s.analytics.recordError(e, st, reason: 'consent'));
    }
    if (_disposed) return;
    // A new player's first moments belong to the town: the ads SDK opens a
    // browser and loads four videos, just while the pictures load.
    if (game.tutorialStep < GameState.tutorialDone) {
      _adsWait = adsWaitTicks;
    } else {
      await _initAds();
    }
    try {
      if (await _s.billing.available) {
        final products = await _s.billing.loadProducts(Engine.allProducts);
        if (_disposed) return;
        _priced(products);
        await _s.billing.restore();
      } else {
        _priced(const []);
      }
    } catch (e, st) {
      _priced(const []);
      unawaited(_s.analytics.recordError(e, st, reason: 'billing_init'));
    }
    await syncInvites(firstLaunch: true);
  }

  bool _adsStarted = false;

  /// Ticks (10 a second) of play before a new player's ads start.
  static const int adsWaitTicks = 200;
  int _adsWait = 0;

  /// Starts the ads SDK as soon as consent allows it: at launch, after the
  /// player changes their Privacy choices, or at the first ad if the
  /// consent check failed at launch. Safe to call again.
  Future<void> _initAds() async {
    if (_adsStarted || !_s.consent.canRequestAds) return;
    try {
      await _s.ads.init();
      _adsStarted = true;
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'ads_init'));
    }
  }

  void _dispose() {
    _disposed = true;
    _stopTicker();
    _purchases?.cancel();
  }

  /// Called by the ticker (10 Hz) or by tests. Long gaps (the app was
  /// suspended without a pause event) are credited as offline time.
  void advance() {
    if (_disposed || !state.loaded) return;
    if (_adsWait > 0 && --_adsWait == 0) unawaited(_initAds());
    final now = _now;
    final last = _lastTick ?? now;
    _lastTick = now;
    final dt = now.difference(last).inMicroseconds / 1e6;
    if (dt > Engine.maxTickSeconds) {
      _returnFromAway(now);
    } else {
      final before = game;
      GameState after;
      if (state.eventPreview) {
        // The preview's event runs on its own clock only; the real clock
        // would settle it as long over (or not yet begun).
        final ev = before.event;
        after = Engine.tick(
          before.copyWith(clearEvent: true),
          dt,
          now,
          _s.random,
        ).copyWith(event: ev, clearEvent: ev == null);
        after = EventRules.tick(after, dt, eventNow);
      } else {
        after = Engine.tick(before, dt, now, _s.random);
      }
      _set(after);
      if (after.tutorialStep != before.tutorialStep) {
        _logTutorial(after, before.tutorialStep);
      }
      _tickFunnel(after, now);
      _revealTick(before, after);
      if (SeaRules.open(after)) _sayRank(SeaRules.rank(SeaRules.of(before)));
      if (!identical(after.unlocked, before.unlocked)) {
        // Something new opened in town: log it and keep it.
        for (final id in after.unlocked.difference(before.unlocked)) {
          _logStation(StationEvents.unlock, {
            'unlock_id': id,
            'minutes': (now.millisecondsSinceEpoch - after.installMs) ~/ 60000,
          });
        }
        // A new district may bring a new lullaby layer.
        _s.music.setLayers(musicLayers(after));
        unawaited(_save());
      }
      if (after.commissionSeq > before.commissionSeq &&
          UnlockRules.isOpen(after, 'board')) {
        unawaited(_s.audio.play(Sfx.knock));
      }
      if (_manualSpinFinished(before, after)) {
        // The payoff of a tap: a soft chime, no buzz.
        unawaited(_s.audio.play(Sfx.collect));
      }
    }
    // A clock moved backwards counts as due: otherwise autosave would stop
    // until the clock caught up with the last save.
    final sinceSave = now.difference(_lastSave ?? now);
    if (sinceSave.isNegative || sinceSave >= Balance.autosaveInterval) {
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
    _inBackground = true;
    if (_disposed || !state.loaded) return;
    _stopTicker();
    _logStay();
    _set(Engine.touch(game, _now));
    final ends = Social.on ? game.social.leagueEnds : 0;
    final plan = Nudges.plan(
      _gameToSave,
      _now,
      leagueEnds: ends > 0 ? DateTime.fromMillisecondsSinceEpoch(ends) : null,
    );
    _set(game.copyWith(nudgeTimes: Nudges.remember(game, _now, plan)));
    final skip = Duration(days: game.testSkipDays);
    unawaited(
      _s.nudges.schedule([
        // Android's clock knows nothing of a tester's skipped days.
        for (final n in plan)
          skip == Duration.zero
              ? n
              : Nudge(
                  n.kind,
                  n.at.subtract(skip),
                  n.title,
                  n.body,
                  until: n.until?.subtract(skip),
                  place: n.place,
                ),
      ]),
    );
    _showJar(away: true);
    await _save();
    // Keep the cloud copy fresh when the player leaves.
    final save = _s.save;
    if (save is CloudBackedSaveService) unawaited(save.flush());
  }

  /// App came back: credit the time away.
  void onResume() {
    _inBackground = false;
    if (_disposed || !state.loaded) return;
    final now = _now;
    _stayStart ??= now;
    _clearNudges();
    _returnFromAway(now);
    unawaited(_followNudge());
    _refreshMissionsQuietly(now);
    _lastTick = now;
    _startTicker();
    if (_chestPops()) state = state.copyWith(showChest: true);
    unawaited(syncInvites());
  }

  /// Testers only: jumps [days] ahead, as if the phone had been put away
  /// that long. Everything that waits for a day or an hour moves on.
  Future<void> skipDays(int days) async {
    if (!TestTools.enabled || !state.loaded || days <= 0) return;
    _set(Engine.touch(game, _now));
    _set(
      game.copyWith(
        testSkipDays: math.min(TestTools.maxSkipDays, game.testSkipDays + days),
      ),
    );
    _skipped = game.testSkipDays;
    onResume();
    await _save();
  }

  /// Testers only: [n] more Town Levels, and light to use them.
  Future<void> skipLevels(int n) async {
    if (!TestTools.enabled || !state.loaded) return;
    final g = GrowthRules.addLevels(game, n.toDouble());
    _set(Engine.addEarnings(g, TownLevels.price(g.growth.level) * 3));
    await _save();
  }

  /// Testers only: the next layer of the Sleepsea in reach.
  Future<void> boostSea() async {
    if (!TestTools.enabled || !state.loaded) return;
    _set(SeaRules.testBoost(game));
    await _save();
  }

  /// Testers only: the next greenhouse in reach, everything ripe.
  Future<void> boostGarden() async {
    if (!TestTools.enabled || !state.loaded) return;
    _set(GardenRules.testBoost(game, _now));
    await _save();
  }

  /// Testers only: the next oasis in reach, every caravan home.
  Future<void> boostDunes() async {
    if (!TestTools.enabled || !state.loaded) return;
    _set(DunesRules.testBoost(game, _now));
    await _save();
  }

  /// Back in the game: drop what was planned, keep what was shown.
  void _clearNudges() {
    _set(game.copyWith(nudgeTimes: Nudges.remember(game, _now)));
    unawaited(_s.nudges.schedule(const []));
    _showJar(away: false);
  }

  /// Whether this phone can show notifications (Settings shows the
  /// switches only then).
  bool get nudgesSupported => _s.nudges.supported;

  /// The answer to "Want a nudge when your keepers' storage is full?".
  /// Android's own prompt shows only after a yes.
  Future<void> answerNudges({required bool yes}) async {
    state = state.copyWith(askNudges: false);
    updateSettings((s) => s.copyWith(notifyAsked: true));
    unawaited(_s.analytics.logEvent(Events.nudgesAnswer, {'yes': yes ? 1 : 0}));
    if (!yes) return;
    await setNudges(
      (s) => s.copyWith(
        notifyStorage: true,
        notifyTries: true,
        notifyEvents: true,
        notifyTown: true,
        notifyIslands: true,
        notifyChest: true,
      ),
    );
  }

  /// A tap on a notification leads to the place it spoke of.
  Future<void> _followNudge() async {
    final place = await _s.nudges.opened();
    if (place == null || _disposed || !state.loaded) return;
    unawaited(_s.analytics.logEvent('nudge_open', {'place': place}));
    final id = IslandId.values.asNameMap()[place];
    if (id == null && place != Nudge.town) return;
    // First visits have their own ride.
    if (id != null && !game.islands.visited.contains(id)) return;
    if (id != game.islands.place) travel(id);
    setTab(0);
    state = state.copyWith(followed: state.followed + 1);
  }

  /// Changes the notification switches. Turning one on asks Android first;
  /// if it says no, nothing is switched on and a message says why.
  Future<void> setNudges(Settings Function(Settings) change) async {
    final next = change(game.settings);
    final had = game.settings;
    final turnsOn =
        (next.notifyStorage && !had.notifyStorage) ||
        (next.notifyTries && !had.notifyTries) ||
        (next.notifyEvents && !had.notifyEvents) ||
        (next.notifyTown && !had.notifyTown) ||
        (next.notifyIslands && !had.notifyIslands) ||
        (next.notifyChest && !had.notifyChest) ||
        (next.notifyFriends && !had.notifyFriends);
    if (turnsOn && !await _s.nudges.requestPermission()) {
      if (!_disposed) _say(Messages.nudgesBlocked, answers: true);
      return;
    }
    if (_disposed) return;
    updateSettings((s) => change(s).copyWith(notifyAsked: true));
  }

  void _returnFromAway(DateTime now) {
    final away = Duration(
      milliseconds: now.millisecondsSinceEpoch - game.lastSeenMs,
    );
    _set(HomecomingRules.back(OfferRules.sitDown(game, away), away, now));
    final report = Engine.computeOffline(game, now);
    if (report.worthShowing) {
      // Credited when the player taps Collect or Collect x2. A report
      // still waiting to be collected is added to, never replaced.
      final open = state.welcomeBack;
      if (open == null) {
        _welcomeBackSerial++;
        _welcomeBackParts.clear();
      }
      _welcomeBackParts.add(report);
      // The stocks move to where the absence left them now; the
      // dreamlight waits for Collect.
      _set(Engine.settleOffline(game, report, now));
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
    var g = report == null ? game : Engine.collectOffline(game, report);
    // A dive under way is saved as if it surfaced now.
    final dive = _dive;
    if (dive != null) g = SeaRules.land(g, dive, _now);
    // A debug event preview never reaches the save: the real event's
    // progress is kept aside and written instead.
    if (state.eventPreview) {
      final real = _stashedEvent;
      g = g.copyWith(event: real, clearEvent: real == null);
    }
    return g;
  }

  /// Writes the game. False when the write failed.
  Future<bool> _save() async {
    if (_disposed || !state.loaded) return false;
    _lastSave = _now;
    try {
      await _s.save.save(_gameToSave);
      return true;
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'save_write'));
      return false;
    }
  }

  /// Replaces the game state directly. Tests only.
  @visibleForTesting
  void debugSetGame(GameState g) => _set(g);

  /// Saves now (used after purchases and tests).
  Future<void> saveNow() => _save();

  // ------------------------------------------------------------------- UI

  static const _tabNames = ['town', 'upgrades', 'keepers', 'build', 'shop'];

  void setTab(int tab) {
    _screen = _tabNames.elementAtOrNull(tab) ?? 'town';
    state = state.copyWith(tab: tab);
  }

  // ------------------------------------------------- how players get on

  /// The place, tab or page opened last, for the end of a stay.
  String _screen = 'town';
  DateTime? _stayStart;

  /// When the player opened the game or came back to it.
  DateTime? get stayStart => _stayStart;

  /// Milestones reached; null until the save is loaded.
  Set<String>? _funnel;
  int _funnelWait = 0;

  void _tickFunnel(GameState g, DateTime now) {
    if (++_funnelWait < Balance.ticksPerSecond && _funnel != null) return;
    _funnelWait = 0;
    final reached = Funnel.reached(g);
    final had = _funnel;
    _funnel = reached;
    if (had == null) return;
    for (final id in reached.difference(had)) {
      unawaited(
        _s.analytics.logEvent(Events.milestone, {
          'step': id,
          'day': IslandRules.day(g, now),
          'minutes_played': g.stats.playSeconds ~/ 60,
        }),
      );
    }
  }

  void _logStay() {
    final from = _stayStart;
    _stayStart = null;
    if (from == null) return;
    unawaited(
      _s.analytics.logEvent(Events.sessionEnd, {
        'seconds': math.max(0, _now.difference(from).inSeconds),
        'screen': game.islands.place?.name ?? _screen,
        'day': IslandRules.day(game, _now),
      }),
    );
  }

  void logGuide(String page) {
    _screen = 'guide';
    unawaited(_s.analytics.logEvent(Events.guideOpen, {'page': page}));
  }

  DateTime? _quietSince;

  /// The town is on screen with nothing over it. After a while of that a
  /// happy player may be asked for a review.
  void quietMoment(bool quiet) {
    final now = _now;
    if (!quiet || !state.loaded || !ReviewRules.due(game)) {
      _quietSince = null;
      return;
    }
    final since = _quietSince ??= now;
    if (now.difference(since) < reviewQuiet) return;
    _quietSince = null;
    _set(ReviewRules.asked(game, now));
    unawaited(_s.review.ask());
    unawaited(_s.analytics.logEvent(Events.reviewAsked));
    unawaited(_save());
  }

  static const Duration reviewQuiet = Duration(seconds: 15);

  /// The answers by question id; none means "No, thanks".
  void answerSurvey(int day, Map<String, int> answers) {
    final done = answers.isNotEmpty;
    if (!_apply((g) => SurveyRules.done(g, day, answered: done))) return;
    if (done) {
      _feedback(Sfx.claim);
      for (final e in answers.entries) {
        unawaited(
          _s.analytics.logEvent(Events.surveyAnswer, {
            'day': day,
            'question': e.key,
            'answer': e.value,
          }),
        );
      }
    } else {
      unawaited(_s.analytics.logEvent(Events.surveyDeclined, {'day': day}));
    }
    unawaited(_save());
  }

  void setBuyMode(BuyMode mode) => state = state.copyWith(buyMode: mode);

  /// How much the card's Upgrade button buys, and the next choice (2.0).
  static const cardModes = [BuyMode.x1, BuyMode.x10, BuyMode.star, BuyMode.max];

  static BuyMode cardMode(GameState g) {
    final m = BuyMode.values[g.settings.buyMode];
    return cardModes.contains(m) ? m : BuyMode.x1;
  }

  void nextCardMode() {
    final at = cardModes.indexOf(cardMode(game));
    final next = cardModes[(at + 1) % cardModes.length];
    updateSettings((s) => s.copyWith(buyMode: next.index));
    tick();
  }

  void clearMessage() => state = state.copyWith(message: '');

  /// Once the Wish Fountain stands the day's chest waits there instead.
  bool _chestPops() =>
      _chestReady() && game.venues.venue(Venues.fountain.id).level <= 0;

  bool _chestReady() =>
      state.loaded &&
      game.tutorialStep >= GameState.tutorialDone &&
      Engine.chestStatus(game, _now).available;

  /// The sounds of a station's own tap.
  static const _tapSounds = {Sfx.tap, Sfx.wellSplash, Sfx.postSend};
  int _tapRun = 0;
  int _lastTapMs = 0;

  int _buyRun = 0;
  int _lastBuyMs = 0;

  /// Quick taps climb in pitch over five, then stay there; buys in a row
  /// climb by semitones, an octave at most (2.0).
  double _tapPitch(Sfx sfx) {
    if (sfx == Sfx.buy) {
      final ms = _now.millisecondsSinceEpoch;
      final row = ms - _lastBuyMs >= 0 && ms - _lastBuyMs < 600;
      _buyRun = row && _lastBuyMs > 0 ? math.min(_buyRun + 1, 12) : 0;
      _lastBuyMs = ms;
      return math.pow(2, _buyRun / 12).toDouble();
    }
    if (!_tapSounds.contains(sfx)) return 1;
    final ms = _now.millisecondsSinceEpoch;
    final quick = ms - _lastTapMs >= 0 && ms - _lastTapMs < 700;
    _tapRun = quick ? math.min(_tapRun + 1, 4) : 0;
    _lastTapMs = ms;
    return 1 + 0.07 * _tapRun;
  }

  /// A lucky spin paid out.
  void luckyFeedback() => _feedback(Sfx.milestone, strong: true);

  /// What the player did so far in this sitting. Cards that wait for "a
  /// play step" watch it.
  int steps = 0;

  void _feedback(Sfx sfx, {bool strong = false}) {
    steps++;
    unawaited(_s.audio.play(sfx, pitch: _tapPitch(sfx)));
    strong ? _buzz(_s.haptics.medium) : tick();
  }

  void _buzz(Future<void> Function() how) {
    if (game.settings.haptics) unawaited(how());
  }

  int _lastClick = -1000;
  final _ticks = Stopwatch()..start();

  /// The phone's click under a tap or a buy: five a second at most, so a
  /// held button never turns into a buzz (2.0).
  void tick() {
    final ms = _ticks.elapsedMilliseconds;
    if (ms - _lastClick < 200) return;
    _lastClick = ms;
    _buzz(_s.haptics.light);
  }

  /// Once, for the biggest moments: a new Town Level.
  void thump() => _buzz(_s.haptics.heavy);

  /// Logs every tutorial step passed from [from] to [g] (one action can
  /// finish two: a keeper hire is also the first purchase).
  void _logTutorial(GameState g, [int? from]) {
    for (
      var step = (from ?? g.tutorialStep - 1) + 1;
      step <= g.tutorialStep;
      step++
    ) {
      unawaited(
        _s.analytics.logEvent(Events.tutorialStep, {
          'step': step,
          'skipped': 0,
        }),
      );
    }
    if (g.tutorialStep >= GameState.tutorialDone) unawaited(_save());
  }

  /// Applies an engine action and logs the tutorial if it moved.
  bool _apply(GameState Function(GameState) action) {
    final before = game;
    final after = action(before);
    if (identical(after, before)) return false;
    _set(after);
    if (after.tutorialStep != before.tutorialStep) {
      _logTutorial(after, before.tutorialStep);
    }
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
    if (after == before) return _workBegan(Roster.loomId(i));
    final hitMilestone = Economy.previousMilestone(after) != milestoneBefore;
    _feedback(hitMilestone ? Sfx.milestone : Sfx.buy, strong: hitMilestone);
    unawaited(
      _s.analytics.logEvent(Events.loomBuy, {
        'loom_id': Engine.loomDef(game, i).id,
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
        'loom_id': Engine.loomDef(game, i).id,
      }),
    );
  }

  /// Takes the next step at a building of the flow, whatever it is.
  bool stepUp(StationId id, {int loom = 0, BuyMode mode = BuyMode.x1}) {
    final step = StepUps.next(game, id, _now, loom: loom, mode: mode);
    if (step == null || step.cost > game.dreamlight) return false;
    if (step.count > 1) {
      id == StationId.looms
          ? buyLoom(loom, mode: mode)
          : upgradeStationBy(id, mode);
      return true;
    }
    switch (step.kind) {
      case StepKind.level:
        id == StationId.looms
            ? buyLoom(loom, mode: BuyMode.x1)
            : upgradeStationBy(id, BuyMode.x1);
      case StepKind.train:
        trainKeeper(id);
      case StepKind.carrier:
        buyCarrier();
      case StepKind.slippers:
        buyCarrierSpeed();
      case StepKind.polisher:
        buyMachine(Machine.polisher);
      case StepKind.bottler:
        buyMachine(Machine.bottler);
    }
    return true;
  }

  // ------------------------------------------------------------- building

  /// Sends a builder to building [b].
  /// [pick] is what to put on a plot with a choice (1.9).
  bool buildPlot(BuildingDef b, {String? pick}) {
    if (!_apply((g) => GrowthRules.build(g, b, _now, pick: pick))) return false;
    _workBegan(b.id);
    return true;
  }

  /// Buys from a stall of the Wednesday market (1.9).
  bool buyAtMarket(MarketStall d) {
    if (!_apply((g) => MarketRules.buy(g, d, _now))) return false;
    _feedback(Sfx.buy);
    return true;
  }

  /// The next decoration of a kind goes up (1.9).
  bool addDecor(BuildGroup group) {
    if (!_apply((g) => DecorRules.add(g, group, _now))) return false;
    _feedback(Sfx.buy);
    return true;
  }

  /// Finished buildings become a landmark (1.9).
  bool mergeLandmark(GrandWorkDef d) {
    if (!_apply((g) => LandmarkRules.merge(g, d, _now))) return false;
    _workBegan(Landmarks.mapId(d.id));
    return true;
  }

  bool levelLandmark(GrandWorkDef d, {int most = 1}) {
    if (!_apply((g) => LandmarkRules.levels(g, d, most: most))) return false;
    _feedback(Sfx.buy);
    return true;
  }

  /// The present that waits at a landmark.
  bool takePresent(GrandWorkDef d) {
    if (!_apply((g) => LandmarkRules.take(g, d, _now))) return false;
    _feedback(Sfx.claim, strong: true);
    unawaited(_save());
    return true;
  }

  /// Turns the building on plot [id] into another choice.
  bool swapPlot(String id, String pick) {
    if (!_apply((g) => GrowthRules.swap(g, id, pick, _now))) return false;
    _workBegan(id);
    return true;
  }

  /// Builders began on [id]: a new building, or a new look for one.
  void _workBegan(String id) {
    _feedback(Sfx.buy, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.buildStart, {
        'building': id,
        'town_level': game.growth.level,
      }),
    );
    _askNudges();
    unawaited(_save());
  }

  /// Something now takes its time: the moment to offer a nudge (1.9).
  void _askNudges() {
    if (_s.nudges.supported && !game.settings.notifyAsked) {
      state = state.copyWith(askNudges: true);
    }
  }

  @visibleForTesting
  void debugAskNudges() => _askNudges();

  /// Finishes the work at [id] now, for gems (free in its last minute).
  bool finishBuild(String id) {
    final gems = GrowthRules.skipGems(game, id, _now);
    if (!_apply((g) => GrowthRules.skip(g, id, _now))) return false;
    _feedback(Sfx.purchase, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.buildSkip, {
        'building': id,
        'gems': gems ?? 0,
      }),
    );
    unawaited(_save());
    return true;
  }

  /// Half an hour less at [id] for a watched ad.
  Future<void> cutBuildWithAd(String id) async {
    if (!GrowthRules.canCut(game, id, _now)) return;
    if (await _rewardedAd(AdPlacement.buildCut)) {
      if (_apply((g) => GrowthRules.cut(g, id, _now))) _feedback(Sfx.claim);
    }
  }

  bool hireBuilder() {
    if (!_apply(GrowthRules.hireBuilder)) return false;
    _feedback(Sfx.purchase, strong: true);
    unawaited(_save());
    return true;
  }

  bool brewTea() {
    if (!_apply((g) => GrowthRules.brewTea(g, _now))) return false;
    _feedback(Sfx.purchase, strong: true);
    unawaited(_save());
    return true;
  }

  /// The player saw what the builders finished at [id].
  void seenBuild(String id) => _apply((g) => GrowthRules.seen(g, id));

  /// Luma's letter about the new town was read (old saves, 1.9).
  void readLetter() {
    if (_apply(
      (g) => g.growth.letter
          ? g.copyWith(growth: g.growth.copyWith(letter: false))
          : g,
    )) {
      unawaited(_save());
    }
  }

  // ------------------------------------------------------------- stations

  void _logStation(String event, Map<String, Object> params) =>
      unawaited(_s.analytics.logEvent(event, params));

  /// A hand draw at the Moon Well.
  /// Starts a hand draw (or saves the tap while one runs). A draw that
  /// starts has the well's own sound (1.4); a queued tap a plain tap.
  void tapWell() {
    final wasRunning = game.well.running;
    if (_apply((g) => Engine.tapWell(g, _now))) {
      _feedback(wasRunning ? Sfx.tap : Sfx.wellSplash);
    }
  }

  /// A hand-sent delivery round from the Dream Post (its paper whoosh and
  /// bell when a round starts).
  void tapPost() {
    final wasRunning = game.post.running;
    if (_apply((g) => Engine.tapPost(g, _now))) {
      _feedback(wasRunning ? Sfx.tap : Sfx.postSend);
    }
  }

  /// Takes the finished mission's reward; the next one follows.
  bool claimGoal() {
    final n = game.venues.goal;
    if (!_apply((g) => GoalRules.claim(g, _now))) return false;
    _feedback(Sfx.claim, strong: true);
    unawaited(_s.analytics.logEvent(Events.goalClaimed, {'number': n}));
    return true;
  }

  /// A tap on a building at work ([id] as on the map). False when it came
  /// too soon after the last one to count.
  bool tapBoost(String id) {
    if (!_apply((g) => TapRules.tap(g, id, _now))) return false;
    _feedback(Sfx.tap);
    return true;
  }

  /// A tap that came too soon to count still answers (2.0).
  void softTap() {
    unawaited(_s.audio.play(Sfx.tap, pitch: _tapPitch(Sfx.tap)));
    tick();
  }

  /// Catches the dream mote.
  bool catchMote() {
    if (!_apply((g) => TapRules.catchMote(g, _now))) return false;
    _feedback(Sfx.skill, strong: true);
    unawaited(_save());
    return true;
  }

  /// Catches the dream drop at [slot] of the square.
  bool catchDrop(int slot) {
    final gold = VenueRules.golden(game, slot);
    if (!_apply((g) => VenueRules.catchDrop(g, slot, _now))) return false;
    _feedback(gold ? Sfx.claim : Sfx.tap, strong: gold);
    return true;
  }

  bool buildVenue(VenueDef d) {
    if (!_apply((g) => VenueRules.build(g, d, _now))) return false;
    _feedback(Sfx.buy, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.venueLevel, {
        'venue': d.id,
        'level': game.venues.venue(d.id).level,
      }),
    );
    return true;
  }

  bool startShow(VenueDef d, int show) {
    if (!_apply((g) => VenueRules.start(g, d, show, _now))) return false;
    _feedback(Sfx.skill);
    // Something now takes its time: the moment to offer a nudge (1.9).
    if (_s.nudges.supported && !game.settings.notifyAsked) {
      state = state.copyWith(askNudges: true);
    }
    return true;
  }

  bool collectShow(VenueDef d) {
    final show = game.venues.venue(d.id).show;
    if (!_apply((g) => VenueRules.collect(g, d, _now))) return false;
    _feedback(Sfx.claim, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.showDone, {'venue': d.id, 'show': show}),
    );
    return true;
  }

  /// Runs the Loomworks line by hand for a while.
  void runLine() {
    if (_apply((g) => Engine.runLine(g, _now))) _feedback(Sfx.tap);
  }

  /// Buys one level of station [id] (the well, the Post or a district
  /// building).
  void upgradeStation(StationId id) {
    final before = game.station(id).level;
    if (!_apply((g) => Engine.buyStationLevel(g, id, _now))) return;
    if (game.station(id).level == before) return _workBegan(id.name);
    _feedback(Sfx.buy);
    _logStation(StationEvents.stationLevel, {
      'station': id.name,
      'level': game.station(id).level,
    });
  }

  /// Buys [mode]'s levels of station [id] at once (x1, x10, x100 or as
  /// many as affordable): one sound, one log line.
  void upgradeStationBy(StationId id, BuyMode mode) {
    final plan = stationPlan(game, id, mode);
    if (plan.count <= 0 || plan.cost > game.dreamlight) return;
    final before = game.station(id).level;
    final ok = _apply((g) {
      var next = g;
      for (var i = 0; i < plan.count; i++) {
        final after = Engine.buyStationLevel(next, id, _now);
        if (identical(after, next)) break;
        next = after;
      }
      return next;
    });
    if (!ok) return;
    if (game.station(id).level == before) return _workBegan(id.name);
    _feedback(Sfx.buy);
    _logStation(StationEvents.stationLevel, {
      'station': id.name,
      'level': game.station(id).level,
      'amount': game.station(id).level - before,
    });
  }

  /// How many levels of station [id] [mode] buys now, and their total
  /// cost. x10 and x100 need the whole amount up to the next look; max buys what is
  /// affordable (at least the next level's price is shown).
  static ({int count, double cost}) stationPlan(
    GameState g,
    StationId id,
    BuyMode mode,
  ) {
    final want = switch (mode) {
      BuyMode.x1 => 1,
      BuyMode.x10 => 10,
      BuyMode.x100 => 100,
      // Every doubling is a new look: it stops one before.
      BuyMode.star =>
        StationRules.hasLooks(id)
            ? Economy.levelsToStar(StationRules.level(g, id))
            : 10,
      BuyMode.max => 1000,
    };
    // Like the looms: a purchase stops before a new look, which a builder
    // puts up.
    final most = math.min(
      want,
      StationRules.hasLooks(id)
          ? math.max(1, Economy.levelsToLook(StationRules.level(g, id)))
          : want,
    );
    var s = g.copyWith(dreamlight: double.maxFinite);
    var count = 0;
    var cost = 0.0;
    final now = DateTime.fromMillisecondsSinceEpoch(g.lastSeenMs);
    for (var i = 0; i < most; i++) {
      final c = StationRules.levelCost(s, id);
      if (c == null) break;
      if (mode == BuyMode.max && count > 0 && cost + c > g.dreamlight) break;
      cost += c;
      count++;
      s = StationRules.buyLevel(s, id, now);
    }
    if (mode != BuyMode.max && count < most) return (count: 0, cost: cost);
    return (count: count, cost: cost);
  }

  void buyCarrier() {
    if (!_apply((g) => Engine.buyCarrier(g, _now))) return;
    _feedback(Sfx.buy);
    _logStation(StationEvents.carrierBuy, {
      'carriers': game.post.carriers,
      'speed': game.post.speed,
    });
  }

  void buyCarrierSpeed() {
    if (!_apply((g) => Engine.buySpeed(g, _now))) return;
    _feedback(Sfx.buy);
    _logStation(StationEvents.carrierBuy, {
      'carriers': game.post.carriers,
      'speed': game.post.speed,
    });
  }

  void buyMachine(Machine m) {
    if (!_apply((g) => Engine.buyMachine(g, m, _now))) return;
    _feedback(Sfx.machineClunk);
    _logStation(StationEvents.machineBuy, {
      'machine': m.name,
      'level': game.station(StationId.works).track(m),
    });
  }

  void hireKeeper(StationId id) {
    if (!_apply((g) => Engine.hireKeeper(g, id, _now))) return;
    _feedback(Sfx.helper, strong: true);
    _logStation(StationEvents.keeperHire, {'station': id.name});
    unawaited(_save());
  }

  void trainKeeper(StationId id) {
    if (!_apply((g) => Engine.trainKeeper(g, id, _now))) return;
    _feedback(Sfx.buy);
    _logStation(StationEvents.keeperTrain, {
      'station': id.name,
      'level': game.station(id).keeperLevel,
    });
  }

  /// Well surge, Loom rush or Post express: an ad first.
  Future<bool> rush(StationId id) async {
    if (!OfferRules.canRush(game, id, _now) ||
        !await _offerFor(
          AdPlacement.rush,
          null,
          (g) => OfferRules.rush(g, id, _now),
        )) {
      return false;
    }
    _logStation(StationEvents.keeperSkill, {'station': id.name});
    return true;
  }

  void lightLantern(StationId id) {
    if (!_apply((g) => Engine.lightLantern(g, id, _now))) return;
    _feedback(Sfx.lantern);
    _logStation(StationEvents.lanternLight, {'station': id.name});
  }

  /// Features dream kind (loom) [loom] at the Market.
  void setFeatured(int loom) {
    if (!_apply((g) => Engine.setFeatured(g, loom))) return;
    _feedback(Sfx.tap);
    _logStation(StationEvents.marketFeature, {
      'loom_id': Engine.loomDef(game, loom).id,
    });
  }

  void startResearch(String id) {
    if (!_apply((g) => Engine.startResearch(g, id, _now))) return;
    _feedback(Sfx.telescopeTing);
    _logStation(StationEvents.researchStart, {'research_id': id});
    unawaited(_save());
  }

  void rushResearch() {
    final id = game.research.activeId;
    final cost = StationRules.rushCost(game, _now);
    if (id == null || cost == null) return;
    if (!_apply((g) => Engine.rushResearch(g, _now))) return;
    _feedback(Sfx.purchase, strong: true);
    _logStation(StationEvents.researchRush, {'research_id': id, 'stars': cost});
    unawaited(_save());
  }

  // ----------------------------------------------------------- map moments

  /// Taps a map moment (MomentView.seq): a falling star, a sleepwalker, a
  /// jam, the merchant's offer, a townsperson, a parade float, mist, the
  /// nightmare or the lucid bubble.
  void tapMoment(int seq) {
    if (seq == MomentView.nightmareSeq) return tapNightmare();
    if (seq == MomentView.lucidSeq) return tapLucid();
    final view = [
      for (final m in Engine.moments(game, _now))
        if (m.seq == seq) m,
    ];
    if (view.isEmpty) return;
    final before = game;
    if (!_apply((g) => Engine.tapMoment(g, seq, _now))) return;
    final kind = view.first.kind;
    if (kind == MomentKind.merchant) {
      _revealCards(before, game, view.first.rarity);
    }
    _feedback(
      kind == MomentKind.jammedLoom ? Sfx.tap : Sfx.collect,
      strong: kind == MomentKind.merchant,
    );
    _logStation(StationEvents.momentTap, {'kind': kind.name});
  }

  /// Waves a moment away (the merchant's offer, a townsperson).
  void dismissMoment(int seq) =>
      _apply((g) => Engine.dismissMoment(g, seq, _now));

  // ------------------------------------------------------------ minigames

  /// Builds minigame [id]'s building, or upgrades it.
  void buildMinigame(String id) {
    if (!_apply((g) => Engine.buildMinigame(g, id, _now))) return;
    _feedback(Sfx.buy, strong: true);
    _logStation(StationEvents.minigameBuild, {
      'minigame_id': id,
      'level': game.minigame(id).level,
    });
    unawaited(_save());
  }

  /// Uses a play of minigame [id]. False when refused (no plays left, a
  /// cooldown, or a play already in progress: finish that one).
  bool startMinigame(String id) {
    if (!_apply((g) => Engine.startMinigame(g, id, _now))) return false;
    _logStation(StationEvents.minigameStart, {'minigame_id': id});
    // Saved at once, so a play can't be had twice by killing the app.
    unawaited(_save());
    return true;
  }

  /// Keeps the running score of the play of minigame [id] in the game
  /// state, and in the save when [persist] (the app is going away), so a
  /// killed app finishes the play with it rather than replaying it.
  void checkpointMinigame(String id, double score, {bool persist = false}) {
    final changed = _apply(
      (g) => Engine.checkpointMinigame(g, id, score, _now),
    );
    if (persist && changed) unawaited(_save());
  }

  /// Ends the play of minigame [id] with [score] and pays its tier, once.
  MinigameResult? finishMinigame(String id, double score) {
    final before = game;
    final r = Engine.finishMinigame(before, id, score, _now);
    if (identical(r.state, before)) return null;
    _set(r.state);
    if (r.tier == null) return r;
    _revealCards(before, game, Rarity.rare);
    _feedback(Sfx.collect, strong: r.tier == MinigameTier.gold);
    _logStation(StationEvents.minigameFinish, {
      'minigame_id': id,
      'tier': r.tier!.name,
    });
    unawaited(_save());
    return r;
  }

  // ----------------------------------------------------------- companions

  /// Wakes the tamed nightmares whose night is over in the Companion Nook.
  HatchResult? hatch() {
    final r = Engine.hatch(game, _now);
    if (r.woke.isEmpty) return null;
    _set(r.state);
    _feedback(Sfx.milestone, strong: true);
    for (final id in r.woke) {
      _logStation(StationEvents.companionHatch, {'companion_id': id});
    }
    unawaited(_save());
    return r;
  }

  void setActiveCompanion(String id, {int slot = 0}) {
    if (!_apply((g) => Engine.setActiveCompanion(g, id, slot: slot))) return;
    _feedback(Sfx.tap);
    _logStation(StationEvents.companionActive, {'companion_id': id});
    unawaited(_save());
  }

  /// Puts back the companions that walked before a swap (Undo).
  void restoreActiveCompanions(List<String> before) {
    var changed = false;
    for (final (i, id) in before.indexed) {
      changed =
          _apply((g) => Engine.setActiveCompanion(g, id, slot: i)) || changed;
    }
    if (!changed) return;
    _feedback(Sfx.tap);
    unawaited(_save());
  }

  void feedCompanion(String id) {
    if (!_apply((g) => Engine.feedCompanion(g, id))) return;
    _feedback(Sfx.buy);
    _logStation(StationEvents.companionFeed, {
      'companion_id': id,
      'level': game.companions.levelOf(id),
    });
  }

  // -------------------------------------------------------------- lessons

  /// Marks Luma's lesson [id] as seen (see Engine.lessonDue).
  void markLessonSeen(String id) {
    if (!_apply((g) => Engine.markLessonSeen(g, id))) return;
    _logStation(StationEvents.lessonSeen, {'lesson_id': id});
    unawaited(_save());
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

  // ------------------------------------------------------------- islands

  void readBottle() => _apply((g) => IslandRules.readBottle(g, _now));

  /// Repairs the wrecked Dream Boat; returns whether it happened.
  bool repairBoat() {
    if (!_apply((g) => IslandRules.repairBoat(g, _now))) return false;
    _feedback(Sfx.milestone);
    unawaited(_save());
    return true;
  }

  /// Goes to [id], or back to the town for null.
  bool travel(IslandId? id) {
    // The first seeds and the first caravan are there on arrival, not a
    // tick later.
    if (!_apply(
      (g) => ReviewRules.happy(
        g,
        DunesRules.start(
          GardenRules.start(IslandRules.travel(g, id, _now), _now),
          _now,
        ),
        _now,
      ),
    )) {
      return false;
    }
    _s.music
      ..setHarbour(_harbour(game))
      ..setPlace(id?.name);
    unawaited(_save());
    return true;
  }

  /// Gives a landmark the goods for its next level (null: the Great Loom).
  bool raiseLandmark(IslandId? place) {
    if (!_apply((g) => TradeRules.raise(g, place))) return false;
    final level = TradeRules.level(game, place);
    final grand = Trade.looks.contains(level);
    _feedback(grand ? Sfx.milestone : Sfx.lantern, strong: grand);
    unawaited(
      _s.analytics.logEvent('landmark_level', {
        'place': place?.name ?? 'town',
        'level': level,
      }),
    );
    unawaited(_save());
    return true;
  }

  /// A scene of the story was heard to its end, or skipped.
  void hearStory({required bool skipped}) {
    final scene = SagaRules.waiting(game);
    if (scene == null || !_apply(SagaRules.hear)) return;
    _feedback(SagaRules.over(game) ? Sfx.milestone : Sfx.claim);
    unawaited(
      _s.analytics.logEvent('story_scene', {
        'scene': scene.id,
        'skipped': skipped ? 1 : 0,
      }),
    );
    unawaited(_save());
  }

  /// Hears somebody's thanks for a favour done.
  bool finishFavour(Folk f) {
    final last = FolkRules.lastOfChapter(game, f);
    final before = game;
    if (!_apply((g) => FolkRules.finish(g, f, now.millisecondsSinceEpoch))) {
      return false;
    }
    if (last) _revealCards(before, game, FolkBook.chapterReward.cardRarity);
    _feedback(last ? Sfx.milestone : Sfx.claim, strong: true);
    unawaited(
      _s.analytics.logEvent('favour_done', {
        'who': f.name,
        'count': FolkRules.of(game, f).done,
      }),
    );
    unawaited(_save());
    return true;
  }

  // ------------------------------------------------------------ Sleepsea

  /// The dive under way. It lives here so that leaving the app in the
  /// middle of one keeps what is in the hold (see [_gameToSave]).
  DiveRun? _dive;

  bool _sea(GameState Function(GameState) action, [Sfx? sfx]) {
    final before = SeaRules.rank(SeaRules.of(game));
    if (!_apply(action)) return false;
    if (sfx != null) _feedback(sfx, strong: sfx == Sfx.milestone);
    _sayRank(before);
    unawaited(_save());
    return true;
  }

  void _sayRank(int before) {
    final rank = SeaRules.rank(SeaRules.of(game));
    if (rank <= before) return;
    _say(
      tr('Sleepsea rank {0}! The town earns {1}% more.', [
        rank,
        (Sleepsea.rankStep * 100).round(),
      ]),
    );
    _feedback(Sfx.milestone, strong: true);
  }

  /// Sets off for [layer], or null when the Bell can't go.
  DiveRun? startDive(int layer) {
    _apply((g) => SeaRules.advance(g, _now));
    if (!SeaRules.open(game) || !SeaRules.canDive(SeaRules.of(game), layer)) {
      return null;
    }
    _feedback(Sfx.bubbles);
    return _dive = DiveRun(SeaRules.setup(game, layer));
  }

  /// A good harvest may be offered once more (one strip a day an island).
  GameState _harvested(GameState before, GameState after, IslandId island) =>
      identical(before, after)
      ? after
      : OfferRules.afterHarvest(before, after, island, _now);

  /// Brings the dive home; null when there is none.
  SeaHaul? endDive() {
    final run = _dive;
    if (run == null) return null;
    _dive = null;
    final before = game;
    _sea((g) => _harvested(g, SeaRules.land(g, run, _now), IslandId.sleepsea));
    _feedback(Sfx.collect);
    final s = SeaRules.of(game);
    unawaited(
      _s.analytics.logEvent(SeaEvents.dive, {
        'layer': run.setup.layer,
        'finds': run.held.length,
        'out_of_air': run.ranOut ? 1 : 0,
        'dives': s.dives,
      }),
    );
    return SeaHaul.between(before, game);
  }

  void seaSound(Sfx sfx) => _feedback(sfx);

  void collectReef() => _sea(SeaRules.collect, Sfx.collect);
  void plantPearl(int grade) => _sea((g) => SeaRules.plant(g, grade), Sfx.tap);
  void plantBestPearls() => _sea(SeaRules.plantBest, Sfx.buy);
  void sendPearlsHome(int grade, int count) =>
      _sea((g) => SeaRules.sendHome(g, grade, count), Sfx.postSend);
  void polishPearls(int grade) =>
      _sea((g) => SeaRules.polish(g, grade), Sfx.machineClunk);

  bool buySea(SeaUpgrade u) {
    if (!_sea(
      (g) => SeaRules.buy(g, u),
      u == SeaUpgrade.hull ? Sfx.milestone : Sfx.buy,
    )) {
      return false;
    }
    unawaited(
      _s.analytics.logEvent(SeaEvents.upgrade, {
        'upgrade': u.name,
        'level': SeaRules.of(game).level(u),
      }),
    );
    return true;
  }

  void sendDiver(int berth, int minutes) =>
      _sea((g) => SeaRules.send(g, berth, minutes, _now), Sfx.wellSplash);

  /// Unpacks a diver's haul; null when they aren't back.
  SeaHaul? unpackDiver(int berth) {
    final before = game;
    if (!_sea(
      (g) => _harvested(g, SeaRules.unpack(g, berth, _now), IslandId.sleepsea),
      Sfx.collect,
    )) {
      return null;
    }
    return SeaHaul.between(before, game);
  }

  void claimSeaGoal() => _sea(SeaGoals.claim, Sfx.milestone);

  // ---------------------------------------------------------- Stargarden

  bool _garden(GameState Function(GameState) action, [Sfx? sfx]) {
    if (!_apply(action)) return false;
    if (sfx != null) _feedback(sfx, strong: sfx == Sfx.milestone);
    unawaited(_save());
    return true;
  }

  /// Runs [action] and says how much stardust it brought.
  double _dust(GameState Function(GameState) action, Sfx sfx) {
    final before = GardenRules.of(game).lifetimeDust;
    if (!_garden(action, sfx)) return 0;
    return GardenRules.of(game).lifetimeDust - before;
  }

  bool plantStar(int plot, int kind) =>
      _garden((g) => GardenRules.plant(g, plot, kind, _now), Sfx.tap);
  bool plantEmptyPlots(int kind) =>
      _garden((g) => GardenRules.plantEmpties(g, kind, _now), Sfx.tap);
  bool mistStar(int plot) =>
      _garden((g) => GardenRules.mist(g, plot, _now), Sfx.mistPuff);
  bool mistAllStars() =>
      _garden((g) => GardenRules.mistAll(g, _now), Sfx.mistPuff);

  /// Stardust earned by each, for the "+12 stardust" that floats up.
  double harvestStar(int plot) =>
      _dust((g) => GardenRules.harvest(g, plot, _now), Sfx.starPluck);
  double harvestAllStars() => _dust(
    (g) => _harvested(g, GardenRules.harvestAll(g, _now), IslandId.stargarden),
    Sfx.starPluck,
  );
  double greetVisitor() =>
      _dust((g) => GardenRules.greet(g, _now), Sfx.telescopeTing);

  bool crossStars(int a, int b) {
    if (!_garden((g) => GardenRules.cross(g, a, b, _now), Sfx.wellSplash)) {
      return false;
    }
    unawaited(
      _s.analytics.logEvent(GardenEvents.cross, {
        'kind': Stargarden.childOf(a, b)!,
      }),
    );
    return true;
  }

  /// Opens a basin of the Pollinator: the kind inside and whether it is
  /// new, or null when it isn't done.
  ({int kind, bool isNew, int seeds})? openCross(int basin) {
    final s = GardenRules.of(game);
    final cross = s.crosses[basin];
    if (cross == null) return null;
    if (!_garden((g) => GardenRules.openCross(g, basin, _now))) return null;
    return (
      kind: cross.child,
      isNew: !s.known.contains(cross.child),
      seeds: GardenRules.crossSeeds(s),
    );
  }

  /// Places what constellation [c] still needs; true when that finished it.
  bool placeStars(int c) {
    if (!_garden((g) => GardenRules.placeAll(g, c), Sfx.telescopeTing)) {
      return false;
    }
    if (!GardenRules.finished(GardenRules.of(game), c)) return false;
    _feedback(Sfx.milestone, strong: true);
    _say(tr('{0} shines! +10 gems', [tr(Stargarden.sky[c].name)]));
    unawaited(
      _s.analytics.logEvent(GardenEvents.constellation, {'constellation': c}),
    );
    return true;
  }

  bool buyGarden(GardenUpgrade u) {
    if (!_garden(
      (g) => GardenRules.buy(g, u),
      u == GardenUpgrade.greenhouse ? Sfx.milestone : Sfx.buy,
    )) {
      return false;
    }
    unawaited(
      _s.analytics.logEvent(GardenEvents.upgrade, {
        'upgrade': u.name,
        'level': GardenRules.of(game).level(u),
      }),
    );
    return true;
  }

  void buyStarLoom() => _garden(GardenRules.buyStarLoom, Sfx.buy);
  void buyStarlight() => _garden(GardenRules.buyStarlight, Sfx.buy);
  void refreshSkills() =>
      _garden((g) => GardenRules.refreshSkills(g, _now) ?? g, Sfx.buy);
  void hurryResearch() =>
      _garden((g) => GardenRules.hurryResearch(g, _now) ?? g, Sfx.buy);
  void sendOndo(int minutes) =>
      _garden((g) => GardenRules.sendRun(g, minutes, _now), Sfx.whaleSong);

  /// What Ondo brought back; null when still away.
  ({List<int> seeds, int fruit, int? card})? unpackOndo() {
    if (!GardenRules.runBack(GardenRules.of(game), _now)) return null;
    final haul = GardenRules.runHaul(game);
    _garden((g) => GardenRules.unpackRun(g, _now), Sfx.collect);
    return haul;
  }

  void claimGardenGoal() => _garden(GardenGoals.claim, Sfx.milestone);

  // ------------------------------------------------------ Hourglass Dunes

  bool openOasis(int o) {
    if (!_garden((g) => DunesRules.openSpring(g, o), Sfx.milestone)) {
      return false;
    }
    _say(tr('{0} is open! +1 gem', [tr(Dunes.oases[o].name)]));
    unawaited(
      _s.analytics.logEvent(DuneEvents.oasis, {
        'oasis': o,
        'open': DunesRules.of(game).opened.length,
      }),
    );
    return true;
  }

  bool sendCaravan(int a, int b, {Extra extra = Extra.none, int grade = 0}) {
    if (!_garden(
      (g) => DunesRules.send(
        DunesRules.advance(g, _now),
        a,
        b,
        _now,
        extra: extra,
        grade: grade,
      ),
      Sfx.caravanBells,
    )) {
      return false;
    }
    unawaited(
      _s.analytics.logEvent(DuneEvents.caravan, {
        'trip': DunesRules.of(game).handTrips,
        'extra': extra.name,
      }),
    );
    return true;
  }

  /// Every caravan standing at home goes round its route again.
  bool repeatRoutes() =>
      _garden((g) => DunesRules.repeatAll(g, _now), Sfx.caravanBells);

  /// Sells everything that waits; what was sold, or null for nothing.
  DuneLoad? sellLoads() {
    _apply((g) => DunesRules.advance(g, _now));
    final load = DunesRules.waitingLoad(DunesRules.of(game), _now);
    if (load.loads == 0) return null;
    _garden(
      (g) => _harvested(g, DunesRules.sellAll(g, _now), IslandId.dunes),
      Sfx.collect,
    );
    return load;
  }

  /// Digs where a storm has passed: the sand found and the oasis it
  /// uncovered, or null when nothing glints.
  ({double sand, int? oasis})? digFind() {
    final before = DunesRules.of(game);
    if (!DunesRules.findWaits(before, _now)) return null;
    final sand = DunesRules.findSand(game);
    _garden((g) => DunesRules.dig(g, _now), Sfx.milestone);
    final fresh = DunesRules.of(game).opened.difference(before.opened);
    return (sand: sand, oasis: fresh.isEmpty ? null : fresh.first);
  }

  bool buyDunes(DuneUpgrade u) {
    if (!_garden((g) => DunesRules.buy(g, u), Sfx.buy)) return false;
    unawaited(
      _s.analytics.logEvent(DuneEvents.upgrade, {
        'upgrade': u.name,
        'level': DunesRules.of(game).level(u),
      }),
    );
    return true;
  }

  void spreadSleep(Lull l) =>
      _garden((g) => DunesRules.spread(g, l, _now), Sfx.mistPuff);

  /// Turns the Great Hourglass for [place]; null when there is too little
  /// in it.
  FlipResult? flipGlass(IslandId? place) {
    final r = Engine.flipGlass(game, place, _now);
    if (r.minutes == 0) return null;
    _garden((_) => r.state, Sfx.sandFlip);
    unawaited(
      _s.analytics.logEvent(DuneEvents.flip, {
        'place': place?.name ?? 'town',
        'minutes': r.minutes,
      }),
    );
    return r;
  }

  bool claimContract(int slot) =>
      _garden((g) => DunesRules.claimContract(g, slot, _now), Sfx.milestone);
  bool claimGrainWeek() =>
      _garden((g) => DunesRules.claimWeek(g, _now), Sfx.milestone);

  bool wakeSandman() {
    if (!_garden(DunesRules.wake, Sfx.sandFlip)) return false;
    unawaited(
      _s.analytics.logEvent(DuneEvents.sandman, {
        'day': (_now.millisecondsSinceEpoch - game.installMs) ~/ 86400000 + 1,
      }),
    );
    return true;
  }

  void wishSandman() => _garden(DunesRules.wish, Sfx.telescopeTing);
  void claimDuneGoal() => _garden(DuneGoals.claim, Sfx.milestone);

  /// Luma's opening story was shown (once per save).
  static const introHint = 'intro';
  bool get introSeen => game.hintsSeen.contains(introHint);

  void markIntroSeen() {
    if (!_apply((g) => Engine.markHint(g, introHint))) return;
    unawaited(_save());
  }

  /// The guided first steps ended (all five done, or skipped). Luma's
  /// first lessons (well, loom, post, upgrades) are part of them, so they
  /// count as seen.
  void finishTutorial({required bool skipped}) {
    if (skipped) {
      skipTutorial();
    }
    // All in one change: a listener that looks for a due lesson
    // between them would otherwise start the loom's lesson again.
    _apply((g) {
      var next = g;
      for (final id in [
        ...const ['well', 'loom', 'post', 'upgrades'],
        // The last step hired the first one: "Hire your first helper!"
        // right after it made no sense. Skipped: Luma still tells it.
        if (!skipped) 'well_keeper',
      ]) {
        next = Engine.markLessonSeen(next, id);
      }
      return next;
    });
    unawaited(_save());
  }

  // ---------------------------------------------------------------- towns

  /// Goes to live in [town].
  Future<void> moveTown(int town) async {
    if (!_apply((g) => Engine.moveTown(g, town))) return;
    _feedback(Sfx.dawn, strong: true);
    // A new town may bring the sea.
    _s.music.duck();
    _s.music.setHarbour(_harbour(game));
    unawaited(
      _s.analytics.logEvent(Events.townMove, {'town': game.townDef.id}),
    );
    await _save();
  }

  // ------------------------------------------------------------------ ads

  /// Shows a rewarded ad unless remove_ads is owned. Returns true only
  /// when the reward should be granted.
  Future<bool> _rewardedAd(AdPlacement placement) async {
    if (game.removeAds) return true;
    if (_adInFlight) return false;
    if (OfferRules.enough(game, _now)) {
      _say(
        OfferRules.doneToday(game, _now)
            ? Messages.enoughAdsToday
            : Messages.enoughAds,
        answers: true,
      );
      return false;
    }
    _adInFlight = true;
    try {
      final earned = await _showRewardedAd(placement);
      if (earned == null || _disposed) return false;
      // Something given though no ad came doesn't count as one.
      if (earned) _set(OfferRules.watched(game, _now));
      return true;
    } finally {
      _adInFlight = false;
    }
  }

  /// True: watched. False: no ad came, and the reward is on us. Null: no
  /// reward.
  Future<bool?> _showRewardedAd(AdPlacement placement) async {
    final p = {'placement': placement.name};
    unawaited(_s.analytics.logEvent(Events.adOfferShown, p));
    AdOutcome outcome;
    try {
      if (_s.consent.canRequestAds) {
        await _initAds();
        outcome = await _s.ads.showRewarded(placement);
      } else {
        outcome = AdOutcome.unavailable;
      }
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'ad_show'));
      outcome = AdOutcome.unavailable;
    }
    if (_disposed) return null;
    switch (outcome) {
      case AdOutcome.earned:
        unawaited(_s.analytics.logEvent(Events.adRewardEarned, p));
        return true;
      case AdOutcome.unavailable:
        unawaited(_s.analytics.logEvent(Events.adFailed, p));
        final kind = OfferRules.onUs(game, _now);
        if (kind == null) {
          _say(Messages.noAd, answers: true);
          return null;
        }
        _set(kind);
        _say(Messages.adOnUs, answers: true);
        return false;
      case AdOutcome.dismissed:
        return null;
    }
  }

  /// Collect (x1) or Collect x2 (rewarded ad) on the Welcome back screen.
  /// If the ad isn't available the player still collects x1.
  /// With [gems] it is three times as much, for [Balance.offlineGems].
  Future<void> collectWelcomeBack({
    required bool doubled,
    bool gems = false,
  }) async {
    final report = state.welcomeBack;
    if (report == null || _adInFlight) return;
    if (gems && game.stars < Balance.offlineGems) return;
    final serial = _welcomeBackSerial;
    final parts = _welcomeBackParts.length;
    var multiplier = 1.0;
    if (gems) {
      multiplier = Balance.offlineGemMultiplier;
    } else if (doubled && await _rewardedAd(AdPlacement.welcomeBack)) {
      multiplier = Balance.offlineDoubleMultiplier;
    }
    if (_disposed) return;
    final current = state.welcomeBack;
    if (current == null || serial != _welcomeBackSerial) return; // collected
    // If the player was away again while the ad played, that time was
    // added to this pop-up: it is paid too, at x1, like any absence.
    var g = Engine.collectOffline(
      gems ? game.copyWith(stars: game.stars - Balance.offlineGems) : game,
      report,
      multiplier: multiplier,
    );
    for (final later in _welcomeBackParts.skip(parts)) {
      g = Engine.collectOffline(g, later);
    }
    _welcomeBackParts.clear();
    // The Sleepsea's share comes with it: one Collect for every place.
    _set(
      DunesRules.collectAll(
        GardenRules.collectAll(
          SeaRules.unpackAll(SeaRules.collect(g), _now),
          _now,
        ),
        _now,
      ),
    );
    // Somebody had a dream: a new page of the diary, once a day.
    final told = DiaryRules.due(game, _now);
    if (told) _set(DiaryRules.turn(game, _now));
    state = state.copyWith(
      clearWelcomeBack: true,
      diaryPage: told ? DiaryRules.pages(game) - 1 : -1,
      askNudges: _s.nudges.supported && !game.settings.notifyAsked,
    );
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
    final gift = OfferRules.gift(game, _now);
    if (!identical(gift, game)) {
      _set(gift);
      _feedback(Sfx.milestone, strong: true);
      _say(Messages.giftHour, answers: true);
      unawaited(_save());
      return;
    }
    if (!Engine.canAddBoost(game, _now) ||
        OfferRules.boostsLeft(game, _now) <= 0) {
      return;
    }
    if (await _rewardedAd(AdPlacement.boost)) {
      // Sweet slumber (Moon Tree) makes every boost last longer.
      _set(
        Engine.addBoost(
          OfferRules.countBoost(game, _now),
          _now,
          Engine.boostHoursFor(game, Balance.boostHours),
          most: Engine.boostCap,
        ),
      );
      _feedback(Sfx.purchase);
    }
  }

  void boostWithStars() {
    if (_apply((g) => Engine.buyBoostWithStars(g, _now))) {
      _feedback(Sfx.purchase);
    }
  }

  /// A bag of dreamlight for gems, from the Shop.
  bool buyLightBag(int i, {double? shown}) {
    if (!_apply((g) => LightRules.buyBag(g, i, _now, shown: shown))) {
      return false;
    }
    _feedback(Sfx.purchase, strong: true);
    unawaited(_save());
    return true;
  }

  /// Gems for exactly the dreamlight that is missing for [cost].
  bool fillLight(double cost, {int? agreed}) {
    if (!_apply((g) => LightRules.fill(g, cost, _now, agreed: agreed))) {
      return false;
    }
    _feedback(Sfx.purchase);
    unawaited(_save());
    return true;
  }

  /// An ad pays what is missing for [cost].
  Future<bool> fillWithAd(double cost) async =>
      OfferRules.canFill(game, cost, _now) &&
      await _offerFor(
        AdPlacement.fillGap,
        null,
        (g) => OfferRules.fill(g, cost, _now),
      );

  /// An ad for a few points of the Night Pass.
  Future<bool> passPointsWithAd() async =>
      OfferRules.canPass(game, _now) &&
      await _offerFor(
        AdPlacement.passPoints,
        null,
        (g) => OfferRules.passPoints(g, _now),
      );

  /// A gift the player asked for: [AdPlacement.lightGift] or cardGift.
  Future<bool> askGift(AdPlacement kind) async {
    if (!OfferRules.canAsk(game, kind, _now)) return false;
    final before = game;
    final paid = await _offerFor(
      kind,
      null,
      (g) => OfferRules.ask(g, kind, _now),
    );
    if (paid && kind == AdPlacement.cardGift) {
      _revealCards(before, game, Rarity.common);
    }
    return paid;
  }

  Future<void> freeStarsWithAd() async {
    if (Engine.freeStarAdsLeft(game, _now) <= 0) return;
    if (await _rewardedAd(AdPlacement.freeStars)) {
      _apply((g) => Engine.grantFreeStars(g, _now));
      _feedback(Sfx.claim);
    }
  }

  void tapNightmare() {
    final r = Engine.tapNightmare(game, _now);
    if (identical(r.state, game)) return;
    // One update, so listeners see the reward and the new count together.
    state = state.copyWith(game: r.state, lastNightmareReward: r.reward);
    _feedback(Sfx.mistPuff, strong: true);
  }

  // -------------------------------------------------------- 1.6 offers

  /// What the offer strips said they saw, so each counts once.
  Offer? _seen;

  /// An offer's strip is on screen: count it, and load its ad.
  void offerSeen(Offer offer) {
    if (_seen?.untilMs == offer.untilMs && _seen?.kind == offer.kind) return;
    _seen = offer;
    warmAd(offer.kind);
    _logOffer(Events.offerSeen, offer.kind, offer.island?.name);
  }

  /// Loads an ad ahead of time for a button that just appeared.
  void warmAd(AdPlacement placement) {
    if (_adsStarted && !game.removeAds) _s.ads.warm(placement);
  }

  void _logOffer(String event, AdPlacement kind, [String? what]) => unawaited(
    _s.analytics.logEvent(event, {
      'placement': kind.name,
      'for': ?what,
      'day': IslandRules.day(game, _now),
    }),
  );

  /// The haul was read: the offer to take it again shows now, with all of
  /// its time.
  void renewHarvestOffer(IslandId island) =>
      _apply((g) => OfferRules.renewHarvest(g, island, _now));

  void declineOffer(Offer offer) {
    if (_apply((g) => OfferRules.decline(g, offer, _now))) {
      _logOffer(Events.offerDeclined, offer.kind, offer.island?.name);
    }
  }

  Future<bool> _offerFor(
    AdPlacement kind,
    String? what,
    GameState Function(GameState) pay,
  ) async {
    if (OfferRules.left(game, _now, kind, what) <= 0) return false;
    if (!await _rewardedAd(kind)) return false;
    if (_disposed || !_apply(pay)) return false;
    _feedback(Sfx.claim, strong: true);
    _logOffer(Events.offerTaken, kind, what);
    await _save();
    return true;
  }

  /// Takes the strip's gift: an ad first, or at once with Remove ads.
  /// A strip still fading away after its tap has nothing more to give.
  Future<bool> takeOffer(Offer offer) async =>
      OfferRules.isOpen(game, offer) &&
      await _offerFor(
        offer.kind,
        offer.island?.name,
        (g) => OfferRules.take(g, offer, _now),
      );

  /// Half an hour less on an island's timers.
  Future<bool> speedUpIsland(IslandId island) async =>
      OfferRules.canSpeedUp(game, island, _now) &&
      await _offerFor(
        AdPlacement.islandSpeed,
        island.name,
        (g) => OfferRules.speedUp(g, island, _now),
      );

  /// One more play today, for gems (1.9).
  bool buyPlay(String minigame) {
    if (!_apply((g) => OfferRules.buyPlay(g, minigame, _now))) return false;
    _feedback(Sfx.buy);
    return true;
  }

  Future<bool> extraPlay(String minigame) async =>
      OfferRules.canAddPlay(game, minigame, _now) &&
      await _offerFor(
        AdPlacement.minigamePlay,
        minigame,
        (g) => OfferRules.addPlay(g, minigame, _now),
      );

  // ------------------------------------------------------ special nights

  /// Catches a light over the town; false when none was there.
  bool catchLight() {
    if (!_apply((g) => NightRules.catchLight(g, _now))) return false;
    _feedback(Sfx.starPluck);
    return true;
  }

  void takeNightTreat() {
    final night = NightRules.running(game, _now);
    if (!_apply((g) => NightRules.take(g, _now))) return;
    _feedback(Sfx.chestOpen, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.nightTreat, {
        'night': night!.def.id,
        'step': game.nights.taken,
      }),
    );
    unawaited(_save());
  }

  /// Ten lights at once, for an ad.
  Future<bool> nightShower() async =>
      NightRules.canShower(game, _now) &&
      await _offerFor(
        AdPlacement.nightShower,
        null,
        (g) => NightRules.shower(g, _now),
      );

  // ------------------------------------------------------- the way home

  /// Opens the dream that was kept for a player who was away for days.
  void openHomecoming() {
    final before = game;
    if (!_apply((g) => HomecomingRules.open(g, _now))) return;
    _revealCards(before, game, Rarity.common);
    _feedback(Sfx.chestOpen, strong: true);
    unawaited(_s.analytics.logEvent(Events.homecoming, {'step': 0}));
    unawaited(_save());
  }

  /// The reward of today's homecoming mission; the last pays [pick].
  void takeHomeMission([int? pick]) {
    final before = game;
    if (!_apply((g) => HomecomingRules.take(g, _now, pick: pick))) return;
    final n = game.homecoming.taken;
    final reward = pick != null
        ? Homecoming.choice[pick]
        : Homecoming.rewards[n - 1];
    if (reward.cards > 0) _revealCards(before, game, reward.cardRarity);
    _feedback(Sfx.claim, strong: true);
    unawaited(_s.analytics.logEvent(Events.homecoming, {'step': n}));
    unawaited(_save());
  }

  // -------------------------------------------------------- bedtime dream

  /// Tucks the town in with [dream]; until the morning another tap changes
  /// it.
  void pickDream(BuildGroup dream) {
    if (!_apply((g) => BedtimeRules.pick(g, dream, _now))) return;
    _feedback(Sfx.claim);
    unawaited(_s.analytics.logEvent(Events.bedtime, {'pick': dream.name}));
    unawaited(_save());
  }

  /// Opens last night's dream; the dreamlight found in it, null if there
  /// is none.
  double? openDream() {
    final found = BedtimeRules.found(game, _now);
    if (!_apply((g) => BedtimeRules.wake(g, _now))) return null;
    _feedback(Sfx.chestOpen, strong: true);
    unawaited(_s.analytics.logEvent(Events.bedtime, {'pick': 'open'}));
    unawaited(_save());
    return found;
  }

  /// The phone's share sheet with a Dream Postcard.
  Future<void> sharePostcard(Uint8List png) async {
    if (_sharing) return;
    _sharing = true;
    try {
      await _s.share.sharePicture(
        png,
        '${tr('My town dreamt this last night!')} ${_s.storeUrl}',
      );
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'share'));
    } finally {
      _sharing = false;
    }
  }

  Future<bool> canPinWidget() => _s.homeWidget.canPin();

  void pinWidget() => unawaited(_s.homeWidget.pin());

  /// The jar on the home screen: it fills while the player is away, for as
  /// long as the town goes on by itself.
  void _showJar({required bool away}) {
    final fills = away && Economy.automatedIncome(game, boosted: false) > 0;
    // Android's clock knows nothing of a tester's skipped days.
    final from = fills
        ? _now.subtract(Duration(days: game.testSkipDays))
        : null;
    unawaited(
      _s.homeWidget.show(
        JarLook(
          start: from,
          full: from?.add(
            Duration(seconds: Economy.offlineCapSeconds(game).round()),
          ),
          filling: tr('Dreaming…'),
          ready: tr('Full! Come and collect'),
          empty: tr('Dreamloom'),
        ),
      ),
    );
  }

  // ------------------------------------------------------- chest and goals

  void claimChest() {
    final status = Engine.chestStatus(game, _now);
    final day = status.day;
    final before = game;
    if (_apply((g) => Engine.claimChest(g, _now))) {
      if (Engine.chestHasCards(before, _now)) {
        _revealCards(before, game, Engine.chestCards(status).cardRarity);
      }
      _feedback(Sfx.chestOpen);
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
      _feedback(Sfx.claim);
      unawaited(
        _s.analytics.logEvent(ContentEvents.achievementClaim, {
          'achievement_id': id,
        }),
      );
      unawaited(_save());
    }
  }

  /// Claims every finished achievement at once. Returns how many.
  int claimAllAchievements() {
    final ids = [for (final a in Engine.claimableAchievements(game)) a.id];
    var claimed = 0;
    for (final id in ids) {
      if (_apply((g) => Engine.claimAchievement(g, id))) claimed++;
    }
    if (claimed > 0) {
      _feedback(Sfx.claim, strong: true);
      unawaited(
        _s.analytics.logEvent(ContentEvents.achievementClaim, {
          'achievement_id': 'all',
          'count': claimed,
        }),
      );
      unawaited(_save());
    }
    return claimed;
  }

  // ------------------------------------------------------- reveal pop-ups

  int _revealSerial = 0;

  /// At most this many pop-ups wait in line; older ones are dropped.
  static const int maxReveals = 6;

  void _reveal(List<Reveal> add) {
    if (add.isEmpty) return;
    final all = [...state.reveals, ...add];
    state = state.copyWith(
      reveals: List.unmodifiable(
        all.length > maxReveals ? all.sublist(all.length - maxReveals) : all,
      ),
    );
  }

  /// The oldest pop-up has been shown.
  void dismissReveal() {
    if (state.reveals.isEmpty) return;
    state = state.copyWith(reveals: List.unmodifiable(state.reveals.skip(1)));
  }

  /// Queues a pop-up for every helper whose cards grew between [before]
  /// and [after]. [rarity] is the rarity of the cards that were granted.
  void _revealCards(GameState before, GameState after, Rarity rarity) =>
      _reveal([
        for (final (id, n, fresh) in _cardsGained(before, after, rarity))
          if (Towns.loomById[id] case final def?)
            Reveal(
              RevealKind.card,
              tr('{0} card{1}', [rarityName(rarity), n > 1 ? ' x$n' : '']),
              fresh
                  ? tr('{0} joins your card album!', [def.helperName])
                  : tr('{0}, {1}', [def.helperName, def.name.toLowerCase()]),
              serial: ++_revealSerial,
              rarity: rarity,
              color: def.color,
              icon: def.icon,
            ),
      ]);

  /// Helper, how many cards of [rarity], and whether they are new.
  static Iterable<(String, int, bool)> _cardsGained(
    GameState before,
    GameState after,
    Rarity rarity,
  ) sync* {
    if (identical(before.cards, after.cards)) return;
    for (final e in after.cards.entries) {
      final was = before.cards[e.key] ?? const CardState();
      final card = e.value;
      if (card == was) continue;
      final gained =
          card.copies - was.copies + (was.level == 0 && card.level > 0 ? 1 : 0);
      if (gained <= 0) continue;
      final n = math.max(
        1,
        (gained / Cards.copiesPerCard[rarity.index]).round(),
      );
      yield (e.key, n, was.level == 0);
    }
  }

  /// An event that just ended says so, and what became of the currency that
  /// was left. Without a word it seemed lost.
  void _revealOver(EventProgress? was, EventProgress? now) {
    if (was == null || now == null || was.id != now.id) return;
    final e = GameEvents.byId(now.id);
    if (e == null || was.lastMs >= e.endMs || now.lastMs < e.endMs) return;
    // All spent, and nothing more came in: nothing was left to turn.
    final left = was.currency > 0 || now.earned > was.earned;
    if (now.goalsReached == 0 || !left) return;
    _reveal([
      Reveal(
        RevealKind.goal,
        tr('{0} is over!', [tr(e.name)]),
        tr('The {0} left became {1} min of dreamlight', [
          tr(e.currency),
          Week.leftMinutes * now.goalsReached,
        ]),
        serial: ++_revealSerial,
      ),
    ]);
  }

  /// Rare dreams and festival goals reached during a tick.
  void _revealTick(GameState before, GameState after) {
    if (after.stats.rareDrops != before.stats.rareDrops) {
      final found = after.collection.difference(before.collection);
      if (found.isEmpty) {
        _reveal([
          Reveal(
            RevealKind.duplicate,
            'A familiar dream',
            tr('Dreamt again: +{0} dream shard', [Collections.duplicateShards]),
            serial: ++_revealSerial,
          ),
        ]);
      }
      for (final id in found) {
        final set = Collections.sets.firstWhere(
          (s) => s.dreams.any((d) => d.id == id),
        );
        final dream = set.dreams.firstWhere((d) => d.id == id);
        _reveal([
          Reveal(
            RevealKind.dream,
            tr('Rare dream: {0}', [dream.name]),
            tr('New in your collection: {0} of {1}', [
              set.dreams.where((d) => after.collection.contains(d.id)).length,
              set.dreams.length,
            ]),
            serial: ++_revealSerial,
          ),
        ]);
      }
    }
    final done = after.week.tasksDone;
    if (after.week.monday == before.week.monday &&
        done > before.week.tasksDone) {
      for (var n = before.week.tasksDone; n < done; n++) {
        _reveal([
          Reveal(
            RevealKind.goal,
            tr('Dream Rush: {0} of {1}', [n + 1, Week.rush.length]),
            rewardText(Week.rush[n]),
            serial: ++_revealSerial,
          ),
        ]);
        _revealCards(before, after, Week.rush[n].cardRarity);
      }
      unawaited(_s.analytics.logEvent(Events.rushTask, {'step': done}));
      unawaited(_save());
    }
    final was = before.event;
    // One that ended while away may have the next one in its place already.
    final now = after.event?.id == was?.id ? after.event : after.week.last;
    _revealOver(was, now);
    if (now != null &&
        was != null &&
        was.id == now.id &&
        now.goalsReached > was.goalsReached) {
      final e = GameEvents.byId(now.id);
      if (e == null) return;
      for (var k = was.goalsReached; k < now.goalsReached; k++) {
        final goal = e.goals[k];
        _reveal([
          Reveal(
            RevealKind.goal,
            tr('{0}: goal {1} reached!', [e.name, k + 1]),
            rewardText(goal.reward),
            serial: ++_revealSerial,
            rarity: goal.reward.cards > 0 ? goal.reward.cardRarity : null,
          ),
        ]);
        unawaited(
          _s.analytics.logEvent(ContentEvents.eventGoal, {
            'event_id': e.id,
            'goal': k + 1,
          }),
        );
      }
      for (final p in after.week.prizes.difference(before.week.prizes)) {
        _reveal([
          Reveal(
            RevealKind.goal,
            tr('New on your Festival Lawn!'),
            tr(Week.prizes[p]!.name),
            serial: ++_revealSerial,
          ),
        ]);
      }
      _revealCards(
        before,
        after,
        e.goals[now.goalsReached - 1].reward.cardRarity,
      );
      unawaited(_save());
    }
  }

  // ----------------------------------------------------------- Moon Tree

  /// Buys the next Moonlit rank of a finished branch.
  bool buyRank(SkillBranch branch) {
    if (!_apply((g) => Engine.rankUpBranch(g, branch))) return false;
    _feedback(Sfx.milestone, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.skillBuy, {
        'skill_id': 'rank_${branch.name}',
        'tier': SkillRules.rankOf(game, branch),
        'owned': game.skills.length,
      }),
    );
    unawaited(_save());
    return true;
  }

  /// Buys a Moon Tree node. Returns true when it was bought.
  bool buySkill(String id) {
    final node = MoonTree.byId[id];
    if (node == null || !_apply((g) => Engine.buySkill(g, id))) return false;
    _feedback(Sfx.milestone, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.skillBuy, {
        'skill_id': id,
        'tier': node.tier,
        'owned': game.skills.length,
      }),
    );
    unawaited(_save());
    return true;
  }

  // -------------------------------------------------------- helper cards

  /// Spends card copies on a level (or a promotion at the max level).
  bool levelUpCard(String loomId) {
    final promote = HelperCards.nextIsPromotion(game, loomId);
    if (!_apply((g) => Engine.levelUpCard(g, loomId))) return false;
    _feedback(promote ? Sfx.milestone : Sfx.helper, strong: true);
    final card = HelperCards.of(game, loomId);
    unawaited(
      _s.analytics.logEvent(ContentEvents.cardLevelUp, {
        'loom_id': loomId,
        'level': card.level,
        'rarity': card.rarity,
        'promoted': promote ? 1 : 0,
      }),
    );
    unawaited(_save());
    return true;
  }

  // ------------------------------------------------------------ missions

  void _refreshMissionsQuietly(DateTime now) {
    if (game.tutorialStep < GameState.tutorialDone) return;
    _apply((g) => Engine.refreshMissions(g, now));
  }

  /// Sets today's missions if the day changed (the sheet calls this when
  /// it opens).
  void refreshMissions() {
    if (state.loaded) _refreshMissionsQuietly(_now);
  }

  void claimMission({required bool weekly, required int index}) {
    final list = weekly ? game.missions.weekly : game.missions.daily;
    if (index < 0 || index >= list.length) return;
    final m = list[index];
    final reward = MissionRules.reward(game, m);
    final before = game;
    if (!_apply((g) => Engine.claimMission(g, weekly: weekly, index: index))) {
      return;
    }
    _revealCards(before, game, reward.cardRarity);
    _feedback(Sfx.claim, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.missionClaim, {
        'mission_id': m.templateId,
        'weekly': weekly ? 1 : 0,
      }),
    );
    unawaited(_save());
  }

  void claimDailyBonus() {
    if (!_apply(Engine.claimDailyBonus)) return;
    _feedback(Sfx.claim, strong: true);
    unawaited(_save());
  }

  /// Takes one reward of the Night Pass, or all that are reached; then it
  /// answers with every card that came, best first, for the sheet to show.
  List<GotCard> claimPass({int? step, bool midnight = false}) {
    final before = game;
    final from = PassRules.ready(before);
    if (!_apply(
      (g) => step == null
          ? PassRules.claimAll(g)
          : PassRules.claim(g, step, midnight: midnight),
    )) {
      return const [];
    }
    if (step != null) {
      final r = NightPass.gift(step, midnight: midnight);
      if (r.cards > 0) _revealCards(before, game, r.cardRarity);
    }
    _feedback(Sfx.claim, strong: true);
    unawaited(
      _s.analytics.logEvent(Events.passClaim, {
        'step': step ?? PassRules.reached(game.launch.pass),
        'count': from - PassRules.ready(game),
        'season': game.launch.pass.season,
      }),
    );
    unawaited(_save());
    return step == null ? _passCards(before) : const [];
  }

  /// The same steps once more, one at a time, to tell the cards apart.
  static List<GotCard> _passCards(GameState before) {
    final sum = <(String, Rarity), (int, bool)>{};
    var g = before;
    for (var i = 1; i <= PassRules.reached(before.launch.pass); i++) {
      for (final midnight in [false, true]) {
        final next = PassRules.claim(g, i, midnight: midnight);
        final rarity = NightPass.gift(i, midnight: midnight).cardRarity;
        for (final (id, n, fresh) in _cardsGained(g, next, rarity)) {
          final was = sum[(id, rarity)] ?? (0, false);
          sum[(id, rarity)] = (was.$1 + n, was.$2 || fresh);
        }
        g = next;
      }
    }
    return [
      for (final MapEntry(key: (id, rarity), value: (n, fresh)) in sum.entries)
        GotCard(id, rarity, n, fresh: fresh),
    ]..sort((a, b) => b.rarity.index - a.rarity.index);
  }

  void openWeeklyChest() {
    final k = game.missions.chestSteps;
    final before = game;
    if (!_apply(Engine.openWeeklyChest)) return;
    _revealCards(before, game, MissionPool.weeklyChest[k].reward.cardRarity);
    _feedback(Sfx.chestOpen, strong: true);
    unawaited(_save());
  }

  // --------------------------------------------------------- commissions

  void claimCommission(int slot) {
    if (slot < 0 || slot >= game.commissions.length) return;
    final c = game.commissions[slot];
    final before = game;
    if (!_apply((g) => Engine.claimCommission(g, slot, _now))) return;
    _revealCards(before, game, c.reward.cardRarity);
    _feedback(Sfx.claim, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.commissionClaim, {
        'kind': c.kind.name,
        'shards': c.reward.shards,
      }),
    );
    unawaited(_save());
  }

  // ------------------------------------------------ lucid and high tide

  void tapLucid() {
    final before = game;
    if (!_apply((g) => Engine.tapLucid(g, _now))) return;
    _revealCards(before, game, Lucid.reward.cardRarity);
    _feedback(Sfx.milestone, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.lucidTap, {
        'caught': game.stats.lucidCaught,
      }),
    );
  }

  void collectHighTide() {
    if (!_apply((g) => Engine.collectHighTide(g, _now))) return;
    _feedback(Sfx.collect, strong: true);
    unawaited(
      _s.analytics.logEvent(ContentEvents.highTide, {
        'count': game.stats.highTides,
      }),
    );
  }

  // ----------------------------------------------------------- dream jar

  /// Buys the `dream_jar` consumable; granted by the purchase flow.
  Future<void> buyDreamJar() async {
    if (!Engine.canOpenDreamJar(game)) return;
    await buyProduct(DreamJar.productId);
  }

  // -------------------------------------------------------------- events

  /// The real event's progress while a debug preview runs.
  EventProgress? _stashedEvent;
  Duration _eventOffset = Duration.zero;

  /// The time the event screen runs on: now, or during a debug preview a
  /// moment inside the next event's window.
  DateTime get eventNow => _now.add(_eventOffset);

  /// Debug builds only: runs the next event now, on a throwaway copy of
  /// its progress (the real one is restored and saved as it was).
  void setEventPreview(bool on) {
    if (!kDebugMode || !state.loaded || on == state.eventPreview) return;
    if (on) {
      final now = _now;
      final e = Engine.activeEvent(now, game) ?? EventRules.upcoming(now);
      _stashedEvent = game.event;
      // An hour into the event, so its clock reads like a real day one.
      _eventOffset = Duration(
        milliseconds: e.startMs + 3600000 - now.millisecondsSinceEpoch,
      );
      state = state.copyWith(eventPreview: true);
      _set(EventRules.tick(game.copyWith(clearEvent: true), 0, eventNow));
    } else {
      final real = _stashedEvent;
      _stashedEvent = null;
      _eventOffset = Duration.zero;
      _set(game.copyWith(event: real, clearEvent: real == null));
      state = state.copyWith(eventPreview: false);
    }
  }

  /// The cards of a spin wait until the wheel stands still.
  VoidCallback? _wheelCards;

  /// Spins the Lantern Wheel, for an ad with [ad]; the field it lands on,
  /// or null. The prize is paid at once: closing the game loses nothing.
  Future<int?> spinWheel({bool ad = false}) async {
    wheelStopped();
    var before = game;
    var field = WeekRules.next(before);
    if (ad) {
      final paid = await _offerFor(AdPlacement.wheelSpin, null, (g) {
        before = g;
        field = WeekRules.next(g);
        return WeekRules.adSpin(g, _now);
      });
      if (!paid) return null;
    } else if (!_apply((g) => WeekRules.spin(g, _now))) {
      return null;
    }
    final after = game;
    _wheelCards = () =>
        _revealCards(before, after, Week.wheel[field].reward.cardRarity);
    unawaited(
      _s.analytics.logEvent(Events.wheelSpin, {
        'field': field,
        'ad': ad ? 1 : 0,
      }),
    );
    unawaited(_save());
    return field;
  }

  /// The wheel stands still: now the cards may show.
  void wheelStopped() {
    final show = _wheelCards;
    if (show == null || _disposed) return;
    _wheelCards = null;
    _feedback(Sfx.chestOpen, strong: true);
    show();
  }

  /// Joins the running event if the ticker hasn't yet.
  void joinEvent() => _apply((g) => EventRules.tick(g, 0, eventNow));

  /// The event pays double for half an hour of play, for an ad.
  Future<bool> festivalHaste() async =>
      EventRules.canHaste(game, eventNow) &&
      await _offerFor(
        AdPlacement.festivalHaste,
        null,
        (g) => EventRules.takeHaste(g, eventNow),
      );

  void eventTapLoom(int i) {
    if (_apply((g) => Engine.eventTapLoom(g, i, eventNow))) {
      _feedback(Sfx.tap);
    }
  }

  void eventBuyLevels(int i, int count) {
    if (_apply((g) => Engine.eventBuyLevels(g, i, count, eventNow))) {
      _feedback(Sfx.buy);
    }
  }

  void eventHireHelper(int i) {
    if (_apply((g) => Engine.eventHireHelper(g, i, eventNow))) {
      _feedback(Sfx.helper, strong: true);
      unawaited(_save());
    }
  }

  void closeDiary() => state = state.copyWith(diaryPage: -1);

  void logJournal(String section) {
    _screen = section;
    unawaited(
      _s.analytics.logEvent(ContentEvents.journalOpen, {'section': section}),
    );
  }

  // ------------------------------------------------------------ purchases

  /// Play's purchase sheet is being opened. A second tap meanwhile would
  /// start a second flow, which Play refuses with an error message (or,
  /// for a product just bought, "already owned").
  bool _buying = false;
  bool _reloadingProducts = false;

  /// Loads the store's products again (the shop's Retry on "Store
  /// unavailable"). A double tap loads once.
  Future<void> reloadProducts() async {
    if (_reloadingProducts || _disposed) return;
    _reloadingProducts = true;
    state = state.copyWith(storeDown: false);
    try {
      _priced(
        await _s.billing.available
            ? await _s.billing.loadProducts(Engine.allProducts)
            : const [],
      );
    } catch (e, st) {
      _priced(const []);
      unawaited(_s.analytics.recordError(e, st, reason: 'billing_reload'));
    } finally {
      _reloadingProducts = false;
    }
  }

  /// The prices Play sent, or none: those from before stay then.
  void _priced(List<ProductInfo> products) {
    if (_disposed) return;
    state = products.isEmpty
        ? state.copyWith(storeDown: true)
        : state.copyWith(
            products: {for (final p in products) p.id: p},
            storeDown: false,
          );
  }

  Future<void> buyProduct(String id) async {
    if (_buying) return;
    // The season moved on under an open sheet: its offers are drawn anew.
    if (NightPass.products.contains(id) &&
        PassRules.running(game) &&
        !PassRules.offers(game, _now).contains(id)) {
      state = state.copyWith();
      return;
    }
    _buying = true;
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
    } finally {
      _buying = false;
    }
    if (_disposed) return;
    if (!started) {
      _say(Messages.billingUnavailable, answers: true);
      unawaited(
        _s.analytics.logEvent(Events.purchaseFailed, {
          'product_id': id,
          'reason': 'unavailable',
        }),
      );
    }
  }

  /// Counts purchase events that changed the game, so Restore can tell
  /// whether it found anything (the game itself changes with every tick).
  int _purchaseChanges = 0;

  Future<void> restorePurchases() async {
    try {
      final before = _purchaseChanges;
      await _s.billing.restore();
      // Restored events arrive on the stream; give them a moment.
      await Future<void>.delayed(Duration.zero);
      if (_disposed) return;
      _say(
        _purchaseChanges == before
            ? Messages.nothingToRestore
            : Messages.restored,
        answers: true,
      );
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'restore'));
      if (!_disposed) _say(Messages.billingUnavailable, answers: true);
    }
  }

  Future<void> _onPurchase(PurchaseEvent e) async {
    if (_disposed || !state.loaded) return;
    final pending = {...state.pendingProducts}..remove(e.productId);
    // Owned now, however it arrived (a pending payment that completed can
    // come back through Restore): it is no longer waiting.
    if (e.status == PurchaseStatus.restored &&
        pending.length != state.pendingProducts.length) {
      state = state.copyWith(pendingProducts: pending);
    }
    switch (e.status) {
      case PurchaseStatus.purchased:
        final before = game;
        _set(Engine.grantPurchase(before, e.productId, e.token, _now));
        if (!identical(before, game)) _purchaseChanges++;
        _revealCards(before, game, DreamJar.bonusCard);
        state = state.copyWith(pendingProducts: pending);
        final changed = !identical(before, game);
        // Saved before Play is told, even for a repeat token whose first
        // grant may not have reached the disk.
        final saved = await _save();
        if (_disposed) return;
        if (changed) {
          _feedback(Sfx.purchase, strong: true);
          _say(Messages.purchaseDone, answers: true);
          unawaited(
            _s.analytics.logEvent(Events.purchaseDone, {
              'product_id': e.productId,
            }),
          );
          _updatePayerProperties();
        }
        // Acknowledge or consume straight away, even for a repeat token,
        // so Play never refunds a purchase the player received. Not if the
        // grant couldn't be saved: a consumed purchase that isn't on disk
        // is lost if the app dies now, while an open one comes back from
        // restore at the next launch.
        if (saved) await _complete(e);
      case PurchaseStatus.restored
          when Balance.consumableProducts.contains(e.productId) ||
              !e.acknowledged:
        // An unconsumed consumable (e.g. the app died before consuming
        // it), or a one-time product Play hasn't acknowledged yet (paid
        // while the app was closed), comes back from restore: it was never
        // granted, so grant it in full once by token, then complete it.
        final before = game;
        _set(Engine.grantPurchase(before, e.productId, e.token, _now));
        if (!identical(before, game)) _purchaseChanges++;
        _revealCards(before, game, DreamJar.bonusCard);
        final saved = await _save();
        if (_disposed) return;
        if (!identical(before, game)) {
          _say(Messages.purchaseDone, answers: true);
        }
        if (saved) await _complete(e);
      case PurchaseStatus.restored:
        final before = game;
        _set(Engine.restoreOwned(before, [e.productId]));
        if (!identical(before, game)) _purchaseChanges++;
        final saved = await _save();
        if (_disposed) return;
        if (!identical(before, game)) {
          _say(Messages.restored, answers: true);
          _updatePayerProperties();
        }
        if (saved) await _complete(e);
      case PurchaseStatus.pending:
        state = state.copyWith(
          pendingProducts: {...state.pendingProducts, e.productId},
        );
        _say(Messages.purchasePending, answers: true);
      case PurchaseStatus.cancelled:
        state = state.copyWith(pendingProducts: pending);
        _say(Messages.purchaseCancelled, answers: true);
        unawaited(
          _s.analytics.logEvent(Events.purchaseFailed, {
            'product_id': e.productId,
            'reason': 'cancelled',
          }),
        );
      case PurchaseStatus.error:
        state = state.copyWith(pendingProducts: pending);
        _say(Messages.purchaseFailed, answers: true);
        unawaited(
          _s.analytics.logEvent(Events.purchaseFailed, {
            'product_id': e.productId,
            'reason': analyticsText(e.message ?? 'error'),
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
  /// A call while a sync runs joins that sync, so a caller that needs its
  /// result (Share needs the code) waits for it rather than finding none.
  Future<void> syncInvites({bool firstLaunch = false}) {
    if (_disposed || !state.loaded) return Future.value();
    return _inviteSync ??= _syncInvites(firstLaunch)
        .whenComplete(() => _inviteSync = null);
  }

  Future<void> _syncInvites(bool firstLaunch) async {
    try {
      final inv = _s.invites;
      if (game.invite.myCode == null) {
        final code = await inv.ensureCode();
        if (_disposed) return;
        if (code != null) {
          _set(game.copyWith(invite: game.invite.copyWith(myCode: code)));
        }
      }
      // With 1.7 the social side hands codes in (staged rewards).
      if (firstLaunch &&
          !Social.on &&
          game.invite.appliedCode == null &&
          Engine.canEnterInviteCode(game, _now)) {
        final ref = await inv.installReferrerCode();
        if (_disposed) return;
        final code = ref == null ? null : normaliseInviteCode(ref);
        if (code != null && code != game.invite.myCode) {
          _set(game.copyWith(invite: game.invite.copyWith(appliedCode: code)));
          unawaited(
            _s.analytics.logEvent(Events.inviteCodeApplied, {'source': 'link'}),
          );
        }
      }
      final pending = game.invite.appliedCode;
      if (!Social.on && pending != null && !game.invite.codeConfirmed) {
        final r = await inv.applyCode(pending, InviteSource.link);
        if (_disposed) return;
        _handleApplyResult(r, quiet: true);
      }
      if (game.growth.level >= Balance.inviteTownLevel &&
          !game.invite.firstDawnReported) {
        await inv.reportFirstDawn();
        if (_disposed) return;
        _set(
          game.copyWith(invite: game.invite.copyWith(firstDawnReported: true)),
        );
      }
      final status = await inv.status();
      if (_disposed) return;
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
    }
  }

  void _handleApplyResult(ApplyCodeResult r, {bool quiet = false}) {
    final inv = game.invite;
    switch (r) {
      case ApplyCodeResult.ok:
        _set(game.copyWith(invite: inv.copyWith(codeConfirmed: true)));
        if (!quiet) _say(Messages.codeOk, answers: true);
      case ApplyCodeResult.queued:
        if (!quiet) _say(Messages.codeQueued, answers: true);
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
          }, answers: true);
        }
    }
  }

  /// A code typed in Settings (first 7 days only).
  Future<void> enterInviteCode(String text) async {
    if (!Engine.canEnterInviteCode(game, _now)) {
      _say(Messages.codeClosed, answers: true);
      return;
    }
    final code = normaliseInviteCode(text);
    if (code == null) {
      _say(Messages.codeInvalid, answers: true);
      return;
    }
    if (code == game.invite.myCode) {
      _say(Messages.codeOwn, answers: true);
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
    if (_disposed) return;
    _handleApplyResult(r);
    await _save();
  }

  /// The Friends sheet's Retry: says so when there is still no code.
  Future<void> retryInviteCode() async {
    await syncInvites();
    if (_disposed || game.invite.myCode != null) return;
    _say(
      'Still no connection. Check your internet and try again.',
      answers: true,
    );
  }

  /// The store page, carrying this player's code to whoever installs.
  String inviteLink() => '${_s.storeUrl}&referrer=${game.invite.myCode ?? ''}';

  String inviteMessage() {
    final code = game.invite.myCode ?? '';
    final url = inviteLink();
    if (Social.on) {
      return tr(
        'Come and dream with me in Dreamloom! My code is {0}. We’ll be friends in the game, and both get gifts as you play: {1}',
        [code, url],
      );
    }
    return tr(
      'I’m spinning dreams for a sleeping town in Dreamloom. Join with my code {0} and we both get a gift once your town has grown: {1}',
      [code, url],
    );
  }

  Future<void> shareInvite() async {
    if (game.invite.myCode == null) {
      await syncInvites();
      if (_disposed) return;
      if (game.invite.myCode == null) {
        _say(
          'You’re offline. Your invite code will appear when you’re back online.',
          answers: true,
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

  void _applyAudio(Settings st) {
    _s.audio
      ..enabled = st.sound
      ..volume = st.soundVolume;
    _s.music
      ..musicEnabled = st.music
      ..soundEnabled = st.sound
      ..setVolumes(music: st.musicVolume, sound: st.soundVolume);
  }

  /// [save] is off while a slider is still being dragged.
  void updateSettings(Settings Function(Settings) change, {bool save = true}) {
    final next = change(game.settings);
    _set(game.copyWith(settings: next));
    _applyAudio(next);
    if (save) unawaited(_save());
  }

  bool get privacyOptionsRequired => _s.consent.privacyOptionsRequired;

  Future<void> showPrivacyOptions() async {
    await _s.consent.showPrivacyOptions();
    await _initAds();
  }

  /// Deletes the save and starts a brand-new game. Purchases come back
  /// through restore.
  Future<void> deleteSave() async {
    // Switch to the new game first: an autosave that runs while the files
    // are being deleted must not write the old town back.
    _skipped = 0;
    _dive = null;
    final fresh = GameState.initial(_now.millisecondsSinceEpoch);
    _stashedEvent = null;
    _eventOffset = Duration.zero;
    state = AppModel(
      game: fresh,
      products: state.products,
      storeDown: state.storeDown,
    );
    // The fresh game's settings: sound on, even if the old game had it off.
    _applyAudio(fresh.settings);
    try {
      await _s.save.deleteAll();
    } catch (e, st) {
      // The fresh game is written over the old one below all the same.
      unawaited(_s.analytics.recordError(e, st, reason: 'save_delete'));
    }
    await _save();
    try {
      await _s.billing.restore();
    } catch (e, st) {
      unawaited(_s.analytics.recordError(e, st, reason: 'restore'));
    }
  }
}

class PurchaseFailure implements Exception {
  PurchaseFailure(this.productId, this.message);

  final String productId;
  final String? message;

  @override
  String toString() => 'Purchase of $productId failed: ${message ?? 'error'}';
}

/// Firebase drops (or cuts) event parameter strings over 100 characters,
/// and Play's error messages can be longer.
String analyticsText(String text) =>
    text.length <= 100 ? text : text.substring(0, 100);

/// Player-facing rarity name.
String rarityName(Rarity r) => switch (r) {
  Rarity.common => 'Common',
  Rarity.rare => 'Rare',
  Rarity.epic => 'Epic',
  Rarity.legendary => 'Legendary',
};

/// "10 stars, 5 shards, 1 rare card".
String rewardText(Reward r) {
  final parts = [
    if (r.stars > 0) gemWords(r.stars),
    if (r.shards > 0)
      r.shards == 1 ? tr('1 shard') : tr('{0} shards', [r.shards]),
    if (r.cards > 0)
      tr('{0} {1} card{2}', [
        r.cards,
        rarityName(r.cardRarity).toLowerCase(),
        r.cards > 1 ? 's' : '',
      ]),
  ];
  return parts.isEmpty ? 'Nothing' : parts.join(', ');
}
