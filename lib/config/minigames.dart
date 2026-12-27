import 'content.dart';
import 'stations.dart';

/// Score tiers. A play's score sets its tier; below bronze still pays the
/// bronze table at half (a play is never wasted).
enum MinigameTier { bronze, silver, gold }

/// What one tier of a minigame pays. [incomeSeconds] is dreamlight worth
/// that many seconds of the town's income; [boostMinutes] boosts the
/// town's slowest station; [rareChance] is the chance of a rare dream.
class MinigameReward {
  const MinigameReward({
    this.incomeSeconds = 0,
    this.shards = 0,
    this.stars = 0,
    this.cards = 0,
    this.cardRarity = Rarity.common,
    this.essence = 0,
    this.tamed = 0,
    this.boostMinutes = 0,
    this.rareChance = 0,
  });

  final double incomeSeconds;
  final int shards;
  final int stars;
  final int cards;
  final Rarity cardRarity;

  /// Nightmare essence.
  final int essence;

  /// Tamed nightmares for the Companion Nook.
  final int tamed;
  final double boostMinutes;
  final double rareChance;
}

/// A minigame and the building it lives in.
class MinigameDef {
  const MinigameDef({
    required this.id,
    required this.name,
    required this.building,
    required this.district,
    required this.unlock,
    required this.level,
    required this.line,
    required this.thresholds,
    required this.rewards,
    required this.plays,
    required this.refillHours,
    this.extraPlaysPerLevel = 0,
    this.maxPlays,
    this.shipped = false,
  });

  final String id;
  final String name;

  /// The building's name ("Lantern Watchtower").
  final String building;
  final DistrictId district;

  /// The unlock (Unlocks.schedule id) that lets it be built.
  final String unlock;

  /// The Town Level it opens at. Making it better costs half its price,
  /// then [Minigames.levelCostGrowth] times more each time.
  final int level;

  /// What the building is for, in a few words.
  final String line;

  /// Plays held at most at building level 1, and the hours one takes to
  /// come back. Every game is limited (1.9); a full stash stops refilling.
  final int plays;
  final double refillHours;
  final int extraPlaysPerLevel;
  final int? maxPlays;

  /// Scores for bronze, silver and gold.
  final List<double> thresholds;

  /// Rewards for bronze, silver and gold.
  final List<MinigameReward> rewards;

  /// Whether the game is in this release (the others are data only).
  final bool shipped;
}

abstract final class Minigames {
  static const int maxLevel = 5;
  static const double levelCostGrowth = 8;

  /// Each building level adds this share to the rewards.
  static const double levelRewardBonus = 0.25;

  /// A started play nobody finished is forfeit after this long (so a
  /// killed app can still finish it on return, but never twice).
  static const int playTimeoutMinutes = 30;

  /// Score a casual player gets (the simulator's silver average).
  static const double simScoreShare = 0.7;

  static const List<MinigameDef> all = [
    MinigameDef(
      id: 'nightmare_run',
      name: 'Nightmare Run',
      building: 'Lantern Watchtower',
      district: DistrictId.edge,
      unlock: 'edge',
      level: 18,
      line: 'Run from the nightmares, catch their light.',
      plays: 3,
      refillHours: 4,
      extraPlaysPerLevel: 1,
      maxPlays: 5,
      thresholds: [100, 400, 900],
      rewards: [
        MinigameReward(shards: 1, essence: 2),
        MinigameReward(shards: 3, stars: 1, essence: 4),
        MinigameReward(
          shards: 6,
          stars: 2,
          essence: 8,
          cards: 1,
          cardRarity: Rarity.rare,
        ),
      ],
      shipped: true,
    ),
    MinigameDef(
      id: 'bottle',
      name: 'Bottle the Nightmare',
      building: 'Nightmare Lab',
      district: DistrictId.edge,
      unlock: 'edge',
      level: 15,
      line: 'Bottle little nightmares for light.',
      plays: 4,
      refillHours: 3,
      thresholds: [3, 6, 9],
      rewards: [
        MinigameReward(incomeSeconds: 60, essence: 1),
        MinigameReward(
          incomeSeconds: 120,
          essence: 2,
          tamed: 1,
          boostMinutes: 10,
          rareChance: 0.02,
        ),
        MinigameReward(
          incomeSeconds: 240,
          essence: 3,
          tamed: 1,
          boostMinutes: 10,
          rareChance: 0.05,
        ),
      ],
      shipped: true,
    ),
    MinigameDef(
      id: 'night_flight',
      name: 'Night Flight',
      building: "Luma's Perch",
      district: DistrictId.hill,
      unlock: 'library',
      level: 28,
      line: 'Fly over the sleeping roofs.',
      plays: 5,
      refillHours: 3,
      thresholds: [10, 30, 60],
      rewards: [
        MinigameReward(incomeSeconds: 60),
        MinigameReward(incomeSeconds: 180),
        MinigameReward(incomeSeconds: 360),
      ],
    ),
    MinigameDef(
      id: 'conveyor_sort',
      name: 'Conveyor Sort',
      building: 'Sorting Hall',
      district: DistrictId.works,
      unlock: 'works',
      level: 23,
      line: 'Sort dreams on the belt.',
      plays: 4,
      refillHours: 3,
      thresholds: [10, 25, 40],
      rewards: [
        MinigameReward(incomeSeconds: 30),
        MinigameReward(incomeSeconds: 60, boostMinutes: 15),
        MinigameReward(incomeSeconds: 120, boostMinutes: 15),
      ],
    ),
    MinigameDef(
      id: 'constellation',
      name: 'Constellation Trace',
      building: 'Observatory',
      district: DistrictId.hill,
      unlock: 'library',
      level: 33,
      line: 'Trace the stars.',
      plays: 1,
      refillHours: 24,
      thresholds: [3, 5, 8],
      rewards: [
        MinigameReward(shards: 1),
        MinigameReward(shards: 3),
        MinigameReward(shards: 5),
      ],
    ),
    MinigameDef(
      id: 'haggle',
      name: 'Haggle',
      building: "Merchant's Stall",
      district: DistrictId.market,
      unlock: 'market',
      level: 29,
      line: 'Haggle for a good price.',
      plays: 3,
      refillHours: 4,
      thresholds: [1, 2, 3],
      rewards: [
        MinigameReward(shards: 1),
        MinigameReward(stars: 1),
        MinigameReward(stars: 2),
      ],
    ),
  ];

  static final Map<String, MinigameDef> byId = {for (final m in all) m.id: m};

  /// The games in this release.
  static final List<MinigameDef> shipped = [
    for (final m in all)
      if (m.shipped) m,
  ];
}
