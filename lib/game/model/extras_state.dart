import 'dart:math' as math;

import '../../config/companions.dart';
import '../../config/minigames.dart';
import 'content_state.dart';

/// A minigame building and its plays.
class MinigameState {
  const MinigameState({
    this.level = 0,
    this.plays = 0,
    this.rechargeMs = 0,
    this.best = 0,
    this.startedMs = 0,
    this.runScore = 0,
    this.held = true,
  });

  /// Building level; 0 = not built.
  final int level;

  /// Plays left (limited games).
  final int plays;

  /// Limited games: when the next play recharges (0 = full). Unlimited
  /// games: when the cooldown ends.
  final int rechargeMs;
  final double best;

  /// When the play in progress started; 0 = none. Its reward is paid by
  /// the one finish that clears it.
  final int startedMs;

  /// The score of the play in progress so far, saved as it is played. A
  /// play left open (the app was killed) is finished with it, not
  /// replayed.
  final double runScore;

  /// False in a save from before 1.9 for a game that had no limit then:
  /// [plays] and [rechargeMs] mean nothing yet, it starts with a full
  /// stash (MinigameRules.refresh).
  final bool held;

  bool get built => level > 0;
  bool get playing => startedMs > 0;

  MinigameState copyWith({
    int? level,
    int? plays,
    int? rechargeMs,
    double? best,
    int? startedMs,
    double? runScore,
    bool? held,
  }) => MinigameState(
    level: level ?? this.level,
    plays: plays ?? this.plays,
    rechargeMs: rechargeMs ?? this.rechargeMs,
    best: best ?? this.best,
    startedMs: startedMs ?? this.startedMs,
    runScore: runScore ?? this.runScore,
    held: held ?? this.held,
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'plays': plays,
    'rechargeMs': rechargeMs,
    'best': best,
    'startedMs': startedMs,
    'runScore': runScore,
    'held': held,
  };

  factory MinigameState.fromJson(
    Map<String, Object?> json, {
    bool held = true,
  }) => MinigameState(
    level: readIntIn(json['level'], 0, Minigames.maxLevel),
    plays: readIntIn(json['plays'], 0, 99),
    rechargeMs: readInt(json['rechargeMs']),
    best: readAmount(json['best']),
    startedMs: readInt(json['startedMs']),
    runScore: readAmount(json['runScore']),
    held: json['held'] is bool ? json['held']! as bool : held,
  );

  @override
  bool operator ==(Object other) =>
      other is MinigameState &&
      other.level == level &&
      other.plays == plays &&
      other.rechargeMs == rechargeMs &&
      other.best == best &&
      other.startedMs == startedMs &&
      other.runScore == runScore &&
      other.held == held;

  @override
  int get hashCode =>
      Object.hash(level, plays, rechargeMs, best, startedMs, runScore, held);
}

/// Games without a limit before 1.9.
const _onceUnlimited = {'bottle', 'conveyor_sort'};

/// Reads the minigame map: unknown ids are dropped.
Map<String, MinigameState> readMinigames(Object? v) {
  final raw = readMap(v);
  return Map.unmodifiable({
    for (final e in raw.entries)
      if (Minigames.byId.containsKey(e.key) && e.value is Map)
        e.key: MinigameState.fromJson(
          (e.value as Map).cast<String, Object?>(),
          held: !_onceUnlimited.contains(e.key),
        ),
  });
}

/// Companions owned (by level), the active ones, the tamed nightmares
/// asleep in the Companion Nook, and nightmare essence.
class CompanionsState {
  const CompanionsState({
    this.levels = const {},
    this.active = const [],
    this.nook = const [],
    this.hatched = 0,
    this.essence = 0,
  });

  /// Owned companion id -> level (1 to 5).
  final Map<String, int> levels;

  /// Active companion ids (at most the slots).
  final List<String> active;

  /// Wake-up times of the tamed nightmares in the Nook.
  final List<int> nook;

  /// Tamed nightmares woken so far (seeds the next pick).
  final int hatched;

  /// Nightmare essence.
  final double essence;

  int levelOf(String id) => levels[id] ?? 0;
  bool owns(String id) => levelOf(id) > 0;

  CompanionsState copyWith({
    Map<String, int>? levels,
    List<String>? active,
    List<int>? nook,
    int? hatched,
    double? essence,
  }) => CompanionsState(
    levels: levels ?? this.levels,
    active: active ?? this.active,
    nook: nook ?? this.nook,
    hatched: hatched ?? this.hatched,
    essence: essence ?? this.essence,
  );

  Map<String, Object?> toJson() => {
    'levels': levels,
    'active': active,
    'nook': nook,
    'hatched': hatched,
    'essence': essence,
  };

  /// Unknown companions are dropped; levels clamped; only owned ones can
  /// be active, without repeats, at most two.
  factory CompanionsState.fromJson(Map<String, Object?> json) {
    final levels = <String, int>{
      for (final e in readMap(json['levels']).entries)
        if (Companions.byId.containsKey(e.key) &&
            readIntIn(e.value, 0, Companions.maxLevel) > 0)
          e.key: readIntIn(e.value, 0, Companions.maxLevel),
    };
    final raw = json['active'];
    final active = <String>[];
    if (raw is List) {
      for (final id in raw.whereType<String>()) {
        if (levels.containsKey(id) && !active.contains(id)) active.add(id);
      }
    }
    final nook = json['nook'];
    return CompanionsState(
      levels: Map.unmodifiable(levels),
      active: List.unmodifiable(active.take(Companions.baseSlots + 1)),
      nook: List.unmodifiable([
        if (nook is List)
          for (final t in nook.take(Companions.nookSize)) readInt(t),
      ]),
      hatched: readCount(json['hatched']),
      essence: math.min(readAmount(json['essence']), 1e12),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CompanionsState &&
      other.hatched == hatched &&
      other.essence == essence &&
      _sameMap(other.levels, levels) &&
      _sameList(other.active, active) &&
      _sameList(other.nook, nook);

  @override
  int get hashCode => Object.hash(
    hatched,
    essence,
    Object.hashAllUnordered(levels.entries.map((e) => '${e.key}${e.value}')),
    Object.hashAll(active),
    Object.hashAll(nook),
  );

  static bool _sameMap(Map<String, int> a, Map<String, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  static bool _sameList<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
