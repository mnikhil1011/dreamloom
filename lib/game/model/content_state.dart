/// Saved state of the content-depth systems. Immutable, like GameState.
library;

import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/content.dart';
import '../../config/events.dart';

/// Save readers: anything that isn't a finite number of the right kind
/// falls back, so a damaged save never throws or loads NaN or infinity
/// (which would make the next save fail to encode).
double readDouble(Object? v, [double fallback = 0]) =>
    v is num && v.isFinite ? v.toDouble() : fallback;

/// [readDouble] within 0..[Balance.valueCap] (amounts, meters, timers).
double readAmount(Object? v, [double fallback = 0]) {
  final d = readDouble(v, fallback);
  return d > 0 ? math.min(d, Balance.valueCap) : 0;
}

int readInt(Object? v, [int fallback = 0]) =>
    v is num && v.isFinite ? v.toInt() : fallback;

/// [readInt], but never below 0 (counts and levels).
int readCount(Object? v) {
  final i = readInt(v);
  return i > 0 ? i : 0;
}

/// [readInt] clamped to [min]..[max].
int readIntIn(Object? v, int min, int max, [int fallback = 0]) {
  final i = readInt(v, fallback);
  return i < min ? min : (i > max ? max : i);
}

String? readString(Object? v) => v is String ? v : null;
bool readBool(Object? v, [bool fallback = false]) => v is bool ? v : fallback;
Map<String, Object?> readMap(Object? v) =>
    v is Map ? v.cast<String, Object?>() : const {};
List<Map<String, Object?>> readMaps(Object? v) => [
  if (v is List)
    for (final e in v)
      if (e is Map) e.cast<String, Object?>(),
];
List<int> readInts(Object? v, int length) {
  final raw = v is List ? v : const [];
  return List.unmodifiable([
    for (var i = 0; i < length; i++) i < raw.length ? readCount(raw[i]) : 0,
  ]);
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One helper's card progress. Permanent (survives Dawn).
class CardState {
  const CardState({this.rarity = 0, this.level = 0, this.copies = 0});

  /// Best rarity received (index into [Rarity]); sets the max level.
  final int rarity;

  /// 0 until the first card arrives.
  final int level;

  /// Spare copies towards the next level.
  final int copies;

  Rarity get rarityEnum => Rarity.values[rarity.clamp(0, 3)];

  CardState copyWith({int? rarity, int? level, int? copies}) => CardState(
    rarity: rarity ?? this.rarity,
    level: level ?? this.level,
    copies: copies ?? this.copies,
  );

  Map<String, Object?> toJson() => {
    'rarity': rarity,
    'level': level,
    'copies': copies,
  };

  /// Highest level any card can have (legendary plus every perk).
  static int get levelLimit => Cards.copiesToLevel.length;

  factory CardState.fromJson(Map<String, Object?> json) => CardState(
    rarity: readIntIn(json['rarity'], 0, 3),
    level: readIntIn(json['level'], 0, levelLimit),
    copies: readCount(json['copies']),
  );

  @override
  bool operator ==(Object other) =>
      other is CardState &&
      other.rarity == rarity &&
      other.level == level &&
      other.copies == copies;

  @override
  int get hashCode => Object.hash(rarity, level, copies);
}

/// One daily or weekly mission.
class Mission {
  const Mission({
    required this.templateId,
    required this.target,
    this.baseline = 0,
    this.progress = 0,
    this.claimed = false,
    this.seed = 0,
  });

  final String templateId;
  final double target;

  /// Counter value when the mission was set (counter metrics).
  final double baseline;

  /// Highest progress seen (latched, so a Dawn never undoes it).
  final double progress;
  final bool claimed;

  /// Picks which helpers get the reward's cards.
  final int seed;

  bool get done => progress >= target;

  Mission copyWith({double? progress, bool? claimed}) => Mission(
    templateId: templateId,
    target: target,
    baseline: baseline,
    progress: progress ?? this.progress,
    claimed: claimed ?? this.claimed,
    seed: seed,
  );

  Map<String, Object?> toJson() => {
    'templateId': templateId,
    'target': target,
    'baseline': baseline,
    'progress': progress,
    'claimed': claimed,
    'seed': seed,
  };

  factory Mission.fromJson(Map<String, Object?> json) => Mission(
    templateId: json['templateId'] is String
        ? json['templateId'] as String
        : '',
    // A target below 1 would make the mission done (and free) at once.
    target: math.max(1.0, readDouble(json['target'], 1)),
    baseline: readDouble(json['baseline']),
    progress: readDouble(json['progress']),
    claimed: readBool(json['claimed']),
    seed: readInt(json['seed']),
  );

  @override
  bool operator ==(Object other) =>
      other is Mission &&
      other.templateId == templateId &&
      other.target == target &&
      other.baseline == baseline &&
      other.progress == progress &&
      other.claimed == claimed &&
      other.seed == seed;

  @override
  int get hashCode =>
      Object.hash(templateId, target, baseline, progress, claimed, seed);
}

/// Today's and this week's missions.
class MissionBoard {
  const MissionBoard({
    this.day = -1,
    this.week = -1,
    this.daily = const [],
    this.weekly = const [],
    this.dailyBonus = false,
    this.chestSteps = 0,
  });

  /// Day index (as for the chest) the daily missions belong to.
  final int day;

  /// Week index the weekly missions belong to.
  final int week;
  final List<Mission> daily;
  final List<Mission> weekly;

  /// Today's bonus for finishing every daily mission is paid.
  final bool dailyBonus;

  /// Steps of this week's chest opened, 0 to 5.
  final int chestSteps;

  MissionBoard copyWith({
    int? day,
    int? week,
    List<Mission>? daily,
    List<Mission>? weekly,
    bool? dailyBonus,
    int? chestSteps,
  }) => MissionBoard(
    day: day ?? this.day,
    week: week ?? this.week,
    daily: daily ?? this.daily,
    weekly: weekly ?? this.weekly,
    dailyBonus: dailyBonus ?? this.dailyBonus,
    chestSteps: chestSteps ?? this.chestSteps,
  );

  Map<String, Object?> toJson() => {
    'day': day,
    'week': week,
    'daily': [for (final m in daily) m.toJson()],
    'weekly': [for (final m in weekly) m.toJson()],
    'dailyBonus': dailyBonus,
    'chestSteps': chestSteps,
  };

  factory MissionBoard.fromJson(Map<String, Object?> json) => MissionBoard(
    day: readInt(json['day'], -1),
    week: readInt(json['week'], -1),
    daily: List.unmodifiable(readMaps(json['daily']).map(Mission.fromJson)),
    weekly: List.unmodifiable(readMaps(json['weekly']).map(Mission.fromJson)),
    dailyBonus: json['dailyBonus'] == true,
    chestSteps: readIntIn(json['chestSteps'], 0, 5),
  );

  @override
  bool operator ==(Object other) =>
      other is MissionBoard &&
      other.day == day &&
      other.week == week &&
      other.dailyBonus == dailyBonus &&
      other.chestSteps == chestSteps &&
      _listEq(other.daily, daily) &&
      _listEq(other.weekly, weekly);

  @override
  int get hashCode =>
      Object.hash(day, week, Object.hashAll(daily), Object.hashAll(weekly));
}

/// A townsperson's request. It counts from when it arrives, and waits
/// until it is done: no yes or no, and no clock.
class Commission {
  const Commission({
    required this.seq,
    required this.town,
    required this.loom,
    required this.kind,
    required this.target,
    required this.durationMs,
    required this.reward,
    this.acceptedMs = 0,
    this.progress = 0,
  });

  /// Running number; also the seed for its rewards.
  final int seq;
  final int town;
  final int loom;
  final CommissionKind kind;

  /// Dreamlight to produce, or the level to reach.
  final double target;
  final int durationMs;
  final Reward reward;

  /// When it arrived (0 in an old save that still asked for a yes).
  final int acceptedMs;

  /// Dreamlight produced since accepting, or the best level reached.
  final double progress;

  bool get accepted => acceptedMs > 0;
  bool get done => accepted && progress >= target;

  Commission copyWith({int? acceptedMs, double? progress}) => Commission(
    seq: seq,
    town: town,
    loom: loom,
    kind: kind,
    target: target,
    durationMs: durationMs,
    reward: reward,
    acceptedMs: acceptedMs ?? this.acceptedMs,
    progress: progress ?? this.progress,
  );

  Map<String, Object?> toJson() => {
    'seq': seq,
    'town': town,
    'loom': loom,
    'kind': kind.name,
    'target': target,
    'durationMs': durationMs,
    'stars': reward.stars,
    'shards': reward.shards,
    'cards': reward.cards,
    'cardRarity': reward.cardRarity.index,
    'acceptedMs': acceptedMs,
    'progress': progress,
  };

  factory Commission.fromJson(Map<String, Object?> json) => Commission(
    seq: readInt(json['seq']),
    town: readIntIn(json['town'], 0, 2),
    loom: readIntIn(json['loom'], 0, 7),
    kind: CommissionKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => CommissionKind.produce,
    ),
    target: math.max(1.0, readDouble(json['target'], 1)),
    durationMs: readCount(json['durationMs']),
    reward: Reward(
      stars: readCount(json['stars']),
      shards: readCount(json['shards']),
      cards: readCount(json['cards']),
      cardRarity: Rarity.values[readIntIn(json['cardRarity'], 0, 3)],
    ),
    acceptedMs: readInt(json['acceptedMs']),
    progress: readAmount(json['progress']),
  );

  @override
  bool operator ==(Object other) =>
      other is Commission &&
      other.seq == seq &&
      other.town == town &&
      other.loom == loom &&
      other.kind == kind &&
      other.target == target &&
      other.durationMs == durationMs &&
      other.reward == reward &&
      other.acceptedMs == acceptedMs &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(
    seq,
    town,
    loom,
    kind,
    target,
    durationMs,
    reward,
    acceptedMs,
    progress,
  );
}

/// Lucid moments: when the next appears, how long the current one stays
/// tappable, and when the bonus from the last one ends.
class LucidState {
  const LucidState({this.nextMs = 0, this.visibleUntilMs = 0, this.endMs = 0});

  /// 0 = not scheduled yet (scheduled on the first tick after the tutorial).
  final int nextMs;
  final int visibleUntilMs;
  final int endMs;

  LucidState copyWith({int? nextMs, int? visibleUntilMs, int? endMs}) =>
      LucidState(
        nextMs: nextMs ?? this.nextMs,
        visibleUntilMs: visibleUntilMs ?? this.visibleUntilMs,
        endMs: endMs ?? this.endMs,
      );

  Map<String, Object?> toJson() => {
    'nextMs': nextMs,
    'visibleUntilMs': visibleUntilMs,
    'endMs': endMs,
  };

  factory LucidState.fromJson(Map<String, Object?> json) => LucidState(
    nextMs: readInt(json['nextMs']),
    visibleUntilMs: readInt(json['visibleUntilMs']),
    endMs: readInt(json['endMs']),
  );

  @override
  bool operator ==(Object other) =>
      other is LucidState &&
      other.nextMs == nextMs &&
      other.visibleUntilMs == visibleUntilMs &&
      other.endMs == endMs;

  @override
  int get hashCode => Object.hash(nextMs, visibleUntilMs, endMs);
}

/// One loom of an event's mini-town (same shape as a town loom).
class EventLoom {
  const EventLoom({
    this.level = 0,
    this.progress = 0,
    this.running = false,
    this.hasHelper = false,
  });

  final int level;
  final double progress;
  final bool running;
  final bool hasHelper;

  bool get owned => level > 0;

  EventLoom copyWith({
    int? level,
    double? progress,
    bool? running,
    bool? hasHelper,
  }) => EventLoom(
    level: level ?? this.level,
    progress: progress ?? this.progress,
    running: running ?? this.running,
    hasHelper: hasHelper ?? this.hasHelper,
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'progress': progress,
    'running': running,
    'hasHelper': hasHelper,
  };

  factory EventLoom.fromJson(Map<String, Object?> json) => EventLoom(
    level: readCount(json['level']),
    progress: readAmount(json['progress']),
    running: readBool(json['running']),
    hasHelper: readBool(json['hasHelper']),
  );

  @override
  bool operator ==(Object other) =>
      other is EventLoom &&
      other.level == level &&
      other.progress == progress &&
      other.running == running &&
      other.hasHelper == hasHelper;

  @override
  int get hashCode => Object.hash(level, progress, running, hasHelper);
}

/// Progress in the current (or last) event.
class EventProgress {
  const EventProgress({
    required this.id,
    this.currency = 0,
    this.earned = 0,
    this.looms = const [],
    this.goalsReached = 0,
    this.lastMs = 0,
    this.twice = 0,
  });

  final String id;

  /// Seconds of play left in which it pays double.
  final double twice;

  /// Spendable event currency.
  final double currency;

  /// Event currency earned in total (goals measure this).
  final double earned;
  final List<EventLoom> looms;

  /// Goals reached so far (goals are reached in order).
  final int goalsReached;

  /// When event looms last ran (offline time is credited from here).
  final int lastMs;

  /// The same progress in the event [id], from [nowMs] on.
  EventProgress movedTo(String id, int nowMs) => EventProgress(
    id: id,
    currency: currency,
    earned: earned,
    looms: looms,
    goalsReached: goalsReached,
    lastMs: nowMs,
    twice: twice,
  );

  EventProgress copyWith({
    double? currency,
    double? earned,
    List<EventLoom>? looms,
    int? goalsReached,
    int? lastMs,
    double? twice,
  }) => EventProgress(
    id: id,
    currency: currency ?? this.currency,
    earned: earned ?? this.earned,
    looms: looms ?? this.looms,
    goalsReached: goalsReached ?? this.goalsReached,
    lastMs: lastMs ?? this.lastMs,
    twice: twice ?? this.twice,
  );

  EventProgress withLoom(int i, EventLoom loom) {
    final list = List<EventLoom>.of(looms);
    list[i] = loom;
    return copyWith(looms: List.unmodifiable(list));
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'currency': currency,
    'earned': earned,
    'looms': [for (final l in looms) l.toJson()],
    'goalsReached': goalsReached,
    'lastMs': lastMs,
    'twice': twice,
  };

  static EventProgress? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = raw.cast<String, Object?>();
    final id = json['id'];
    if (id is! String) return null;
    // Looms match the event's own (the engine indexes both lists).
    final def = GameEvents.byId(id);
    final looms = readMaps(json['looms']).map(EventLoom.fromJson).toList();
    final count = def?.looms.length ?? looms.length;
    return EventProgress(
      id: id,
      currency: readAmount(json['currency']),
      earned: readAmount(json['earned']),
      looms: List.unmodifiable([
        for (var i = 0; i < count; i++)
          i < looms.length ? looms[i] : const EventLoom(),
      ]),
      goalsReached: readIntIn(
        json['goalsReached'],
        0,
        def?.goals.length ?? 1 << 30,
      ),
      lastMs: readInt(json['lastMs']),
      twice: math.min(readAmount(json['twice']), 6 * 3600),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is EventProgress &&
      other.id == id &&
      other.currency == currency &&
      other.earned == earned &&
      _listEq(other.looms, looms) &&
      other.goalsReached == goalsReached &&
      other.twice == twice &&
      other.lastMs == lastMs;

  @override
  int get hashCode => Object.hash(
    id,
    currency,
    earned,
    Object.hashAll(looms),
    goalsReached,
    twice,
    lastMs,
  );
}
