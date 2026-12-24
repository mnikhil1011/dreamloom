/// Saved state of the launch extras (1.6): the Night Pass, the island
/// packs, Opening Night, and what the player was asked already.
library;

import '../../config/islands.dart';
import '../../config/night_pass.dart';
import 'content_state.dart';

class PassState {
  const PassState({
    this.season = 0,
    this.startMs = 0,
    this.points = 0,
    this.taken = const {},
    this.bought = false,
    this.midnight = false,
    this.midnightTaken = const {},
    this.ahead = 0,
    this.aheadMidnight = 0,
    this.seen = -1,
    this.day = -1,
    this.today = 0,
  });

  /// 1 for the first season; 0 before it.
  final int season;
  final int startMs;
  final int points;

  /// Steps (1 to 30) whose reward was taken.
  final Set<int> taken;

  /// The pass was bought for this season.
  final bool bought;

  /// The Midnight Pass too, and the steps taken in its row.
  final bool midnight;
  final Set<int> midnightTaken;

  /// Rows paid for beyond this season's: one for each season to come.
  final int ahead;
  final int aheadMidnight;

  /// Island deeds counted so far (all time; -1 = not looked yet), and how
  /// many points they gave on [day].
  final int seen;
  final int day;
  final int today;

  PassState copyWith({
    int? season,
    int? startMs,
    int? points,
    Set<int>? taken,
    bool? bought,
    bool? midnight,
    Set<int>? midnightTaken,
    int? ahead,
    int? aheadMidnight,
    int? seen,
    int? day,
    int? today,
  }) => PassState(
    season: season ?? this.season,
    startMs: startMs ?? this.startMs,
    points: points ?? this.points,
    taken: taken ?? this.taken,
    bought: bought ?? this.bought,
    midnight: midnight ?? this.midnight,
    midnightTaken: midnightTaken ?? this.midnightTaken,
    ahead: ahead ?? this.ahead,
    aheadMidnight: aheadMidnight ?? this.aheadMidnight,
    seen: seen ?? this.seen,
    day: day ?? this.day,
    today: today ?? this.today,
  );

  Map<String, Object?> toJson() => {
    'season': season,
    'startMs': startMs,
    'points': points,
    // Its name from when the pass was free (up to 1.6.3).
    'free': taken.toList(),
    'bought': bought,
    'midnight': midnight,
    'midnightTaken': midnightTaken.toList(),
    'ahead': ahead,
    'aheadMidnight': aheadMidnight,
    'seen': seen,
    'day': day,
    'today': today,
  };

  static Set<int> _steps(Object? raw) => Set.unmodifiable({
    if (raw is List)
      for (final v in raw)
        if (v is num && v >= 1 && v <= NightPass.steps) v.toInt(),
  });

  factory PassState.fromJson(Map<String, Object?> json) => PassState(
    season: readCount(json['season']),
    startMs: readCount(json['startMs']),
    points: readIntIn(json['points'], 0, NightPass.points),
    taken: _steps(json['free']),
    midnight: json['midnight'] == true,
    midnightTaken: _steps(json['midnightTaken']),
    bought: readBool(json['bought']),
    ahead: readCount(json['ahead']),
    aheadMidnight: readCount(json['aheadMidnight']),
    seen: readInt(json['seen'], -1),
    day: readInt(json['day'], -1),
    today: readIntIn(json['today'], 0, NightPass.islandADay),
  );
}

class LaunchState {
  const LaunchState({
    this.pass = const PassState(),
    this.packUntil = const {},
    this.packs = const {},
    this.openingMs = 0,
    this.keepsake = false,
    this.reviewMs = 0,
    this.reviewDue = false,
    this.surveys = const {},
  });

  final PassState pass;

  /// When each island's pack stops being offered.
  final Map<IslandId, int> packUntil;

  /// Packs bought: their looks are the player's for good.
  final Set<IslandId> packs;

  /// When this player's Opening Night began; 0 = not yet.
  final int openingMs;

  /// The lantern only Opening Night gives.
  final bool keepsake;

  /// When the store's review window was last asked for; 0 = never.
  final int reviewMs;

  /// Something happy just happened: ask at the next quiet moment.
  final bool reviewDue;

  /// Days (3, 10) whose short survey was answered or waved away.
  final Set<int> surveys;

  LaunchState copyWith({
    PassState? pass,
    Map<IslandId, int>? packUntil,
    Set<IslandId>? packs,
    int? openingMs,
    bool? keepsake,
    int? reviewMs,
    bool? reviewDue,
    Set<int>? surveys,
  }) => LaunchState(
    pass: pass ?? this.pass,
    packUntil: packUntil ?? this.packUntil,
    packs: packs ?? this.packs,
    openingMs: openingMs ?? this.openingMs,
    keepsake: keepsake ?? this.keepsake,
    reviewMs: reviewMs ?? this.reviewMs,
    reviewDue: reviewDue ?? this.reviewDue,
    surveys: surveys ?? this.surveys,
  );

  Map<String, Object?> toJson() => {
    'pass': pass.toJson(),
    'packUntil': {for (final e in packUntil.entries) e.key.name: e.value},
    'packs': [
      for (final id in IslandId.values)
        if (packs.contains(id)) id.name,
    ],
    'openingMs': openingMs,
    'keepsake': keepsake,
    'reviewMs': reviewMs,
    'reviewDue': reviewDue,
    'surveys': surveys.toList(),
  };

  factory LaunchState.fromJson(Map<String, Object?> json) {
    final until = readMap(json['packUntil']);
    final packs = json['packs'];
    final surveys = json['surveys'];
    return LaunchState(
      pass: PassState.fromJson(readMap(json['pass'])),
      packUntil: Map.unmodifiable({
        for (final id in IslandId.values)
          if (readCount(until[id.name]) > 0) id: readCount(until[id.name]),
      }),
      packs: Set.unmodifiable({
        if (packs is List)
          for (final id in IslandId.values)
            if (packs.contains(id.name)) id,
      }),
      openingMs: readCount(json['openingMs']),
      keepsake: readBool(json['keepsake']),
      reviewMs: readCount(json['reviewMs']),
      reviewDue: readBool(json['reviewDue']),
      surveys: Set.unmodifiable({
        if (surveys is List)
          for (final v in surveys)
            if (v is num && v > 0 && v < 1000) v.toInt(),
      }),
    );
  }
}
