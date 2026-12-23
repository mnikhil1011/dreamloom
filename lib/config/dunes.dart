/// The Hourglass Dunes (1.6): goods, oases, caravans, the market and the
/// Great Hourglass. Checked by test/game/dunes_test.dart; paced by
/// tool/simulate_dunes.dart.
library;

import 'dart:math' as math;

/// What the oases make. Sleep sand is not sold: it goes to the other
/// islands.
enum Good { shells, tea, honey, glass, silk, sleep }

class GoodDef {
  const GoodDef(this.name, this.one);
  final String name;

  /// One load of it, in words.
  final String one;
}

class OasisDef {
  const OasisDef(
    this.name,
    this.good,
    this.ring,
    this.x, {
    this.buried = false,
    this.clue,
  });
  final String name;
  final Good good;

  /// How far out it lies: 0 is beside the market.
  final int ring;

  /// Across the map, 0 to 1.
  final double x;

  /// Hidden until a sandstorm uncovers it.
  final bool buried;

  /// What its keeper remembers of the Sandman.
  final String? clue;
}

enum DuneUpgrade {
  caravans,
  masters,
  saddles,
  wells,
  sails,
  stalls,
  keepers,
  yard,
  hourglass,
}

class DuneUpgradeDef {
  const DuneUpgradeDef(
    this.name,
    this.what, {
    required this.max,
    required this.cost,
    required this.growth,
    this.needsRing = 0,
  });
  final String name;
  final String what;
  final int max;
  final double cost;
  final double growth;

  /// The ring that must be reached first.
  final int needsRing;
}

/// What sleep sand does for the other places.
enum Lull { town, coral, crops }

class LullDef {
  const LullDef(this.name, this.what, this.max, this.cost, this.growth);
  final String name;
  final String what;
  final int max;
  final int cost;
  final double growth;
}

class DuneCrewDef {
  const DuneCrewDef(this.id, this.name, {this.master = true});
  final String id;
  final String name;

  /// A caravan master, or an oasis keeper.
  final bool master;
}

/// What can ride along on a caravan the player sends by hand.
enum Extra { none, dreams, pearl, fruit }

class DuneFriend {
  const DuneFriend(this.id, this.name, this.gives, this.how, this.steps);
  final String id;
  final String name;
  final String gives;

  /// What raises it, with {0} for the count.
  final String how;
  final List<int> steps;
}

/// What Grain asks for in a week.
enum WeekAsk { hand, mixed, contracts }

abstract final class Dunes {
  static const List<GoodDef> goods = [
    GoodDef('Lullaby shells', 'shells'),
    GoodDef('Moon tea', 'tea'),
    GoodDef('Cactus honey', 'honey'),
    GoodDef('Dune glass', 'glass'),
    GoodDef('Mirage silk', 'silk'),
    GoodDef('Sleep sand', 'sleep sand'),
  ];

  static const int rings = 6;
  static const List<String> ringNames = [
    'The Market Wells',
    'The Humming Dunes',
    'The Glass Flats',
    'The Mirage Coast',
    'The Violet Sands',
    'The Edge of Morning',
  ];

  /// Finished constellations that light the way to each ring.
  static const List<int> ringStars = [0, 2, 4, 7, 11, 16];

  static const List<OasisDef> oases = [
    // The Market Wells
    OasisDef('Teacup Spring', Good.tea, 0, 0.16),
    OasisDef('Shell Hollow', Good.shells, 0, 0.84),
    OasisDef('Yawning Well', Good.sleep, 0, 0.5),
    OasisDef('Camel’s Rest', Good.shells, 0, 0.14),
    // The Humming Dunes
    OasisDef(
      'Bumble Palms',
      Good.honey,
      1,
      0.5,
      clue: 'He bought honey here, and paid with a yawn.',
    ),
    OasisDef('Kettle Rock', Good.tea, 1, 0.86),
    OasisDef('Pillow Dune', Good.sleep, 1, 0.16),
    OasisDef('Whistling Cove', Good.shells, 1, 0.62),
    OasisDef('The Lost Bathtub', Good.honey, 1, 0.88, buried: true),
    // The Glass Flats
    OasisDef('Mirror Pool', Good.glass, 2, 0.14),
    OasisDef(
      'Marble Court',
      Good.glass,
      2,
      0.5,
      clue: 'His slippers left two rows of glass behind him.',
    ),
    OasisDef('Honeycomb Cliff', Good.honey, 2, 0.86),
    OasisDef('Hush Basin', Good.sleep, 2, 0.32),
    OasisDef('The Buried Piano', Good.shells, 2, 0.7, buried: true),
    // The Mirage Coast
    OasisDef('Silk Lagoon', Good.silk, 3, 0.84),
    OasisDef('Almost Island', Good.silk, 3, 0.16),
    OasisDef('Steeping Sands', Good.tea, 3, 0.5),
    OasisDef(
      'Lull Harbour',
      Good.sleep,
      3,
      0.68,
      clue: 'He asked the way to somewhere quiet, then forgot it.',
    ),
    OasisDef('The Upside-down Palm', Good.glass, 3, 0.3, buried: true),
    // The Violet Sands
    OasisDef('Lavender Wells', Good.honey, 4, 0.16),
    OasisDef('Looking-glass Lake', Good.glass, 4, 0.84),
    OasisDef(
      'Weaver’s Dune',
      Good.silk,
      4,
      0.5,
      clue: 'She wove him a blanket the size of a hill.',
    ),
    OasisDef('Drowsy Delta', Good.sleep, 4, 0.3),
    OasisDef('The Forgotten Fountain', Good.tea, 4, 0.72, buried: true),
    // The Edge of Morning
    OasisDef('First Light Well', Good.silk, 5, 0.5),
    OasisDef('The Long Echo', Good.shells, 5, 0.14),
    OasisDef(
      'Sunrise Kiln',
      Good.glass,
      5,
      0.86,
      clue: 'The fires were out. Somebody was asleep, they said.',
    ),
    OasisDef('Nod’s End', Good.sleep, 5, 0.3),
    OasisDef('The Sunken Clock', Good.honey, 5, 0.7, buried: true),
    // Found only with every clue: the hill that breathes.
    OasisDef('The Sleeping Dune', Good.sleep, 5, 0.5, buried: true),
  ];

  static const int sleepingDune = 29;
  static bool isSpring(int o) => o >= 0 && o < oases.length;

  /// What the first two stops cost: nothing, they are open on arrival.
  static const List<int> starters = [0, 1];

  static final List<int> ordinary = [
    for (var i = 0; i < oases.length; i++)
      if (!oases[i].buried) i,
  ];

  /// The buried oasis of each ring but the first.
  static int? buriedOf(int ring) {
    for (var i = 0; i < oases.length; i++) {
      if (oases[i].buried && oases[i].ring == ring && i != sleepingDune) {
        return i;
      }
    }
    return null;
  }

  static const List<double> _openCost = [60, 1500, 2e5, 1.5e7, 8e8, 4e10];
  static const double _openGrowth = 3.0;

  static final List<double> openCost = [
    for (var i = 0; i < oases.length; i++)
      starters.contains(i) || oases[i].buried
          ? 0
          : _openCost[oases[i].ring] *
                math.pow(_openGrowth, _placeInRing(i) - (i < 4 ? 2 : 0)),
  ];

  static int _placeInRing(int i) => [
    for (var k = 0; k < i; k++)
      if (oases[k].ring == oases[i].ring) k,
  ].length;

  // ------------------------------------------------------------ caravans

  /// What one full stop is worth at a fair price, by ring.
  static const List<double> stopSand = [6, 26, 170, 1300, 1.05e4, 8e4];

  /// Bags of sleep sand in a full stop, by ring.
  static const List<int> stopSleep = [1, 2, 3, 4, 5, 7];

  /// Minutes to the furthest stop and back, by ring.
  static const List<double> ringMinutes = [1.5, 5, 12, 20, 32, 45];
  static const int firstTripSeconds = 15;

  static double minutesOf(int a, int b) {
    final p = oases[a];
    final q = oases[b];
    final far = math.max(p.ring, q.ring);
    final near = math.min(p.ring, q.ring);
    return ringMinutes[far] * (1 + 0.35 * (p.x - q.x).abs()) +
        0.15 * ringMinutes[near];
  }

  /// Minutes until an emptied oasis is full again, by ring.
  static const List<double> refillMinutes = [2.5, 8, 16, 26, 40, 55];

  /// Two different goods sell better together.
  static const double mixedBonus = 0.25;

  /// A closed road means a detour.
  static const double stormSlow = 1.6;

  static double extraBonus(Extra e, [int grade = 0]) => switch (e) {
    Extra.none => 0,
    Extra.dreams => 0.5,
    Extra.pearl => 0.6 + 0.4 * grade,
    Extra.fruit => 1,
  };

  /// Starfruit in one load of it.
  static const int fruitLoad = 5;

  /// The Dream Post sets a crate of dreams aside this often.
  static const int crateMinutes = 240;
  static const int crateMax = 3;

  // -------------------------------------------------------------- market

  static const int priceHours = 4;
  static const List<double> prices = [0.7, 0.85, 1, 1.2, 1.5];
  static const double wantedPrice = 2;

  // -------------------------------------------------------------- storms

  /// The first storm shows itself soon after arrival.
  static const int firstStormMinutes = 22;
  static const int stormEveryMinutes = 180;
  static const int stormMinutes = 25;

  // ------------------------------------------------------------ upgrades

  static const Map<DuneUpgrade, DuneUpgradeDef> upgrades = {
    DuneUpgrade.caravans: DuneUpgradeDef(
      'Caravans',
      'One more caravan on the road',
      max: 4,
      cost: 45,
      growth: 150,
    ),
    DuneUpgrade.masters: DuneUpgradeDef(
      'Caravan master',
      'Runs a caravan’s route again and again, even while you’re away',
      max: 4,
      cost: 260,
      growth: 180,
    ),
    DuneUpgrade.saddles: DuneUpgradeDef(
      'Bigger saddlebags',
      'Every caravan carries more',
      max: 60,
      cost: 20,
      growth: 1.75,
    ),
    DuneUpgrade.wells: DuneUpgradeDef(
      'Deeper wells',
      'Oases fill up again sooner',
      max: 12,
      cost: 120,
      growth: 7,
    ),
    DuneUpgrade.sails: DuneUpgradeDef(
      'Wider sails',
      'Caravans travel faster',
      max: 15,
      cost: 90,
      growth: 5.5,
    ),
    DuneUpgrade.stalls: DuneUpgradeDef(
      'Market stalls',
      'Everything sells for more',
      max: 30,
      cost: 400,
      growth: 2.9,
      needsRing: 1,
    ),
    DuneUpgrade.keepers: DuneUpgradeDef(
      'Oasis keeper',
      'Looks after the wells: every load is fuller',
      max: 2,
      cost: 9000,
      growth: 4000,
      needsRing: 1,
    ),
    DuneUpgrade.yard: DuneUpgradeDef(
      'Bigger yard',
      'Room for one more waiting load for each master',
      max: 10,
      cost: 800,
      growth: 9,
    ),
    DuneUpgrade.hourglass: DuneUpgradeDef(
      'Taller Great Hourglass',
      'Saves more time, and fills faster',
      max: 12,
      cost: 500,
      growth: 8,
    ),
  };

  static double costOf(DuneUpgrade u, int level) =>
      upgrades[u]!.cost * math.pow(upgrades[u]!.growth, level).toDouble();

  static int caravansAt(int level) => 1 + level;
  static double saddlesAt(int level) => math.pow(1.24, level).toDouble();
  static double wellsAt(int level) => math.pow(0.93, level).toDouble();
  static double sailsAt(int level) => math.pow(0.95, level).toDouble();
  static double stallsAt(int level) => 1 + 0.08 * level;
  static double keepersAt(int level) => 1 + 0.25 * level;
  static int yardAt(int level) => 4 + 2 * level;

  // ------------------------------------------------------ Great Hourglass

  /// Minutes it holds, and minutes saved for each minute of play. While
  /// the game is closed it only trickles.
  static int bankAt(int level) => 30 + 30 * level;
  static double fillAt(int level) => 2 + 0.25 * level;
  static const double awayFill = 0.08;

  /// The least worth flipping it for.
  static const int flipMin = 5;

  // ---------------------------------------------------------- sleep sand

  static const Map<Lull, LullDef> lulls = {
    Lull.town: LullDef(
      'Sleepers for the town',
      'More townsfolk nod off, so every dream in the town is worth 3% more.',
      80,
      4,
      1.145,
    ),
    Lull.coral: LullDef(
      'Sand for the coral',
      'The Sleepsea’s reef glows 6% brighter.',
      20,
      6,
      1.28,
    ),
    Lull.crops: LullDef(
      'Sand for the star beds',
      'Stars grow 2% faster in the Stargarden.',
      12,
      8,
      1.42,
    ),
  };
  static const double townLull = 0.03;
  static const double coralLull = 0.06;
  static const double cropsLull = 0.02;

  static int lullCost(Lull l, int level) =>
      (lulls[l]!.cost * math.pow(lulls[l]!.growth, level)).round();

  // ---------------------------------------------------------------- crew

  static const List<DuneCrewDef> crew = [
    DuneCrewDef('dune_pasha', 'Pasha'),
    DuneCrewDef('dune_isra', 'Isra'),
    DuneCrewDef('dune_tomo', 'Tomo'),
    DuneCrewDef('dune_lune', 'Lune'),
    DuneCrewDef('dune_dab', 'Dab', master: false),
    DuneCrewDef('dune_saffi', 'Saffi', master: false),
  ];
  static final List<DuneCrewDef> masters = [
    for (final c in crew)
      if (c.master) c,
  ];
  static final List<DuneCrewDef> keepers = [
    for (final c in crew)
      if (!c.master) c,
  ];
  static bool isCrew(String id) => crew.any((c) => c.id == id);
  static const double crewStep = 0.10;

  static const List<DuneFriend> friends = [
    DuneFriend(
      'humpkin',
      'Humpkin',
      'Every caravan carries more',
      '{0} loads brought home',
      [10, 60, 250, 800, 2000],
    ),
    DuneFriend(
      'fennip',
      'Fennip',
      'Storm finds are worth more',
      '{0} things dug up after storms',
      [2, 8, 25, 60, 120],
    ),
    DuneFriend(
      'tumblet',
      'Tumblet',
      'The Great Hourglass fills faster',
      '{0} flips of the Great Hourglass',
      [2, 8, 25, 60, 120],
    ),
  ];
  static const double humpkinStep = 0.05;
  static const double fennipStep = 0.25;
  static const double tumbletStep = 0.08;

  // ----------------------------------------------------------- contracts

  static const int contractSlots = 3;
  static const int contractHours = 20;

  /// Hours until a finished order is followed by the next.
  static const int contractGapHours = 3;
  static const int contractStars = 2;

  /// Loads a contract asks for.
  static int contractNeed(int roll) => 2 + roll % 4;

  // ----------------------------------------------------------- the search

  /// Clues from oases, then the ones Grain writes home about, one a week.
  static final List<int> clueOases = [
    for (var i = 0; i < oases.length; i++)
      if (oases[i].clue != null) i,
  ];
  static const List<String> letterClues = [
    'Grain’s first letter: “He counts sheep in the wrong order. Listen for it.”',
    'Grain’s second letter: “The tall dunes hum. One of them hums in tune.”',
    'Grain’s third letter: “Sand runs uphill near him. I followed it, then slept.”',
  ];
  static int get clues => clueOases.length + letterClues.length;

  static int weekNeed(WeekAsk ask) => switch (ask) {
    WeekAsk.hand => 12,
    WeekAsk.mixed => 20,
    WeekAsk.contracts => 6,
  };
  static WeekAsk askOf(int week) => WeekAsk.values[week % 3];
  static const int weekStars = 25;

  /// Minutes in the Great Hourglass that wake the Sandman.
  static const int wakeMinutes = 180;
  static const double awakeBonus = 0.25;
  static const int wakeStars = 200;

  /// After he wakes: wishes, without end.
  static const double wishStep = 0.01;
  static double wishCost(int level) => 4e12 * math.pow(1.6, level).toDouble();
}
