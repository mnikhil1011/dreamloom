/// Numbers for the content-depth systems: shards, helper cards, lucid
/// moments, the dream jar, commissions and missions. Like balance.dart,
/// nothing else in lib/ may hard-code these.
library;

import 'balance.dart';
import 'islands.dart';

/// Helper card rarities, weakest first.
enum Rarity { common, rare, epic, legendary }

/// A bundle of rewards. [cards] cards of [cardRarity] go to helpers chosen
/// from a seed (see the engine's Rewards.grant).
class Reward {
  const Reward({
    this.stars = 0,
    this.shards = 0,
    this.cards = 0,
    this.cardRarity = Rarity.common,
  });

  static const none = Reward();

  final int stars;
  final int shards;
  final int cards;
  final Rarity cardRarity;

  bool get isEmpty => stars == 0 && shards == 0 && cards == 0;

  Reward scaled(double m) => Reward(
    stars: (stars * m).round(),
    shards: (shards * m).round(),
    cards: cards,
    cardRarity: cardRarity,
  );

  Reward plusCards(int extra) => Reward(
    stars: stars,
    shards: shards,
    cards: cards + extra,
    cardRarity: cardRarity,
  );

  @override
  bool operator ==(Object other) =>
      other is Reward &&
      other.stars == stars &&
      other.shards == shards &&
      other.cards == cards &&
      other.cardRarity == cardRarity;

  @override
  int get hashCode => Object.hash(stars, shards, cards, cardRarity);

  @override
  String toString() =>
      'Reward(stars: $stars, shards: $shards, cards: $cards ${cardRarity.name})';
}

abstract final class Shards {
  /// Shards at Dawn = floor((base + min(night minutes, cap) / minutesPer)
  /// x perks x town bonus). Paid for time spent dreaming, not for the size
  /// of the moonstone haul, so quick Dawn-spam nights and huge late-game
  /// numbers don't flood the Moon Tree.
  static const double dawnBase = 0;
  static const double dawnMinutesPerShard = 6;
  static const double dawnMinutesCap = 60;
}

abstract final class Cards {
  /// Copies one card of each rarity is worth.
  static const List<int> copiesPerCard = [1, 4, 12, 40];

  /// Highest level a helper can reach at each rarity (its best card so far).
  static const List<int> maxLevel = [5, 10, 15, 20];

  /// Output bonus per card level: x (1 + bonus) ^ level.
  static const double levelBonus = 0.15;

  /// Copies needed to go from level L to L + 1 (index L - 1). The first
  /// card makes the helper level 1 for free.
  static const List<int> copiesToLevel = [
    2, 2, 3, 3, 4, 5, 6, 7, 8, 10, //
    12, 14, 16, 18, 20, 24, 28, 32, 36, 40, //
    45, 50, 55, 60, 70,
  ];

  /// A helper at its max level can be promoted to the next rarity with
  /// spare copies (common to rare, rare to epic, epic to legendary).
  static const List<int> promoteCopies = [12, 30, 75];

  /// The daily chest gives one card; day 7 gives a rare one.
  static const int chestCards = 1;
}

abstract final class Lucid {
  /// Seconds between lucid moments, uniform in [min, max].
  static const double minSeconds = 360;
  static const double maxSeconds = 720;

  /// How long one stays tappable.
  static const double visibleSeconds = 20;

  /// The bonus after tapping one.
  static const double multiplier = 7;

  /// Catching one also gives helper cards (to the helper nearest a level).
  static const Reward reward = Reward(cards: 2);
  static const double durationSeconds = 60;
}

abstract final class DreamJar {
  static const String productId = Balance.dreamJarProductId;

  /// Points per manual payout, nightmare and lucid moment; one star per
  /// [pointsPerStar].
  static const int pointsPerManualPayout = 1;
  static const int pointsPerNightmare = 8;
  static const int pointsPerLucid = 15;
  static const int pointsPerStar = 25;

  /// Stars the jar holds before it stops filling.
  static const int capacity = 60;

  /// The jar can be opened (bought) once it holds at least this many.
  static const int openMinimum = 20;

  /// Opening it also gives one card of this rarity.
  static const Rarity bonusCard = Rarity.rare;
}

enum CommissionKind {
  /// Produce [Commission.target] dreamlight from one loom in time.
  produce,

  /// Get one loom to level [Commission.target] in time.
  reachLevel,
}

abstract final class Commissions {
  static const int baseSlots = 1;

  /// A new commission arrives this long after a slot frees up.
  static const double arrivalMinutes = 12;

  /// The first one arrives this soon after the tutorial.
  static const double firstArrivalMinutes = 2;

  /// Declining frees the slot for this long.
  static const double declineCooldownMinutes = 3;

  /// Produce commissions: N = factor x the loom's current rate x time.
  static const double produceMinutes = 6;
  static const double produceRateFactor = 1.3;

  /// Reach-level commissions: the new level costs about this many seconds
  /// of current income, and at least [reachMinLevels] levels.
  static const double reachMinutes = 10;
  static const double reachIncomeSeconds = 240;
  static const int reachMinLevels = 3;

  /// Rewards: shards = base + dawns / step (capped), stars on every
  /// [starsEvery]-th commission, one card with these rarity odds.
  static const int shardsBase = 2;
  static const int shardsDawnStep = 25;
  static const int shardsMax = 6;
  static const int starsEvery = 3;
  static const int stars = 3;
  static const List<double> cardOdds = [0.70, 0.25, 0.05, 0];
  static const int cards = 2;
}

/// What a mission counts.
enum MissionMetric {
  // Counters (progress = counter now - counter when the mission was set).
  taps,
  levelsBought,
  nightmares,
  helpersHired,
  lucidCaught,
  commissionsDone,
  chestsClaimed,
  upgradesBought,
  dawns,
  missionsDone,
  rareDrops,
  cardLevelUps,
  skillNodes,
  highTides,
  seaDives,
  seaTrips,
  starHarvests,
  starsMisted,
  gardenVisitors,
  caravansSent,
  loadsSold,
  stormFinds,
  // Absolute values reached at any moment (latched).
  anyLoomLevel,
  loomsOwned,
  nightEarned,
}

class MissionTemplate {
  const MissionTemplate(
    this.id,
    this.metric,
    this.target,
    this.reward, {
    required this.text,
    this.place,
  });

  final String id;
  final MissionMetric metric;

  /// The island it is done on (1.6), or null for the town.
  final IslandId? place;

  /// For [MissionMetric.nightEarned] the target is a fraction of the best
  /// night so far (see Missions.target).
  final double target;
  final Reward reward;

  /// `{n}` is replaced with the target.
  final String text;
}

abstract final class MissionPool {
  static const int dailyCount = 3;

  /// One more than the chest has steps (1.6): any five of them open it, so
  /// one that doesn't suit the week can be left.
  static const int weeklyCount = 6;

  /// For claiming all of a day's missions.
  static const Reward dailyBonus = Reward(stars: 5, shards: 2);

  /// The weekly chest: one step for each weekly mission claimed.
  static const List<({Reward reward, double essence})> weeklyChest = [
    (reward: Reward(stars: 10), essence: 0),
    (reward: Reward(shards: 10), essence: 0),
    (reward: Reward(cards: 3), essence: 0),
    (reward: Reward(stars: 10), essence: 60),
    (
      reward: Reward(stars: 30, shards: 15, cards: 1, cardRarity: Rarity.epic),
      essence: 0,
    ),
  ];

  /// nightEarned missions ask for this share of the best night so far, and
  /// at least [nightEarnedMin].
  static const double nightEarnedShare = 0.5;
  static const double nightEarnedMin = 1e6;

  static const _d = Reward(stars: 5, shards: 3);
  static const _dc = Reward(stars: 5, shards: 3, cards: 1);
  static const _w = Reward(stars: 15, shards: 12);
  static const _wc = Reward(
    stars: 15,
    shards: 12,
    cards: 1,
    cardRarity: Rarity.rare,
  );
  static const _we = Reward(
    stars: 20,
    shards: 15,
    cards: 1,
    cardRarity: Rarity.epic,
  );

  static const List<MissionTemplate> daily = [
    MissionTemplate(
      'd_taps',
      MissionMetric.taps,
      100,
      _d,
      text: 'Spin looms by hand {n} times',
    ),
    MissionTemplate(
      'd_levels',
      MissionMetric.levelsBought,
      75,
      _dc,
      text: 'Buy {n} loom levels',
    ),
    MissionTemplate(
      'd_nightmares',
      MissionMetric.nightmares,
      3,
      _d,
      text: 'Chase off {n} nightmares',
    ),
    MissionTemplate(
      'd_helpers',
      MissionMetric.helpersHired,
      2,
      _dc,
      text: 'Hire {n} helpers',
    ),
    MissionTemplate(
      'd_lucid',
      MissionMetric.lucidCaught,
      1,
      _dc,
      text: 'Catch a lucid moment',
    ),
    MissionTemplate(
      'd_commission',
      MissionMetric.commissionsDone,
      1,
      _d,
      text: 'Finish a dream commission',
    ),
    MissionTemplate(
      'd_chest',
      MissionMetric.chestsClaimed,
      1,
      _d,
      text: 'Open the daily chest',
    ),
    MissionTemplate(
      'd_upgrades',
      MissionMetric.upgradesBought,
      2,
      _dc,
      text: 'Buy {n} loom upgrades',
    ),
    MissionTemplate(
      'd_level50',
      MissionMetric.anyLoomLevel,
      50,
      _d,
      text: 'Get any loom to level {n}',
    ),
    MissionTemplate(
      'd_owned',
      MissionMetric.loomsOwned,
      5,
      _dc,
      text: 'Have {n} looms working in one night',
    ),
    MissionTemplate(
      'd_night',
      MissionMetric.nightEarned,
      0,
      _d,
      text: 'Earn {n} dreamlight in one night',
    ),
  ];

  /// Once an island is open, one daily and one weekly mission are set
  /// there, on each island in turn.
  static const List<MissionTemplate> dailyIslands = [
    MissionTemplate(
      'd_dives',
      MissionMetric.seaDives,
      2,
      _dc,
      text: 'Dive {n} times in the Sleepsea',
      place: IslandId.sleepsea,
    ),
    MissionTemplate(
      'd_trips',
      MissionMetric.seaTrips,
      2,
      _d,
      text: 'Unpack {n} divers’ trips in the Sleepsea',
      place: IslandId.sleepsea,
    ),
    MissionTemplate(
      'd_harvest',
      MissionMetric.starHarvests,
      12,
      _dc,
      text: 'Harvest {n} stars in the Stargarden',
      place: IslandId.stargarden,
    ),
    MissionTemplate(
      'd_mist',
      MissionMetric.starsMisted,
      8,
      _d,
      text: 'Mist {n} stars in the Stargarden',
      place: IslandId.stargarden,
    ),
    MissionTemplate(
      'd_moths',
      MissionMetric.gardenVisitors,
      2,
      _dc,
      text: 'Greet {n} visitors in the Stargarden',
      place: IslandId.stargarden,
    ),
    MissionTemplate(
      'd_caravans',
      MissionMetric.caravansSent,
      4,
      _dc,
      text: 'Send {n} caravans yourself in the Dunes',
      place: IslandId.dunes,
    ),
    MissionTemplate(
      'd_loads',
      MissionMetric.loadsSold,
      6,
      _d,
      text: 'Sell {n} loads at the Sandglass Market',
      place: IslandId.dunes,
    ),
    MissionTemplate(
      'd_storm',
      MissionMetric.stormFinds,
      1,
      _dc,
      text: 'Dig where a storm passed in the Dunes',
      place: IslandId.dunes,
    ),
  ];

  static const List<MissionTemplate> weeklyIslands = [
    MissionTemplate(
      'w_dives',
      MissionMetric.seaDives,
      12,
      _wc,
      text: 'Dive {n} times in the Sleepsea',
      place: IslandId.sleepsea,
    ),
    MissionTemplate(
      'w_harvest',
      MissionMetric.starHarvests,
      100,
      _wc,
      text: 'Harvest {n} stars in the Stargarden',
      place: IslandId.stargarden,
    ),
    MissionTemplate(
      'w_loads',
      MissionMetric.loadsSold,
      50,
      _wc,
      text: 'Sell {n} loads at the Sandglass Market',
      place: IslandId.dunes,
    ),
  ];

  static const List<MissionTemplate> weekly = [
    MissionTemplate(
      'w_taps',
      MissionMetric.taps,
      1500,
      _w,
      text: 'Spin looms by hand {n} times',
    ),
    MissionTemplate(
      'w_levels',
      MissionMetric.levelsBought,
      1000,
      _wc,
      text: 'Buy {n} loom levels',
    ),
    MissionTemplate(
      'w_nightmares',
      MissionMetric.nightmares,
      25,
      _w,
      text: 'Chase off {n} nightmares',
    ),
    MissionTemplate(
      'w_dawns',
      MissionMetric.dawns,
      3,
      _we,
      text: 'Greet {n} Dawns',
    ),
    MissionTemplate(
      'w_commissions',
      MissionMetric.commissionsDone,
      8,
      _wc,
      text: 'Finish {n} dream commissions',
    ),
    MissionTemplate(
      'w_lucid',
      MissionMetric.lucidCaught,
      6,
      _w,
      text: 'Catch {n} lucid moments',
    ),
    MissionTemplate(
      'w_missions',
      MissionMetric.missionsDone,
      10,
      _we,
      text: 'Complete {n} daily missions',
    ),
    MissionTemplate(
      'w_rare',
      MissionMetric.rareDrops,
      3,
      _wc,
      text: 'Find {n} rare dreams',
    ),
    MissionTemplate(
      'w_cards',
      MissionMetric.cardLevelUps,
      2,
      _w,
      text: 'Level up helpers {n} times with cards',
    ),
    MissionTemplate(
      'w_helpers',
      MissionMetric.helpersHired,
      15,
      _wc,
      text: 'Hire {n} helpers',
    ),
    MissionTemplate(
      'w_level200',
      MissionMetric.anyLoomLevel,
      200,
      _w,
      text: 'Get any loom to level {n}',
    ),
    MissionTemplate(
      'w_chests',
      MissionMetric.chestsClaimed,
      5,
      _w,
      text: 'Open the daily chest on {n} days',
    ),
  ];
}
