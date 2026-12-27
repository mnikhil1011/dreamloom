import 'content_state.dart';

/// Special nights (1.9): the lights caught today, the treats taken, and
/// the keepsakes of nights played to the end.
class NightsState {
  const NightsState({
    this.day = '',
    this.caught = 0,
    this.taken = 0,
    this.nextAt = 0,
    this.shower = 0,
    this.twice = false,
    this.dayIndex = -1,
    this.keepsakes = const {},
  });

  /// The night and day the counts below belong to; '' = none yet.
  final String day;
  final int caught;

  /// Treats taken, in order.
  final int taken;

  /// The play time (stats.playSeconds) at which the next light is there.
  final double nextAt;

  /// Lights of a shower still in the air.
  final int shower;

  /// The last treat was taken twice.
  final bool twice;

  /// The local day of [day], so a clock set back brings no treats again.
  final int dayIndex;

  /// Ids of nights whose last treat was reached, e.g. holi_2027-03-22.
  final Set<String> keepsakes;

  NightsState copyWith({
    String? day,
    int? caught,
    int? taken,
    double? nextAt,
    int? shower,
    bool? twice,
    int? dayIndex,
    Set<String>? keepsakes,
  }) => NightsState(
    day: day ?? this.day,
    caught: caught ?? this.caught,
    taken: taken ?? this.taken,
    nextAt: nextAt ?? this.nextAt,
    shower: shower ?? this.shower,
    twice: twice ?? this.twice,
    dayIndex: dayIndex ?? this.dayIndex,
    keepsakes: keepsakes ?? this.keepsakes,
  );

  Map<String, Object?> toJson() => {
    'day': day,
    'caught': caught,
    'taken': taken,
    'nextAt': nextAt,
    'shower': shower,
    'twice': twice,
    'dayIndex': dayIndex,
    'keepsakes': keepsakes.toList(),
  };

  factory NightsState.fromJson(Map<String, Object?> json) {
    final keep = json['keepsakes'];
    return NightsState(
      day: json['day'] is String ? json['day']! as String : '',
      caught: readIntIn(json['caught'], 0, 1000),
      taken: readIntIn(json['taken'], 0, 20),
      nextAt: readAmount(json['nextAt']),
      shower: readIntIn(json['shower'], 0, 100),
      twice: readBool(json['twice']),
      dayIndex: readInt(json['dayIndex'], -1),
      keepsakes: Set.unmodifiable({
        if (keep is List)
          for (final k in keep.whereType<String>().take(500)) k,
      }),
    );
  }
}
