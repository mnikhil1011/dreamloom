/// Saved state of the islands (1.6). Dawn never touches it.
library;

import '../../config/islands.dart';
import 'content_state.dart';
import 'sea_state.dart';

class IslandsState {
  const IslandsState({
    this.boatRepaired = false,
    this.bottleRead = false,
    this.visited = const {},
    this.place,
    this.sea = const SeaState(),
  });

  /// The wrecked Dream Boat on the town's shore is seaworthy again.
  final bool boatRepaired;

  /// The message in the bottle has been read.
  final bool bottleRead;

  /// Islands whose first journey is done.
  final Set<IslandId> visited;

  /// Where the player is: an island, or null for the town.
  final IslandId? place;

  /// The Sleepsea.
  final SeaState sea;

  IslandsState copyWith({
    bool? boatRepaired,
    bool? bottleRead,
    Set<IslandId>? visited,
    IslandId? place,
    bool toTown = false,
    SeaState? sea,
  }) => IslandsState(
    boatRepaired: boatRepaired ?? this.boatRepaired,
    bottleRead: bottleRead ?? this.bottleRead,
    visited: visited ?? this.visited,
    place: toTown ? null : place ?? this.place,
    sea: sea ?? this.sea,
  );

  Map<String, Object?> toJson() => {
    'boatRepaired': boatRepaired,
    'bottleRead': bottleRead,
    'visited': [
      for (final id in IslandId.values)
        if (visited.contains(id)) id.name,
    ],
    'place': place?.name,
    'sea': sea.toJson(),
  };

  factory IslandsState.fromJson(Map<String, Object?> json) {
    final raw = json['visited'];
    final visited = Set<IslandId>.unmodifiable({
      if (raw is List)
        for (final id in IslandId.values)
          if (raw.contains(id.name)) id,
    });
    final place = IslandId.values.asNameMap()[readString(json['place'])];
    return IslandsState(
      // Whoever has been to an island had a boat.
      boatRepaired: readBool(json['boatRepaired']) || visited.isNotEmpty,
      bottleRead: readBool(json['bottleRead']),
      visited: visited,
      // Never start on an island the player hasn't travelled to.
      place: visited.contains(place) ? place : null,
      sea: SeaState.fromJson(readMap(json['sea'])),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is IslandsState &&
      other.boatRepaired == boatRepaired &&
      other.bottleRead == bottleRead &&
      other.place == place &&
      other.sea == sea &&
      other.visited.length == visited.length &&
      other.visited.containsAll(visited);

  @override
  int get hashCode => Object.hash(
    boatRepaired,
    bottleRead,
    place,
    sea,
    Object.hashAllUnordered(visited),
  );
}
