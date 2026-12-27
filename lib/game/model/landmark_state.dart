import '../../config/balance.dart';
import '../../config/landmarks.dart';
import 'content_state.dart';

/// A building that went into a landmark: what it was (its choice).
typedef LandmarkPart = ({String id, String pick});

/// A landmark that stands (1.9). Its parts are kept: all they helped still
/// counts.
class LandmarkState {
  const LandmarkState({
    required this.id,
    this.level = 1,
    this.parts = const [],
    this.nextMs = 0,
  });

  /// GrandWorkDef.id.
  final String id;
  final int level;
  final List<LandmarkPart> parts;

  /// When its next present is ready.
  final int nextMs;

  LandmarkState copyWith({
    int? level,
    List<LandmarkPart>? parts,
    int? nextMs,
  }) => LandmarkState(
    id: id,
    level: level ?? this.level,
    parts: parts ?? this.parts,
    nextMs: nextMs ?? this.nextMs,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'level': level,
    'parts': {for (final p in parts) p.id: p.pick},
    'nextMs': nextMs,
  };

  static LandmarkState? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (!Landmarks.byId.containsKey(id)) return null;
    return LandmarkState(
      id: id! as String,
      level: readIntIn(json['level'], 1, Landmarks.maxLevel),
      parts: List.unmodifiable([
        if (json['parts'] case final Map<Object?, Object?> m)
          for (final e in m.entries.take(Balance.looms.length))
            if ((e.key, e.value) case (final String id, final String pick))
              (id: id, pick: pick),
      ]),
      nextMs: readCount(json['nextMs']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LandmarkState &&
      other.id == id &&
      other.level == level &&
      other.nextMs == nextMs &&
      other.parts.length == parts.length &&
      other.parts.indexed.every((e) => e.$2 == parts[e.$1]);

  @override
  int get hashCode => Object.hash(id, level, nextMs, Object.hashAll(parts));
}
