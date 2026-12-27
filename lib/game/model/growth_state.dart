/// Saved state of the Town Level and the builders (1.9).
library;

import '../../config/decor.dart';
import '../../config/growth.dart';
import '../../config/roster.dart';
import 'content_state.dart';
import 'landmark_state.dart';

/// What builders are making.
enum BuildKind {
  /// A new building.
  build,

  /// The next look of one that stands: it works on at its old pace.
  look,

  /// Another choice on its plot: it works on until that stands.
  swap,

  /// Finished buildings becoming a landmark: they work on until it stands.
  merge,
}

class BuildJob {
  const BuildJob({
    required this.id,
    required this.kind,
    required this.startMs,
    required this.endMs,
    this.ads = 0,
    this.to = '',
  });

  /// The building's map id ('loom_3', 'works', 'venue_inn').
  final String id;
  final BuildKind kind;
  final int startMs;
  final int endMs;

  /// Ads that hurried it.
  final int ads;

  /// What a rebuild turns it into (PlotChoice.id), or what goes into a
  /// landmark (map ids, with commas).
  final String to;

  BuildJob copyWith({int? startMs, int? endMs, int? ads}) => BuildJob(
    id: id,
    kind: kind,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    ads: ads ?? this.ads,
    to: to,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'startMs': startMs,
    'endMs': endMs,
    'ads': ads,
    if (to.isNotEmpty) 'to': to,
  };

  static BuildJob? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    return BuildJob(
      id: id,
      kind: BuildKind.values.asNameMap()[json['kind']] ?? BuildKind.build,
      startMs: readCount(json['startMs']),
      endMs: readCount(json['endMs']),
      ads: readIntIn(json['ads'], 0, Builders.adsPerBuild),
      to: json['to'] is String ? json['to']! as String : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BuildJob &&
      other.id == id &&
      other.kind == kind &&
      other.startMs == startMs &&
      other.endMs == endMs &&
      other.ads == ads &&
      other.to == to;

  @override
  int get hashCode => Object.hash(id, kind, startMs, endMs, ads, to);
}

class GrowthState {
  const GrowthState({
    this.town = 1,
    this.jobs = const [],
    this.builders = Builders.start,
    this.built = 0,
    this.looks = 0,
    this.teaMs = 0,
    this.adDay = -1,
    this.adsToday = 0,
    this.warpDay = -1,
    this.fresh = const [],
    this.letter = false,
    this.picks = const {},
    this.swapDay = -1,
    this.landmarks = const [],
    this.again = const {},
    this.rest = 0,
    this.decor = const {},
  });

  /// The Town Level, its bar as the fraction: 10.35 is level 10, 35% full.
  final double town;
  final List<BuildJob> jobs;

  /// How many builders work here.
  final int builders;

  /// Buildings and new looks finished, ever.
  final int built;
  final int looks;

  /// Until when Moon tea keeps the builders ten times as fast.
  final int teaMs;

  /// The local day the build ads were counted on.
  final int adDay;
  final int adsToday;

  /// The local day the last time warp was bought on.
  final int warpDay;

  /// Finished and not looked at yet, by map id.
  final List<String> fresh;

  /// A town from before 1.9: Luma's letter about what changed waits.
  final bool letter;

  /// What stands on the plots with a choice, by map id; missing = the
  /// first one.
  final Map<String, String> picks;

  /// The local day of the last free rebuild.
  final int swapDay;

  /// The landmarks that stand, oldest first. One that went into a bigger
  /// one stays in the list: what it lifts still counts.
  final List<LandmarkState> landmarks;

  /// Plots whose building went into a landmark, and the Town Level then:
  /// what stands there next is priced for it.
  final Map<String, int> again;

  /// How much of the bar still fills double, in levels.
  final double rest;

  /// Decorations that stand, by kind of building (BuildGroup.name).
  final Map<String, int> decor;

  int get level => town.floor().clamp(1, TownLevels.max);

  GrowthState copyWith({
    double? town,
    List<BuildJob>? jobs,
    int? builders,
    int? built,
    int? looks,
    int? teaMs,
    int? adDay,
    int? adsToday,
    int? warpDay,
    List<String>? fresh,
    bool? letter,
    Map<String, String>? picks,
    int? swapDay,
    List<LandmarkState>? landmarks,
    Map<String, int>? again,
    double? rest,
    Map<String, int>? decor,
  }) => GrowthState(
    town: town ?? this.town,
    jobs: jobs ?? this.jobs,
    builders: builders ?? this.builders,
    built: built ?? this.built,
    looks: looks ?? this.looks,
    teaMs: teaMs ?? this.teaMs,
    adDay: adDay ?? this.adDay,
    adsToday: adsToday ?? this.adsToday,
    warpDay: warpDay ?? this.warpDay,
    fresh: fresh ?? this.fresh,
    letter: letter ?? this.letter,
    picks: picks ?? this.picks,
    swapDay: swapDay ?? this.swapDay,
    landmarks: landmarks ?? this.landmarks,
    again: again ?? this.again,
    rest: rest ?? this.rest,
    decor: decor ?? this.decor,
  );

  Map<String, Object?> toJson() => {
    'town': town,
    'jobs': [for (final j in jobs) j.toJson()],
    'builders': builders,
    'built': built,
    'looks': looks,
    'teaMs': teaMs,
    'adDay': adDay,
    'adsToday': adsToday,
    'warpDay': warpDay,
    'fresh': fresh,
    'letter': letter,
    'picks': picks,
    'swapDay': swapDay,
    'landmarks': [for (final l in landmarks) l.toJson()],
    'again': again,
    'rest': rest,
    'decor': decor,
  };

  factory GrowthState.fromJson(Object? raw) {
    if (raw is! Map) return const GrowthState();
    final json = raw.cast<String, Object?>();
    final day = json['adDay'];
    final warp = json['warpDay'];
    final swap = json['swapDay'];
    return GrowthState(
      town: readAmount(json['town']).clamp(1.0, TownLevels.max.toDouble()),
      jobs: List.unmodifiable([
        if (json['jobs'] case final List<Object?> l)
          for (final j in l.take(Builders.most)) ?BuildJob.fromJson(j),
      ]),
      builders: readIntIn(json['builders'], Builders.start, Builders.most),
      built: readCount(json['built']),
      looks: readCount(json['looks']),
      teaMs: readCount(json['teaMs']),
      adDay: day is num && day.isFinite ? day.toInt() : -1,
      adsToday: readCount(json['adsToday']),
      warpDay: warp is num && warp.isFinite ? warp.toInt() : -1,
      fresh: List.unmodifiable([
        if (json['fresh'] case final List<Object?> l)
          for (final id in l.take(20))
            if (id is String) id,
      ]),
      letter: json['letter'] == true,
      picks: Map.unmodifiable({
        if (json['picks'] case final Map<Object?, Object?> m)
          for (final e in m.entries.take(40))
            if ((e.key, e.value) case (final String id, final String pick))
              id: pick,
      }),
      swapDay: swap is num && swap.isFinite ? swap.toInt() : -1,
      landmarks: List.unmodifiable([
        if (json['landmarks'] case final List<Object?> l)
          for (final x in {
            for (final x in l.take(40).map(LandmarkState.fromJson).nonNulls)
              x.id: x,
          }.values)
            x,
      ]),
      decor: Map.unmodifiable({
        for (final b in BuildGroup.values)
          if (json['decor'] case final Map<Object?, Object?> m)
            if (readIntIn(m[b.name], 0, Decor.most) case final n when n > 0)
              b.name: n,
      }),
      rest: readAmount(json['rest']).clamp(0.0, TownLevels.restMost),
      again: Map.unmodifiable({
        if (json['again'] case final Map<Object?, Object?> m)
          for (final e in m.entries.take(80))
            if (e.key case final String id)
              id: readIntIn(e.value, 1, TownLevels.max),
      }),
    );
  }
}
