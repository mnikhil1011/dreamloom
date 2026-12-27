/// Every tunable number in Dreamloom lives in this file (SPEC.md, "Rules for
/// the whole build"). Nothing else in lib/ may hard-code a balance value.
library;

import 'achievement_list.dart';
import 'night_pass.dart';

/// One dream loom's static definition.
class LoomDef {
  const LoomDef({
    required this.id,
    required this.name,
    required this.baseCost,
    required this.output,
    required this.cycleSeconds,
    required this.growth,
    required this.color,
    required this.icon,
    required this.helperName,
    this.helperFactor = Balance.helperCostFactor,
  });

  final String id;

  /// The dreams it spins ("Flying dreams").
  final String name;

  /// The loom house's one name, everywhere (1.5): "Flying Dreams Loom".
  String get title =>
      '${name.split(' ').map((w) => w[0].toUpperCase() + w.substring(1)).join(' ')} Loom';

  /// Cost of the first level (b in the spec).
  final double baseCost;

  /// Dreamlight paid per cycle per level (o in the spec).
  final double output;

  /// Base cycle time in seconds (t in the spec).
  final double cycleSeconds;

  /// Cost growth per level (g in the spec).
  final double growth;

  /// ARGB pastel colour used for the loom card and helper.
  final int color;

  /// Asset name under assets/svg/ (without extension).
  final String icon;

  final String helperName;

  /// Helper cost as a multiple of the base cost: normally
  /// [Balance.helperCostFactor].
  final double helperFactor;

  double get helperCost => baseCost * helperFactor;
}

/// What a daily-limited ad reward gives.
enum AdPlacement {
  welcomeBack,
  boost,
  freeStars,
  nightmare,
  // 1.6 launch (see offers.dart).
  dawnBlessing,
  dailyChest,
  minigamePlay,
  islandSpeed,
  islandHarvest,
  dreamVisitor,
  // 1.9: a building x3 for a few minutes.
  rush,
}

/// Kinds of achievement goals; the engine knows how to measure each.
enum AchievementKind {
  ownLoom,
  anyLoomLevel,
  allLoomsLevel,
  helpers,
  upgradesBought,
  dawns,
  totalEarned,
  taps,
  nightmares,
  chestStreak,
  // Content depth (see achievement_list.dart).
  totalLevels,
  helpersHired,
  townsUnlocked,
  townLoomsOwned,
  townBestLevel,
  townNights,
  moonstones,
  shardsEarned,
  skillNodes,
  missionsDone,
  commissionsDone,
  cardLevels,
  helpersOfRarity,
  rareDreams,
  setsComplete,
  lucidCaught,
  jarsOpened,
  highTides,
  eventGoals,
  chestsClaimed,
  // 1.5: goals for days 20 to 90.
  woven,
  chestRun,
  weeklyChests,
  moonRanks,
  perfectSpins,
  luckySpins,
  researchDone,
  momentsCaught,
  skillsUsed,
  lanternsLit,
  stationLevels,
  companionLevels,
  // 1.6: the islands. They show once the player has been there.
  islandsSeen,
  seaDives,
  deepRecords,
  sunkenDreams,
  starHarvests,
  starKinds,
  constellations,
  starLooms,
  oases,
  caravanLoads,
  contracts,
  stormFinds,
  wishes,
}

class AchievementDef {
  const AchievementDef(
    this.id,
    this.title,
    this.kind,
    this.target, {
    required this.stars,
    this.loomIndex = 0,
    this.shards = 0,
    this.param = 0,
  });

  final String id;
  final String title;
  final AchievementKind kind;
  final double target;
  final int stars;

  /// Only used by [AchievementKind.ownLoom].
  final int loomIndex;

  /// Dream shards granted on claim, on top of [stars].
  final int shards;

  /// The town for town kinds, the rarity index for
  /// [AchievementKind.helpersOfRarity].
  final int param;
}

/// A rung of the invite-a-friend ladder.
class InviteTier {
  const InviteTier({
    required this.friends,
    required this.label,
    this.stars = 0,
    this.boostHours = 0,
    this.incomeMultiplier = 1,
    this.goldenNightcaps = false,
    this.auroraTheme = false,
    this.ambassadorTitle = false,
  });

  final int friends;
  final String label;
  final int stars;
  final double boostHours;
  final double incomeMultiplier;
  final bool goldenNightcaps;
  final bool auroraTheme;
  final bool ambassadorTitle;
}

abstract final class Balance {
  // ---------------------------------------------------------------- looms
  static const List<LoomDef> looms = [
    LoomDef(
      id: 'flying',
      name: 'Flying dreams',
      baseCost: 5,
      output: 1,
      cycleSeconds: 1,
      growth: 1.07,
      color: 0xFF8FC9FF,
      icon: 'loom_flying',
      helperName: 'Pip',
      helperFactor: firstHelperCostFactor,
    ),
    LoomDef(
      id: 'sweet',
      name: 'Sweet dreams',
      baseCost: 75,
      output: 50,
      cycleSeconds: 3,
      growth: 1.15,
      color: 0xFFFFA8D2,
      icon: 'loom_sweet',
      helperName: 'Mallow',
      helperFactor: 8,
    ),
    LoomDef(
      id: 'ocean',
      name: 'Ocean dreams',
      baseCost: 900,
      output: 450,
      cycleSeconds: 6,
      growth: 1.14,
      color: 0xFF7FE3D4,
      icon: 'loom_ocean',
      helperName: 'Marin',
      helperFactor: 5,
    ),
    LoomDef(
      id: 'friends',
      name: 'Old-friend dreams',
      baseCost: 11000,
      output: 3800,
      cycleSeconds: 12,
      growth: 1.13,
      color: 0xFFFFC59E,
      icon: 'loom_friends',
      helperName: 'Bram',
      helperFactor: 5,
    ),
    LoomDef(
      id: 'adventure',
      name: 'Adventure dreams',
      baseCost: 130000,
      output: 45000,
      cycleSeconds: 25,
      growth: 1.12,
      color: 0xFFA8E6A1,
      icon: 'loom_adventure',
      helperName: 'Rook',
      helperFactor: 4,
    ),
    LoomDef(
      id: 'music',
      name: 'Music dreams',
      baseCost: 1.6e6,
      output: 520000,
      cycleSeconds: 60,
      growth: 1.11,
      color: 0xFFD3B5FF,
      icon: 'loom_music',
      helperName: 'Lyra',
      helperFactor: 4,
    ),
    LoomDef(
      id: 'space',
      name: 'Space dreams',
      baseCost: 19e6,
      output: 6.2e6,
      cycleSeconds: 180,
      growth: 1.10,
      color: 0xFFA99BFF,
      icon: 'loom_space',
      helperName: 'Nova',
      helperFactor: 4,
    ),
    LoomDef(
      id: 'time',
      name: 'Time-travel dreams',
      baseCost: 160e6,
      output: 75e6,
      cycleSeconds: 600,
      growth: 1.09,
      color: 0xFFFFD27A,
      icon: 'loom_time',
      helperName: 'Tock',
      helperFactor: 5,
    ),
  ];

  /// Helper cost = factor x the loom's base cost; each loom has its own
  /// since 1.8 (cheap at first: nobody waits long for the next hire). This
  /// one is for looms without.
  static const double helperCostFactor = 200;

  /// The first loom's helper is the guided first hire, so it is cheap
  /// enough for about 2:30 into a new game (1.4 pacing).
  static const double firstHelperCostFactor = 12;

  /// The first loom starts at this level so the tutorial's first tap works.
  static const int startingFirstLoomLevel = 1;
  static const double startingDreamlight = 0;

  // ----------------------------------------------------------- milestones
  /// The first four are also the loom workshops' new looks (Tiers.levels
  /// 10, 25, 50, 100): a tier-up is this milestone's x2.
  static const List<int> milestoneLevels = [10, 25, 50, 100, 200, 300, 400];
  static const double minCycleSeconds = 0.25;

  /// Once the cycle is at its floor, each further milestone multiplies
  /// output by this.
  static const double milestoneOutputMultiplier = 2;

  // ------------------------------------------------------------- upgrades
  /// Three upgrades per loom, cost = factor x base cost.
  static const List<double> loomUpgradeCostFactors = [300, 250000, 25e6];
  static const double loomUpgradeMultiplier = 3;

  /// Global upgrades unlock when every loom reaches these levels.
  static const List<int> globalUpgradeLevels = [100, 200];
  static const List<double> globalUpgradeCosts = [1e14, 1e20];
  static const double globalUpgradeMultiplier = 3;

  /// Time away (1.8, the owner's rule): playing always earns clearly more.
  /// Helpers earn [offlineShare] of what playing pays, for the first
  /// [offlineHours] hours. Nothing makes those hours longer. What helps
  /// them (perks, the clock tower, the clan) brings the share closer to
  /// [offlineShareMax], which it never reaches.
  static const double offlineHours = 8;
  static const double offlineShare = 0.35;
  static const double offlineShareMax = 0.7;

  /// A festival's looms: a little more, as it ends and must be possible to
  /// finish with a few short visits a day.
  static const double eventOfflineShare = 0.6;

  /// Each "Deeper sleep" bought in an older version: helpers earn more.
  static const double offlineLevelBonus = 0.05;
  static const List<double> offlineCapUpgradeCosts = [5e4, 5e6, 5e8, 5e10];

  // ------------------------------------------------------------ prestige
  /// Total moonstones = floor(sqrt(E / divisor)).
  /// Tuned by tool/simulate.dart: with 1e9 (3e8 before 1.8, whose places
  /// and missions pay on top) and +10% per moonstone the first five nights
  /// last about 60, 22, 16, 9 and 10 minutes, and the first Dawn pays about
  /// 10 moonstones.
  static const double moonstoneDivisor = 1e9;
  static const double moonstoneBonus = 0.1;

  /// Moonstones never go past this (far beyond any real save; keeps the
  /// count well inside an int).
  static const double maxMoonstones = 9e18;

  /// Past this many, moonstones come more slowly (1.6): the islands lift
  /// the town for months, and without it the cap would end the Dawns.
  static const double moonstoneSoftCap = 1e15;
  static const double moonstoneSoftPower = 0.75;
  static const int dawnMinGain = 10;

  // ---------------------------------------------------- boosts and stars
  static const double boostMultiplier = 2;
  static const double boostHours = 4;
  static const double boostMaxHours = 12;

  /// Spends at or above these ask first (Settings can turn it off).
  static const int confirmStars = 20;
  static const int confirmShards = 40;

  static const int boostStarCost = 30;

  static const double timeWarpShortHours = 1;
  static const int timeWarpShortStars = 20;
  static const double timeWarpLongHours = 4;
  static const int timeWarpLongStars = 60;

  // ----------------------------------------------------------- nightmares
  static const double nightmareMinSeconds = 90;
  static const double nightmareMaxSeconds = 180;
  static const double nightmareLifetimeSeconds = 20;
  static const double nightmareRewardSeconds = 30;

  /// Every Nth nightmare offers a rewarded ad instead of a plain bonus.
  static const double nightmareAdRewardSeconds = 600;
  static const int nightmareAdsPerDay = 3;

  // ---------------------------------------------------------- daily chest
  static const List<int> dailyChestStars = [5, 5, 10, 10, 15, 15, 40];

  // ---------------------------------------------------------------- ads
  static const int freeStarsPerAd = 3;
  static const int freeStarAdsPerDay = 5;
  static const Duration adReadyTimeout = Duration(seconds: 5);

  // -------------------------------------------------------- welcome back
  static const double welcomeBackMinSeconds = 60;
  static const double offlineDoubleMultiplier = 2;

  // ------------------------------------------------------------- products
  static const double starterPackOfferHours = 72;
  static const int starterPackStars = 150;
  static const double starterPackBoostHours = 12;
  static const double goldenLoomMultiplier = 2;

  /// The dream jar: a small consumable that empties the jar
  /// (DreamJar in content.dart).
  static const String dreamJarProductId = 'dream_jar';

  /// Every consumable product id (consumed after granting).
  static Set<String> get consumableProducts => {
    ...starPacks.keys,
    dreamJarProductId,
    ...NightPass.products,
  };

  /// Stars granted per consumable product id.
  static const Map<String, int> starPacks = {
    'stars_20': 20,
    'stars_80': 80,
    'stars_300': 300,
    'stars_1100': 1100,
    'stars_3000': 3000,
  };

  // --------------------------------------------------------------- invites
  static const int inviteeStars = 100;
  static const double inviteeBoostHours = 12;
  static const int inviterStarsPerFriend = 100;
  static const int inviteCodeWindowDays = 7;
  static const int inviteDailyQualifyCap = 10;
  static const int inviteExtraStarsAfterLadder = 50;
  static const int inviteMaxFriends = 50;

  static const List<InviteTier> inviteLadder = [
    InviteTier(
      friends: 1,
      label: 'Golden nightcaps for all helpers',
      goldenNightcaps: true,
    ),
    InviteTier(
      friends: 3,
      label: 'Permanent +25% income',
      incomeMultiplier: 1.25,
    ),
    InviteTier(
      friends: 5,
      label: '500 stars and a 24-hour boost',
      stars: 500,
      boostHours: 24,
    ),
    InviteTier(
      friends: 10,
      label: 'Aurora sky and another permanent +50% income',
      incomeMultiplier: 1.5,
      auroraTheme: true,
    ),
    InviteTier(
      friends: 25,
      label: 'Dream Ambassador title and 2,000 stars',
      stars: 2000,
      ambassadorTitle: true,
    ),
  ];

  // ---------------------------------------------------------- achievements
  /// The 30 launch achievements followed by the tiered content-depth ones.
  static final List<AchievementDef> achievements = [
    ...classicAchievements,
    ...tieredAchievements(),
  ];

  /// The 30 launch achievements (ids are saved; never rename them).
  static const List<AchievementDef> classicAchievements = [
    AchievementDef(
      'own_flying',
      'First thread',
      AchievementKind.ownLoom,
      1,
      stars: 5,
    ),
    AchievementDef(
      'own_sweet',
      'Sugar rush',
      AchievementKind.ownLoom,
      1,
      stars: 5,
      loomIndex: 1,
    ),
    AchievementDef(
      'own_ocean',
      'Into the deep',
      AchievementKind.ownLoom,
      1,
      stars: 5,
      loomIndex: 2,
    ),
    AchievementDef(
      'own_friends',
      'Auld acquaintance',
      AchievementKind.ownLoom,
      1,
      stars: 5,
      loomIndex: 3,
    ),
    AchievementDef(
      'own_adventure',
      'Off we go',
      AchievementKind.ownLoom,
      1,
      stars: 10,
      loomIndex: 4,
    ),
    AchievementDef(
      'own_music',
      'Lullaby',
      AchievementKind.ownLoom,
      1,
      stars: 10,
      loomIndex: 5,
    ),
    AchievementDef(
      'own_space',
      'Starbound',
      AchievementKind.ownLoom,
      1,
      stars: 10,
      loomIndex: 6,
    ),
    AchievementDef(
      'own_time',
      'Once upon a time',
      AchievementKind.ownLoom,
      1,
      stars: 15,
      loomIndex: 7,
    ),
    AchievementDef(
      'any_100',
      'Centurion',
      AchievementKind.anyLoomLevel,
      100,
      stars: 10,
    ),
    AchievementDef(
      'any_200',
      'Double century',
      AchievementKind.anyLoomLevel,
      200,
      stars: 15,
    ),
    AchievementDef(
      'any_400',
      'Master weaver',
      AchievementKind.anyLoomLevel,
      400,
      stars: 20,
    ),
    AchievementDef(
      'all_25',
      'Whole workshop',
      AchievementKind.allLoomsLevel,
      25,
      stars: 10,
    ),
    AchievementDef(
      'all_100',
      'Town of dreamers',
      AchievementKind.allLoomsLevel,
      100,
      stars: 20,
    ),
    AchievementDef(
      'helper_1',
      'An extra pair of hands',
      AchievementKind.helpers,
      1,
      stars: 5,
    ),
    AchievementDef(
      'helper_8',
      'Full night shift',
      AchievementKind.helpers,
      8,
      stars: 15,
    ),
    AchievementDef(
      'upgrade_1',
      'Sharper needles',
      AchievementKind.upgradesBought,
      1,
      stars: 5,
    ),
    AchievementDef(
      'upgrade_10',
      'Tinkerer',
      AchievementKind.upgradesBought,
      10,
      stars: 10,
    ),
    AchievementDef(
      'upgrade_24',
      'Fully tuned',
      AchievementKind.upgradesBought,
      24,
      stars: 20,
    ),
    AchievementDef(
      'dawn_1',
      'First light',
      AchievementKind.dawns,
      1,
      stars: 10,
    ),
    AchievementDef(
      'dawn_5',
      'Early riser',
      AchievementKind.dawns,
      5,
      stars: 15,
    ),
    AchievementDef(
      'dawn_10',
      'Keeper of mornings',
      AchievementKind.dawns,
      10,
      stars: 20,
    ),
    AchievementDef(
      'earn_1m',
      'A million dreams',
      AchievementKind.totalEarned,
      1e6,
      stars: 5,
    ),
    AchievementDef(
      'earn_1b',
      'Billion-dream night',
      AchievementKind.totalEarned,
      1e9,
      stars: 10,
    ),
    AchievementDef(
      'earn_1t',
      'Trillion threads',
      AchievementKind.totalEarned,
      1e12,
      stars: 15,
    ),
    AchievementDef(
      'earn_1aa',
      'Beyond counting',
      AchievementKind.totalEarned,
      1e15,
      stars: 20,
    ),
    AchievementDef(
      'tap_100',
      'Busy fingers',
      AchievementKind.taps,
      100,
      stars: 5,
    ),
    AchievementDef(
      'tap_1000',
      'Tireless spinner',
      AchievementKind.taps,
      1000,
      stars: 10,
    ),
    AchievementDef(
      'nightmare_10',
      'Night watch',
      AchievementKind.nightmares,
      10,
      stars: 5,
    ),
    AchievementDef(
      'nightmare_100',
      'Nightmare chaser',
      AchievementKind.nightmares,
      100,
      stars: 15,
    ),
    AchievementDef(
      'chest_7',
      'Week of wonders',
      AchievementKind.chestStreak,
      7,
      stars: 10,
    ),
  ];

  // ------------------------------------------------------------ runtime
  static const int ticksPerSecond = 10;
  static const Duration autosaveInterval = Duration(seconds: 30);

  /// Anything above this is treated as the cap (about 10^300).
  static const double valueCap = 1e300;
}
