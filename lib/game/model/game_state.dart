import '../../config/balance.dart';
import '../../config/collections.dart';
import '../../config/moon_tree.dart';
import '../../config/islands.dart';
import '../../config/stations.dart';
import '../../config/test_tools.dart';
import '../../config/towns.dart';
import 'content_state.dart';
import 'islands_state.dart';
import 'launch_state.dart';
import 'bedtime_state.dart';
import 'homecoming_state.dart';
import 'week_state.dart';
import 'nights_state.dart';
import 'growth_state.dart';
import 'venues_state.dart';
import '../../config/venues.dart';
import 'social_state.dart';
import 'offers_state.dart';
import 'extras_state.dart';
import 'station_state.dart';

export 'content_state.dart';
export 'extras_state.dart';
export 'growth_state.dart';
export 'station_state.dart';

/// The save format version written by this build. Bump it and add a
/// migration in save_migrations.dart whenever the JSON shape changes.
const int currentSchemaVersion = 4;

// Save readers (see content_state.dart): never throw, never NaN or
// infinity, counts never negative.
double _d(Object? v, [double fallback = 0]) => readAmount(v, fallback);
int _i(Object? v, [int fallback = 0]) => readInt(v, fallback);
int _n(Object? v) => readCount(v);

/// A saved town index; anything out of range means the Village.
int _townIndex(Object? v) {
  final t = _i(v);
  return t >= 0 && t < Towns.all.length ? t : 0;
}

bool _b(Object? v, [bool fallback = false]) => v is bool ? v : fallback;
Set<String> _set(Object? v) =>
    v is List ? v.whereType<String>().toSet() : <String>{};

/// [_set] keeping only ids the game knows (unknown ones would inflate
/// counts such as "nodes owned" or "dreams found").
Set<String> _known(Object? v, bool Function(String id) known) =>
    _set(v).where(known).toSet();

final Set<String> _achievementIds = {
  for (final a in Balance.achievements) a.id,
};
final Set<String> _dreamIds = {for (final d in Collections.allDreams) d.id};

/// Per-loom progress.
class LoomState {
  const LoomState({
    this.level = 0,
    this.progress = 0,
    this.running = false,
    this.hasHelper = false,
    this.queued = 0,
    this.doneMs = 0,
    this.perfect = false,
    this.luckyMs = 0,
    this.rank = 0,
    this.since = 0,
    this.legacy = 0,
  });

  /// Levels owned; 0 means the loom is still locked.
  final int level;

  /// Seconds into the current cycle.
  final double progress;

  /// Whether a manual (no helper) cycle is under way.
  final bool running;
  final bool hasHelper;

  /// Spins tapped while the loom was busy, started one after another (at
  /// most StationState.maxQueue).
  final int queued;

  /// When the last hand spin ended (0: not yet), for perfect taps.
  final int doneMs;

  /// This spin was started right as the loom got ready: it pays more.
  final bool perfect;

  /// When a lucky spin last paid out here (0: never), for its golden puff.
  final int luckyMs;

  /// 0: the plot's first loom. After a merge the loom built here again is
  /// the [rank]th of its kind in town, stronger than all before (1.9).
  final int rank;

  /// The Town Level it was merged at, for the price of the next.
  final int since;

  /// What the looms that went into a landmark still spin on this plot
  /// (base value a second).
  final double legacy;

  bool get owned => level > 0;

  LoomState copyWith({
    int? level,
    double? progress,
    bool? running,
    bool? hasHelper,
    int? queued,
    int? doneMs,
    bool? perfect,
    int? luckyMs,
    int? rank,
    int? since,
    double? legacy,
  }) => LoomState(
    level: level ?? this.level,
    progress: progress ?? this.progress,
    running: running ?? this.running,
    hasHelper: hasHelper ?? this.hasHelper,
    queued: queued ?? this.queued,
    doneMs: doneMs ?? this.doneMs,
    perfect: perfect ?? this.perfect,
    luckyMs: luckyMs ?? this.luckyMs,
    rank: rank ?? this.rank,
    since: since ?? this.since,
    legacy: legacy ?? this.legacy,
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'progress': progress,
    'running': running,
    'hasHelper': hasHelper,
    'queued': queued,
    'doneMs': doneMs,
    'perfect': perfect,
    'luckyMs': luckyMs,
    if (rank > 0) 'rank': rank,
    if (since > 0) 'since': since,
    if (legacy > 0) 'legacy': legacy,
  };

  factory LoomState.fromJson(Map<String, Object?> json) => LoomState(
    level: _n(json['level']),
    progress: _d(json['progress']),
    running: _b(json['running']),
    hasHelper: _b(json['hasHelper']),
    queued: readIntIn(json['queued'], 0, StationState.maxQueue),
    doneMs: _n(json['doneMs']),
    perfect: _b(json['perfect']),
    luckyMs: _n(json['luckyMs']),
    rank: readIntIn(json['rank'], 0, 60),
    since: readIntIn(json['since'], 0, 60),
    legacy: _d(json['legacy']),
  );

  @override
  bool operator ==(Object other) =>
      other is LoomState &&
      other.queued == queued &&
      other.doneMs == doneMs &&
      other.perfect == perfect &&
      other.luckyMs == luckyMs &&
      other.rank == rank &&
      other.since == since &&
      other.legacy == legacy &&
      other.level == level &&
      other.progress == progress &&
      other.running == running &&
      other.hasHelper == hasHelper;

  @override
  int get hashCode => Object.hash(
    level,
    progress,
    running,
    hasHelper,
    queued,
    doneMs,
    perfect,
    luckyMs,
    rank,
    since,
    legacy,
  );
}

/// Player-facing preferences, saved with the game.
class Settings {
  const Settings({
    this.sound = true,
    this.music = true,
    this.haptics = true,
    this.scientific = false,
    this.goalChips = true,
    this.closedChips = const {},
    this.soundVolume = 1,
    this.musicVolume = 1,
    this.reducedMotion = false,
    this.batterySaver = false,
    this.largerText = false,
    this.confirmSpend = true,
    this.language = '',
    this.notifyAsked = false,
    this.notifyStorage = false,
    this.notifyTries = false,
    this.notifyEvents = false,
    this.notifyFriends = false,
    this.notifyTown = false,
    this.notifyIslands = false,
    this.notifyChest = false,
    this.leftHand = false,
    this.buyMode = 0,
  });

  final bool sound;
  final bool music;
  final bool haptics;
  final bool scientific;

  /// Whether the goal chips over the map show (dismissed ones still fold
  /// into the goals button).
  final bool goalChips;

  /// Map chips the player closed, by id, each with the content it showed
  /// then: it stays closed until that changes.
  final Map<String, String> closedChips;

  /// Volumes from 0 to 1 (1.5).
  final double soundVolume;
  final double musicVolume;

  /// Less motion inside the game, on top of the phone's own setting.
  final bool reducedMotion;

  /// Draws the town at 30 frames a second.
  final bool batterySaver;

  /// 1.2x text, on top of the phone's own font size.
  final bool largerText;

  /// Ask before a big spend of stars or moon shards.
  final bool confirmSpend;

  /// The language's code, or empty to follow the phone (1.5).
  final String language;

  /// Notifications: whether the game has asked, and what the player chose.
  final bool notifyAsked;
  final bool notifyStorage;
  final bool notifyTries;
  final bool notifyEvents;

  /// Friend requests and gifts, sent by the server (1.7).
  final bool notifyFriends;

  /// Finished buildings, and news from the islands and their folk (1.9).
  final bool notifyTown;
  final bool notifyIslands;
  final bool notifyChest;

  /// The bottom buttons of the town change sides (2.0).
  final bool leftHand;

  /// How much the card's Upgrade button buys: an index of BuyMode.
  final int buyMode;

  bool get anyNotifications =>
      notifyStorage ||
      notifyTries ||
      notifyEvents ||
      notifyTown ||
      notifyIslands ||
      notifyChest;

  Settings copyWith({
    bool? sound,
    bool? music,
    bool? haptics,
    bool? scientific,
    bool? goalChips,
    Map<String, String>? closedChips,
    double? soundVolume,
    double? musicVolume,
    bool? reducedMotion,
    bool? batterySaver,
    bool? largerText,
    bool? confirmSpend,
    String? language,
    bool? notifyAsked,
    bool? notifyStorage,
    bool? notifyTries,
    bool? notifyEvents,
    bool? notifyFriends,
    bool? notifyTown,
    bool? notifyIslands,
    bool? notifyChest,
    bool? leftHand,
    int? buyMode,
  }) => Settings(
    sound: sound ?? this.sound,
    music: music ?? this.music,
    haptics: haptics ?? this.haptics,
    scientific: scientific ?? this.scientific,
    goalChips: goalChips ?? this.goalChips,
    closedChips: closedChips ?? this.closedChips,
    soundVolume: soundVolume ?? this.soundVolume,
    musicVolume: musicVolume ?? this.musicVolume,
    reducedMotion: reducedMotion ?? this.reducedMotion,
    batterySaver: batterySaver ?? this.batterySaver,
    largerText: largerText ?? this.largerText,
    confirmSpend: confirmSpend ?? this.confirmSpend,
    language: language ?? this.language,
    notifyAsked: notifyAsked ?? this.notifyAsked,
    notifyStorage: notifyStorage ?? this.notifyStorage,
    notifyTries: notifyTries ?? this.notifyTries,
    notifyEvents: notifyEvents ?? this.notifyEvents,
    notifyFriends: notifyFriends ?? this.notifyFriends,
    notifyTown: notifyTown ?? this.notifyTown,
    notifyIslands: notifyIslands ?? this.notifyIslands,
    notifyChest: notifyChest ?? this.notifyChest,
    leftHand: leftHand ?? this.leftHand,
    buyMode: buyMode ?? this.buyMode,
  );

  Map<String, Object?> toJson() => {
    'sound': sound,
    'music': music,
    'haptics': haptics,
    'scientific': scientific,
    'goalChips': goalChips,
    'closedChips': closedChips,
    'soundVolume': soundVolume,
    'musicVolume': musicVolume,
    'reducedMotion': reducedMotion,
    'batterySaver': batterySaver,
    'largerText': largerText,
    'confirmSpend': confirmSpend,
    'language': language,
    'notifyAsked': notifyAsked,
    'notifyStorage': notifyStorage,
    'notifyTries': notifyTries,
    'notifyEvents': notifyEvents,
    'notifyFriends': notifyFriends,
    'notifyTown': notifyTown,
    'notifyIslands': notifyIslands,
    'notifyChest': notifyChest,
    'leftHand': leftHand,
    'buyMode': buyMode,
  };

  static double _volume(Object? v) =>
      v is num && v.isFinite ? v.toDouble().clamp(0.0, 1.0) : 1;

  factory Settings.fromJson(Map<String, Object?> json) => Settings(
    sound: _b(json['sound'], true),
    music: _b(json['music'], true),
    haptics: _b(json['haptics'], true),
    leftHand: _b(json['leftHand']),
    buyMode: readIntIn(json['buyMode'] ?? 0, 0, 4),
    scientific: _b(json['scientific']),
    goalChips: _b(json['goalChips'], true),
    closedChips: switch (json['closedChips']) {
      final Map<Object?, Object?> m => Map.unmodifiable({
        for (final e in m.entries)
          if ((e.key, e.value) case (final String k, final String v)) k: v,
      }),
      _ => const {},
    },
    soundVolume: _volume(json['soundVolume']),
    musicVolume: _volume(json['musicVolume']),
    reducedMotion: _b(json['reducedMotion']),
    batterySaver: _b(json['batterySaver']),
    largerText: _b(json['largerText']),
    confirmSpend: _b(json['confirmSpend'], true),
    language: switch (json['language']) {
      final String l when l.length <= 10 => l,
      _ => '',
    },
    notifyAsked: _b(json['notifyAsked']),
    notifyStorage: _b(json['notifyStorage']),
    notifyTries: _b(json['notifyTries']),
    notifyEvents: _b(json['notifyEvents']),
    notifyFriends: _b(json['notifyFriends']),
    notifyTown: _b(json['notifyTown']),
    notifyIslands: _b(json['notifyIslands']),
    notifyChest: _b(json['notifyChest']),
  );

  /// Everything but the chips, for comparing.
  List<Object> get _values => [
    sound,
    music,
    haptics,
    scientific,
    goalChips,
    soundVolume,
    musicVolume,
    reducedMotion,
    batterySaver,
    largerText,
    confirmSpend,
    language,
    notifyAsked,
    notifyStorage,
    notifyTries,
    notifyEvents,
    notifyFriends,
    notifyTown,
    notifyIslands,
    notifyChest,
    leftHand,
    buyMode,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! Settings) return false;
    final a = _values, b = other._values;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return other.closedChips.length == closedChips.length &&
        closedChips.entries.every((e) => other.closedChips[e.key] == e.value);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(_values),
    Object.hashAllUnordered(closedChips.keys),
  );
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
    bool clearMyCode = false,
  }) => InviteState(
    myCode: clearMyCode ? null : myCode ?? this.myCode,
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
    myCode: readString(json['myCode']),
    appliedCode: readString(json['appliedCode']),
    friendsQualified: _n(json['friendsQualified']),
    friendsRewarded: _n(json['friendsRewarded']),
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

/// Counters used for achievements, missions and analytics. All of them
/// survive Dawn.
class Stats {
  const Stats({
    this.taps = 0,
    this.nightmaresChased = 0,
    this.upgradesBought = 0,
    this.bestChestStreak = 0,
    this.levelsBought = 0,
    this.helpersHired = 0,
    this.lucidCaught = 0,
    this.commissionsDone = 0,
    this.missionsDone = 0,
    this.chestsClaimed = 0,
    this.jarsOpened = 0,
    this.highTides = 0,
    this.shardsEarned = 0,
    this.rareDrops = 0,
    this.cardLevelUps = 0,
    this.eventGoals = 0,
    this.autoBuys = 0,
    this.wellDraws = 0,
    this.deliveries = 0,
    this.skillsUsed = 0,
    this.researchDone = 0,
    this.lanternsLit = 0,
    this.momentsCaught = 0,
    this.stationLevels = 0,
    this.keepersHired = 0,
    this.bestWellLevel = 0,
    this.playSeconds = 0,
    this.luckySpins = 0,
    this.perfectSpins = 0,
    this.weeklyChests = 0,
    this.bestChestRun = 0,
    this.chestRun = 0,
    this.woven = 0,
    this.townNights = const [0, 0, 0],
    this.townBestOwned = const [0, 0, 0],
    this.townBestLevel = const [0, 0, 0],
  });

  final int taps;
  final int nightmaresChased;

  /// Loom upgrades bought before 1.9.
  final int upgradesBought;
  final int bestChestStreak;

  /// Loom levels bought over the whole game.
  final int levelsBought;
  final int helpersHired;
  final int lucidCaught;
  final int commissionsDone;

  /// Daily missions claimed (weekly ones are not counted).
  final int missionsDone;
  final int chestsClaimed;
  final int jarsOpened;
  final int highTides;
  final int shardsEarned;

  /// Rare dream drops, duplicates included.
  final int rareDrops;
  final int cardLevelUps;
  final int eventGoals;

  /// Levels bought by the Tidy workshop perk.
  final int autoBuys;

  /// Hand draws at the Moon Well.
  final int wellDraws;

  /// Hand-sent delivery rounds at the Post.
  final int deliveries;

  /// Keeper skills used.
  final int skillsUsed;
  final int researchDone;
  final int lanternsLit;

  /// Map moments caught (nightmares and lucid bubbles have their own).
  final int momentsCaught;

  /// Well, Post, carrier and speed levels bought.
  final int stationLevels;

  /// Well-keepers and Postmasters hired (loom helpers are helpersHired).
  final int keepersHired;

  /// Highest Moon Well level reached.
  final int bestWellLevel;

  /// Dreams spun in total, in base value (opens the Dream Post).
  final double woven;

  /// Seconds of play with the game open.
  final double playSeconds;
  final int luckySpins;

  /// Hand spins tapped within a second of ready.
  final int perfectSpins;

  /// Weekly chests opened to the last step.
  final int weeklyChests;
  final int bestChestRun;

  /// Days in a row with the daily chest claimed (it does not wrap at 7).
  final int chestRun;

  /// Nights finished (Dawns) in each town.
  final List<int> townNights;

  /// Most looms owned at once in each town.
  final List<int> townBestOwned;

  /// Highest loom level reached in each town.
  final List<int> townBestLevel;

  Stats copyWith({
    int? taps,
    int? nightmaresChased,
    int? upgradesBought,
    int? bestChestStreak,
    int? levelsBought,
    int? helpersHired,
    int? lucidCaught,
    int? commissionsDone,
    int? missionsDone,
    int? chestsClaimed,
    int? jarsOpened,
    int? highTides,
    int? shardsEarned,
    int? rareDrops,
    int? cardLevelUps,
    int? eventGoals,
    int? autoBuys,
    int? wellDraws,
    int? deliveries,
    int? skillsUsed,
    int? researchDone,
    int? lanternsLit,
    int? momentsCaught,
    int? stationLevels,
    int? keepersHired,
    int? bestWellLevel,
    double? woven,
    double? playSeconds,
    int? luckySpins,
    int? perfectSpins,
    int? weeklyChests,
    int? bestChestRun,
    int? chestRun,
    List<int>? townNights,
    List<int>? townBestOwned,
    List<int>? townBestLevel,
  }) => Stats(
    taps: taps ?? this.taps,
    nightmaresChased: nightmaresChased ?? this.nightmaresChased,
    upgradesBought: upgradesBought ?? this.upgradesBought,
    bestChestStreak: bestChestStreak ?? this.bestChestStreak,
    levelsBought: levelsBought ?? this.levelsBought,
    helpersHired: helpersHired ?? this.helpersHired,
    lucidCaught: lucidCaught ?? this.lucidCaught,
    commissionsDone: commissionsDone ?? this.commissionsDone,
    missionsDone: missionsDone ?? this.missionsDone,
    chestsClaimed: chestsClaimed ?? this.chestsClaimed,
    jarsOpened: jarsOpened ?? this.jarsOpened,
    highTides: highTides ?? this.highTides,
    shardsEarned: shardsEarned ?? this.shardsEarned,
    rareDrops: rareDrops ?? this.rareDrops,
    cardLevelUps: cardLevelUps ?? this.cardLevelUps,
    eventGoals: eventGoals ?? this.eventGoals,
    autoBuys: autoBuys ?? this.autoBuys,
    wellDraws: wellDraws ?? this.wellDraws,
    deliveries: deliveries ?? this.deliveries,
    skillsUsed: skillsUsed ?? this.skillsUsed,
    researchDone: researchDone ?? this.researchDone,
    lanternsLit: lanternsLit ?? this.lanternsLit,
    momentsCaught: momentsCaught ?? this.momentsCaught,
    stationLevels: stationLevels ?? this.stationLevels,
    keepersHired: keepersHired ?? this.keepersHired,
    bestWellLevel: bestWellLevel ?? this.bestWellLevel,
    woven: woven ?? this.woven,
    playSeconds: playSeconds ?? this.playSeconds,
    luckySpins: luckySpins ?? this.luckySpins,
    perfectSpins: perfectSpins ?? this.perfectSpins,
    weeklyChests: weeklyChests ?? this.weeklyChests,
    bestChestRun: bestChestRun ?? this.bestChestRun,
    chestRun: chestRun ?? this.chestRun,
    townNights: townNights ?? this.townNights,
    townBestOwned: townBestOwned ?? this.townBestOwned,
    townBestLevel: townBestLevel ?? this.townBestLevel,
  );

  /// A copy with [list][index] raised to at least [value].
  static List<int> raised(List<int> list, int index, int value) {
    if (list[index] >= value) return list;
    final next = List<int>.of(list);
    next[index] = value;
    return List.unmodifiable(next);
  }

  Map<String, Object?> toJson() => {
    'taps': taps,
    'nightmaresChased': nightmaresChased,
    'upgradesBought': upgradesBought,
    'bestChestStreak': bestChestStreak,
    'levelsBought': levelsBought,
    'helpersHired': helpersHired,
    'lucidCaught': lucidCaught,
    'commissionsDone': commissionsDone,
    'missionsDone': missionsDone,
    'chestsClaimed': chestsClaimed,
    'jarsOpened': jarsOpened,
    'highTides': highTides,
    'shardsEarned': shardsEarned,
    'rareDrops': rareDrops,
    'cardLevelUps': cardLevelUps,
    'eventGoals': eventGoals,
    'autoBuys': autoBuys,
    'wellDraws': wellDraws,
    'deliveries': deliveries,
    'skillsUsed': skillsUsed,
    'researchDone': researchDone,
    'lanternsLit': lanternsLit,
    'momentsCaught': momentsCaught,
    'stationLevels': stationLevels,
    'keepersHired': keepersHired,
    'bestWellLevel': bestWellLevel,
    'woven': woven,
    'playSeconds': playSeconds,
    'luckySpins': luckySpins,
    'perfectSpins': perfectSpins,
    'weeklyChests': weeklyChests,
    'bestChestRun': bestChestRun,
    'chestRun': chestRun,
    'townNights': townNights,
    'townBestOwned': townBestOwned,
    'townBestLevel': townBestLevel,
  };

  factory Stats.fromJson(Map<String, Object?> json) => Stats(
    taps: _n(json['taps']),
    nightmaresChased: _n(json['nightmaresChased']),
    upgradesBought: _n(json['upgradesBought']),
    bestChestStreak: _n(json['bestChestStreak']),
    levelsBought: _n(json['levelsBought']),
    helpersHired: _n(json['helpersHired']),
    lucidCaught: _n(json['lucidCaught']),
    commissionsDone: _n(json['commissionsDone']),
    missionsDone: _n(json['missionsDone']),
    chestsClaimed: _n(json['chestsClaimed']),
    jarsOpened: _n(json['jarsOpened']),
    highTides: _n(json['highTides']),
    shardsEarned: _n(json['shardsEarned']),
    rareDrops: _n(json['rareDrops']),
    cardLevelUps: _n(json['cardLevelUps']),
    eventGoals: _n(json['eventGoals']),
    autoBuys: _n(json['autoBuys']),
    wellDraws: _n(json['wellDraws']),
    deliveries: _n(json['deliveries']),
    skillsUsed: _n(json['skillsUsed']),
    researchDone: _n(json['researchDone']),
    lanternsLit: _n(json['lanternsLit']),
    momentsCaught: _n(json['momentsCaught']),
    stationLevels: _n(json['stationLevels']),
    keepersHired: _n(json['keepersHired']),
    bestWellLevel: _n(json['bestWellLevel']),
    woven: _d(json['woven']),
    playSeconds: _d(json['playSeconds']),
    chestRun: _n(json['chestRun']),
    bestChestRun: _n(json['bestChestRun']),
    weeklyChests: _n(json['weeklyChests']),
    perfectSpins: _n(json['perfectSpins']),
    luckySpins: _n(json['luckySpins']),
    townNights: readInts(json['townNights'], 3),
    townBestOwned: readInts(json['townBestOwned'], 3),
    townBestLevel: readInts(json['townBestLevel'], 3),
  );

  @override
  bool operator ==(Object other) =>
      other is Stats && _jsonEq(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll([
    taps,
    nightmaresChased,
    upgradesBought,
    bestChestStreak,
    levelsBought,
    helpersHired,
    lucidCaught,
    commissionsDone,
    missionsDone,
    chestsClaimed,
    jarsOpened,
    highTides,
    shardsEarned,
    rareDrops,
    cardLevelUps,
    eventGoals,
    autoBuys,
    wellDraws,
    deliveries,
    skillsUsed,
    researchDone,
    lanternsLit,
    momentsCaught,
    stationLevels,
    keepersHired,
    bestWellLevel,
    woven,
    playSeconds,
    chestRun,
    bestChestRun,
    weeklyChests,
    perfectSpins,
    luckySpins,
    ...townNights,
    ...townBestOwned,
    ...townBestLevel,
  ]);
}

bool _jsonEq(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    final o = b[e.key];
    final v = e.value;
    if (v is List && o is List) {
      if (v.length != o.length) return false;
      for (var i = 0; i < v.length; i++) {
        if (v[i] != o[i]) return false;
      }
    } else if (v != o) {
      return false;
    }
  }
  return true;
}

/// The complete saved game. Immutable; the engine returns new copies.
class GameState {
  GameState({
    this.schemaVersion = currentSchemaVersion,
    required this.looms,
    this.dreamlight = 0,
    this.totalEarned = 0,
    this.moonstones = 0,
    this.stars = 0,
    this.dawnCount = 0,
    this.boostEndMs = 0,
    this.lastSeenMs = 0,
    this.installMs = 0,
    this.chestLastDay = -1,
    this.chestStreak = 0,
    this.chestGraceWeek = -1,
    this.nudgeTimes = const [],
    this.moonRanks = const {},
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
    this.town = Towns.village,
    this.shards = 0,
    Set<String>? skills,
    Map<String, CardState>? cards,
    Set<String>? collection,
    this.rareMeter = 0,
    this.rareNextAt = 0,
    this.missions = const MissionBoard(),
    this.commissions = const [],
    this.commissionNextMs = 0,
    this.commissionSeq = 0,
    this.lucid = const LucidState(),
    this.jarStars = 0,
    this.jarPoints = 0,
    this.event,
    this.highTideCycle = -1,
    this.autoBuyTimer = 0,
    Map<StationId, StationState>? stations,
    this.porch = 0,
    Set<String>? unlocked,
    Set<String>? seenLessons,
    this.research = const ResearchState(),
    this.moments = const MomentBoard(),
    Map<String, MinigameState>? minigames,
    this.companions = const CompanionsState(),
    this.islands = const IslandsState(),
    this.offers = const OffersState(),
    this.launch = const LaunchState(),
    this.nights = const NightsState(),
    this.week = const WeekState(),
    this.homecoming = const HomecomingState(),
    this.bedtime = const BedtimeState(),
    this.venues = const VenuesState(),
    this.growth = const GrowthState(),
    this.social = const SocialState(),
    this.testSkipDays = 0,
  }) : minigames = minigames ?? const {},
       stations = stations ?? _emptyStations,
       unlocked = unlocked ?? const {},
       seenLessons = seenLessons ?? const {},
       grantedTokens = grantedTokens ?? const {},
       claimedAchievements = claimedAchievements ?? const {},
       hintsSeen = hintsSeen ?? const {},
       skills = skills ?? const {},
       cards = cards ?? const {},
       collection = collection ?? const {};

  static final Map<StationId, StationState> _emptyStations = Map.unmodifiable({
    for (final id in StationId.values) id: const StationState(),
  });

  /// A brand-new game started at [nowMs]: the Moon Well (its bucket full)
  /// and the first loom.
  factory GameState.initial(int nowMs) => GameState(
    looms: [
      for (var i = 0; i < Balance.looms.length; i++)
        LoomState(level: i == 0 ? Balance.startingFirstLoomLevel : 0),
    ],
    dreamlight: Balance.startingDreamlight,
    stars: Balance.startGems,
    lastSeenMs: nowMs,
    installMs: nowMs,
    stations: Map.unmodifiable({
      ..._emptyStations,
      // Empty: the player's first draw fills the bucket (1.8), so the
      // first tap shows what the well is for.
      StationId.well: const StationState(level: 1),
      StationId.looms: const StationState(level: 1),
    }),
    unlocked: const {'well', 'loom'},
  );

  final int schemaVersion;
  final List<LoomState> looms;

  /// Soft currency.
  final double dreamlight;

  /// All dreamlight earned since install (E in the moonstone formula).
  final double totalEarned;

  final int moonstones;
  final int stars;
  final int dawnCount;

  final int boostEndMs;
  final int lastSeenMs;
  final int installMs;

  /// Local day index of the last chest claim, -1 if never.
  final int chestLastDay;

  /// Chest days claimed in the current streak (0 to 7).
  final int chestStreak;

  /// The week a missed day was last forgiven (1.5: one a week).
  final int chestGraceWeek;

  /// When notifications were shown or are planned, in ms (1.5).
  final List<int> nudgeTimes;

  /// Moonlit ranks bought per finished Moon Tree branch (1.5).
  final Map<String, int> moonRanks;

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

  // ------------------------------------------------------ content depth

  /// Index into [Towns.all] of the town this night is in. [looms] are
  /// that town's looms.
  final int town;

  /// Dream shards: permanent currency for the Moon Tree.
  final int shards;

  /// Moon Tree nodes owned.
  final Set<String> skills;

  /// Helper cards by loom id (unique across towns). Permanent.
  final Map<String, CardState> cards;

  /// Rare dreams found.
  final Set<String> collection;

  /// Dream luck: loom-seconds since the last rare dream drop.
  final double rareMeter;

  /// Meter value at which the next rare dream drops; 0 = not drawn yet.
  final double rareNextAt;
  final MissionBoard missions;

  /// Offered and accepted commissions, one per slot.
  final List<Commission> commissions;

  /// When the next commission arrives if a slot is free; 0 = not yet set.
  final int commissionNextMs;
  final int commissionSeq;
  final LucidState lucid;

  /// Stars waiting in the dream jar, and points towards the next one.
  final int jarStars;
  final int jarPoints;

  /// The current or last event, null if the player never joined one.
  final EventProgress? event;

  /// Tide number whose high-tide bonus was collected (-1 = none).
  final int highTideCycle;

  /// Seconds until the Tidy workshop perk buys again.
  final double autoBuyTimer;

  // ------------------------------------------------------- dream pipeline

  /// Every station, by id (always all of them; unbuilt ones at level 0).
  final Map<StationId, StationState> stations;

  /// Dreams waiting on the loom porches for the Post (base value).
  final double porch;

  /// Unlock ids reached (Unlocks.schedule); kept forever.
  final Set<String> unlocked;

  /// Luma's lessons already shown (Lessons.all).
  final Set<String> seenLessons;
  final ResearchState research;
  final MomentBoard moments;

  /// Minigame buildings and plays, by minigame id.
  final Map<String, MinigameState> minigames;

  /// Companions and nightmare essence.
  final CompanionsState companions;

  /// The islands beyond the town (1.6); Dawn leaves them alone.
  final IslandsState islands;

  /// Optional rewards for an ad: today's counts and what is open now.
  final OffersState offers;

  /// The Night Pass, island packs, Opening Night (1.6 launch).
  final LaunchState launch;

  /// Special nights: the real moon and the festivals of the year (1.9).
  final NightsState nights;

  /// The Dream Rush, the Lantern Wheel, badges (2.0).
  final WeekState week;

  /// The way home after three days away (1.9).
  final HomecomingState homecoming;

  /// The dream of last night, and tonight's (1.9).
  final BedtimeState bedtime;

  /// The mission chain and the places people visit (1.8).
  final VenuesState venues;

  /// The Town Level and the builders (1.9).
  final GrowthState growth;

  /// Rewards from friends and invites (1.7).
  final SocialState social;

  /// Days a tester skipped ahead (TestTools); always 0 in the store build.
  final int testSkipDays;

  MinigameState minigame(String id) => minigames[id] ?? const MinigameState();

  StationState station(StationId id) => stations[id] ?? const StationState();
  StationState get well => station(StationId.well);
  StationState get post => station(StationId.post);

  TownDef get townDef => Towns.all[town];

  /// The lesson that saves up for the first helper (2.0).
  static const int tutorialHire = 4;

  static const int tutorialDone = 5;

  bool get nightmareVisible => nightmareLeft > 0;

  GameState copyWith({
    int? schemaVersion,
    List<LoomState>? looms,
    double? dreamlight,
    double? totalEarned,
    int? moonstones,
    int? stars,
    int? dawnCount,
    int? boostEndMs,
    int? lastSeenMs,
    int? installMs,
    int? chestLastDay,
    int? chestStreak,
    int? chestGraceWeek,
    List<int>? nudgeTimes,
    Map<String, int>? moonRanks,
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
    int? town,
    int? shards,
    Set<String>? skills,
    Map<String, CardState>? cards,
    Set<String>? collection,
    double? rareMeter,
    double? rareNextAt,
    MissionBoard? missions,
    List<Commission>? commissions,
    int? commissionNextMs,
    int? commissionSeq,
    LucidState? lucid,
    int? jarStars,
    int? jarPoints,
    EventProgress? event,
    bool clearEvent = false,
    int? highTideCycle,
    double? autoBuyTimer,
    Map<StationId, StationState>? stations,
    double? porch,
    Set<String>? unlocked,
    Set<String>? seenLessons,
    ResearchState? research,
    MomentBoard? moments,
    Map<String, MinigameState>? minigames,
    CompanionsState? companions,
    IslandsState? islands,
    OffersState? offers,
    LaunchState? launch,
    NightsState? nights,
    WeekState? week,
    HomecomingState? homecoming,
    BedtimeState? bedtime,
    VenuesState? venues,
    GrowthState? growth,
    SocialState? social,
    int? testSkipDays,
  }) => GameState(
    schemaVersion: schemaVersion ?? this.schemaVersion,
    looms: looms ?? this.looms,
    dreamlight: dreamlight ?? this.dreamlight,
    totalEarned: totalEarned ?? this.totalEarned,
    moonstones: moonstones ?? this.moonstones,
    stars: stars ?? this.stars,
    dawnCount: dawnCount ?? this.dawnCount,
    boostEndMs: boostEndMs ?? this.boostEndMs,
    lastSeenMs: lastSeenMs ?? this.lastSeenMs,
    installMs: installMs ?? this.installMs,
    chestLastDay: chestLastDay ?? this.chestLastDay,
    chestStreak: chestStreak ?? this.chestStreak,
    chestGraceWeek: chestGraceWeek ?? this.chestGraceWeek,
    nudgeTimes: nudgeTimes ?? this.nudgeTimes,
    moonRanks: moonRanks ?? this.moonRanks,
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
    town: town ?? this.town,
    shards: shards ?? this.shards,
    skills: skills ?? this.skills,
    cards: cards ?? this.cards,
    collection: collection ?? this.collection,
    rareMeter: rareMeter ?? this.rareMeter,
    rareNextAt: rareNextAt ?? this.rareNextAt,
    missions: missions ?? this.missions,
    commissions: commissions ?? this.commissions,
    commissionNextMs: commissionNextMs ?? this.commissionNextMs,
    commissionSeq: commissionSeq ?? this.commissionSeq,
    lucid: lucid ?? this.lucid,
    jarStars: jarStars ?? this.jarStars,
    jarPoints: jarPoints ?? this.jarPoints,
    event: clearEvent ? null : event ?? this.event,
    highTideCycle: highTideCycle ?? this.highTideCycle,
    autoBuyTimer: autoBuyTimer ?? this.autoBuyTimer,
    stations: stations ?? this.stations,
    porch: porch ?? this.porch,
    unlocked: unlocked ?? this.unlocked,
    seenLessons: seenLessons ?? this.seenLessons,
    research: research ?? this.research,
    moments: moments ?? this.moments,
    minigames: minigames ?? this.minigames,
    companions: companions ?? this.companions,
    islands: islands ?? this.islands,
    offers: offers ?? this.offers,
    launch: launch ?? this.launch,
    nights: nights ?? this.nights,
    week: week ?? this.week,
    homecoming: homecoming ?? this.homecoming,
    bedtime: bedtime ?? this.bedtime,
    venues: venues ?? this.venues,
    growth: growth ?? this.growth,
    social: social ?? this.social,
    testSkipDays: testSkipDays ?? this.testSkipDays,
  );

  /// Returns a copy with station [id] replaced.
  GameState withStation(StationId id, StationState st) =>
      copyWith(stations: Map.unmodifiable({...stations, id: st}));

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
    'moonstones': moonstones,
    'stars': stars,
    'dawnCount': dawnCount,
    'boostEndMs': boostEndMs,
    'lastSeenMs': lastSeenMs,
    'installMs': installMs,
    'chestLastDay': chestLastDay,
    'chestStreak': chestStreak,
    'chestGraceWeek': chestGraceWeek,
    'nudgeTimes': nudgeTimes,
    'moonRanks': moonRanks,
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
    'town': town,
    'shards': shards,
    'skills': skills.toList()..sort(),
    'cards': {
      for (final k in cards.keys.toList()..sort()) k: cards[k]!.toJson(),
    },
    'collection': collection.toList()..sort(),
    'rareMeter': rareMeter,
    'rareNextAt': rareNextAt,
    'missions': missions.toJson(),
    'commissions': [for (final c in commissions) c.toJson()],
    'commissionNextMs': commissionNextMs,
    'commissionSeq': commissionSeq,
    'lucid': lucid.toJson(),
    'jarStars': jarStars,
    'jarPoints': jarPoints,
    'event': event?.toJson(),
    'highTideCycle': highTideCycle,
    'autoBuyTimer': autoBuyTimer,
    'stations': {
      for (final id in StationId.values) id.name: station(id).toJson(),
    },
    'porch': porch,
    'unlocked': unlocked.toList()..sort(),
    'seenLessons': seenLessons.toList()..sort(),
    'research': research.toJson(),
    'moments': moments.toJson(),
    'minigames': {for (final e in minigames.entries) e.key: e.value.toJson()},
    'companions': companions.toJson(),
    'islands': islands.toJson(),
    'offers': offers.toJson(),
    'launch': launch.toJson(),
    'nights': nights.toJson(),
    'week': week.toJson(),
    'homecoming': homecoming.toJson(),
    'bedtime': bedtime.toJson(),
    'venues': venues.toJson(),
    'growth': growth.toJson(),
    'social': social.toJson(),
    if (testSkipDays > 0) 'testSkipDays': testSkipDays,
  };

  /// Reads a save already migrated to [currentSchemaVersion]. Missing or
  /// malformed fields fall back to safe defaults; the loom list is always
  /// padded or trimmed to eight (the looms of every town).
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
      moonstones: _n(json['moonstones']),
      stars: _n(json['stars']),
      dawnCount: _n(json['dawnCount']),
      boostEndMs: _i(json['boostEndMs']),
      lastSeenMs: _i(json['lastSeenMs']),
      installMs: _i(json['installMs']),
      chestLastDay: _i(json['chestLastDay'], -1),
      chestGraceWeek: readInt(json['chestGraceWeek'], -1),
      moonRanks: Map.unmodifiable({
        if (json['moonRanks'] case final Map<dynamic, dynamic> m)
          for (final b in SkillBranch.values)
            if (readIntIn(m[b.name], 0, MoonTree.maxRank) case final r
                when r > 0)
              b.name: r,
      }),
      nudgeTimes: List.unmodifiable([
        if (json['nudgeTimes'] case final List<dynamic> l)
          for (final t in l.take(12))
            if (t is num && t.isFinite && t > 0) readInt(t, 0),
      ]),
      chestStreak: readIntIn(
        json['chestStreak'],
        0,
        Balance.dailyChestStars.length,
      ),
      starterPackDeadlineMs: json['starterPackDeadlineMs'] is num
          ? _i(json['starterPackDeadlineMs'])
          : null,
      removeAds: _b(json['removeAds']),
      goldenLoom: _b(json['goldenLoom']),
      starterPackBought: _b(json['starterPackBought']),
      grantedTokens: _set(json['grantedTokens']),
      claimedAchievements: _known(
        json['claimedAchievements'],
        _achievementIds.contains,
      ),
      hintsSeen: _set(json['hintsSeen']),
      tutorialStep: readIntIn(json['tutorialStep'], 0, GameState.tutorialDone),
      nightmareTimer: _d(json['nightmareTimer'], Balance.nightmareMinSeconds),
      nightmareLeft: _d(json['nightmareLeft']),
      nightmareCount: _n(json['nightmareCount']),
      adDay: _i(json['adDay'], -1),
      freeStarAdsToday: _n(json['freeStarAdsToday']),
      nightmareAdsToday: _n(json['nightmareAdsToday']),
      stats: Stats.fromJson(sub('stats')),
      invite: InviteState.fromJson(sub('invite')),
      settings: Settings.fromJson(sub('settings')),
      town: _townIndex(json['town']),
      shards: _n(json['shards']),
      skills: _known(json['skills'], MoonTree.byId.containsKey),
      cards: {
        for (final e in sub('cards').entries)
          if (e.value is Map &&
              (Towns.loomById.containsKey(e.key) || Islands.isCrew(e.key)))
            e.key: CardState.fromJson((e.value as Map).cast<String, Object?>()),
      },
      collection: _known(json['collection'], _dreamIds.contains),
      rareMeter: _d(json['rareMeter']),
      rareNextAt: _d(json['rareNextAt']),
      missions: MissionBoard.fromJson(sub('missions')),
      commissions: List.unmodifiable(
        readMaps(json['commissions']).map(Commission.fromJson),
      ),
      commissionNextMs: _i(json['commissionNextMs']),
      commissionSeq: _n(json['commissionSeq']),
      lucid: LucidState.fromJson(sub('lucid')),
      jarStars: _n(json['jarStars']),
      jarPoints: _n(json['jarPoints']),
      event: EventProgress.fromJson(json['event']),
      highTideCycle: _i(json['highTideCycle'], -1),
      autoBuyTimer: _d(json['autoBuyTimer']),
      stations: readStations(json['stations']),
      porch: _d(json['porch']),
      unlocked: _known(json['unlocked'], Unlocks.byId.containsKey),
      seenLessons: _known(json['seenLessons'], Lessons.byId.containsKey),
      research: ResearchState.fromJson(sub('research')),
      moments: MomentBoard.fromJson(sub('moments')),
      minigames: readMinigames(json['minigames']),
      companions: CompanionsState.fromJson(sub('companions')),
      islands: IslandsState.fromJson(sub('islands')),
      offers: OffersState.fromJson(sub('offers')),
      launch: LaunchState.fromJson(sub('launch')),
      nights: NightsState.fromJson(sub('nights')),
      week: WeekState.fromJson(sub('week')),
      homecoming: HomecomingState.fromJson(sub('homecoming')),
      bedtime: BedtimeState.fromJson(sub('bedtime')),
      venues: VenuesState.fromJson(sub('venues'), Venues.byId.containsKey),
      growth: GrowthState.fromJson(json['growth']),
      social: SocialState.fromJson(sub('social')),
      testSkipDays: TestTools.enabled
          ? readIntIn(json['testSkipDays'], 0, TestTools.maxSkipDays)
          : 0,
    );
  }
}
