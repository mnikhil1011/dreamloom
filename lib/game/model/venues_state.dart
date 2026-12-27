/// Saved state of the places people visit (1.8: the Dream Theater and what
/// follows it) and of the mission chain.
library;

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

class VenuesState {
  const VenuesState({
    this.goal = -1,
    this.mark = 0,
    this.cheers = 0,
    this.cheerMs = 0,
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

  /// Workers cheered on, and when the last cheer paid.
  final int cheers;
  final int cheerMs;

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
    int? cheers,
    int? cheerMs,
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
    cheers: cheers ?? this.cheers,
    cheerMs: cheerMs ?? this.cheerMs,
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
    'cheers': cheers,
    'cheerMs': cheerMs,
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
      cheers: readCount(json['cheers']),
      cheerMs: readCount(json['cheerMs']),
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
