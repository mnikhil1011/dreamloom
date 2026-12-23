/// Saved state of the Sleepsea (1.6). Dawn never resets it.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../config/dunes.dart';
import '../../config/sleepsea.dart';
import 'content_state.dart';

/// A diver's trip: under way until [endMs], then its haul waits.
class CrewTrip {
  const CrewTrip({
    required this.startMs,
    required this.minutes,
    required this.layer,
  });

  final int startMs;
  final int minutes;
  final int layer;

  int get endMs => startMs + minutes * 60000;

  Map<String, Object?> toJson() => {
    'startMs': startMs,
    'minutes': minutes,
    'layer': layer,
  };

  /// The same trip, begun [ms] sooner.
  CrewTrip earlier(int ms) => CrewTrip(
    startMs: math.max(0, startMs - ms),
    minutes: minutes,
    layer: layer,
  );

  static CrewTrip? fromJson(Object? v) {
    if (v is! Map) return null;
    final m = v.cast<String, Object?>();
    final minutes = readInt(m['minutes']);
    if (!Sleepsea.trips.containsKey(minutes)) return null;
    return CrewTrip(
      startMs: readCount(m['startMs']),
      minutes: minutes,
      layer: readIntIn(m['layer'], 0, Sleepsea.layers.length - 1),
    );
  }
}

class SeaState {
  const SeaState({
    this.lastMs = 0,
    this.deepglow = 0,
    this.lifetimeGlow = 0,
    this.tank = 0,
    this.pearls = _none,
    this.planted = _none,
    this.levels = const {},
    this.reached = 0,
    this.records = 0,
    this.air = 1,
    this.tides = 0,
    this.dives = 0,
    this.layerDives = 0,
    this.trips = const [null, null, null, null],
    this.tripsDone = 0,
    this.dreams = const {},
    this.pages = const {},
    this.companions = const {},
    this.inlay = 0,
    this.goal = 0,
    this.whales = 0,
    this.boost = 1,
    this.starlight = 0,
    this.sand = 0,
  });

  static const List<int> _none = [0, 0, 0, 0, 0, 0];

  /// Up to when the reef and the air have been counted; 0 before arrival.
  final int lastMs;

  final double deepglow;
  final double lifetimeGlow;

  /// Deepglow waiting on the reef.
  final double tank;

  /// Pearls in the bag and on the reef, by grade.
  final List<int> pearls;
  final List<int> planted;

  final Map<SeaUpgrade, int> levels;

  /// The deepest layer dived to (from 0) and the best Deep Record.
  final int reached;
  final int records;

  /// How full the Bell's tank is, 0 to 1.
  final double air;

  /// Full-air dives sent by Dawns.
  final int tides;

  /// Dives made, and dives since a new layer was first reached.
  final int dives;
  final int layerDives;

  /// One slot per berth.
  final List<CrewTrip?> trips;
  final int tripsDone;

  final Set<String> dreams;

  /// Story id -> its pages found, a bit each.
  final Map<String, int> pages;

  /// Companion id -> level.
  final Map<String, int> companions;

  /// Inlay points sent to the town's looms.
  final double inlay;

  /// The next first-days goal (see SeaGoals).
  final int goal;

  /// Dream Whales greeted.
  final int whales;

  /// What the other islands add to the reef, as of the last tick.
  final double boost;

  /// Starlight in the Bell's lamp, bought with the Stargarden's starfruit.
  final int starlight;

  /// Sleep sand from the Dunes, spread over the coral.
  final int sand;

  int level(SeaUpgrade u) => levels[u] ?? 0;
  int get plantedCount => planted.fold(0, (a, b) => a + b);
  int get bagCount => pearls.fold(0, (a, b) => a + b);

  SeaState copyWith({
    int? lastMs,
    double? deepglow,
    double? lifetimeGlow,
    double? tank,
    List<int>? pearls,
    List<int>? planted,
    Map<SeaUpgrade, int>? levels,
    int? reached,
    int? records,
    double? air,
    int? tides,
    int? dives,
    int? layerDives,
    List<CrewTrip?>? trips,
    int? tripsDone,
    Set<String>? dreams,
    Map<String, int>? pages,
    Map<String, int>? companions,
    double? inlay,
    int? goal,
    int? whales,
    double? boost,
    int? starlight,
    int? sand,
  }) => SeaState(
    lastMs: lastMs ?? this.lastMs,
    deepglow: deepglow ?? this.deepglow,
    lifetimeGlow: lifetimeGlow ?? this.lifetimeGlow,
    tank: tank ?? this.tank,
    pearls: pearls ?? this.pearls,
    planted: planted ?? this.planted,
    levels: levels ?? this.levels,
    reached: reached ?? this.reached,
    records: records ?? this.records,
    air: air ?? this.air,
    tides: tides ?? this.tides,
    dives: dives ?? this.dives,
    layerDives: layerDives ?? this.layerDives,
    trips: trips ?? this.trips,
    tripsDone: tripsDone ?? this.tripsDone,
    dreams: dreams ?? this.dreams,
    pages: pages ?? this.pages,
    companions: companions ?? this.companions,
    inlay: inlay ?? this.inlay,
    goal: goal ?? this.goal,
    whales: whales ?? this.whales,
    boost: boost ?? this.boost,
    starlight: starlight ?? this.starlight,
    sand: sand ?? this.sand,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeaState &&
          other.lastMs == lastMs &&
          jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => Object.hash(lastMs, deepglow, lifetimeGlow, dives);

  Map<String, Object?> toJson() => {
    'lastMs': lastMs,
    'deepglow': deepglow,
    'lifetimeGlow': lifetimeGlow,
    'tank': tank,
    'pearls': pearls,
    'planted': planted,
    // Always in the same order, whatever was bought or found first.
    'levels': {
      for (final u in SeaUpgrade.values)
        if (level(u) > 0) u.name: level(u),
    },
    'reached': reached,
    'records': records,
    'air': air,
    'tides': tides,
    'dives': dives,
    'layerDives': layerDives,
    'trips': [for (final t in trips) t?.toJson()],
    'tripsDone': tripsDone,
    'dreams': dreams.toList()..sort(),
    'pages': {for (final s in Sleepsea.stories) s.id: ?pages[s.id]},
    'companions': {
      for (final c in Sleepsea.companions) c.id: ?companions[c.id],
    },
    'inlay': inlay,
    'goal': goal,
    'whales': whales,
    'boost': boost,
    'starlight': starlight,
    'sand': sand,
  };

  /// Anything damaged or out of range falls back to a safe value.
  factory SeaState.fromJson(Map<String, Object?> json) {
    final rawLevels = readMap(json['levels']);
    final levels = <SeaUpgrade, int>{
      for (final u in SeaUpgrade.values)
        if (readIntIn(rawLevels[u.name], 0, Sleepsea.upgrades[u]!.max) > 0)
          u: readIntIn(rawLevels[u.name], 0, Sleepsea.upgrades[u]!.max),
    };
    final hull = levels[SeaUpgrade.hull] ?? 0;
    final last = Sleepsea.layers.length - 1;
    // Never more pearls than the reef has room for.
    var room =
        Sleepsea.plotsAt(levels[SeaUpgrade.plots] ?? 0) *
        Sleepsea.pearlsPerPlot;
    final planted = [...readInts(json['planted'], Sleepsea.pearls.length)];
    for (var g = planted.length - 1; g >= 0; g--) {
      planted[g] = math.min(planted[g], room);
      room -= planted[g];
    }
    final rawTrips = json['trips'];
    final rawDreams = json['dreams'];
    final pages = readMap(json['pages']);
    final friends = readMap(json['companions']);
    return SeaState(
      lastMs: readCount(json['lastMs']),
      deepglow: readAmount(json['deepglow']),
      lifetimeGlow: readAmount(json['lifetimeGlow']),
      tank: readAmount(json['tank']),
      pearls: readInts(json['pearls'], Sleepsea.pearls.length),
      planted: List.unmodifiable(planted),
      levels: Map.unmodifiable(levels),
      reached: readIntIn(json['reached'], 0, math.min(last, hull)),
      records: readIntIn(json['records'], 0, math.max(0, hull - last)),
      air: readDouble(json['air'], 1).clamp(0.0, 1.0),
      tides: readIntIn(json['tides'], 0, Sleepsea.maxTides),
      dives: readCount(json['dives']),
      layerDives: readCount(json['layerDives']),
      trips: List.unmodifiable([
        for (var i = 0; i < Sleepsea.crew.length; i++)
          rawTrips is List && i < rawTrips.length
              ? CrewTrip.fromJson(rawTrips[i])
              : null,
      ]),
      tripsDone: readCount(json['tripsDone']),
      dreams: Set.unmodifiable({
        if (rawDreams is List)
          for (final d in Sleepsea.dreams)
            if (rawDreams.contains(d.id)) d.id,
      }),
      pages: Map.unmodifiable({
        for (final s in Sleepsea.stories)
          if (readIntIn(pages[s.id], 0, 31) > 0)
            s.id: readIntIn(pages[s.id], 0, 31),
      }),
      companions: Map.unmodifiable({
        for (final c in Sleepsea.companions)
          if (readIntIn(friends[c.id], 0, Sleepsea.companionMax) > 0)
            c.id: readIntIn(friends[c.id], 0, Sleepsea.companionMax),
      }),
      inlay: readAmount(json['inlay']),
      goal: readCount(json['goal']),
      whales: readCount(json['whales']),
      boost: readDouble(json['boost'], 1).clamp(1.0, 1000.0),
      starlight: readIntIn(json['starlight'], 0, Sleepsea.starlightMax),
      sand: readIntIn(json['sand'], 0, Dunes.lulls[Lull.coral]!.max),
    );
  }
}
