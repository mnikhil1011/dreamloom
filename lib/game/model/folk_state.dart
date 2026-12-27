/// Saved state of the folk and their favours (1.9).
library;

import '../../config/folk.dart';
import 'content_state.dart';

class FolkState {
  const FolkState({this.done = 0, this.base = -1, this.restUntilMs = 0});

  /// Favours done, ever; it also says which one is next.
  final int done;

  /// What the favour's count stood at when it was asked; -1 before that.
  final double base;

  /// They want nothing before this.
  final int restUntilMs;

  FolkState asked(double count) =>
      FolkState(done: done, base: count, restUntilMs: restUntilMs);

  Map<String, Object?> toJson() => {
    'done': done,
    'base': base,
    'rest': restUntilMs,
  };

  factory FolkState.fromJson(Map<String, Object?> json) {
    final base = readDouble(json['base'], -1);
    return FolkState(
      done: readCount(json['done']),
      base: base < 0 ? -1 : base,
      restUntilMs: readCount(json['rest']),
    );
  }

  /// Every [Folk] in their order; whoever is missing starts anew.
  static List<FolkState> readAll(Object? json) {
    final m = readMap(json);
    return List.unmodifiable([
      for (final f in Folk.values) FolkState.fromJson(readMap(m[f.name])),
    ]);
  }

  static Map<String, Object?> writeAll(List<FolkState> all) => {
    for (final f in Folk.values) f.name: all[f.index].toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is FolkState &&
      other.done == done &&
      other.base == base &&
      other.restUntilMs == restUntilMs;

  @override
  int get hashCode => Object.hash(done, base, restUntilMs);
}
