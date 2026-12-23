/// The Sleepsea (1.6): layers, pearls, the Nautilus Bell, the reef, the
/// crew, and everything that can be found down there. Plain numbers and
/// words; the rules are in game/engine/sleepsea.dart and dive.dart.
library;

import 'dart:math' as math;

class SeaLayer {
  const SeaLayer({
    required this.name,
    required this.from,
    required this.to,
    required this.what,
    required this.color,
  });

  final String name;

  /// Metres.
  final int from;
  final int to;
  final String what;

  /// The water's colour at its top.
  final int color;
}

/// One pearl grade; the glow is deepglow a second on the reef.
class PearlGrade {
  const PearlGrade(this.name, this.color);
  final String name;
  final int color;
}

/// Everything deepglow buys.
enum SeaUpgrade {
  hull,
  air,
  lamp,
  sonar,
  claw,
  hold,
  berths,
  sorter,
  workshop,
  plots,
  pool,
  tender,
}

/// Where an upgrade is bought.
enum SeaPlace { bell, station, reef }

class SeaUpgradeDef {
  const SeaUpgradeDef({
    required this.name,
    required this.what,
    required this.place,
    required this.max,
    required this.cost,
    required this.growth,
    this.needsLayer = 0,
  });

  final String name;
  final String what;
  final SeaPlace place;
  final int max;

  /// Price of the first level, and how much each next one grows.
  final double cost;
  final double growth;

  /// The layer (from 0) that must be reached first.
  final int needsLayer;
}

/// A dream that sank to the bottom.
class SunkenDream {
  const SunkenDream(this.id, this.name, this.layer);
  final String id;
  final String name;
  final int layer;
}

/// Five torn pages, found one by one; together they become a postcard.
class SeaStory {
  const SeaStory(this.id, this.name, this.layer, this.pages);
  final String id;
  final String name;
  final int layer;
  final List<String> pages;
}

class SeaCompanionDef {
  const SeaCompanionDef({
    required this.id,
    required this.name,
    required this.what,
    required this.layer,
    required this.sureAfterDives,
    required this.step,
  });

  final String id;
  final String name;
  final String what;

  /// The first layer it can be met in, and the number of dives there
  /// after which it surely turns up.
  final int layer;
  final int sureAfterDives;

  /// Its bonus per level.
  final double step;
}

class SeaCrewDef {
  const SeaCrewDef(this.id, this.name);

  /// Also the id of their helper card.
  final String id;
  final String name;
}

abstract final class Sleepsea {
  // ----------------------------------------------------------- the water

  static const List<SeaLayer> layers = [
    SeaLayer(
      name: 'Shallows',
      from: 0,
      to: 100,
      what: 'Sunlit kelp and lost bedtime stories',
      color: 0xFF4FC3DC,
    ),
    SeaLayer(
      name: 'Twilight',
      from: 100,
      to: 400,
      what: 'Glowing jellies, and your lamp starts to matter',
      color: 0xFF2C7DB8,
    ),
    SeaLayer(
      name: 'Midnight',
      from: 400,
      to: 1000,
      what: 'Lantern fish to follow, and a very large shadow',
      color: 0xFF234A94,
    ),
    SeaLayer(
      name: 'Abyss',
      from: 1000,
      to: 3000,
      what: 'Whole bedrooms, fast asleep on the sand',
      color: 0xFF1E2C6E,
    ),
    SeaLayer(
      name: 'Trench',
      from: 3000,
      to: 6000,
      what: 'Warm vents, strong currents and the shy Inkmare',
      color: 0xFF1A1B4E,
    ),
    SeaLayer(
      name: 'The Sleeping Heart',
      from: 6000,
      to: 6500,
      what: 'The giant sleeper whose dreams fill the sea',
      color: 0xFF2A1650,
    ),
  ];

  /// Past the Sleeping Heart, once starlight shines from the Bell's lamp:
  /// star seeds drift between the finest pearls. It is dived to as layer
  /// [starlitLayer], and counts as the Heart in everything else.
  static const SeaLayer starlit = SeaLayer(
    name: 'The Starlit Deep',
    from: 6500,
    to: 7500,
    what: 'Where falling stars come to rest. Star seeds drift here',
    color: 0xFF3A2E86,
  );
  static const int starlitLayer = 6;
  static const double starlitSeeds = 0.16;

  static SeaLayer layerAt(int i) => i == starlitLayer ? starlit : layers[i];

  static const int starlightMax = 5;

  /// Starfruit for the next level; each lights up more and adds luck.
  static int starlightCost(int level) => (40 * math.pow(2.4, level)).round();
  static const double starlightSight = 0.05;
  static const double starlightLuck = 0.15;

  /// Below the last layer every hull level is a Deep Record this many
  /// metres further down.
  static const int recordMetres = 500;

  // -------------------------------------------------------------- pearls

  static const List<PearlGrade> pearls = [
    PearlGrade('Milk pearl', 0xFFF4EFE6),
    PearlGrade('Rose pearl', 0xFFF7A8C4),
    PearlGrade('Lagoon pearl', 0xFF6FE0D2),
    PearlGrade('Amber pearl', 0xFFF6B84A),
    PearlGrade('Violet pearl', 0xFFB08CFF),
    PearlGrade('Dream pearl', 0xFFFFF3B0),
  ];

  /// Deepglow a second of one planted pearl.
  static double glowOf(int grade) => 0.1 * math.pow(4, grade);

  /// What a pearl of [grade] is worth as a loom inlay.
  static int inlayOf(int grade) => 1 << (2 * grade);

  /// Pearls one plot holds: its coral grows a step with each.
  static const int pearlsPerPlot = 5;

  /// How likely each grade is in [layer]; [luck] (lamp, depth, records)
  /// makes the best ones likelier.
  static List<double> gradeOdds(int layer, double luck) {
    double weight(int grade) => switch (grade - layer) {
      1 => 0.01 * (1 + luck),
      0 => 0.18 * (1 + luck),
      -1 => 0.40,
      -2 => 0.20,
      -3 => 0.08,
      -4 => 0.02,
      _ => 0,
    };
    final w = [for (var g = 0; g < pearls.length; g++) weight(g)];
    final sum = w.fold(0.0, (a, b) => a + b);
    return [for (final v in w) v / sum];
  }

  // ------------------------------------------------------------ upgrades

  static const Map<SeaUpgrade, SeaUpgradeDef> upgrades = {
    SeaUpgrade.hull: SeaUpgradeDef(
      name: 'Hull',
      what: 'Opens the next layer',
      place: SeaPlace.bell,
      // Deep Records never end; this only keeps numbers sane.
      max: 200,
      cost: 0,
      growth: 1.1,
    ),
    SeaUpgrade.air: SeaUpgradeDef(
      name: 'Air tank',
      what: 'Stay down longer',
      place: SeaPlace.bell,
      max: 20,
      cost: 40,
      growth: 2.6,
    ),
    SeaUpgrade.lamp: SeaUpgradeDef(
      name: 'Lamp',
      what: 'See further and find rarer pearls',
      place: SeaPlace.bell,
      max: 10,
      cost: 400,
      growth: 6.2,
    ),
    SeaUpgrade.sonar: SeaUpgradeDef(
      name: 'Sonar',
      what: 'A wider ring, ready sooner',
      place: SeaPlace.bell,
      max: 10,
      cost: 250,
      growth: 6.2,
    ),
    SeaUpgrade.claw: SeaUpgradeDef(
      name: 'Claw',
      what: 'Grabs faster',
      place: SeaPlace.bell,
      max: 10,
      cost: 200,
      growth: 6.2,
    ),
    SeaUpgrade.hold: SeaUpgradeDef(
      name: 'Hold',
      what: 'Room for two more finds',
      place: SeaPlace.bell,
      max: 11,
      cost: 120,
      growth: 5.5,
    ),
    SeaUpgrade.berths: SeaUpgradeDef(
      name: 'Diver’s berth',
      what: 'One more diver, who dives on their own',
      place: SeaPlace.station,
      max: 4,
      cost: 700,
      growth: 110,
    ),
    SeaUpgrade.sorter: SeaUpgradeDef(
      name: 'Sorting table',
      what: 'More hauls hide a second pearl',
      place: SeaPlace.station,
      max: 5,
      cost: 200000,
      growth: 15,
      needsLayer: 1,
    ),
    SeaUpgrade.workshop: SeaUpgradeDef(
      name: 'Pearl workshop',
      what: 'Polishes three pearls into a finer one',
      place: SeaPlace.station,
      max: 5,
      cost: 50000,
      growth: 16,
      needsLayer: 1,
    ),
    SeaUpgrade.plots: SeaUpgradeDef(
      name: 'Reef plots',
      what: 'Room for ten more pearls',
      place: SeaPlace.reef,
      max: 10,
      cost: 400,
      growth: 5.8,
    ),
    SeaUpgrade.pool: SeaUpgradeDef(
      name: 'Tide pools',
      what: 'The reef fills two hours longer',
      place: SeaPlace.reef,
      max: 8,
      cost: 20000,
      growth: 6.2,
    ),
    SeaUpgrade.tender: SeaUpgradeDef(
      name: 'Reef tender',
      what: 'Gathers the deepglow for you',
      place: SeaPlace.reef,
      max: 1,
      cost: 30000,
      growth: 1,
    ),
  };

  /// What each new layer's hull costs; then [SeaUpgradeDef.growth] takes
  /// over for the Deep Records.
  static const List<double> hullCosts = [320, 1.5e7, 1.7e8, 1.3e9, 7e9, 8e9];

  static double costOf(SeaUpgrade u, int level) {
    final d = upgrades[u]!;
    if (u != SeaUpgrade.hull) return d.cost * math.pow(d.growth, level);
    if (level < hullCosts.length) return hullCosts[level];
    return hullCosts.last * math.pow(d.growth, level - hullCosts.length + 1);
  }

  // ------------------------------------------------------------ the Bell

  static double airSeconds(int level) => 60 + 12.0 * level;

  /// How far around the Bell things show without a ping (screen widths).
  static double sight(int level) => 0.24 + 0.035 * level;
  static double pingReach(int level) => 0.5 + 0.06 * level;
  static double pingSeconds(int level) => 3.2 - 0.2 * level;
  static double clawSeconds(int level) => 1.3 - 0.09 * level;
  static int holdSize(int level) => 8 + 2 * level;
  static double lampLuck(int level) => 0.05 * level;

  /// An empty tank is full again after this long, open or closed.
  static const double refillSeconds = 300;

  /// The least air to set off with.
  static const double minAir = 0.25;

  /// Out of air: the Bell bobs up on its own, but this share of the
  /// pearls slips out of the hold (never a dream or a page).
  static const double slip = 0.25;

  // ------------------------------------------------------------ the reef

  static int plotsAt(int level) => 4 + 2 * level;
  static double poolHours(int level) => 8 + 2.0 * level;
  static double sorterChance(int level) => 0.08 * level;

  /// Pearls into one, when polishing.
  static const int polishCount = 3;

  // ------------------------------------------------------------ the crew

  static const List<SeaCrewDef> crew = [
    SeaCrewDef('crew_pim', 'Pim'),
    SeaCrewDef('crew_odile', 'Odile'),
    SeaCrewDef('crew_brack', 'Brack'),
    SeaCrewDef('crew_suli', 'Suli'),
  ];

  static bool isCrew(String id) => crew.any((c) => c.id == id);

  /// Trip length in minutes -> pearls.
  static const Map<int, int> trips = {10: 3, 30: 7, 60: 12};

  /// More pearls per card level.
  static const double crewStep = 0.15;

  // ---------------------------------------------------------- companions

  static const int companionMax = 5;

  static const List<SeaCompanionDef> companions = [
    SeaCompanionDef(
      id: 'bubblefin',
      name: 'Bubblefin',
      what: 'More air on every dive',
      layer: 0,
      sureAfterDives: 3,
      step: 0.05,
    ),
    SeaCompanionDef(
      id: 'lampjelly',
      name: 'Lampjelly',
      what: 'Lights the way: your lamp reaches further',
      layer: 1,
      sureAfterDives: 12,
      step: 0.08,
    ),
    SeaCompanionDef(
      id: 'tidewing',
      name: 'Tidewing',
      what: 'Rides the currents: rarer finds in every layer',
      layer: 3,
      sureAfterDives: 8,
      step: 0.06,
    ),
  ];

  // ---------------------------------------------------------- town links

  /// Inlays: each level lifts every loom for good. Levels need twice the
  /// inlays every other level, so new grades stay worth sending.
  static const double inlayStep = 0.02;
  static const int inlayUnit = 5;

  static int inlayLevel(double points) => points < inlayUnit
      ? 0
      : 1 + (2 * math.log(points / inlayUnit) / math.ln2 + 1e-9).floor();

  /// Inlay points that reach [level].
  static double inlayNeed(int level) =>
      inlayUnit * math.pow(2, (level - 1) / 2).toDouble();

  /// Each rank after the first adds this to all dream income.
  static const double rankStep = 0.02;
  static const int maxRank = 20;

  /// Lifetime deepglow for [rank] (from 2).
  static double rankNeed(int rank) =>
      rank < 2 ? 0 : 12000 * math.pow(2.8, rank - 2).toDouble();

  /// A Dawn sends down this share of the reef's glow for the night's
  /// length (at most [tideHours]), and at least [tideMin].
  static const double tideShare = 0.25;
  static const double tideHours = 8;
  static const double tideMin = 60;
  static const int maxTides = 3;

  // --------------------------------------------------------- collections

  /// All of a layer's sunken dreams found: the reef glows this much more.
  static const double dreamSetStep = 0.08;

  static const List<SunkenDream> dreams = [
    SunkenDream('kite_sea', 'A kite that flew under water', 0),
    SunkenDream('sock_school', 'The school of lost socks', 0),
    SunkenDream('bath_ocean', 'A bath as big as the ocean', 0),
    SunkenDream('jelly_disco', 'The jellyfish disco', 1),
    SunkenDream('slow_piano', 'A piano that plays bubbles', 1),
    SunkenDream('paper_fleet', 'The paper-boat navy', 1),
    SunkenDream('fish_taxi', 'A taxi driven by a cod', 2),
    SunkenDream('whale_choir', 'Second row in the whale choir', 2),
    SunkenDream('moon_aquarium', 'An aquarium on the moon', 2),
    SunkenDream('bunk_submarine', 'The bunk-bed submarine', 3),
    SunkenDream('tea_with_squid', 'Tea with a very polite squid', 3),
    SunkenDream('pillow_reef', 'A reef made of pillows', 3),
    SunkenDream('volcano_soup', 'Soup from a tiny volcano', 4),
    SunkenDream('ink_library', 'A library written in ink clouds', 4),
    SunkenDream('crab_orchestra', 'The crab with twelve cymbals', 4),
    SunkenDream('giants_yawn', 'The yawn that made the tides', 5),
    SunkenDream('first_lullaby', 'The first lullaby ever hummed', 5),
    SunkenDream('dream_of_you', 'A dream about you', 5),
  ];

  static final Map<String, SunkenDream> dreamById = {
    for (final d in dreams) d.id: d,
  };

  static const List<SeaStory> stories = [
    SeaStory('button', 'The Button Who Sank', 0, [
      'A coat button rolled off a pier and decided not to mind.',
      'It sank past a crab, who asked what it was for.',
      '“I hold things together,” said the button. The crab thought hard.',
      'By morning it was holding a whole kelp curtain shut.',
      'The crab sleeps in the dark now, just how he likes it.',
    ]),
    SeaStory('lamp', 'The Smallest Lamp', 1, [
      'Once every lamp down here was lit by someone going to bed.',
      'The smallest lamp was lit last, and was always proud of that.',
      'One night nobody came. It waited, burning very low.',
      'A jelly drifted by. “Are you closing?” “Not yet,” said the lamp.',
      'It has been waiting for someone with a light ever since.',
    ]),
    SeaStory('postman', 'The Postman of Midnight', 2, [
      'The whale carries letters, but she cannot read.',
      'So she sings each envelope until somebody answers.',
      'Once she sang the same letter for a hundred years.',
      'It was addressed to “Whoever Is Awake.”',
      'You heard her. The letter is yours.',
    ]),
    SeaStory('bedroom', 'The Bedroom at the Bottom', 3, [
      'A child dreamed of a room so quiet that it began to sink.',
      'Down went the bed, the bear and the glass of water.',
      'The bear kept watch. That is a bear’s whole job.',
      'The child grew up and dreamed of other rooms.',
      'The bear says to tell them: everything is still just as you left it.',
    ]),
    SeaStory('ink', 'Why the Inkmare Hides', 4, [
      'The Inkmare was a bad dream once, and rather good at it.',
      'Then it frightened somebody very small, and saw their face.',
      'It ran until it could not find itself in the dark.',
      'It puts out lamps so nobody will ever be scared by it again.',
      'It would like to be shooed gently, please.',
    ]),
    SeaStory('heart', 'The Sleeping Heart', 5, [
      'At the bottom of every dream somebody is breathing.',
      'In, and the tide goes out. Out, and the tide comes in.',
      'The giant dreamed the sea so that no dream would hit the ground.',
      'The lamps were for the giant, who is a little afraid of the dark.',
      'You lit them again. Listen: the giant is smiling.',
    ]),
  ];

  static final Map<String, SeaStory> storyById = {
    for (final s in stories) s.id: s,
  };
}
