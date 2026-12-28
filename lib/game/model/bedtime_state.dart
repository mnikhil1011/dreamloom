import '../../config/bedtime.dart';
import '../../config/roster.dart';
import 'content_state.dart';

/// One morning's postcard, enough to draw it again.
class Postcard {
  const Postcard({
    required this.day,
    required this.dream,
    required this.town,
    this.places = const [],
    this.framed = false,
  });

  /// The local day it was opened on.
  final int day;
  final BuildGroup dream;

  /// The Town Level of that morning.
  final int town;

  /// The buildings on it (ids of the roster).
  final List<String> places;

  /// With the Postcard Office's golden frame.
  final bool framed;

  Map<String, Object?> toJson() => {
    'day': day,
    'dream': dream.name,
    'town': town,
    'places': places,
    'framed': framed,
  };

  static Postcard? fromJson(Object? json) {
    if (json is! Map) return null;
    final dream = BuildGroup.values.asNameMap()[json['dream']];
    final day = readInt(json['day'], -1);
    if (dream == null || day < 0) return null;
    final places = json['places'];
    return Postcard(
      day: day,
      dream: dream,
      town: readInt(json['town'], 1),
      places: [
        if (places is List)
          for (final p in places)
            if (p is String && Roster.byId.containsKey(p)) p,
      ],
      framed: readBool(json['framed']),
    );
  }
}

/// The bedtime dream (1.9), config/bedtime.dart.
class BedtimeState {
  const BedtimeState({
    this.dream,
    this.picked = -1,
    this.today,
    this.day = -1,
    this.cards = const [],
  });

  /// Picked for the night, not opened yet.
  final BuildGroup? dream;

  /// The local day it was picked on: it opens after it.
  final int picked;

  /// The dream of [day], which the town still feels.
  final BuildGroup? today;
  final int day;

  /// The album, oldest first.
  final List<Postcard> cards;

  Map<String, Object?> toJson() => {
    'dream': ?dream?.name,
    'picked': picked,
    'today': ?today?.name,
    'day': day,
    'cards': [for (final c in cards) c.toJson()],
  };

  factory BedtimeState.fromJson(Map<String, Object?> json) {
    final names = BuildGroup.values.asNameMap();
    final cards = json['cards'];
    final all = [
      if (cards is List)
        for (final c in cards) ?Postcard.fromJson(c),
    ];
    return BedtimeState(
      dream: names[json['dream']],
      picked: readInt(json['picked'], -1),
      today: names[json['today']],
      day: readInt(json['day'], -1),
      cards: List.unmodifiable(
        all.length > Bedtime.album
            ? all.sublist(all.length - Bedtime.album)
            : all,
      ),
    );
  }
}
