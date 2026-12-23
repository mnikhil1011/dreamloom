/// Saved state of the Stargarden (1.6). Dawn never resets it.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../config/dunes.dart';
import '../../config/stargarden.dart';
import 'content_state.dart';

/// One plot: empty when [kind] is null.
class GardenPlot {
  const GardenPlot({
    this.kind,
    this.startMs = 0,
    this.misted = false,
    this.stored = 0,
  });

  final int? kind;

  /// When this star was planted (misting moves it back).
  final int startMs;
  final bool misted;

  /// Harvests a gardener put in the barn.
  final int stored;

  static const empty = GardenPlot();

  GardenPlot copyWith({int? startMs, bool? misted, int? stored}) => GardenPlot(
    kind: kind,
    startMs: startMs ?? this.startMs,
    misted: misted ?? this.misted,
    stored: stored ?? this.stored,
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'startMs': startMs,
    'misted': misted,
    'stored': stored,
  };

  static GardenPlot fromJson(Object? v) {
    if (v is! Map) return empty;
    final m = v.cast<String, Object?>();
    final kind = readKind(m['kind']);
    if (kind == null) return empty;
    return GardenPlot(
      kind: kind,
      startMs: readCount(m['startMs']),
      misted: readBool(m['misted']),
      stored: readIntIn(
        m['stored'],
        0,
        Stargarden.barnAt(Stargarden.upgrades[GardenUpgrade.barn]!.max),
      ),
    );
  }

  static int? readKind(Object? v) {
    final k = readInt(v, -1);
    return k >= 0 && k < Stargarden.kindCount ? k : null;
  }
}

/// Two stars in the Pollinator.
class GardenCross {
  const GardenCross({
    required this.a,
    required this.b,
    required this.startMs,
    required this.seconds,
  });
  final int a;
  final int b;
  final int startMs;
  final int seconds;

  int get child => Stargarden.childOf(a, b)!;
  int get endMs => startMs + seconds * 1000;

  Map<String, Object?> toJson() => {
    'a': a,
    'b': b,
    'startMs': startMs,
    'seconds': seconds,
  };

  static GardenCross? fromJson(Object? v) {
    if (v is! Map) return null;
    final m = v.cast<String, Object?>();
    final a = GardenPlot.readKind(m['a']);
    final b = GardenPlot.readKind(m['b']);
    if (a == null || b == null || Stargarden.childOf(a, b) == null) {
      return null;
    }
    return GardenCross(
      a: a,
      b: b,
      startMs: readCount(m['startMs']),
      seconds: readIntIn(m['seconds'], 0, 86400),
    );
  }
}

/// Ondo's supply run.
class GardenRun {
  const GardenRun(this.startMs, this.minutes);
  final int startMs;
  final int minutes;
  int get endMs => startMs + minutes * 60000;

  Map<String, Object?> toJson() => {'startMs': startMs, 'minutes': minutes};

  static GardenRun? fromJson(Object? v) {
    if (v is! Map) return null;
    final m = v.cast<String, Object?>();
    final minutes = readInt(m['minutes']);
    return Stargarden.runs.containsKey(minutes)
        ? GardenRun(readCount(m['startMs']), minutes)
        : null;
  }
}

class GardenState {
  const GardenState({
    this.startedMs = 0,
    this.dust = 0,
    this.lifetimeDust = 0,
    this.fruit = 0,
    this.seeds = const {},
    this.stars = const {},
    this.known = const {},
    this.plots = const [],
    this.crosses = const [null, null, null],
    this.levels = const {},
    this.placed = const {},
    this.run,
    this.runsDone = 0,
    this.harvests = 0,
    this.crossed = 0,
    this.mists = 0,
    this.moths = 0,
    this.visitMs = 0,
    this.starLooms = 0,
    this.sand = 0,
    this.goal = 0,
  });

  /// When the first seeds were handed over; 0 before arrival.
  final int startedMs;

  final double dust;
  final double lifetimeDust;
  final int fruit;

  /// Kind -> how many.
  final Map<int, int> seeds;
  final Map<int, int> stars;

  /// Kinds in the Starbook.
  final Set<int> known;

  final List<GardenPlot> plots;
  final List<GardenCross?> crosses;
  final Map<GardenUpgrade, int> levels;

  /// Constellation -> the points that have their star, a bit each.
  final Map<int, int> placed;

  final GardenRun? run;
  final int runsDone;
  final int harvests;
  final int crossed;
  final int mists;
  final int moths;

  /// When the last visitor was tapped.
  final int visitMs;

  /// Star looms in the town, bought with starfruit.
  final int starLooms;

  /// Sleep sand from the Dunes, spread over the beds.
  final int sand;

  /// The next first-days goal (see GardenGoals).
  final int goal;

  int level(GardenUpgrade u) => levels[u] ?? 0;
  int seedsOf(int kind) => seeds[kind] ?? 0;
  int starsOf(int kind) => stars[kind] ?? 0;

  GardenState copyWith({
    int? startedMs,
    double? dust,
    double? lifetimeDust,
    int? fruit,
    Map<int, int>? seeds,
    Map<int, int>? stars,
    Set<int>? known,
    List<GardenPlot>? plots,
    List<GardenCross?>? crosses,
    Map<GardenUpgrade, int>? levels,
    Map<int, int>? placed,
    GardenRun? run,
    bool noRun = false,
    int? runsDone,
    int? harvests,
    int? crossed,
    int? mists,
    int? moths,
    int? visitMs,
    int? starLooms,
    int? sand,
    int? goal,
  }) => GardenState(
    startedMs: startedMs ?? this.startedMs,
    dust: dust ?? this.dust,
    lifetimeDust: lifetimeDust ?? this.lifetimeDust,
    fruit: fruit ?? this.fruit,
    seeds: seeds ?? this.seeds,
    stars: stars ?? this.stars,
    known: known ?? this.known,
    plots: plots ?? this.plots,
    crosses: crosses ?? this.crosses,
    levels: levels ?? this.levels,
    placed: placed ?? this.placed,
    run: noRun ? null : run ?? this.run,
    runsDone: runsDone ?? this.runsDone,
    harvests: harvests ?? this.harvests,
    crossed: crossed ?? this.crossed,
    mists: mists ?? this.mists,
    moths: moths ?? this.moths,
    visitMs: visitMs ?? this.visitMs,
    starLooms: starLooms ?? this.starLooms,
    sand: sand ?? this.sand,
    goal: goal ?? this.goal,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GardenState &&
          other.startedMs == startedMs &&
          other.harvests == harvests &&
          jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => Object.hash(startedMs, dust, fruit, harvests, crossed);

  static Map<String, Object?> _counts(Map<int, int> m) => {
    for (final k in m.keys.toList()..sort())
      if (m[k]! > 0) '$k': m[k],
  };

  static Map<int, int> _readCounts(Object? v, int length) {
    final m = readMap(v);
    return Map.unmodifiable({
      for (var k = 0; k < length; k++)
        if (readCount(m['$k']) > 0) k: readCount(m['$k']),
    });
  }

  Map<String, Object?> toJson() => {
    'startedMs': startedMs,
    'dust': dust,
    'lifetimeDust': lifetimeDust,
    'fruit': fruit,
    'seeds': _counts(seeds),
    'stars': _counts(stars),
    'known': known.toList()..sort(),
    'plots': [for (final p in plots) p.toJson()],
    'crosses': [for (final c in crosses) c?.toJson()],
    'levels': {
      for (final u in GardenUpgrade.values)
        if (level(u) > 0) u.name: level(u),
    },
    'placed': _counts(placed),
    'run': run?.toJson(),
    'runsDone': runsDone,
    'harvests': harvests,
    'crossed': crossed,
    'mists': mists,
    'moths': moths,
    'visitMs': visitMs,
    'starLooms': starLooms,
    'sand': sand,
    'goal': goal,
  };

  /// Anything damaged or out of range falls back to a safe value.
  factory GardenState.fromJson(Map<String, Object?> json) {
    final started = readCount(json['startedMs']);
    if (started == 0) return const GardenState();
    final rawLevels = readMap(json['levels']);
    final levels = <GardenUpgrade, int>{
      for (final u in GardenUpgrade.values)
        if (readIntIn(rawLevels[u.name], 0, Stargarden.upgrades[u]!.max) > 0)
          u: readIntIn(rawLevels[u.name], 0, Stargarden.upgrades[u]!.max),
    };
    final rawKnown = json['known'];
    final rawPlots = json['plots'];
    final rawCrosses = json['crosses'];
    final placed = _readCounts(json['placed'], Stargarden.sky.length);
    return GardenState(
      startedMs: started,
      dust: readAmount(json['dust']),
      lifetimeDust: readAmount(json['lifetimeDust']),
      fruit: readCount(json['fruit']),
      seeds: _readCounts(json['seeds'], Stargarden.kindCount),
      stars: _readCounts(json['stars'], Stargarden.kindCount),
      known: Set.unmodifiable({
        ...Stargarden.starters,
        if (rawKnown is List)
          for (final k in rawKnown) ?GardenPlot.readKind(k),
      }),
      // As many plots as were bought, whatever the list says.
      plots: List.unmodifiable([
        for (
          var i = 0;
          i < Stargarden.plotsAt(levels[GardenUpgrade.plots] ?? 0);
          i++
        )
          rawPlots is List && i < rawPlots.length
              ? GardenPlot.fromJson(rawPlots[i])
              : GardenPlot.empty,
      ]),
      crosses: List.unmodifiable([
        for (var i = 0; i < 3; i++)
          rawCrosses is List && i < rawCrosses.length
              ? GardenCross.fromJson(rawCrosses[i])
              : null,
      ]),
      levels: Map.unmodifiable(levels),
      placed: Map.unmodifiable({
        for (final e in placed.entries)
          e.key: math.min(
            e.value,
            (1 << Stargarden.sky[e.key].points.length) - 1,
          ),
      }),
      run: GardenRun.fromJson(json['run']),
      runsDone: readCount(json['runsDone']),
      harvests: readCount(json['harvests']),
      crossed: readCount(json['crossed']),
      mists: readCount(json['mists']),
      moths: readCount(json['moths']),
      visitMs: readCount(json['visitMs']),
      starLooms: readIntIn(json['starLooms'], 0, Stargarden.starLoomMax),
      sand: readIntIn(json['sand'], 0, Dunes.lulls[Lull.crops]!.max),
      goal: readCount(json['goal']),
    );
  }
}
