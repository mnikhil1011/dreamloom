/// The Stargarden (1.6): 96 kinds of star in 8 families, how they are
/// crossed, the constellations and everything stardust buys. Plain numbers
/// and words; the rules are in game/engine/stargarden.dart.
library;

import 'dart:math' as math;

class StarFamily {
  const StarFamily(this.name, this.what, this.color, this.kinds);
  final String name;
  final String what;
  final int color;

  /// Its twelve kinds, from quick to slow growers. Saves keep a star's
  /// place in these lists, so never reorder them.
  final List<String> kinds;
}

/// The garden's weather week: some stars can only be crossed in one.
enum GardenSeason { blossom, sunny, leaf, snow }

/// What must be true, besides having both parents, for a cross to work.
sealed class CrossNeed {
  const CrossNeed();
}

/// A pearl from the Sleepsea of at least this grade; the cross uses it.
class NeedsPearl extends CrossNeed {
  const NeedsPearl(this.grade);
  final int grade;
}

class NeedsShower extends CrossNeed {
  const NeedsShower();
}

class NeedsSeason extends CrossNeed {
  const NeedsSeason(this.season);
  final GardenSeason season;
}

/// Everything stardust buys.
enum GardenUpgrade {
  greenhouse,
  plots,
  soil,
  mist,
  gardener,
  barn,
  cloud,
  pollinator,
}

class GardenUpgradeDef {
  const GardenUpgradeDef({
    required this.name,
    required this.what,
    required this.max,
    required this.cost,
    required this.growth,
    this.needsHouse = 0,
  });
  final String name;
  final String what;
  final int max;
  final double cost;
  final double growth;

  /// Greenhouses that must stand first.
  final int needsHouse;
}

/// A constellation's own gift, on top of what each one gives every place.
enum SkyGift { town, sea, garden, grow }

class Constellation {
  const Constellation(this.name, this.points, this.lines);
  final String name;

  /// Where its stars go, in a 100 x 100 square.
  final List<(int, int)> points;

  /// Pairs of points joined by a line.
  final List<(int, int)> lines;
}

class GardenerDef {
  const GardenerDef(this.id, this.name);

  /// Also the id of their helper card.
  final String id;
  final String name;
}

/// A garden companion comes, and levels up, for things done here.
class GardenFriend {
  const GardenFriend(this.id, this.name, this.what, this.how, this.steps);
  final String id;
  final String name;
  final String what;

  /// What brings it ("{0} moths shooed").
  final String how;
  final List<int> steps;
}

abstract final class Stargarden {
  // --------------------------------------------------------------- stars

  static const int perFamily = 12;

  static const List<StarFamily> families = [
    StarFamily('Dewstars', 'Round and shy, awake before anyone', 0xFF8FE3F0, [
      'Dewdrop',
      'First Blink',
      'Misty Pip',
      'Puddle Star',
      'Cloudcup',
      'Morning Bead',
      'Rainwink',
      'Glass Marble',
      'Fogberry',
      'Silver Drip',
      'Lake Mirror',
      'The Quiet Drop',
    ]),
    StarFamily('Emberstars', 'Warm as a hand under a pillow', 0xFFFF9B5E, [
      'Ember',
      'Cinder Pip',
      'Matchlight',
      'Toast Star',
      'Hearthling',
      'Cocoa Glow',
      'Kettlestar',
      'Marshmallow',
      'Lava Button',
      'Dragon Yawn',
      'Bonfire Crown',
      'The Last Coal',
    ]),
    StarFamily('Petalstars', 'They open one ray at a time', 0xFFF7A8D0, [
      'Petal Pip',
      'Daisywink',
      'Clover Five',
      'Tulip Lamp',
      'Pollen Puff',
      'Rosy Compass',
      'Moon Poppy',
      'Lilac Whirl',
      'Night Jasmine',
      'Peony Moon',
      'Garland Star',
      'The Thousandth Petal',
    ]),
    StarFamily('Froststars', 'Six points, and never two alike', 0xFFBFD4FF, [
      'Snow Pip',
      'Mitten Star',
      'Icicle Tip',
      'Sleigh Bell',
      'Pine Frost',
      'Skating Star',
      'Sugar Drift',
      'Polar Button',
      'Blue Hush',
      'Glacier Heart',
      'Aurora Shard',
      'The First Snowflake',
    ]),
    StarFamily('Lanternstars', 'Somebody left the light on', 0xFFFFD66B, [
      'Wick',
      'Paper Glow',
      'Porch Star',
      'Firefly Jar',
      'Harbour Light',
      'Window Seven',
      'Festival Star',
      'Reading Lamp',
      'Gold Lattice',
      'Lighthouse Eye',
      'Midnight Sun',
      'The Lamp Left On',
    ]),
    StarFamily('Songstars', 'Hold one to your ear', 0xFFB79CFF, [
      'Hum',
      'Two-Note',
      'Bell Pip',
      'Reed Star',
      'Harp Wink',
      'Lullaby Three',
      'Music Box',
      'Cello Star',
      'Echo Twin',
      'Choir Star',
      'Slow Waltz',
      'The Song Nobody Wrote',
    ]),
    StarFamily('Seastars', 'Each grew around a pearl', 0xFF5FD9C4, [
      'Tidepip',
      'Salt Wink',
      'Shell Star',
      'Kelp Lantern',
      'Coral Five',
      'Bubble Crown',
      'Current Star',
      'Whale Freckle',
      'Deep Compass',
      'Pearl Moon',
      'Trench Lamp',
      'The Tide’s Own Star',
    ]),
    StarFamily('Cometstars', 'Caught on a night of falling stars', 0xFFFF7FA8, [
      'Spark Tail',
      'Quickwish',
      'Ribbon Star',
      'Skipping Star',
      'Kite Comet',
      'Long Hello',
      'Slingstar',
      'Silver Scarf',
      'Twice Around',
      'Hundred Years',
      'Falling Upward',
      'The Wish Itself',
    ]),
  ];

  static final int kindCount = families.length * perFamily;

  static int kind(int family, int i) => family * perFamily + i;
  static int familyOf(int kind) => kind ~/ perFamily;
  static int placeOf(int kind) => kind % perFamily;
  static String nameOf(int kind) =>
      families[familyOf(kind)].kinds[placeOf(kind)];

  /// Known from the first day.
  static final List<int> starters = [kind(0, 0), kind(1, 0)];

  /// Two kinds of each grow time per family.
  static const List<int> growMinutes = [5, 30, 120, 480, 1440, 2880];
  static int tierOf(int kind) => placeOf(kind) ~/ 2;
  static int minutesOf(int kind) => growMinutes[tierOf(kind)];

  /// Stardust of one harvest. Slow stars pay less a minute, so that quick
  /// ones reward playing and slow ones reward a plan.
  static double dustOf(int kind) =>
      6.0 *
      math.pow(3.2, familyOf(kind)) *
      math.pow(minutesOf(kind) / 5, 0.8) *
      math.pow(1.12, placeOf(kind));

  static const List<int> _fruit = [0, 1, 2, 4, 7, 10];
  static int fruitOf(int kind) => _fruit[tierOf(kind)];

  /// The chance that a harvest leaves a second seed.
  static const double extraSeed = 0.35;

  // ------------------------------------------------------------- crosses

  /// The parents of every kind but the starters. Each pair makes one kind
  /// at most, and every parent can be had before its child.
  static final List<(int, int)?> parents = [
    for (var k = 0; k < families.length * perFamily; k++) _parents(k),
  ];

  static (int, int)? _parents(int k) {
    final f = familyOf(k), i = placeOf(k);
    if (i == 0) return f < 2 ? null : (kind(f - 1, 1), kind(f - 2, 1));
    if (i == 1) {
      return switch (f) {
        0 => (kind(0, 0), kind(1, 0)),
        1 => (kind(1, 0), kind(0, 1)),
        _ => (kind(f, 0), kind(f - 1, 1)),
      };
    }
    // Its slower sister and a star from another family, further and
    // further afield.
    final span = math.min(families.length, i + 1);
    var g = (f + i) % span;
    if (g == f) g = (g + 1) % span;
    return (kind(f, i - 1), kind(g, i - 2));
  }

  static final Map<int, int> _children = {
    for (final (k, p) in parents.indexed)
      if (p != null) _pair(p.$1, p.$2): k,
  };

  static int _pair(int a, int b) => math.min(a, b) * 1000 + math.max(a, b);

  /// What [a] and [b] make together, or null.
  static int? childOf(int a, int b) => _children[_pair(a, b)];

  /// 18 kinds want a pearl, the Cometstars a meteor shower, and six
  /// others their own season.
  static CrossNeed? needOf(int kind) {
    final f = familyOf(kind), i = placeOf(kind);
    if (f == 6) return NeedsPearl(i ~/ 2);
    if (f == 7) return const NeedsShower();
    if (i == 6) return const NeedsPearl(2);
    if (i == 9) return NeedsSeason(GardenSeason.values[f % 4]);
    return null;
  }

  static const List<String> seasonNames = [
    'Blossom week',
    'Sunny week',
    'Leaf week',
    'Snow week',
  ];

  static GardenSeason seasonOf(int dayIndex) =>
      GardenSeason.values[(dayIndex ~/ 7) % GardenSeason.values.length];

  /// Falling stars fill the sky every Saturday and Sunday.
  static bool showerOn(int weekday) =>
      weekday == DateTime.saturday || weekday == DateTime.sunday;

  /// The first cross of all is quick; later ones take a quarter of the
  /// new star's own time.
  static int crossSeconds(int kind, {required bool first}) =>
      first ? 20 : (minutesOf(kind) * 15).clamp(60, 4 * 3600);
  static const int crossSeeds = 2;

  // ------------------------------------------------------------ upgrades

  static const Map<GardenUpgrade, GardenUpgradeDef> upgrades = {
    GardenUpgrade.greenhouse: GardenUpgradeDef(
      name: 'Greenhouse',
      what: 'Room for one more family of stars',
      max: 6,
      cost: 0,
      growth: 1,
    ),
    GardenUpgrade.plots: GardenUpgradeDef(
      name: 'Plots',
      what: 'Two more stars grow at once',
      max: 10,
      cost: 150,
      growth: 4.2,
    ),
    GardenUpgrade.soil: GardenUpgradeDef(
      name: 'Cloud soil',
      what: 'Every harvest gives more stardust',
      max: 60,
      cost: 60,
      growth: 2.3,
    ),
    GardenUpgrade.mist: GardenUpgradeDef(
      name: 'Misting can',
      what: 'Misting a star saves more time',
      max: 5,
      cost: 300,
      growth: 9,
    ),
    GardenUpgrade.gardener: GardenUpgradeDef(
      name: 'Gardener',
      what: 'Harvests and replants six plots, even while you’re away',
      max: 4,
      cost: 400,
      growth: 40,
    ),
    GardenUpgrade.barn: GardenUpgradeDef(
      name: 'Star barn',
      what: 'Gardeners store one more harvest of every plot',
      max: 10,
      cost: 900,
      growth: 5,
    ),
    GardenUpgrade.cloud: GardenUpgradeDef(
      name: 'Rain cloud',
      what: 'Six more plots are always misted',
      max: 4,
      cost: 20000,
      growth: 30,
      needsHouse: 1,
    ),
    GardenUpgrade.pollinator: GardenUpgradeDef(
      name: 'Pollinator',
      what: 'One more cross at the same time',
      max: 2,
      cost: 30000,
      growth: 300,
      needsHouse: 1,
    ),
  };

  /// What each new family's greenhouse costs. Two stand on arrival.
  static const List<double> houseCosts = [900, 2e5, 1.5e7, 6e8, 1.2e10, 1.5e11];

  static double costOf(GardenUpgrade u, int level) =>
      u == GardenUpgrade.greenhouse
      ? houseCosts[level]
      : upgrades[u]!.cost * math.pow(upgrades[u]!.growth, level);

  static int familiesAt(int houses) => 2 + houses;
  static int plotsAt(int level) => 4 + 2 * level;
  static double soilAt(int level) => math.pow(1.22, level).toDouble();
  static double mistCut(int level) => 0.10 + 0.03 * level;
  static const int plotsPerGardener = 6;
  static int barnAt(int level) => 2 + level;

  // ------------------------------------------------------------- helpers

  static const List<GardenerDef> gardeners = [
    GardenerDef('gard_tansy', 'Tansy'),
    GardenerDef('gard_bo', 'Bo'),
    GardenerDef('gard_wisp', 'Wisp'),
    GardenerDef('gard_maro', 'Maro'),
  ];

  static bool isGardener(String id) => gardeners.any((g) => g.id == id);
  static const double gardenerStep = 0.10;

  /// Ondo's supply runs: minutes -> seeds.
  static const Map<int, int> runs = {60: 2, 240: 5, 480: 8};

  static const List<GardenFriend> friends = [
    GardenFriend(
      'mothling',
      'Mothling',
      'More stardust from every harvest',
      '{0} moths shooed',
      [5, 30, 100, 250, 600],
    ),
    GardenFriend(
      'puffin_cloud',
      'Puffkin',
      'Stars grow faster',
      '{0} stars misted',
      [20, 100, 300, 800, 2000],
    ),
    GardenFriend(
      'twinkit',
      'Twinkit',
      'Every cross gives more seeds',
      '{0} new kinds found',
      [6, 18, 36, 60, 90],
    ),
  ];
  static const double mothlingStep = 0.06;
  static const double puffkinStep = 0.02;

  /// Seconds between two visitors (a moth, or a falling star).
  static const int visitSeconds = 60;
  static const int showerVisitSeconds = 20;

  // ----------------------------------------------------------- starfruit

  /// All keepers' skills ready again; an hour off the Library's research.
  static const int skillFruit = 6;
  static const int researchFruit = 8;
  static const int researchMinutes = 60;

  /// Star looms: every level lifts all dream income for good.
  static const double starLoomStep = 0.03;
  static const int starLoomMax = 100;
  static int starLoomCost(int level) => (8 * math.pow(1.15, level)).round();

  // ------------------------------------------------------ constellations

  /// What every finished constellation adds everywhere.
  static const double skyStep = 0.02;

  static double giftOf(SkyGift g) => switch (g) {
    SkyGift.town => 0.05,
    SkyGift.sea => 0.08,
    SkyGift.garden => 0.08,
    SkyGift.grow => 0.02,
  };

  static SkyGift giftFor(int constellation) =>
      SkyGift.values[constellation % SkyGift.values.length];

  /// How many can be worked on at once.
  static const int openAtOnce = 3;

  /// The kind each of a constellation's points asks for.
  static final List<List<int>> wants = [
    for (final (c, k) in sky.indexed)
      [for (var s = 0; s < k.points.length; s++) _want(c, s)],
  ];

  static int _want(int c, int s) {
    if (c == 0) return kind(s % 2, s ~/ 2);
    final span = math.min(families.length, 2 + (c * 6 / 21).floor());
    final top = 1 + (c * 10 / 23).round();
    return kind((c + s) % span, math.max(0, top - s % 3));
  }

  static const List<Constellation> sky = [
    Constellation(
      'The Teacup',
      [(28, 40), (72, 40), (50, 74)],
      [(0, 1), (1, 2), (2, 0)],
    ),
    Constellation(
      'The Slipper',
      [(20, 62), (46, 66), (80, 56)],
      [(0, 1), (1, 2)],
    ),
    Constellation(
      'The Kite',
      [(50, 16), (74, 42), (50, 80), (26, 42)],
      [(0, 1), (1, 2), (2, 3), (3, 0)],
    ),
    Constellation(
      'The Snail',
      [(24, 66), (48, 44), (70, 62), (84, 38)],
      [(0, 1), (1, 2), (2, 3)],
    ),
    Constellation(
      'The Umbrella',
      [(18, 48), (50, 20), (82, 48), (50, 82)],
      [(0, 1), (1, 2), (2, 0), (1, 3)],
    ),
    Constellation(
      'The Paper Boat',
      [(16, 52), (36, 78), (64, 78), (84, 52)],
      [(0, 1), (1, 2), (2, 3), (3, 0)],
    ),
    Constellation(
      'The Teddy Bear',
      [(28, 24), (72, 24), (22, 60), (78, 60), (50, 82)],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4)],
    ),
    Constellation(
      'The Key',
      [(26, 28), (46, 42), (62, 58), (80, 74), (70, 84)],
      [(0, 1), (1, 2), (2, 3), (2, 4)],
    ),
    Constellation(
      'The Sleeping Cat',
      [(20, 58), (32, 30), (52, 42), (78, 52), (62, 76)],
      [(0, 1), (1, 2), (2, 3), (3, 4), (4, 0)],
    ),
    Constellation(
      'The Bicycle',
      [(20, 66), (38, 36), (54, 66), (66, 34), (84, 66)],
      [(0, 1), (1, 2), (1, 3), (2, 3), (3, 4)],
    ),
    Constellation(
      'The Pocket Watch',
      [(50, 14), (50, 34), (76, 58), (50, 82), (24, 58)],
      [(0, 1), (1, 2), (2, 3), (3, 4), (4, 1)],
    ),
    Constellation(
      'The Owl',
      [(24, 22), (76, 22), (36, 46), (64, 46), (50, 82)],
      [(0, 2), (1, 3), (2, 3), (2, 4), (3, 4)],
    ),
    Constellation(
      'The Gondola',
      [(50, 12), (24, 44), (76, 44), (30, 78), (70, 78), (50, 58)],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4), (1, 5), (5, 2)],
    ),
    Constellation(
      'The Violin',
      [(50, 10), (50, 38), (34, 52), (66, 52), (34, 82), (66, 82)],
      [(0, 1), (1, 2), (1, 3), (2, 4), (3, 5), (4, 5)],
    ),
    Constellation(
      'The Little Whale',
      [(14, 46), (36, 32), (62, 34), (80, 56), (50, 72), (90, 28)],
      [(0, 1), (1, 2), (2, 3), (3, 5), (3, 4), (4, 0)],
    ),
    Constellation(
      'The Treehouse',
      [(50, 12), (24, 38), (76, 38), (24, 62), (76, 62), (50, 90)],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4), (3, 5), (4, 5)],
    ),
    Constellation(
      'The Lantern Fish',
      [(16, 50), (40, 30), (40, 70), (68, 50), (84, 26), (90, 74)],
      [(0, 1), (0, 2), (1, 3), (2, 3), (3, 4), (3, 5)],
    ),
    Constellation(
      'The Music Stand',
      [(20, 26), (80, 26), (26, 54), (74, 54), (50, 66), (50, 90)],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4), (4, 5)],
    ),
    Constellation(
      'The Night Train',
      [(12, 64), (28, 38), (46, 64), (62, 38), (78, 64), (90, 40), (90, 78)],
      [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (4, 6)],
    ),
    Constellation(
      'The Dragon',
      [(12, 30), (30, 44), (26, 72), (50, 58), (70, 74), (76, 44), (92, 24)],
      [(0, 1), (1, 2), (1, 3), (3, 4), (3, 5), (5, 6)],
    ),
    Constellation(
      'The Carousel',
      [(50, 8), (16, 36), (84, 36), (24, 70), (50, 78), (76, 70), (50, 40)],
      [(0, 1), (0, 2), (1, 3), (6, 4), (2, 5), (1, 6), (6, 2)],
    ),
    Constellation(
      'The Clock Tower',
      [(50, 8), (34, 28), (66, 28), (34, 56), (66, 56), (26, 90), (74, 90)],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4), (3, 5), (4, 6)],
    ),
    Constellation(
      'The Sandman',
      [
        (50, 12),
        (30, 34),
        (70, 34),
        (14, 56),
        (86, 56),
        (50, 60),
        (34, 90),
        (66, 90),
      ],
      [(0, 1), (0, 2), (1, 3), (2, 4), (1, 5), (2, 5), (5, 6), (5, 7)],
    ),
    Constellation(
      'The Loom',
      [
        (18, 16),
        (82, 16),
        (18, 86),
        (82, 86),
        (36, 34),
        (50, 66),
        (64, 34),
        (50, 50),
      ],
      [(0, 1), (0, 2), (1, 3), (2, 3), (4, 5), (5, 6), (4, 7), (6, 7)],
    ),
  ];
}
