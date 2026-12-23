/// Saved state of the dream pipeline: stations, Library research and map
/// moments. Immutable, like GameState; readers never throw and never load
/// NaN or infinity.
library;

import '../../config/stations.dart';
import 'content_state.dart';

/// One station on the map. Not every field means something for every
/// station: [carriers] and [speed] are the Post's, [stock] is the well's
/// moonlight or the Lantern Workshop's lanterns, [progress] and [running]
/// are a hand cycle of the well or the Post.
class StationState {
  const StationState({
    this.level = 0,
    this.keeper = false,
    this.keeperLevel = 0,
    this.stock = 0,
    this.progress = 0,
    this.running = false,
    this.carriers = 0,
    this.speed = 0,
    this.skillEndMs = 0,
    this.skillReadyMs = 0,
    this.boostEndMs = 0,
    this.tracks = const [0, 0, 0],
    this.runEndMs = 0,
    this.choice = -1,
    this.meter = 0,
    this.queued = 0,
  });

  /// 0 while not built.
  final int level;

  /// A keeper is hired (kept through Dawn).
  final bool keeper;

  /// The keeper's level, 1 once hired (kept through Dawn).
  final int keeperLevel;
  final double stock;
  final double progress;
  final bool running;
  final int carriers;
  final int speed;

  /// The keeper skill runs until [skillEndMs] and can be used again from
  /// [skillReadyMs].
  final int skillEndMs;
  final int skillReadyMs;

  /// A lantern boost runs until this time.
  final int boostEndMs;

  /// Loomworks machine levels (index by Machine).
  final List<int> tracks;

  /// Loomworks: a hand-started run of the line lasts until this time.
  final int runEndMs;

  /// Market: the featured dream kind (loom index), -1 for none.
  final int choice;

  /// A progress meter: Loomworks' card ribbons, the Boulevard's parade
  /// timer (seconds of play).
  final double meter;

  /// Hand taps saved while a cycle runs (the well and the Post), started
  /// one after another as each cycle ends (at most [maxQueue]).
  final int queued;

  /// Taps a busy hand-run station saves.
  static const int maxQueue = 3;

  int track(Machine m) => m.index < tracks.length ? tracks[m.index] : 0;

  bool get built => level > 0;

  StationState copyWith({
    int? level,
    bool? keeper,
    int? keeperLevel,
    double? stock,
    double? progress,
    bool? running,
    int? carriers,
    int? speed,
    int? skillEndMs,
    int? skillReadyMs,
    int? boostEndMs,
    List<int>? tracks,
    int? runEndMs,
    int? choice,
    double? meter,
    int? queued,
  }) => StationState(
    level: level ?? this.level,
    keeper: keeper ?? this.keeper,
    keeperLevel: keeperLevel ?? this.keeperLevel,
    stock: stock ?? this.stock,
    progress: progress ?? this.progress,
    running: running ?? this.running,
    carriers: carriers ?? this.carriers,
    speed: speed ?? this.speed,
    skillEndMs: skillEndMs ?? this.skillEndMs,
    skillReadyMs: skillReadyMs ?? this.skillReadyMs,
    boostEndMs: boostEndMs ?? this.boostEndMs,
    tracks: tracks ?? this.tracks,
    runEndMs: runEndMs ?? this.runEndMs,
    choice: choice ?? this.choice,
    meter: meter ?? this.meter,
    queued: queued ?? this.queued,
  );

  /// A copy with machine [m] at [level].
  StationState withTrack(Machine m, int level) => copyWith(
    tracks: List.unmodifiable([
      for (var i = 0; i < Machine.values.length; i++)
        i == m.index ? level : track(Machine.values[i]),
    ]),
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'keeper': keeper,
    'keeperLevel': keeperLevel,
    'stock': stock,
    'progress': progress,
    'running': running,
    'carriers': carriers,
    'speed': speed,
    'skillEndMs': skillEndMs,
    'skillReadyMs': skillReadyMs,
    'boostEndMs': boostEndMs,
    'tracks': tracks,
    'runEndMs': runEndMs,
    'choice': choice,
    'meter': meter,
    'queued': queued,
  };

  /// Levels are capped well above anything reachable, so a damaged save
  /// can't make a number overflow.
  static const int maxLevel = 5000;

  factory StationState.fromJson(Map<String, Object?> json) {
    final keeper = readBool(json['keeper']);
    return StationState(
      level: readIntIn(json['level'], 0, maxLevel),
      keeper: keeper,
      keeperLevel: keeper
          ? readIntIn(json['keeperLevel'], 1, Stations.maxKeeperLevel, 1)
          : 0,
      stock: readAmount(json['stock']),
      progress: readAmount(json['progress']),
      running: readBool(json['running']),
      carriers: readIntIn(json['carriers'], 0, Stations.maxCarriers),
      speed: readIntIn(json['speed'], 0, Stations.maxSpeed),
      skillEndMs: readInt(json['skillEndMs']),
      skillReadyMs: readInt(json['skillReadyMs']),
      boostEndMs: readInt(json['boostEndMs']),
      tracks: List.unmodifiable([
        for (final v in readInts(json['tracks'], Machine.values.length))
          v > Stations.maxMachineLevel ? Stations.maxMachineLevel : v,
      ]),
      runEndMs: readInt(json['runEndMs']),
      choice: readIntIn(json['choice'], -1, 7, -1),
      meter: readAmount(json['meter']),
      queued: readIntIn(json['queued'], 0, maxQueue),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StationState &&
      other.level == level &&
      other.keeper == keeper &&
      other.keeperLevel == keeperLevel &&
      other.stock == stock &&
      other.progress == progress &&
      other.running == running &&
      other.carriers == carriers &&
      other.speed == speed &&
      other.skillEndMs == skillEndMs &&
      other.skillReadyMs == skillReadyMs &&
      other.boostEndMs == boostEndMs &&
      other.runEndMs == runEndMs &&
      other.choice == choice &&
      other.meter == meter &&
      other.queued == queued &&
      other.tracks.length == tracks.length &&
      Iterable.generate(tracks.length)
          .every((i) => other.tracks[i] == tracks[i]);

  @override
  int get hashCode => Object.hash(
    runEndMs,
    choice,
    meter,
    Object.hashAll(tracks),
    level,
    keeper,
    keeperLevel,
    stock,
    progress,
    running,
    carriers,
    speed,
    skillEndMs,
    skillReadyMs,
    boostEndMs,
    queued,
  );
}

/// Reads a station map: unknown station names are dropped, missing ones
/// default to an empty (unbuilt) station.
Map<StationId, StationState> readStations(Object? v) {
  final raw = readMap(v);
  return Map.unmodifiable({
    for (final id in StationId.values)
      id: raw[id.name] is Map
          ? StationState.fromJson((raw[id.name] as Map).cast<String, Object?>())
          : const StationState(),
  });
}

/// The Dream Library: research finished and the one running.
class ResearchState {
  const ResearchState({
    this.done = const {},
    this.activeId,
    this.startMs = 0,
    this.endMs = 0,
  });

  final Set<String> done;

  /// The research running now, or null.
  final String? activeId;
  final int startMs;
  final int endMs;

  bool get running => activeId != null;

  ResearchState copyWith({
    Set<String>? done,
    String? activeId,
    bool clearActive = false,
    int? startMs,
    int? endMs,
  }) => ResearchState(
    done: done ?? this.done,
    activeId: clearActive ? null : activeId ?? this.activeId,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
  );

  Map<String, Object?> toJson() => {
    'done': done.toList()..sort(),
    'activeId': activeId,
    'startMs': startMs,
    'endMs': endMs,
  };

  /// Unknown research ids are dropped (an unknown running one too).
  factory ResearchState.fromJson(Map<String, Object?> json) {
    final raw = json['done'];
    final done = <String>{
      if (raw is List)
        for (final id in raw.whereType<String>())
          if (Research.byId.containsKey(id)) id,
    };
    final active = readString(json['activeId']);
    final known = active != null && Research.byId.containsKey(active);
    return ResearchState(
      done: done,
      activeId: known && !done.contains(active) ? active : null,
      startMs: known ? readInt(json['startMs']) : 0,
      endMs: known ? readInt(json['endMs']) : 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ResearchState &&
      other.activeId == activeId &&
      other.startMs == startMs &&
      other.endMs == endMs &&
      other.done.length == done.length &&
      other.done.containsAll(done);

  @override
  int get hashCode =>
      Object.hash(activeId, startMs, endMs, Object.hashAllUnordered(done));
}

/// One map moment waiting to be tapped.
class MapMoment {
  const MapMoment({
    required this.seq,
    required this.kind,
    required this.untilMs,
    this.target = -1,
    this.price = 0,
    this.rarity = 0,
    this.count = 1,
    this.sinceMs = 0,
  });

  /// Running number; identifies the moment and seeds its rewards.
  final int seq;
  final MomentKind kind;

  /// It fades at this time.
  final int untilMs;

  /// A jammed station: the StationId index for the well or the Post, or
  /// 100 + loom index for a loom. -1 when it doesn't apply.
  final int target;

  /// The merchant's price in dreamlight.
  final double price;

  /// The merchant's card rarity (index into Rarity).
  final int rarity;

  /// Taps left (parade floats); 1 for the others.
  final int count;

  /// When it appeared (mist creatures dim after a grace time).
  final int sinceMs;

  MapMoment copyWith({int? count}) => MapMoment(
    seq: seq,
    kind: kind,
    untilMs: untilMs,
    target: target,
    price: price,
    rarity: rarity,
    count: count ?? this.count,
    sinceMs: sinceMs,
  );

  static const int loomTarget = 100;

  /// The loom a jam slows, or null.
  int? get jammedLoom => target >= loomTarget ? target - loomTarget : null;

  Map<String, Object?> toJson() => {
    'seq': seq,
    'kind': kind.name,
    'untilMs': untilMs,
    'target': target,
    'price': price,
    'rarity': rarity,
    'count': count,
    'sinceMs': sinceMs,
  };

  static MapMoment? fromJson(Map<String, Object?> json) {
    final kind = MomentKind.values.where((k) => k.name == json['kind']);
    // Nightmares and lucid bubbles have their own state.
    if (kind.isEmpty ||
        kind.first == MomentKind.nightmare ||
        kind.first == MomentKind.lucid) {
      return null;
    }
    return MapMoment(
      seq: readCount(json['seq']),
      kind: kind.first,
      untilMs: readInt(json['untilMs']),
      target: readIntIn(json['target'], -1, loomTarget + 7, -1),
      price: readAmount(json['price']),
      rarity: readIntIn(json['rarity'], 0, 3),
      count: readIntIn(json['count'], 1, Stations.paradeFloats, 1),
      sinceMs: readInt(json['sinceMs']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MapMoment &&
      other.seq == seq &&
      other.kind == kind &&
      other.untilMs == untilMs &&
      other.target == target &&
      other.price == price &&
      other.rarity == rarity &&
      other.count == count &&
      other.sinceMs == sinceMs;

  @override
  int get hashCode =>
      Object.hash(seq, kind, untilMs, target, price, rarity, count, sinceMs);
}

/// The map moments on the map and when the next one comes.
class MomentBoard {
  const MomentBoard({this.active = const [], this.nextMs = 0, this.seq = 0});

  final List<MapMoment> active;

  /// When the next moment is due; 0 = not scheduled yet.
  final int nextMs;
  final int seq;

  MomentBoard copyWith({List<MapMoment>? active, int? nextMs, int? seq}) =>
      MomentBoard(
        active: active ?? this.active,
        nextMs: nextMs ?? this.nextMs,
        seq: seq ?? this.seq,
      );

  Map<String, Object?> toJson() => {
    'active': [for (final m in active) m.toJson()],
    'nextMs': nextMs,
    'seq': seq,
  };

  /// At most a few moments are kept; anything past that is dropped.
  static const int maxActive = 4;

  factory MomentBoard.fromJson(Map<String, Object?> json) {
    final list = [
      for (final m in readMaps(json['active'])) ?MapMoment.fromJson(m),
    ];
    return MomentBoard(
      active: List.unmodifiable(list.take(maxActive)),
      nextMs: readInt(json['nextMs']),
      seq: readCount(json['seq']),
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! MomentBoard ||
        other.nextMs != nextMs ||
        other.seq != seq ||
        other.active.length != active.length) {
      return false;
    }
    for (var i = 0; i < active.length; i++) {
      if (other.active[i] != active[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(nextMs, seq, Object.hashAll(active));
}
