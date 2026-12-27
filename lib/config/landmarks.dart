/// Grand Works (1.9): finished buildings merge into a landmark. Nothing is
/// ever taken away: a landmark keeps all its parts made and helped, grows
/// on by itself, and its parts' plots are free to build on again.
library;

import 'balance.dart';
import 'growth.dart';
import 'roster.dart';
import 'stations.dart';

/// What a landmark is made of, and what waits there every few hours.
class GrandWorkDef {
  const GrandWorkDef({
    required this.id,
    required this.name,
    required this.line,
    required this.tab,
    required this.level,
    required this.present,
    this.looms = 0,
    this.parts = const [],
    this.names = const {},
    this.namedBy = '',
    this.flow,
    this.after,
    this.icon = 'pick_spool',
  });

  /// Saved: never rename.
  final String id;
  final String name;

  /// What it does, in a few words.
  final String line;
  final BuildGroup tab;

  /// The Town Level it opens at.
  final int level;
  final LandmarkPresent present;

  /// This many finished looms go in (the smallest first).
  final int looms;

  /// These buildings go in: map ids, or landmarks for the last one.
  final List<String> parts;

  /// Its name by what stood on the plot of [namedBy].
  final Map<String, String> names;
  final String namedBy;

  /// The station that works on inside it and grows with it.
  final StationId? flow;

  /// The landmark that has to stand first.
  final String? after;

  /// The picture of its present (a sprite name).
  final String icon;

  int get size => looms > 0 ? looms : parts.length;
}

/// What a landmark gives to whoever taps it.
enum LandmarkPresent {
  /// Dreamlight, [Landmarks.lightSeconds] of it.
  light,

  /// Gems.
  gems,

  /// Dream shards.
  shards,

  /// Helper cards.
  cards,

  /// A good part of the way to a rare dream.
  rare,

  /// All of them.
  all,
}

abstract final class Landmarks {
  static const hall1 = GrandWorkDef(
    id: 'hall_1',
    name: 'Grand Loom Hall',
    line: 'Two finished looms under one great roof.',
    tab: BuildGroup.weave,
    level: 30,
    looms: 2,
    present: LandmarkPresent.rare,
  );
  static const spring = GrandWorkDef(
    id: 'spring',
    name: 'Moon Spring',
    line: 'Both wells in one. The moonlight never ends.',
    tab: BuildGroup.gather,
    level: 34,
    parts: ['well', 'venue_well2'],
    namedBy: 'venue_well2',
    names: {
      'sky': 'Starfall Spring',
      'water': 'Tide Spring',
      'mist': 'Fog Spring',
    },
    flow: StationId.well,
    present: LandmarkPresent.light,
    icon: 'pick_drop',
  );
  static const tower = GrandWorkDef(
    id: 'tower',
    name: 'Dream Post Tower',
    line: 'Both posts in one. Dreams fly out all night.',
    tab: BuildGroup.deliver,
    level: 36,
    parts: ['post', 'venue_post2'],
    namedBy: 'venue_post2',
    names: {
      'cards': 'Telegraph Tower',
      'letters': 'Grand Sorting House',
      'voice': 'Lullaby Radio Tower',
    },
    flow: StationId.post,
    present: LandmarkPresent.shards,
    icon: 'pick_card',
  );
  static const hall2 = GrandWorkDef(
    id: 'hall_2',
    name: 'Rainbow Loom Hall',
    line: 'Three finished looms weave every colour at once.',
    tab: BuildGroup.weave,
    level: 38,
    looms: 3,
    after: 'hall_1',
    present: LandmarkPresent.cards,
  );
  static const spire = GrandWorkDef(
    id: 'spire',
    name: 'Sleeper Spire',
    line: 'Three homes, stacked up to the clouds.',
    tab: BuildGroup.homes,
    level: 42,
    parts: ['venue_hammocks', 'venue_houses', 'venue_lofts'],
    present: LandmarkPresent.cards,
    icon: 'pick_home',
  );
  static const carnival = GrandWorkDef(
    id: 'carnival',
    name: 'Grand Dream Carnival',
    line: 'Theater, rides and tame nightmares, all in one place.',
    tab: BuildGroup.fun,
    level: 46,
    parts: ['venue_theater', 'venue_menagerie', 'venue_fairground'],
    namedBy: 'venue_theater',
    names: {
      'puppet': 'Grand Puppet Carnival',
      'opera': 'Grand Opera Carnival',
      'shadow': 'Grand Shadow Carnival',
    },
    present: LandmarkPresent.gems,
    icon: 'show_puppet',
  );
  static const hall3 = GrandWorkDef(
    id: 'hall_3',
    name: 'Starlight Loom Hall',
    line: 'Three finished looms, and thread made of stars.',
    tab: BuildGroup.weave,
    level: 50,
    looms: 3,
    after: 'hall_2',
    present: LandmarkPresent.shards,
  );

  /// The Wonder: the end of the first story.
  static const great = GrandWorkDef(
    id: 'great',
    name: 'The Dreamloom',
    line: 'The Wonder that gave the town its name.',
    tab: BuildGroup.weave,
    level: 60,
    parts: ['land_hall_1', 'land_hall_2', 'land_hall_3'],
    after: 'hall_3',
    present: LandmarkPresent.all,
  );

  /// In the order they open.
  static const all = [
    hall1,
    spring,
    tower,
    hall2,
    spire,
    carnival,
    hall3,
    great,
  ];

  static final Map<String, GrandWorkDef> byId = {for (final d in all) d.id: d};

  /// The map id of a landmark, and back.
  static String mapId(String id) => 'land_$id';
  static GrandWorkDef? of(String mapId) =>
      mapId.startsWith('land_') ? byId[mapId.substring(5)] : null;

  // -------------------------------------------------------------- numbers

  /// How long the builders need. The parts work on until it stands.
  static const double mergeSeconds = 6 * 3600;

  /// What a merge gives at once.
  static const int moonstones = 5;
  static const int gems = 10;

  /// How much of a Town Level it fills.
  static const double townLevels = 0.3;

  /// What a merge costs, in seconds of the income usual at its Town Level.
  static const double priceSeconds = 3600;
  static double price(GrandWorkDef d) =>
      TownLevels.incomeAt(d.level) * priceSeconds;

  /// A landmark's own levels, and the ones that bring a new look.
  static const int maxLevel = 300;
  static const List<int> looks = [1, 50, 150];
  static int look(int level) => looks.where((l) => level >= l).length;

  /// All the town makes: more by this much at level 1, and by this much
  /// again with every level.
  static const double share = 0.10;
  static const double sharePerLevel = 0.004;

  /// A landmark that holds the well or the Post makes it this much quicker
  /// with every level, as one more level would have.
  static const double flowPerLevel = 1.07;

  /// What such a level costs: it goes on where the building stopped.
  static const double flowGrowth = 1.125;

  /// The price of its second level as a share of [price], and how fast
  /// prices grow.
  static const double levelShare = 0.02;
  static const double levelGrowth = 1.05;

  // ------------------------------------------------------------- presents

  static const int presentSeconds = 4 * 3600;
  static const double lightSeconds = 600;
  static const int presentGems = 2;
  static const int presentShards = 3;
  static const int presentCards = 3;
  static const double presentRare = 0.35;

  // --------------------------------------------------- looms built again

  /// A loom built where one was merged spins stronger dreams: each one
  /// this many times what the last did, and as much dearer.
  static const double again = 40;

  /// Loom [d] as the [rank]th loom built again, opened at [townLevel].
  static LoomDef reborn(LoomDef d, int rank, int townLevel) =>
      _reborn[(d.id, rank, townLevel)] ??= _make(d, rank, townLevel);
  static final Map<(String, int, int), LoomDef> _reborn = {};

  static LoomDef _make(LoomDef d, int rank, int townLevel) {
    final last = Balance.looms.last;
    var scale = 1.0;
    for (var i = 0; i < rank; i++) {
      scale *= again;
    }
    return LoomDef(
      id: d.id,
      name: d.name,
      baseCost: last.baseCost * scale,
      output: last.output * scale / last.cycleSeconds * d.cycleSeconds,
      cycleSeconds: d.cycleSeconds,
      growth: last.growth,
      color: d.color,
      icon: d.icon,
      helperName: d.helperName,
      helperFactor: d.helperFactor,
      townLevel: townLevel,
    );
  }
}
