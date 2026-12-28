/// Every tunable number in Dreamloom lives in this file (SPEC.md, "Rules for
/// the whole build"). Nothing else in lib/ may hard-code a balance value.
library;

import 'achievement_list.dart';
import 'growth.dart';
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
    this.townLevel = 0,
  });

  final String id;

  /// The Town Level that opens it; 0 for a festival's looms, which keep
  /// the old, endless price curve.
  final int townLevel;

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

  /// What it costs to build.
  double get buildCost =>
      townLevel > 0 ? TownLevels.price(townLevel) : baseCost;

  double get helperCost =>
      (townLevel > 0 && townLevel != 1 ? buildCost : baseCost) * helperFactor;
}

/// What a daily-limited ad reward gives.
enum AdPlacement {
  welcomeBack,
  boost,
  freeStars,
  nightmare,
  // 1.6 launch (see offers.dart).
  dailyChest,
  minigamePlay,
  islandSpeed,
  islandHarvest,
  dreamVisitor,
  // 1.9: a building x3 for a few minutes, half an hour off a build.
  rush,
  buildCut,
  // Special nights: a shower of lights.
  nightShower,
  // The main event pays double for half an hour of play.
  festivalHaste,
  // One more spin of the Lantern Wheel.
  wheelSpin,
  // 1.9.1, whenever the player likes: dreamlight, helper cards.
  lightGift,
  cardGift,
  // 2.0: what a price is short of, points of the Night Pass.
  fillGap,
  passPoints,
}

/// Kinds of achievement goals; the engine knows how to measure each.
enum AchievementKind {
  ownLoom,
  anyLoomLevel,
  allLoomsLevel,
  helpers,
  upgradesBought,
  townLevel,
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
    this.stars = 0,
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
      growth: 1.15,
      color: 0xFF8FC9FF,
      icon: 'loom_flying',
      helperName: 'Pip',
      helperFactor: 12,
      townLevel: 1,
    ),
    LoomDef(
      id: 'sweet',
      name: 'Sweet dreams',
      baseCost: 24,
      output: 9,
      cycleSeconds: 3,
      growth: 1.15,
      color: 0xFFFFA8D2,
      icon: 'loom_sweet',
      helperName: 'Mallow',
      helperFactor: 0.6,
      townLevel: 2,
    ),
    LoomDef(
      id: 'ocean',
      name: 'Ocean dreams',
      baseCost: 80,
      output: 60,
      cycleSeconds: 6,
      growth: 1.15,
      color: 0xFF7FE3D4,
      icon: 'loom_ocean',
      helperName: 'Marin',
      helperFactor: 0.6,
      townLevel: 3,
    ),
    LoomDef(
      id: 'friends',
      name: 'Old-friend dreams',
      baseCost: 480,
      output: 720,
      cycleSeconds: 12,
      growth: 1.15,
      color: 0xFFFFC59E,
      icon: 'loom_friends',
      helperName: 'Bram',
      helperFactor: 0.6,
      townLevel: 5,
    ),
    LoomDef(
      id: 'adventure',
      name: 'Adventure dreams',
      baseCost: 1.2e4,
      output: 3.75e4,
      cycleSeconds: 25,
      growth: 1.15,
      color: 0xFFA8E6A1,
      icon: 'loom_adventure',
      helperName: 'Rook',
      helperFactor: 0.6,
      townLevel: 9,
    ),
    LoomDef(
      id: 'music',
      name: 'Music dreams',
      baseCost: 2.4e5,
      output: 1.8e6,
      cycleSeconds: 60,
      growth: 1.15,
      color: 0xFFD3B5FF,
      icon: 'loom_music',
      helperName: 'Lyra',
      helperFactor: 0.6,
      townLevel: 13,
    ),
    LoomDef(
      id: 'space',
      name: 'Space dreams',
      baseCost: 8e6,
      output: 1.8e8,
      cycleSeconds: 180,
      growth: 1.15,
      color: 0xFFA99BFF,
      icon: 'loom_space',
      helperName: 'Nova',
      helperFactor: 0.6,
      townLevel: 19,
    ),
    LoomDef(
      id: 'time',
      name: 'Time-travel dreams',
      baseCost: 8e9,
      output: 6e11,
      cycleSeconds: 600,
      growth: 1.15,
      color: 0xFFFFD27A,
      icon: 'loom_time',
      helperName: 'Tock',
      helperFactor: 0.6,
      townLevel: 30,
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
  /// Inside each tier of a hundred levels; [Tiers.levels] are the ones
  /// that also bring a new look.
  static const List<int> milestoneLevels = [
    10, 25, 50, 75, 100, 110, 125, 150, 175, 200, 210, 225, 250, 275, 300, //
  ];

  /// A festival's looms keep the steps they were tuned with.
  static const List<int> eventMilestones = [10, 25, 50, 100, 200, 300, 400];

  /// The most a well, a loom or a post can grow, and any other building.
  static const int maxLevel = 300;
  static const int maxSupportLevel = 30;

  /// A new look costs this many times an ordinary level.
  static const Map<int, double> lookCost = {
    10: 2,
    25: 3,
    50: 5,
    100: 15,
    200: 15,
    300: 15,
  };

  /// How much faster or slower a loom's price grows in its second and
  /// third hundred levels.
  static const List<double> tierGrowth = [0, -0.01, -0.02];
  static const double minCycleSeconds = 0.25;

  /// Once the cycle is at its floor, each further milestone multiplies
  /// output by this.
  static const double milestoneOutputMultiplier = 2;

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

  // ---------------------------------------------------------- moonstones
  /// Income each moonstone adds, for good.
  static const double moonstoneBonus = 0.05;

  /// Moonstones never go past this (keeps the count well inside an int).
  static const double maxMoonstones = 1e6;

  // ---------------------------------------------------- boosts and stars
  static const double boostMultiplier = 2;
  static const double boostHours = 1;
  static const double boostMaxHours = 4;

  /// Spends at or above these ask first (Settings can turn it off).
  static const int confirmStars = 20;
  static const int confirmShards = 40;

  static const int boostStarCost = 30;

  // ----------------------------------------------------------- nightmares
  static const double nightmareMinSeconds = 90;
  static const double nightmareMaxSeconds = 180;
  static const double nightmareLifetimeSeconds = 20;
  static const double nightmareRewardSeconds = 30;

  /// Every Nth nightmare offers a rewarded ad instead of a plain bonus.
  static const double nightmareAdRewardSeconds = 600;
  static const int nightmareAdsPerDay = 3;

  // ---------------------------------------------------------- daily chest
  /// Gems only on the seventh day (2.0); the others bring dreamlight, in
  /// minutes of the town's income, and dream shards.
  static const List<int> dailyChestStars = [0, 0, 0, 0, 0, 0, 10];
  static const List<int> dailyChestMinutes = [0, 15, 15, 20, 20, 25, 30];
  static const List<int> dailyChestShards = [5, 2, 0, 3, 0, 4, 5];

  // ---------------------------------------------------------------- ads
  static const int freeStarsPerAd = 3;
  static const int freeStarAdsPerDay = 2;

  /// Ads for the hour of 2x a day.
  static const int boostAdsPerDay = 6;

  /// A gift of gems for every new town.
  static const int startGems = 50;
  static const Duration adReadyTimeout = Duration(seconds: 5);

  // -------------------------------------------------------- welcome back
  static const double welcomeBackMinSeconds = 60;
  static const double offlineDoubleMultiplier = 2;

  /// Or for gems.
  static const double offlineGemMultiplier = 3;
  static const int offlineGems = 20;

  // ------------------------------------------------------------- products
  static const double starterPackOfferHours = 72;
  static const int starterPackStars = 250;
  static const double starterPackBoostHours = 12;
  static const double goldenLoomMultiplier = 2;

  /// The dream jar: a small consumable that empties the jar
  /// (DreamJar in content.dart).
  static const String dreamJarProductId = 'dream_jar';

  /// Every consumable product id (consumed after granting).
  static Set<String> get consumableProducts => {
    ...starPacks.keys,
    ...oldStarPacks.keys,
    dreamJarProductId,
    ...NightPass.products,
  };

  /// The packs sold before 1.9. Never on sale again, but a slow payment can
  /// come through after the update: those stars are owed, as gems.
  static const Map<String, int> oldStarPacks = {
    'stars_20': 20,
    'stars_80': 80,
    'stars_300': 300,
    'stars_1100': 1100,
    'stars_3000': 3000,
  };

  /// Stars granted per consumable product id.
  static const Map<String, int> starPacks = {
    'gems_60': 60,
    'gems_140': 140,
    'gems_400': 400,
    'gems_900': 900,
    'gems_2000': 2000,
    'gems_4500': 4500,
  };

  // --------------------------------------------------------------- invites
  static const int inviteeStars = 100;
  static const double inviteeBoostHours = 12;
  static const int inviterStarsPerFriend = 100;
  static const int inviteCodeWindowDays = 7;

  /// An invited friend counts once their town is at this level.
  static const int inviteTownLevel = 8;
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
      label: '500 gems and a 24-hour boost',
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
      label: 'Dream Ambassador title and 2,000 gems',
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
      shards: 1,
    ),
    AchievementDef(
      'own_sweet',
      'Sugar rush',
      AchievementKind.ownLoom,
      1,
      shards: 1,
      loomIndex: 1,
    ),
    AchievementDef(
      'own_ocean',
      'Into the deep',
      AchievementKind.ownLoom,
      1,
      shards: 1,
      loomIndex: 2,
    ),
    AchievementDef(
      'own_friends',
      'Auld acquaintance',
      AchievementKind.ownLoom,
      1,
      shards: 1,
      loomIndex: 3,
    ),
    AchievementDef(
      'own_adventure',
      'Off we go',
      AchievementKind.ownLoom,
      1,
      shards: 2,
      loomIndex: 4,
    ),
    AchievementDef(
      'own_music',
      'Lullaby',
      AchievementKind.ownLoom,
      1,
      shards: 2,
      loomIndex: 5,
    ),
    AchievementDef(
      'own_space',
      'Starbound',
      AchievementKind.ownLoom,
      1,
      shards: 2,
      loomIndex: 6,
    ),
    AchievementDef(
      'own_time',
      'Once upon a time',
      AchievementKind.ownLoom,
      1,
      shards: 2,
      loomIndex: 7,
    ),
    AchievementDef(
      'any_100',
      'Centurion',
      AchievementKind.anyLoomLevel,
      100,
      shards: 2,
    ),
    AchievementDef(
      'any_200',
      'Double century',
      AchievementKind.anyLoomLevel,
      200,
      shards: 2,
    ),
    AchievementDef(
      'any_400',
      'Master weaver',
      AchievementKind.anyLoomLevel,
      300,
      stars: 1,
      shards: 2,
    ),
    AchievementDef(
      'all_25',
      'Whole workshop',
      AchievementKind.allLoomsLevel,
      25,
      shards: 2,
    ),
    AchievementDef(
      'all_100',
      'Town of dreamers',
      AchievementKind.allLoomsLevel,
      100,
      stars: 1,
      shards: 2,
    ),
    AchievementDef(
      'helper_1',
      'An extra pair of hands',
      AchievementKind.helpers,
      1,
      shards: 1,
    ),
    AchievementDef(
      'helper_8',
      'Full night shift',
      AchievementKind.helpers,
      8,
      shards: 2,
    ),
    AchievementDef(
      'upgrade_1',
      'Sharper needles',
      AchievementKind.upgradesBought,
      1,
      shards: 1,
    ),
    AchievementDef(
      'upgrade_10',
      'Tinkerer',
      AchievementKind.upgradesBought,
      10,
      shards: 2,
    ),
    AchievementDef(
      'upgrade_24',
      'Fully tuned',
      AchievementKind.upgradesBought,
      24,
      stars: 1,
      shards: 2,
    ),
    AchievementDef(
      'dawn_1',
      'First light',
      AchievementKind.townLevel,
      3,
      shards: 2,
    ),
    AchievementDef(
      'dawn_5',
      'Early riser',
      AchievementKind.townLevel,
      6,
      shards: 2,
    ),
    AchievementDef(
      'dawn_10',
      'Keeper of mornings',
      AchievementKind.townLevel,
      10,
      stars: 1,
      shards: 2,
    ),
    AchievementDef(
      'earn_1m',
      'A million dreams',
      AchievementKind.totalEarned,
      1e6,
      shards: 1,
    ),
    AchievementDef(
      'earn_1b',
      'Billion-dream night',
      AchievementKind.totalEarned,
      1e9,
      shards: 2,
    ),
    AchievementDef(
      'earn_1t',
      'Trillion threads',
      AchievementKind.totalEarned,
      1e12,
      shards: 2,
    ),
    AchievementDef(
      'earn_1aa',
      'Beyond counting',
      AchievementKind.totalEarned,
      1e15,
      stars: 1,
      shards: 2,
    ),
    AchievementDef(
      'tap_100',
      'Busy fingers',
      AchievementKind.taps,
      100,
      shards: 1,
    ),
    AchievementDef(
      'tap_1000',
      'Tireless spinner',
      AchievementKind.taps,
      1000,
      shards: 2,
    ),
    AchievementDef(
      'nightmare_10',
      'Night watch',
      AchievementKind.nightmares,
      10,
      shards: 1,
    ),
    AchievementDef(
      'nightmare_100',
      'Nightmare chaser',
      AchievementKind.nightmares,
      100,
      shards: 2,
    ),
    AchievementDef(
      'chest_7',
      'Week of wonders',
      AchievementKind.chestStreak,
      7,
      shards: 2,
    ),
  ];

  // ------------------------------------------------------------ runtime
  static const int ticksPerSecond = 10;
  static const Duration autosaveInterval = Duration(seconds: 30);

  /// Anything above this is treated as the cap (about 10^300).
  static const double valueCap = 1e300;
}
