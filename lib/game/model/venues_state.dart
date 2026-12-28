/// Saved state of the places people visit (1.8: the Dream Theater and what
/// follows it) and of the mission chain.
library;

import '../../config/taps.dart';
import 'content_state.dart';

/// One place: how far it is built, and what is on.
class VenueState {
  const VenueState({
    this.level = 0,
    this.show = 0,
    this.startMs = 0,
    this.endMs = 0,
    this.times = 0,
  });

  /// 0 = not built.
  final int level;

  /// Which of its shows is on, by index; meaningful while [endMs] > 0.
  final int show;
  final int startMs;

  /// When the show ends; 0 = nothing on. It stays until collected.
  final int endMs;

  /// Wishes made or trays shared here, ever.
  final int times;

  bool get playing => endMs > 0;

  VenueState copyWith({
    int? level,
    int? show,
    int? startMs,
    int? endMs,
    int? times,
  }) => VenueState(
    level: level ?? this.level,
    show: show ?? this.show,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    times: times ?? this.times,
  );

  Map<String, Object?> toJson() => {
    'level': level,
    'show': show,
    'startMs': startMs,
    'endMs': endMs,
    'times': times,
  };

  factory VenueState.fromJson(Map<String, Object?> json) => VenueState(
    level: readIntIn(json['level'], 0, maxLevel),
    show: readIntIn(json['show'], 0, 2),
    startMs: readCount(json['startMs']),
    endMs: readCount(json['endMs']),
    times: readCount(json['times']),
  );

  static const int maxLevel = 100;
}

/// How hurried one building is: its last taps, and a caught mote.
class TapBoost {
  const TapBoost({this.taps = const [], this.moteMs = 0});

  /// When each counted tap came, oldest first.
  final List<int> taps;

  /// Until when the mote's x3 lasts.
  final int moteMs;

  TapBoost copyWith({List<int>? taps, int? moteMs}) =>
      TapBoost(taps: taps ?? this.taps, moteMs: moteMs ?? this.moteMs);

  Map<String, Object?> toJson() => {'taps': taps, 'moteMs': moteMs};

  factory TapBoost.fromJson(Map<String, Object?> json) => TapBoost(
    taps: List.unmodifiable([
      if (json['taps'] case final List<Object?> l)
        for (final t in l.take(Taps.most)) readCount(t),
    ]),
    moteMs: readCount(json['moteMs']),
  );
}

class VenuesState {
  const VenuesState({
    this.goal = -1,
    this.mark = 0,
    this.small = -1,
    this.smallMark = 0,
    this.nextSmall = 0,
    this.cheers = 0,
    this.boosts = const {},
    this.mote = '',
    this.nextMote = 0,
    this.shows = 0,
    this.hurryMs = 0,
    this.drops = 0,
    this.dropMs = const [],
    this.golden = -1,
    this.diary = 0,
    this.diaryDay = 0,
    this.venues = const {},
  });

  /// The mission the player is on, counted from 0; -1 = not looked yet.
  final int goal;

  /// What an endless mission's count stood at when it began.
  final double mark;

  /// The small extra mission that fills a long wait (Goals.small, 2.0):
  /// -1 = none, else how many there were before it. What its count stood at
  /// when it began, and the play time from which the next may come.
  final int small;
  final double smallMark;
  final double nextSmall;

  /// Taps that hurried a building, all in all.
  final int cheers;

  /// Buildings hurried now, by map id.
  final Map<String, TapBoost> boosts;

  /// The building a dream mote floats over ('' = none), and the play time
  /// (Stats.playSeconds) at which the next one comes.
  final String mote;
  final double nextMote;

  /// Shows seen to the end, all places.
  final int shows;

  /// Until when the bakery's buns make everyone hurry.
  final int hurryMs;

  /// Dream drops caught, all in all.
  final int drops;

  /// From when each place of the square has a drop again; missing = now.
  final List<int> dropMs;

  /// The place whose next drop is golden; -1 = none.
  final int golden;

  /// Pages of the Dream Diary, and the day the last was written.
  final int diary;
  final int diaryDay;

  /// By venue id; missing = not built.
  final Map<String, VenueState> venues;

  VenueState venue(String id) => venues[id] ?? const VenueState();

  VenuesState withVenue(String id, VenueState v) =>
      copyWith(venues: Map.unmodifiable({...venues, id: v}));

  VenuesState copyWith({
    int? goal,
    double? mark,
    int? small,
    double? smallMark,
    double? nextSmall,
    int? cheers,
    Map<String, TapBoost>? boosts,
    String? mote,
    double? nextMote,
    int? shows,
    int? hurryMs,
    int? drops,
    List<int>? dropMs,
    int? golden,
    int? diary,
    int? diaryDay,
    Map<String, VenueState>? venues,
  }) => VenuesState(
    goal: goal ?? this.goal,
    mark: mark ?? this.mark,
    small: small ?? this.small,
    smallMark: smallMark ?? this.smallMark,
    nextSmall: nextSmall ?? this.nextSmall,
    cheers: cheers ?? this.cheers,
    boosts: boosts ?? this.boosts,
    mote: mote ?? this.mote,
    nextMote: nextMote ?? this.nextMote,
    shows: shows ?? this.shows,
    hurryMs: hurryMs ?? this.hurryMs,
    drops: drops ?? this.drops,
    dropMs: dropMs ?? this.dropMs,
    golden: golden ?? this.golden,
    diary: diary ?? this.diary,
    diaryDay: diaryDay ?? this.diaryDay,
    venues: venues ?? this.venues,
  );

  Map<String, Object?> toJson() => {
    'goal': goal,
    'mark': mark,
    'small': small,
    'smallMark': smallMark,
    'nextSmall': nextSmall,
    'cheers': cheers,
    'boosts': {for (final e in boosts.entries) e.key: e.value.toJson()},
    'mote': mote,
    'nextMote': nextMote,
    'shows': shows,
    'hurryMs': hurryMs,
    'drops': drops,
    'dropMs': dropMs,
    'golden': golden,
    'diary': diary,
    'diaryDay': diaryDay,
    'venues': {for (final e in venues.entries) e.key: e.value.toJson()},
  };

  /// [known] tells which venue ids this version has.
  factory VenuesState.fromJson(
    Map<String, Object?> json,
    bool Function(String) known,
  ) {
    final mark = json['mark'];
    final raw = json['venues'];
    return VenuesState(
      goal: readIntIn(json['goal'] ?? -1, -1, 1000000),
      mark: mark is num && mark.isFinite && mark > 0 ? mark.toDouble() : 0,
      small: readIntIn(json['small'] ?? -1, -1, 1000000),
      smallMark: readAmount(json['smallMark']),
      nextSmall: readAmount(json['nextSmall']),
      cheers: readCount(json['cheers']),
      boosts: Map.unmodifiable({
        for (final e in readMap(json['boosts']).entries.take(12))
          e.key: TapBoost.fromJson(readMap(e.value)),
      }),
      mote: readString(json['mote']) ?? '',
      nextMote: readAmount(json['nextMote']),
      shows: readCount(json['shows']),
      hurryMs: readCount(json['hurryMs']),
      drops: readCount(json['drops']),
      dropMs: List.unmodifiable([
        if (json['dropMs'] case final List<Object?> l)
          for (final v in l.take(64)) readCount(v),
      ]),
      golden: readIntIn(json['golden'] ?? -1, -1, 63),
      diary: readIntIn(json['diary'], 0, 1000),
      diaryDay: readCount(json['diaryDay']),
      venues: Map.unmodifiable({
        if (raw is Map)
          for (final e in raw.entries)
            if (e.key is String && known(e.key as String) && e.value is Map)
              e.key as String: VenueState.fromJson(
                (e.value as Map).cast<String, Object?>(),
              ),
      }),
    );
  }
}
