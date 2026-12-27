/// The dream pipeline (DECISIONS.md, "Core loop redesign for 1.3"): the
/// Moon Well gathers moonlight, the looms spin it into dreams, the Dream
/// Post delivers them for dreamlight. Every number of the stations, the
/// unlock schedule, Luma's lessons, Library research and map moments lives
/// here; nothing else in lib/ may hard-code them.
library;

import 'dart:math' as math;

import 'balance.dart';
import 'growth.dart';
import 'moon_tree.dart';

/// Every station on the map. [looms] stands for all eight loom workshops
/// together (their shared keeper skill and lantern boost); each loom keeps
/// its own state in GameState.looms. Saved by name: never rename.
enum StationId {
  /// Lantern Square: the Moon Well.
  well,

  /// Lantern Square: the eight looms.
  looms,

  /// Lantern Square: the Dream Post (Tide Dock, Wind Lift).
  post,

  /// Lantern Square: the Lantern Workshop.
  lantern,

  /// Loomworks: the conveyor line and its machines.
  works,

  /// Sleepwalk Boulevard.
  boulevard,

  /// Market Square: stalls, the Request Board and the merchant.
  market,

  /// Stargazing Hill: the Observatory's Dream Library.
  library,

  /// Nightmare Edge: the wall of ward-lanterns.
  edge,

  /// The Moon Gate: Dawn and events.
  gate,
}

/// The three stations of the flow, in order.
const List<StationId> flowStations = [
  StationId.well,
  StationId.looms,
  StationId.post,
];

/// Stations that make no light themselves: every level of theirs lifts the
/// whole town a little.
const List<StationId> supportStations = [
  StationId.lantern,
  StationId.boulevard,
  StationId.market,
  StationId.library,
  StationId.edge,
  StationId.gate,
];

/// Stations a keeper can be hired for with dreamlight (loom helpers are
/// hired per loom). Keepers are kept through Dawn.
const List<StationId> keeperStations = [
  StationId.well,
  StationId.post,
  StationId.works,
  StationId.boulevard,
  StationId.market,
  StationId.library,
  StationId.edge,
];

/// Loomworks machines (StationState.tracks indexes).
enum Machine {
  /// x value of every dream passing.
  polisher,

  /// x batch: the Post takes more per round.
  bottler,

  /// A chance of a helper card as dreams pass.
  ribboner,
}

abstract final class Stations {
  // ------------------------------------------------------------- Moon Well
  /// Moonlight per second at level 1 (Village; later towns scale it).
  static const double wellBaseRate = 1.5;

  /// Cost of the second level; [LevelCurves] says how rate and cost grow.
  static const double wellBaseCost = 8;

  /// A hand draw takes this long and brings up this many seconds of
  /// gathering.
  static const double wellCycleSeconds = 2;

  /// The bucket holds this many seconds of gathering.
  static const double wellCapSeconds = 60;

  // ------------------------------------------------------------ Dream Post
  /// Dreams one carrier takes per round at level 1.
  static const double postBaseLoad = 6;
  static const double postBaseCost = 10;

  /// Seconds for one delivery round at speed level 0.
  static const double postTripSeconds = 4;

  /// Carriers: the Post starts with one; more cost [carrierBaseCost] x
  /// [carrierCostGrowth]^(carriers - 1), up to [maxCarriers].
  static const int startCarriers = 1;
  static const int maxCarriers = 6;
  static const double carrierBaseCost = 60;
  static const double carrierCostGrowth = 9;

  /// Each speed level makes rounds this much faster (+15%), up to
  /// [maxSpeed].
  static const double speedStep = 0.15;
  static const int maxSpeed = 10;
  static const double speedBaseCost = 120;
  static const double speedCostGrowth = 4;

  /// The porches hold this many seconds of the looms' spinning.
  static const double porchCapSeconds = 60;

  // ------------------------------------------------------------- keepers
  /// Hire costs: the first two in dreamlight, the others as a share of
  /// their building's price. Loom helpers keep their own cost
  /// (LoomDef.helperCost).
  static const Map<StationId, double> keeperCost = {
    StationId.well: 40,
    StationId.post: 100,
  };
  static const double keeperCostShare = 0.8;

  /// Player-facing keeper names.
  static const Map<StationId, String> keeperName = {
    StationId.well: 'Well-keeper',
    StationId.post: 'Postmaster',
    StationId.works: 'Foreman',
    StationId.boulevard: 'Night Usher',
    StationId.market: 'Stallkeeper',
    StationId.library: 'Astronomer',
    StationId.edge: 'Warden',
  };

  /// What each one does all day, in a few words (1.8): the same line
  /// before and after hiring, wherever they are shown.
  static const Map<StationId, String> keeperWork = {
    StationId.well: 'Draws moonlight for you',
    StationId.looms: 'Spins dreams for you',
    StationId.post: 'Sends out dreams for you',
    StationId.works: 'Runs the belt for you',
    StationId.boulevard: 'Guides sleepwalkers home',
    StationId.market: 'Sells dreams for you',
    StationId.library: 'Starts research for you',
    StationId.edge: 'Keeps the ward-lanterns lit',
  };

  /// Keeper training: level 2 costs [keeperTrainBaseCost] (x the station's
  /// hire cost), each later level [keeperTrainGrowth] times more. Each
  /// level multiplies the station's rate by [keeperLevelBonus]. Keepers and
  /// their levels are kept through Dawn and across towns.
  static const double keeperTrainBaseCost = 15;
  static const double keeperTrainGrowth = 6;
  static const double keeperLevelBonus = 1.2;
  static const int maxKeeperLevel = 25;

  // --------------------------------------------------------- keeper skills
  /// Well surge, Loom rush and Post express: x[skillMultiplier] for
  /// [skillSeconds], then a [skillCooldownSeconds] recharge. Since 1.9 each
  /// comes with an ad (see AdPlacement.rush).
  static const double skillMultiplier = 3;
  static const double skillSeconds = 180;
  static const double skillCooldownSeconds = 600;

  /// Helper cards feed the skills: +[skillSecondsPerRarity] seconds per
  /// rarity step of the town's best helper card, and +[skillMultPerLevels]
  /// to the multiplier per [skillLevelsStep] card levels in the town (at
  /// most +[skillMultMaxBonus]).
  static const double skillSecondsPerRarity = 15;
  static const double skillMultPerLevels = 0.1;
  static const int skillLevelsStep = 10;
  static const double skillMultMaxBonus = 1;

  /// Each keeper level shortens the cooldown by this share (at most 50%).
  static const double skillCooldownPerKeeperLevel = 0.03;

  // ------------------------------------------------------ Lantern Workshop
  /// Lanterns refill one every [lanternRechargeSeconds]; the workshop holds
  /// [lanternBaseMax] + (level - 1). Lighting one boosts a flow station
  /// x[lanternMultiplier] for [lanternSeconds] (stacking up to
  /// [lanternMaxSeconds]).
  static const double lanternRechargeSeconds = 180;
  static const int lanternBaseMax = 2;
  static const double lanternMultiplier = 2;
  static const double lanternSeconds = 30;
  static const double lanternMaxSeconds = 300;

  // ------------------------------------------------- town station levels
  /// Levels of the Lantern Workshop, Boulevard, Market, Observatory, Edge
  /// and Moon Gate, up to Balance.maxSupportLevel: the first costs
  /// [supportCostShare] of the building's price, each one after
  /// [supportCostGrowth] times more (the places of Dream Street too).
  static const double supportCostShare = 0.5;
  static const double supportCostGrowth = 1.35;

  /// Every level of such a building adds this share to all the town makes.
  static const double supportIncome = 0.03;

  /// What a level was worth when there were five of them: the special
  /// powers below grow with this.
  static double power(int level) => 1 + (math.max(1, level) - 1) * 4 / 29;

  /// Library: research runs this much faster per level above 1.
  static const double libraryLevelSpeed = 0.25;

  /// Boulevard: tips and parade prizes +25% per level above 1.
  static const double boulevardLevelTips = 0.25;

  /// Nightmare Edge: mist star rewards +1 per two levels.
  static const int edgeLevelsPerBonus = 2;

  // -------------------------------------------------------------- Loomworks
  /// Machine levels cost a share of the Loomworks' price x growth^level.
  static const List<double> machineCostShare = [0.4, 0.6, 1];
  static const double machineCostGrowth = 2.2;
  static const int maxMachineLevel = 60;

  /// Polisher: dreams are worth +[polishPerLevel] per level.
  static const double polishPerLevel = 0.05;

  /// Bottler: the Post's rounds carry +[bottlePerLevel] per level.
  static const double bottlePerLevel = 0.06;

  /// Ribboner: per level, this many helper cards per minute of running.
  static const double ribbonCardsPerMinute = 0.02;

  /// Without a Foreman, a tap runs the line for this long.
  static const double lineRunSeconds = 45;

  // ---------------------------------------------------------------- Market
  /// Each dream kind's price drifts: a seeded value in
  /// [priceMin]..[priceMax] that holds for [priceMinutes]. The featured
  /// kind's share of sales is paid at that price (never below 1, so a bad
  /// price never costs anything). Market levels add [marketLevelBonus] to
  /// the featured price.
  static const double priceMinutes = 8;
  static const double priceMin = 0.8;
  static const double priceMax = 1.4;
  static const double marketLevelBonus = 0.05;

  // ------------------------------------------------------------ Boulevard
  /// A sleepwalker parade passes every [paradeMinutes] of play with
  /// [paradeFloats] floats to tap, each worth a tip.
  static const double paradeMinutes = 6;
  static const int paradeFloats = 5;

  /// The Night Usher guides sleepwalkers home on their own for this share
  /// of the tip.
  static const double usherShare = 0.5;

  // ---------------------------------------------------------- Nightmare Edge
  /// Mist creatures dim the station they creep towards after
  /// [mistGraceSeconds], to x[mistDim], until chased off. The Warden chases
  /// them for this share of the reward.
  static const double mistGraceSeconds = 20;
  static const double mistDim = 0.75;
  static const int mistShards = 1;
  static const int mistStarsEvery = 3;

  /// Nightmare essence a chased mist creature leaves.
  static const double mistEssence = 1;
  static const double wardenShare = 0.5;

  /// Moon Gate: shards from Town Levels grow by this share per level
  /// above 1.
  static const double gateLevelShards = 0.03;

  /// Commission shards and stars +10% per Market level above 1.
  static const double marketLevelReward = 0.1;

  // ---------------------------------------------------------------- twists
  /// Isles Wind Lift: the wind changes every [windGustSeconds] to a value
  /// in [windMin]..[windMax] (seeded by the gust number) and multiplies
  /// the lift's speed.
  static const double windGustSeconds = 180;
  static const double windMin = 0.7;
  static const double windMax = 1.6;
}

/// How the well and the Post grow, level by level: big steps at first,
/// smaller ones later, so that they keep up with eight looms all the way
/// to level 300.
abstract final class LevelCurves {
  /// Up to a level: how much faster each level makes the station, and how
  /// much dearer the next one is.
  static const List<(int, double, double)> _spans = [
    (25, 1.2, 1.33),
    (100, 1.14, 1.23),
    (200, 1.09, 1.17),
    (300, 1.07, 1.125),
  ];

  static final List<double> rate = _grow((s) => s.$2);
  static final List<double> cost = _grow((s) => s.$3);

  static List<double> _grow(double Function((int, double, double)) of) {
    final out = [1.0, 1.0];
    for (var l = 2; l <= Balance.maxLevel + 1; l++) {
      final span = _spans.firstWhere(
        (s) => l <= s.$1,
        orElse: () => _spans.last,
      );
      out.add(out.last * of(span));
    }
    return List.unmodifiable(out);
  }
}

// ------------------------------------------------------------ building looks

/// Seven looks (tiers) for the Moon Well, every loom workshop and the
/// Dream Post. A new look is also a real boost: x2 at that station (one of
/// Balance.milestoneLevels). From Town Level 8 on a builder needs a while
/// for it.
abstract final class Tiers {
  /// The level at which each look starts; the last is the crowned one.
  static const List<int> levels = [1, 10, 25, 50, 100, 200, 300];

  static int get count => levels.length;

  /// Looks with a picture of their own; the later ones borrow the last.
  static const int drawn = 5;

  /// The look (1 to 7) of a station at [level] (unbuilt counts as 1).
  static int of(int level) {
    var t = 1;
    for (var i = 1; i < levels.length; i++) {
      if (level >= levels[i]) t = i + 1;
    }
    return t;
  }

  /// The level of the next look after [level], or null at the last one.
  static int? nextLevel(int level) {
    for (final l in levels) {
      if (level < l) return l;
    }
    return null;
  }

  /// A small decoration comes every this many levels between looks (1.5).
  static const int propEvery = 5;

  /// The decorations, in order: (sprite, name). After the last one they
  /// come round again, bigger and gilded.
  static const List<(String, String)> props = [
    ('prop_flowerbox', 'flower box'),
    ('prop_lamp', 'lamp'),
    ('prop_flag', 'flag'),
    ('prop_bench', 'bench'),
    ('prop_weathervane', 'weathervane'),
    ('prop_bunting', 'string of bunting'),
  ];

  /// The last level that brings one.
  static const int propsUntil = 100;

  static bool _propAt(int level) =>
      level > 0 &&
      level <= propsUntil &&
      level % propEvery == 0 &&
      !levels.contains(level);

  /// Decorations a building has earned by [level].
  static int propCount(int level) {
    var n = 0;
    for (var l = propEvery; l <= math.min(level, propsUntil); l += propEvery) {
      if (_propAt(l)) n++;
    }
    return n;
  }

  /// The next decoration after [level]: its level and name, or null.
  static ({int level, String name})? nextProp(int level) {
    for (var l = level + 1; l <= propsUntil; l++) {
      if (!_propAt(l)) continue;
      final n = propCount(l) - 1;
      final name = props[n % props.length].$2;
      return (level: l, name: n >= props.length ? 'golden $name' : name);
    }
    return null;
  }

  /// Names of each look, by station (looms share theirs).
  static const Map<StationId, List<String>> names = {
    StationId.well: [
      'Wooden Well',
      'Stone Well',
      'Pulley Well',
      'Moon Fountain',
      'Crystal Well',
      'Starlit Spring',
      'Crowned Moonwell',
    ],
    StationId.looms: [
      'Cottage Loom',
      'Two-storey Loom',
      'Brick Workshop',
      'Dream Mill',
      'Moonsilver Hall',
      'Starlit Weavery',
      'Crowned Dreamworks',
    ],
    StationId.post: [
      'Post Kiosk',
      'Post Office',
      'Sorting Tower',
      'Balloon Dock',
      'Grand Post',
      'Starlit Post',
      'Crowned Post Palace',
    ],
  };

  /// What the x2 of a tier-up doubles, for banners and cards.
  static const Map<StationId, String> doubles = {
    StationId.well: 'moonlight',
    StationId.looms: 'dreams',
    StationId.post: 'deliveries',
  };

  /// Sprite base names: `<base>_t<tier>` when the art exists.
  static const Map<StationId, String> spriteBase = {
    StationId.well: 'moon_well',
    StationId.looms: 'loom_workshop',
    StationId.post: 'dream_post',
  };

  /// Without the tier art, the current sprite is drawn this much bigger
  /// per tier above the first, so growth shows anyway.
  static const double fallbackScaleStep = 0.08;

  static String name(StationId id, int tier) =>
      names[id]![(tier - 1).clamp(0, levels.length - 1)];
}

// ------------------------------------------------------------------ unlocks

/// What an unlock waits for.
enum UnlockNeed {
  /// Open from the start.
  none,

  /// Dreams spun (the tutorial's Dream Post).
  woven,

  /// A Town Level.
  level,

  /// A building: a Town Level opens it, then it is bought and built.
  built,
}

class UnlockDef {
  const UnlockDef({
    required this.id,
    required this.title,
    required this.blurb,
    required this.need,
    this.amount = 0,
    this.level = 1,
    this.station,
    this.district,
  });

  /// Stable id; also the id of Luma's lesson for it. Saved: never rename.
  final String id;
  final String title;
  final String blurb;
  final UnlockNeed need;

  /// Dreams for [UnlockNeed.woven].
  final double amount;

  /// The Town Level it comes with.
  final int level;

  /// The station this builds, if any.
  final StationId? station;

  /// The district this opens, if any.
  final DistrictId? district;
}

/// The order new places and mechanics open in.
abstract final class Unlocks {
  /// The Request Board: a building that is not a station.
  static const String boardId = 'board';

  static const List<UnlockDef> schedule = [
    UnlockDef(
      id: 'well',
      title: 'The Moon Well',
      blurb: 'Tap the well to draw moonlight, the stuff dreams are made of.',
      need: UnlockNeed.none,
      station: StationId.well,
      district: DistrictId.square,
    ),
    UnlockDef(
      id: 'loom',
      title: 'The first loom',
      blurb: 'Tap a loom to spin moonlight into dreams.',
      need: UnlockNeed.none,
      station: StationId.looms,
    ),
    UnlockDef(
      id: 'post',
      title: 'The Dream Post',
      blurb: 'Carriers take dreams to the sleeping houses. Deliveries pay.',
      need: UnlockNeed.woven,
      amount: 4,
      station: StationId.post,
    ),
    UnlockDef(
      id: 'loom_helper',
      title: 'Loom helpers',
      blurb: 'Helpers spin a loom on their own.',
      need: UnlockNeed.level,
      level: 1,
    ),
    UnlockDef(
      id: 'well_keeper',
      title: 'A Well-keeper',
      blurb: 'Hire a helper to draw moonlight for you, even while away.',
      need: UnlockNeed.level,
      level: 1,
    ),
    UnlockDef(
      id: 'postmaster',
      title: 'The Postmaster',
      blurb: 'The Postmaster sends deliveries without a tap.',
      need: UnlockNeed.level,
      level: 2,
    ),
    UnlockDef(
      id: 'works',
      title: 'Loomworks',
      blurb: 'Conveyor machines polish, bottle and ribbon your dreams.',
      need: UnlockNeed.built,
      level: 6,
      station: StationId.works,
      district: DistrictId.works,
    ),
    UnlockDef(
      id: 'board',
      title: 'The Request Board',
      blurb: 'Townsfolk ask for dreams and pay in shards, gems and cards.',
      need: UnlockNeed.built,
      level: 6,
    ),
    UnlockDef(
      id: 'lantern',
      title: 'The Lantern Workshop',
      blurb: 'Light lanterns to boost a station for a minute.',
      need: UnlockNeed.built,
      level: 9,
      station: StationId.lantern,
    ),
    UnlockDef(
      id: 'boulevard',
      title: 'Sleepwalk Boulevard',
      blurb: 'Guide sleepwalkers home for tips. Parades pass by.',
      need: UnlockNeed.built,
      level: 10,
      station: StationId.boulevard,
      district: DistrictId.boulevard,
    ),
    UnlockDef(
      id: 'market',
      title: 'Market Square',
      blurb: 'Dream prices drift: feature the kind in demand.',
      need: UnlockNeed.built,
      level: 12,
      station: StationId.market,
      district: DistrictId.market,
    ),
    UnlockDef(
      id: 'edge',
      title: 'Nightmare Edge',
      blurb: 'Chase off mist creatures with ward-lanterns for shards.',
      need: UnlockNeed.built,
      level: 14,
      station: StationId.edge,
      district: DistrictId.edge,
    ),
    UnlockDef(
      id: 'library',
      title: 'Stargazing Hill',
      blurb: 'The Observatory researches upgrades over real time.',
      need: UnlockNeed.built,
      level: 17,
      station: StationId.library,
      district: DistrictId.hill,
    ),
    UnlockDef(
      id: 'gate',
      title: 'The Moon Gate',
      blurb: 'Step through to Harbour City and the Floating Isles.',
      need: UnlockNeed.built,
      level: 22,
      station: StationId.gate,
      district: DistrictId.gate,
    ),
  ];

  static final Map<String, UnlockDef> byId = {
    for (final u in schedule) u.id: u,
  };

  /// The unlock that builds [station], if any.
  static UnlockDef? forStation(StationId station) {
    for (final u in schedule) {
      if (u.station == station) return u;
    }
    return null;
  }
}

// ---------------------------------------------------------------- districts

/// The districts of the big map, in unlock order. Saved by name.
enum DistrictId { square, works, boulevard, market, hill, edge, gate }

class DistrictDef {
  const DistrictDef({
    required this.id,
    required this.name,
    required this.unlock,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.stations,
    required this.teaserId,
    required this.teaser,
  });

  final DistrictId id;
  final String name;

  /// The unlock (Unlocks.schedule id) that opens it.
  final String unlock;

  /// Position and size in abstract map cells: the world is
  /// [Districts.width] x [Districts.height] cells, (0, 0) top left.
  final int x;
  final int y;
  final int w;
  final int h;
  final List<StationId> stations;

  /// Stable id of the teaser line shown on the misty plot.
  final String teaserId;
  final String teaser;
}

abstract final class Districts {
  /// About 4 x 3 screens, 3 x 3 cells each.
  static const int width = 12;
  static const int height = 9;

  static const List<DistrictDef> all = [
    DistrictDef(
      id: DistrictId.square,
      name: 'Lantern Square',
      unlock: 'well',
      x: 4,
      y: 3,
      w: 4,
      h: 3,
      stations: [
        StationId.well,
        StationId.looms,
        StationId.post,
        StationId.lantern,
      ],
      teaserId: 'tease_square',
      teaser: 'The heart of town, where the moonlight pools.',
    ),
    DistrictDef(
      id: DistrictId.works,
      name: 'Loomworks',
      unlock: 'works',
      x: 8,
      y: 3,
      w: 4,
      h: 3,
      stations: [StationId.works],
      teaserId: 'tease_works',
      teaser: 'You hear machines humming...',
    ),
    DistrictDef(
      id: DistrictId.boulevard,
      name: 'Sleepwalk Boulevard',
      unlock: 'boulevard',
      x: 0,
      y: 3,
      w: 4,
      h: 3,
      stations: [StationId.boulevard],
      teaserId: 'tease_boulevard',
      teaser: 'Soft footsteps shuffle in the mist...',
    ),
    DistrictDef(
      id: DistrictId.market,
      name: 'Market Square',
      unlock: 'market',
      x: 4,
      y: 6,
      w: 4,
      h: 3,
      stations: [StationId.market],
      teaserId: 'tease_market',
      teaser: 'Someone is haggling over a dream...',
    ),
    DistrictDef(
      id: DistrictId.hill,
      name: 'Stargazing Hill',
      unlock: 'library',
      x: 4,
      y: 0,
      w: 4,
      h: 3,
      stations: [StationId.library],
      teaserId: 'tease_hill',
      teaser: 'A telescope glints on the hilltop...',
    ),
    DistrictDef(
      id: DistrictId.edge,
      name: 'Nightmare Edge',
      unlock: 'edge',
      x: 8,
      y: 0,
      w: 4,
      h: 3,
      stations: [StationId.edge],
      teaserId: 'tease_edge',
      teaser: 'Something stirs where the mist is thickest...',
    ),
    DistrictDef(
      id: DistrictId.gate,
      name: 'The Moon Gate',
      unlock: 'gate',
      x: 0,
      y: 0,
      w: 4,
      h: 3,
      stations: [StationId.gate],
      teaserId: 'tease_gate',
      teaser: 'An old gate hums. Somewhere, waves answer.',
    ),
  ];

  static DistrictDef byId(DistrictId id) => all[id.index];

  /// The district a station stands in.
  static DistrictDef of(StationId station) =>
      all.firstWhere((d) => d.stations.contains(station));
}

// ------------------------------------------------------------------ lessons

/// When one of Luma's lessons becomes due.
enum LessonTrigger {
  /// The unlock with the lesson's id is open.
  unlock,

  /// A keeper skill can be used for the first time.
  keeperSkill,

  /// A station level or loom upgrade is affordable.
  upgrades,

  /// A second carrier can be bought.
  carriers,

  /// A map moment is on the map.
  moments,

  /// A commission is on the Request Board.
  commissions,

  /// Research can be started.
  research,

  /// The first Town Level was reached.
  townLevel,

  /// The first build that takes a while is under way.
  builders,

  /// The Moon Tree can be grown.
  moonTree,

  /// A helper card arrived.
  cards,

  /// Missions are set.
  missions,

  /// A rare dream was found.
  rareDreams,

  /// An event is running and the Moon Gate is open.
  events,

  /// A second town is open.
  towns,

  /// Enough stars for something in the shop.
  shop,
}

class LessonDef {
  const LessonDef(this.id, this.title, this.trigger, {this.bubbles = 2});

  /// Stable id (saved in seenLessons). Unlock lessons share the unlock id.
  final String id;
  final String title;
  final LessonTrigger trigger;

  /// Speech bubbles Luma uses (a hint for the UI).
  final int bubbles;
}

abstract final class Lessons {
  /// In priority order: when several are due the first one is shown.
  static const List<LessonDef> all = [
    LessonDef('well', 'Draw moonlight', LessonTrigger.unlock, bubbles: 3),
    LessonDef('loom', 'Spin dreams', LessonTrigger.unlock),
    LessonDef('post', 'Deliver dreams', LessonTrigger.unlock, bubbles: 3),
    LessonDef('upgrades', 'Upgrades', LessonTrigger.upgrades),
    LessonDef('well_keeper', 'Helpers', LessonTrigger.unlock),
    LessonDef('keeper_skill', 'A little hurry', LessonTrigger.keeperSkill),
    LessonDef('loom_helper', 'Loom helpers', LessonTrigger.unlock),
    LessonDef('works', 'Loomworks', LessonTrigger.unlock, bubbles: 3),
    LessonDef('postmaster', 'The Postmaster', LessonTrigger.unlock),
    LessonDef('carriers', 'Carriers', LessonTrigger.carriers),
    LessonDef('moments', 'Things to catch', LessonTrigger.moments),
    LessonDef('lantern', 'Lanterns', LessonTrigger.unlock),
    LessonDef('boulevard', 'Sleepwalkers', LessonTrigger.unlock),
    LessonDef('market', 'The market', LessonTrigger.unlock, bubbles: 3),
    LessonDef('board', 'Requests', LessonTrigger.unlock),
    LessonDef('commissions', 'A townsfolk request', LessonTrigger.commissions),
    LessonDef('missions', 'Missions', LessonTrigger.missions),
    LessonDef('library', 'Research', LessonTrigger.unlock),
    LessonDef('research', 'Your first research', LessonTrigger.research),
    LessonDef('edge', 'Nightmare Edge', LessonTrigger.unlock),
    LessonDef('gate', 'The Moon Gate', LessonTrigger.unlock),
    LessonDef('town_level', 'Town Level', LessonTrigger.townLevel),
    LessonDef('builders', 'Builders', LessonTrigger.builders),
    LessonDef('moon_tree', 'The Moon Tree', LessonTrigger.moonTree),
    LessonDef('cards', 'Helper cards', LessonTrigger.cards),
    LessonDef('rare_dreams', 'Rare dreams', LessonTrigger.rareDreams),
    LessonDef('events', 'Events', LessonTrigger.events),
    LessonDef('towns', 'New towns', LessonTrigger.towns),
    LessonDef('shop', 'The shop', LessonTrigger.shop, bubbles: 1),
  ];

  static final Map<String, LessonDef> byId = {for (final l in all) l.id: l};

  /// The shop lesson comes with the first stars (1.5): what they buy.
  static const int shopStars = 1;
}

// ----------------------------------------------------------------- research

class ResearchDef {
  const ResearchDef({
    required this.id,
    required this.name,
    required this.description,
    required this.perk,
    required this.minutes,
    required this.level,
    this.requires,
  });

  /// Saved: never rename.
  final String id;
  final String name;
  final String description;
  final Perk perk;

  /// Real time the research takes at Library level 1.
  final double minutes;

  /// The Town Level it opens at; it costs half a building of that level.
  final int level;

  double get cost => TownLevels.price(level) / 2;

  /// Research that must be finished first.
  final String? requires;
}

abstract final class Research {
  /// Permanent upgrades and new mechanics; they replace the old flat
  /// global upgrades. Kept through Dawn and across towns.
  static const List<ResearchDef> all = [
    ResearchDef(
      id: 'res_buckets',
      name: 'Deeper buckets',
      description: 'The Moon Well gathers 50% faster',
      perk: Perk(PerkEffect.wellRateMult, 1.5),
      minutes: 5,
      level: 17,
    ),
    ResearchDef(
      id: 'res_satchels',
      name: 'Padded satchels',
      description: 'Carriers carry 50% more',
      perk: Perk(PerkEffect.carrierLoadMult, 1.5),
      minutes: 8,
      level: 17,
      requires: 'res_buckets',
    ),
    ResearchDef(
      id: 'res_wheels',
      name: 'Oiled wheels',
      description: 'Looms spin 25% faster',
      perk: Perk(PerkEffect.loomSpinMult, 1.25),
      minutes: 12,
      level: 18,
      requires: 'res_satchels',
    ),
    ResearchDef(
      id: 'res_porches',
      name: 'Wide porches',
      description: 'Buckets and porches hold twice as much',
      perk: Perk(PerkEffect.stockCapMult, 2),
      minutes: 14,
      level: 19,
      requires: 'res_wheels',
    ),
    ResearchDef(
      id: 'res_moonlit',
      name: 'Moonlit workshop',
      description: '+50% income everywhere',
      perk: Perk(PerkEffect.incomeMult, 1.5),
      minutes: 20,
      level: 20,
      requires: 'res_porches',
    ),
    ResearchDef(
      id: 'res_drills',
      name: 'Helper drills',
      description: 'Helper skills last 50% longer',
      perk: Perk(PerkEffect.skillDurationMult, 1.5),
      minutes: 45,
      level: 22,
      requires: 'res_moonlit',
    ),
    ResearchDef(
      id: 'res_wicks',
      name: 'Brighter wicks',
      description: 'Lanterns refill twice as fast',
      perk: Perk(PerkEffect.lanternRechargeMult, 0.5),
      minutes: 60,
      level: 24,
      requires: 'res_drills',
    ),
    ResearchDef(
      id: 'res_ledger',
      name: 'Night ledger',
      description: 'Helpers earn more while you are away',
      perk: Perk(PerkEffect.offlineMult, 1.1),
      minutes: 90,
      level: 26,
      requires: 'res_wicks',
    ),
    ResearchDef(
      id: 'res_pump',
      name: 'Moon pump',
      description: 'The Moon Well gathers twice as fast',
      perk: Perk(PerkEffect.wellRateMult, 2),
      minutes: 120,
      level: 30,
      requires: 'res_ledger',
    ),
    ResearchDef(
      id: 'res_routes',
      name: 'Short cuts',
      description: 'Carriers carry twice as much',
      perk: Perk(PerkEffect.carrierLoadMult, 2),
      minutes: 180,
      level: 34,
      requires: 'res_pump',
    ),
    ResearchDef(
      id: 'res_moonlit2',
      name: 'Moonlit workshop II',
      description: 'Double income everywhere',
      perk: Perk(PerkEffect.incomeMult, 2),
      minutes: 360,
      level: 40,
      requires: 'res_routes',
    ),
    ResearchDef(
      id: 'res_express',
      name: 'Express whistles',
      description: 'Helper skills recharge 25% faster',
      perk: Perk(PerkEffect.skillCooldownMult, 0.75),
      minutes: 480,
      level: 46,
      requires: 'res_moonlit2',
    ),
    ResearchDef(
      id: 'res_moonlit3',
      name: 'Moonlit workshop III',
      description: 'Double income everywhere',
      perk: Perk(PerkEffect.incomeMult, 2),
      minutes: 720,
      level: 52,
      requires: 'res_express',
    ),
  ];

  static final Map<String, ResearchDef> byId = {for (final r in all) r.id: r};
}

// -------------------------------------------------------------- map moments

/// Things that appear on the map and wait to be tapped. Each belongs to a
/// district and only comes once it is open. Nightmares and lucid bubbles
/// keep their own timers (content.dart, balance.dart) but show through the
/// same list (MomentRules.visible).
enum MomentKind {
  /// Stargazing Hill: a burst of moonlight for the well.
  fallingStar,

  /// Sleepwalk Boulevard: guide them home for a tip.
  sleepwalker,

  /// Loomworks: slows one station until tapped (never while away).
  jammedLoom,

  /// Market Square: a timed offer of a helper card for dreamlight.
  merchant,

  /// Market Square (Request Board): brings a commission offer now.
  townsfolk,

  /// Sleepwalk Boulevard: a parade of floats, each tap a prize.
  parade,

  /// Nightmare Edge: dims a station if ignored; chase it for shards.
  mist,

  /// The existing nightmare.
  nightmare,

  /// The existing lucid bubble (Lantern Workshop).
  lucid,
}

/// Hand spins that pay more (1.5).
abstract final class SpinLuck {
  /// A tap this soon after the loom is ready is "Perfect!".
  static const int perfectMs = 1000;
  static const double perfectBonus = 1.2;

  /// One hand spin in this many is lucky and pays [luckyBonus].
  static const int luckyOneIn = 25;
  static const double luckyBonus = 5;
}

abstract final class Moments {
  /// Seconds of active play between new moments, uniform in [min, max].
  /// Nightmares (90-180 s), lucid bubbles and parades come on their own
  /// timers, so the map has something to tap about every 30-90 s.
  /// Spread from 1 to 10 minutes and leaning to the short end (1.5): the
  /// next one can't be timed, but a long wait is rare.
  static const double minGapSeconds = 60;
  static const double maxGapSeconds = 600;
  static const double gapSkew = 3;

  /// Every new player sees a falling star at this many seconds of play...
  static const double firstStarSeconds = 120;

  /// ...and finds a first rare dream by this many.
  static const double firstDreamSeconds = 360;

  /// While another moment is on the map a due one waits this long.
  static const double retrySeconds = 5;

  /// How long each stays before it fades on its own.
  static const Map<MomentKind, double> lifetimeSeconds = {
    MomentKind.fallingStar: 12,
    MomentKind.sleepwalker: 20,
    MomentKind.jammedLoom: 60,
    MomentKind.merchant: 30,
    MomentKind.townsfolk: 30,
    MomentKind.parade: 40,
    MomentKind.mist: 90,
  };

  /// Relative odds of each kind (kinds that can't happen now are skipped).
  static const Map<MomentKind, int> weights = {
    MomentKind.fallingStar: 4,
    MomentKind.sleepwalker: 4,
    MomentKind.jammedLoom: 3,
    MomentKind.merchant: 1,
    MomentKind.townsfolk: 2,
    MomentKind.mist: 2,
  };

  /// The district each kind belongs to (it comes once that is open).
  static const Map<MomentKind, String> unlock = {
    MomentKind.fallingStar: 'library',
    MomentKind.sleepwalker: 'boulevard',
    MomentKind.jammedLoom: 'works',
    MomentKind.merchant: 'market',
    MomentKind.townsfolk: 'board',
    MomentKind.parade: 'boulevard',
    MomentKind.mist: 'edge',
    MomentKind.lucid: 'lantern',
  };

  /// A falling star fills the bucket with this many seconds of gathering
  /// (any overflow is paid as dreamlight, so it is never wasted).
  static const double starSeconds = 30;

  /// A sleepwalker's tip, and each parade float: seconds of income.
  static const double tipSeconds = 10;

  /// A jammed station runs at this share of its speed.
  static const double jamFactor = 0.5;

  /// The merchant's card costs this many seconds of income.
  static const double merchantPriceSeconds = 90;

  /// Card rarity odds of the merchant's offer.
  static const List<double> merchantOdds = [0.7, 0.25, 0.05, 0];

  /// Dream jar points for every moment caught.
  static const int jarPoints = 3;
}
