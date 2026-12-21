import '../../config/balance.dart';

/// The save format version written by this build. Bump it and add a
/// migration in save_migrations.dart whenever the JSON shape changes.
const int currentSchemaVersion = 1;

double _d(Object? v, [double fallback = 0]) =>
    v is num ? v.toDouble() : fallback;
int _i(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
bool _b(Object? v, [bool fallback = false]) => v is bool ? v : fallback;
Set<String> _set(Object? v) =>
    v is List ? v.whereType<String>().toSet() : <String>{};

/// Per-loom progress.
class LoomState {
  const LoomState({
    this.level = 0,
    this.progress = 0,
    this.running = false,
    this.hasHelper = false,
    this.upgrades = 0,
  });

  /// Levels owned; 0 means the loom is still locked.
  final int level;

  /// Seconds into the current cycle.
  final double progress;

  /// Whether a manual (no helper) cycle is under way.
  final bool running;
  final bool hasHelper;

  /// Loom upgrades bought, 0 to 3.
  final int upgrades;

  bool get owned => level > 0;

  LoomState copyWith({
    int? level,
    double? progress,
    bool? running,
    bool? hasHelper,
    int? upgrades,
  }) => LoomState(
    level: level ?? this.level,
    progress: progress ?? this.progress,
    running: running ?? this.running,
    hasHelper: hasHelper ?? this.hasHelper,
    upgrades: upgrades ?? this.upgrades,
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'progress': progress,
    'running': running,
    'hasHelper': hasHelper,
    'upgrades': upgrades,
  };

  factory LoomState.fromJson(Map<String, Object?> json) => LoomState(
    level: _i(json['level']),
    progress: _d(json['progress']),
    running: _b(json['running']),
    hasHelper: _b(json['hasHelper']),
    upgrades: _i(json['upgrades']),
  );

  @override
  bool operator ==(Object other) =>
      other is LoomState &&
      other.level == level &&
      other.progress == progress &&
      other.running == running &&
      other.hasHelper == hasHelper &&
      other.upgrades == upgrades;

  @override
  int get hashCode =>
      Object.hash(level, progress, running, hasHelper, upgrades);
}

/// Player-facing preferences, saved with the game.
class Settings {
  const Settings({
    this.sound = true,
    this.music = true,
    this.haptics = true,
    this.scientific = false,
  });

  final bool sound;
  final bool music;
  final bool haptics;
  final bool scientific;

  Settings copyWith({
    bool? sound,
    bool? music,
    bool? haptics,
    bool? scientific,
  }) => Settings(
    sound: sound ?? this.sound,
    music: music ?? this.music,
    haptics: haptics ?? this.haptics,
    scientific: scientific ?? this.scientific,
  );

  Map<String, Object?> toJson() => {
    'sound': sound,
    'music': music,
    'haptics': haptics,
    'scientific': scientific,
  };

  factory Settings.fromJson(Map<String, Object?> json) => Settings(
    sound: _b(json['sound'], true),
    music: _b(json['music'], true),
    haptics: _b(json['haptics'], true),
    scientific: _b(json['scientific']),
  );

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.sound == sound &&
      other.music == music &&
      other.haptics == haptics &&
      other.scientific == scientific;

  @override
  int get hashCode => Object.hash(sound, music, haptics, scientific);
}

/// Invite-a-friend progress as last reported by the server.
class InviteState {
  const InviteState({
    this.myCode,
    this.appliedCode,
    this.friendsQualified = 0,
    this.friendsRewarded = 0,
    this.inviteeGiftClaimed = false,
    this.codeConfirmed = false,
    this.firstDawnReported = false,
  });

  /// This player's own code, once the server created it.
  final String? myCode;

  /// The code this player entered (or got from the install link).
  final String? appliedCode;

  /// Friends who reached their first Dawn.
  final int friendsQualified;

  /// Friends whose rewards have been granted locally.
  final int friendsRewarded;

  /// Whether this player's own "joined with a code" gift was granted.
  final bool inviteeGiftClaimed;

  /// Whether the server accepted [appliedCode]. Until then the request is
  /// queued and retried.
  final bool codeConfirmed;

  /// Whether the server has been told about this player's first Dawn.
  final bool firstDawnReported;

  InviteState copyWith({
    String? myCode,
    String? appliedCode,
    int? friendsQualified,
    int? friendsRewarded,
    bool? inviteeGiftClaimed,
    bool? codeConfirmed,
    bool? firstDawnReported,
    bool clearAppliedCode = false,
  }) => InviteState(
    myCode: myCode ?? this.myCode,
    appliedCode: clearAppliedCode ? null : appliedCode ?? this.appliedCode,
    friendsQualified: friendsQualified ?? this.friendsQualified,
    friendsRewarded: friendsRewarded ?? this.friendsRewarded,
    inviteeGiftClaimed: inviteeGiftClaimed ?? this.inviteeGiftClaimed,
    codeConfirmed: codeConfirmed ?? this.codeConfirmed,
    firstDawnReported: firstDawnReported ?? this.firstDawnReported,
  );

  Map<String, Object?> toJson() => {
    'myCode': myCode,
    'appliedCode': appliedCode,
    'friendsQualified': friendsQualified,
    'friendsRewarded': friendsRewarded,
    'inviteeGiftClaimed': inviteeGiftClaimed,
    'codeConfirmed': codeConfirmed,
    'firstDawnReported': firstDawnReported,
  };

  factory InviteState.fromJson(Map<String, Object?> json) => InviteState(
    myCode: json['myCode'] as String?,
    appliedCode: json['appliedCode'] as String?,
    friendsQualified: _i(json['friendsQualified']),
    friendsRewarded: _i(json['friendsRewarded']),
    inviteeGiftClaimed: _b(json['inviteeGiftClaimed']),
    codeConfirmed: _b(json['codeConfirmed']),
    firstDawnReported: _b(json['firstDawnReported']),
  );

  @override
  bool operator ==(Object other) =>
      other is InviteState &&
      other.myCode == myCode &&
      other.appliedCode == appliedCode &&
      other.friendsQualified == friendsQualified &&
      other.friendsRewarded == friendsRewarded &&
      other.inviteeGiftClaimed == inviteeGiftClaimed &&
      other.codeConfirmed == codeConfirmed &&
      other.firstDawnReported == firstDawnReported;

  @override
  int get hashCode => Object.hash(
    myCode,
    appliedCode,
    friendsQualified,
    friendsRewarded,
    inviteeGiftClaimed,
    codeConfirmed,
    firstDawnReported,
  );
}

/// Counters used for achievements and analytics.
class Stats {
  const Stats({
    this.taps = 0,
    this.nightmaresChased = 0,
    this.upgradesBought = 0,
    this.bestChestStreak = 0,
  });

  final int taps;
  final int nightmaresChased;

  /// Loom upgrades bought over the whole game (not reset at Dawn).
  final int upgradesBought;
  final int bestChestStreak;

  Stats copyWith({
    int? taps,
    int? nightmaresChased,
    int? upgradesBought,
    int? bestChestStreak,
  }) => Stats(
    taps: taps ?? this.taps,
    nightmaresChased: nightmaresChased ?? this.nightmaresChased,
    upgradesBought: upgradesBought ?? this.upgradesBought,
    bestChestStreak: bestChestStreak ?? this.bestChestStreak,
  );

  Map<String, Object?> toJson() => {
    'taps': taps,
    'nightmaresChased': nightmaresChased,
    'upgradesBought': upgradesBought,
    'bestChestStreak': bestChestStreak,
  };

  factory Stats.fromJson(Map<String, Object?> json) => Stats(
    taps: _i(json['taps']),
    nightmaresChased: _i(json['nightmaresChased']),
    upgradesBought: _i(json['upgradesBought']),
    bestChestStreak: _i(json['bestChestStreak']),
  );

  @override
  bool operator ==(Object other) =>
      other is Stats &&
      other.taps == taps &&
      other.nightmaresChased == nightmaresChased &&
      other.upgradesBought == upgradesBought &&
      other.bestChestStreak == bestChestStreak;

  @override
  int get hashCode =>
      Object.hash(taps, nightmaresChased, upgradesBought, bestChestStreak);
}

/// The complete saved game. Immutable; the engine returns new copies.
class GameState {
  GameState({
    this.schemaVersion = currentSchemaVersion,
    required this.looms,
    this.dreamlight = 0,
    this.totalEarned = 0,
    this.runEarned = 0,
    this.moonstones = 0,
    this.stars = 0,
    this.dawnCount = 0,
    this.globalUpgrades = 0,
    this.offlineCapLevel = 0,
    this.boostEndMs = 0,
    this.lastSeenMs = 0,
    this.installMs = 0,
    this.lastDawnMs = 0,
    this.chestLastDay = -1,
    this.chestStreak = 0,
    this.starterPackDeadlineMs,
    this.removeAds = false,
    this.goldenLoom = false,
    this.starterPackBought = false,
    Set<String>? grantedTokens,
    Set<String>? claimedAchievements,
    Set<String>? hintsSeen,
    this.tutorialStep = 0,
    this.nightmareTimer = Balance.nightmareMinSeconds,
    this.nightmareLeft = 0,
    this.nightmareCount = 0,
    this.adDay = -1,
    this.freeStarAdsToday = 0,
    this.nightmareAdsToday = 0,
    this.stats = const Stats(),
    this.invite = const InviteState(),
    this.settings = const Settings(),
  }) : grantedTokens = grantedTokens ?? const {},
       claimedAchievements = claimedAchievements ?? const {},
       hintsSeen = hintsSeen ?? const {};

  /// A brand-new game started at [nowMs].
  factory GameState.initial(int nowMs) => GameState(
    looms: [
      for (var i = 0; i < Balance.looms.length; i++)
        LoomState(level: i == 0 ? Balance.startingFirstLoomLevel : 0),
    ],
    dreamlight: Balance.startingDreamlight,
    lastSeenMs: nowMs,
    installMs: nowMs,
    lastDawnMs: nowMs,
  );

  final int schemaVersion;
  final List<LoomState> looms;

  /// Soft currency; resets at Dawn.
  final double dreamlight;

  /// All dreamlight earned since install (E in the moonstone formula).
  final double totalEarned;

  /// Dreamlight earned since the last Dawn.
  final double runEarned;
  final int moonstones;
  final int stars;
  final int dawnCount;
  final int globalUpgrades;
  final int offlineCapLevel;
  final int boostEndMs;
  final int lastSeenMs;
  final int installMs;
  final int lastDawnMs;

  /// Local day index of the last chest claim, -1 if never.
  final int chestLastDay;

  /// Chest days claimed in the current streak (0 to 7).
  final int chestStreak;

  /// When the starter pack offer ends; null until the tutorial finishes.
  final int? starterPackDeadlineMs;
  final bool removeAds;
  final bool goldenLoom;
  final bool starterPackBought;

  /// Purchase tokens already granted, so nothing is granted twice.
  final Set<String> grantedTokens;
  final Set<String> claimedAchievements;
  final Set<String> hintsSeen;

  /// 0 to 4 while the tutorial runs; [tutorialDone] once finished.
  final int tutorialStep;

  /// Seconds until the next nightmare appears.
  final double nightmareTimer;

  /// Seconds left before the visible nightmare fades; 0 when none.
  final double nightmareLeft;

  /// Nightmares that have appeared so far (for the every-5th ad offer).
  final int nightmareCount;

  /// Local day the daily ad counters belong to.
  final int adDay;
  final int freeStarAdsToday;
  final int nightmareAdsToday;
  final Stats stats;
  final InviteState invite;
  final Settings settings;

  static const int tutorialDone = 5;

  bool get nightmareVisible => nightmareLeft > 0;

  GameState copyWith({
    int? schemaVersion,
    List<LoomState>? looms,
    double? dreamlight,
    double? totalEarned,
    double? runEarned,
    int? moonstones,
    int? stars,
    int? dawnCount,
    int? globalUpgrades,
    int? offlineCapLevel,
    int? boostEndMs,
    int? lastSeenMs,
    int? installMs,
    int? lastDawnMs,
    int? chestLastDay,
    int? chestStreak,
    int? starterPackDeadlineMs,
    bool? removeAds,
    bool? goldenLoom,
    bool? starterPackBought,
    Set<String>? grantedTokens,
    Set<String>? claimedAchievements,
    Set<String>? hintsSeen,
    int? tutorialStep,
    double? nightmareTimer,
    double? nightmareLeft,
    int? nightmareCount,
    int? adDay,
    int? freeStarAdsToday,
    int? nightmareAdsToday,
    Stats? stats,
    InviteState? invite,
    Settings? settings,
  }) => GameState(
    schemaVersion: schemaVersion ?? this.schemaVersion,
    looms: looms ?? this.looms,
    dreamlight: dreamlight ?? this.dreamlight,
    totalEarned: totalEarned ?? this.totalEarned,
    runEarned: runEarned ?? this.runEarned,
    moonstones: moonstones ?? this.moonstones,
    stars: stars ?? this.stars,
    dawnCount: dawnCount ?? this.dawnCount,
    globalUpgrades: globalUpgrades ?? this.globalUpgrades,
    offlineCapLevel: offlineCapLevel ?? this.offlineCapLevel,
    boostEndMs: boostEndMs ?? this.boostEndMs,
    lastSeenMs: lastSeenMs ?? this.lastSeenMs,
    installMs: installMs ?? this.installMs,
    lastDawnMs: lastDawnMs ?? this.lastDawnMs,
    chestLastDay: chestLastDay ?? this.chestLastDay,
    chestStreak: chestStreak ?? this.chestStreak,
    starterPackDeadlineMs: starterPackDeadlineMs ?? this.starterPackDeadlineMs,
    removeAds: removeAds ?? this.removeAds,
    goldenLoom: goldenLoom ?? this.goldenLoom,
    starterPackBought: starterPackBought ?? this.starterPackBought,
    grantedTokens: grantedTokens ?? this.grantedTokens,
    claimedAchievements: claimedAchievements ?? this.claimedAchievements,
    hintsSeen: hintsSeen ?? this.hintsSeen,
    tutorialStep: tutorialStep ?? this.tutorialStep,
    nightmareTimer: nightmareTimer ?? this.nightmareTimer,
    nightmareLeft: nightmareLeft ?? this.nightmareLeft,
    nightmareCount: nightmareCount ?? this.nightmareCount,
    adDay: adDay ?? this.adDay,
    freeStarAdsToday: freeStarAdsToday ?? this.freeStarAdsToday,
    nightmareAdsToday: nightmareAdsToday ?? this.nightmareAdsToday,
    stats: stats ?? this.stats,
    invite: invite ?? this.invite,
    settings: settings ?? this.settings,
  );

  /// Returns a copy with loom [index] replaced.
  GameState withLoom(int index, LoomState loom) {
    final list = List<LoomState>.of(looms);
    list[index] = loom;
    return copyWith(looms: List.unmodifiable(list));
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'looms': [for (final l in looms) l.toJson()],
    'dreamlight': dreamlight,
    'totalEarned': totalEarned,
    'runEarned': runEarned,
    'moonstones': moonstones,
    'stars': stars,
    'dawnCount': dawnCount,
    'globalUpgrades': globalUpgrades,
    'offlineCapLevel': offlineCapLevel,
    'boostEndMs': boostEndMs,
    'lastSeenMs': lastSeenMs,
    'installMs': installMs,
    'lastDawnMs': lastDawnMs,
    'chestLastDay': chestLastDay,
    'chestStreak': chestStreak,
    'starterPackDeadlineMs': starterPackDeadlineMs,
    'removeAds': removeAds,
    'goldenLoom': goldenLoom,
    'starterPackBought': starterPackBought,
    'grantedTokens': grantedTokens.toList()..sort(),
    'claimedAchievements': claimedAchievements.toList()..sort(),
    'hintsSeen': hintsSeen.toList()..sort(),
    'tutorialStep': tutorialStep,
    'nightmareTimer': nightmareTimer,
    'nightmareLeft': nightmareLeft,
    'nightmareCount': nightmareCount,
    'adDay': adDay,
    'freeStarAdsToday': freeStarAdsToday,
    'nightmareAdsToday': nightmareAdsToday,
    'stats': stats.toJson(),
    'invite': invite.toJson(),
    'settings': settings.toJson(),
  };

  /// Reads a save already migrated to [currentSchemaVersion]. Missing or
  /// malformed fields fall back to safe defaults; the loom list is always
  /// padded or trimmed to the number of looms in [Balance.looms].
  factory GameState.fromJson(Map<String, Object?> json) {
    final rawLooms = json['looms'];
    final parsed = <LoomState>[
      if (rawLooms is List)
        for (final l in rawLooms)
          if (l is Map) LoomState.fromJson(l.cast<String, Object?>()),
    ];
    final looms = <LoomState>[
      for (var i = 0; i < Balance.looms.length; i++)
        i < parsed.length ? parsed[i] : const LoomState(),
    ];
    Map<String, Object?> sub(String key) {
      final v = json[key];
      return v is Map ? v.cast<String, Object?>() : const {};
    }

    return GameState(
      schemaVersion: currentSchemaVersion,
      looms: List.unmodifiable(looms),
      dreamlight: _d(json['dreamlight']),
      totalEarned: _d(json['totalEarned']),
      runEarned: _d(json['runEarned']),
      moonstones: _i(json['moonstones']),
      stars: _i(json['stars']),
      dawnCount: _i(json['dawnCount']),
      globalUpgrades: _i(json['globalUpgrades']),
      offlineCapLevel: _i(json['offlineCapLevel']),
      boostEndMs: _i(json['boostEndMs']),
      lastSeenMs: _i(json['lastSeenMs']),
      installMs: _i(json['installMs']),
      lastDawnMs: _i(json['lastDawnMs']),
      chestLastDay: _i(json['chestLastDay'], -1),
      chestStreak: _i(json['chestStreak']),
      starterPackDeadlineMs: json['starterPackDeadlineMs'] is num
          ? (json['starterPackDeadlineMs'] as num).toInt()
          : null,
      removeAds: _b(json['removeAds']),
      goldenLoom: _b(json['goldenLoom']),
      starterPackBought: _b(json['starterPackBought']),
      grantedTokens: _set(json['grantedTokens']),
      claimedAchievements: _set(json['claimedAchievements']),
      hintsSeen: _set(json['hintsSeen']),
      tutorialStep: _i(json['tutorialStep']),
      nightmareTimer: _d(json['nightmareTimer'], Balance.nightmareMinSeconds),
      nightmareLeft: _d(json['nightmareLeft']),
      nightmareCount: _i(json['nightmareCount']),
      adDay: _i(json['adDay'], -1),
      freeStarAdsToday: _i(json['freeStarAdsToday']),
      nightmareAdsToday: _i(json['nightmareAdsToday']),
      stats: Stats.fromJson(sub('stats')),
      invite: InviteState.fromJson(sub('invite')),
      settings: Settings.fromJson(sub('settings')),
    );
  }
}
