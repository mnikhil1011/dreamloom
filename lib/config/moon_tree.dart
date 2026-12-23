/// The Moon Tree: permanent perks bought with dream shards. Completed
/// rare-dream sets ([Collections]) grant the same kinds of perk.
library;

/// What a perk does. Values combine across owned nodes and completed sets:
/// multipliers (`*Mult`, `*Frequency`) multiply, everything else adds.
enum PerkEffect {
  /// Income of every loom x value.
  incomeMult,

  /// Income of looms in town [Perk.param] x value.
  townIncomeMult,

  /// Added to each moonstone's income bonus (base 0.10).
  moonstoneBonusAdd,

  /// Manual (no helper) payouts x value.
  manualMult,

  /// Offline cap + value hours.
  offlineCapHours,

  /// Offline earnings x value.
  offlineMult,

  /// Helper hire cost x value.
  helperCostMult,

  /// Nights start with the first [Perk.param] looms at level value.
  startLevels,

  /// Nights start with helpers on the first value looms.
  startHelpers,

  /// The cheapest affordable level is bought every value seconds.
  autoBuySeconds,

  /// Time between lucid moments x value.
  lucidFrequency,

  /// Lucid bonus lasts + value seconds.
  lucidDurationAdd,

  /// Added to the lucid multiplier.
  lucidMultiplierAdd,

  /// Nightmare rewards x value.
  nightmareRewardMult,

  /// Time between nightmares x value.
  nightmareFrequency,

  /// Dream jar capacity + value stars.
  jarCapAdd,

  /// Boosts bought with ads or stars last x value.
  boostDurationMult,

  /// Extra common helper cards from every commission and mission.
  cardDropAdd,

  /// Added to the output bonus of each helper card level.
  cardLevelBonusAdd,

  /// Helper card max level + value for every rarity.
  cardMaxLevelAdd,

  /// Extra commission slots.
  commissionSlotAdd,

  /// Commission shard and star rewards x value.
  commissionRewardMult,

  /// Rare dream finds come value times as often.
  rareDropMult,

  /// Moonstones are counted as if lifetime earnings were x value.
  moonstoneYieldMult,

  /// Shards from Dawn x value.
  shardDawnMult,

  /// Town [Perk.param] unlocks value Dawns sooner.
  townUnlockSooner,

  /// Nights start with value minutes of boost.
  startBoostMinutes,

  /// High tide bonus x value.
  highTideMult,

  /// Added to the Isles wind bonus per neighbouring helper.
  windBonusAdd,

  // The dream pipeline (stations.dart).

  /// Moon Well gather rate x value.
  wellRateMult,

  /// Dream Post carrier load x value.
  carrierLoadMult,

  /// Loom spin speed (capacity) x value.
  loomSpinMult,

  /// Keeper skill cooldowns x value.
  skillCooldownMult,

  /// Keeper skills last x value.
  skillDurationMult,

  /// Bucket and porch capacity x value.
  stockCapMult,

  /// Lantern refill time x value.
  lanternRechargeMult,

  // Minigames and companions (minigames.dart, companions.dart).

  /// Added to every carrier's load (dreams per delivery).
  carrierLoadAdd,

  /// Bottle the Nightmare rewards x value.
  bottleYieldMult,

  /// Nightmare Run rewards x value.
  runRewardMult,

  /// Edge mist waits x value before it dims a station.
  wardSecondsMult,

  /// Nightmare essence from every source x value.
  essenceMult,

  /// Extra active companion slots.
  companionSlots,
}

/// One effect with its value; [param] is a town or loom count when the
/// effect needs one.
class Perk {
  const Perk(this.effect, this.value, {this.param = 0});

  final PerkEffect effect;
  final double value;
  final int param;
}

enum SkillBranch { income, automation, lucid, helpers, dawn }

class SkillNode {
  const SkillNode({
    required this.id,
    required this.name,
    required this.branch,
    required this.tier,
    required this.perk,
    required this.description,
    this.requires = const [],
  });

  final String id;
  final String name;
  final SkillBranch branch;

  /// 1 to 7; sets the cost ([MoonTree.tierCosts]).
  final int tier;
  final Perk perk;
  final String description;

  /// Every node listed must be owned first.
  final List<String> requires;

  int get cost => MoonTree.tierCosts[tier - 1];
}

abstract final class MoonTree {
  /// Shard cost per tier.
  static const List<int> tierCosts = [8, 20, 40, 75, 125, 375, 900];

  /// Moonlit ranks (1.5): once a whole branch is grown it keeps going in
  /// small steps, for good. Rank r of a branch costs
  /// [rankCost] + (r - 1) x [rankCostStep] shards and adds [rankBonus].
  static const double rankBonus = 0.02;
  static const int rankCost = 150;
  static const int rankCostStep = 25;
  static const int maxRank = 9999;

  /// What each branch's ranks raise, and how it reads.
  static const Map<SkillBranch, (List<PerkEffect>, String)> rankPerks = {
    SkillBranch.income: ([PerkEffect.incomeMult], 'income everywhere'),
    SkillBranch.automation: (
      [
        PerkEffect.wellRateMult,
        PerkEffect.loomSpinMult,
        PerkEffect.carrierLoadMult,
      ],
      'speed at the well, the looms and the Post',
    ),
    SkillBranch.lucid: (
      [PerkEffect.nightmareRewardMult, PerkEffect.highTideMult],
      'from nightmares and high tides',
    ),
    SkillBranch.helpers: ([PerkEffect.offlineMult], 'earnings while away'),
    SkillBranch.dawn: ([PerkEffect.moonstoneYieldMult], 'moonstones at Dawn'),
  };

  /// The tree opens after this many Dawns.
  static const int unlockDawns = 1;

  static const List<SkillNode> nodes = [
    // ------------------------------------------------------------ income
    SkillNode(
      id: 'inc_warm',
      name: 'Warm threads',
      branch: SkillBranch.income,
      tier: 1,
      perk: Perk(PerkEffect.incomeMult, 1.25),
      description: '+25% income everywhere',
    ),
    SkillNode(
      id: 'inc_village',
      name: 'Village roots',
      branch: SkillBranch.income,
      tier: 2,
      perk: Perk(PerkEffect.townIncomeMult, 1.5, param: 0),
      description: '+50% income in the Village',
      requires: ['inc_warm'],
    ),
    SkillNode(
      id: 'inc_harbour',
      name: 'Harbour lights',
      branch: SkillBranch.income,
      tier: 3,
      perk: Perk(PerkEffect.townIncomeMult, 1.5, param: 1),
      description: '+50% income in Harbour City',
      requires: ['inc_village'],
    ),
    SkillNode(
      id: 'inc_isles',
      name: 'Isle breezes',
      branch: SkillBranch.income,
      tier: 4,
      perk: Perk(PerkEffect.townIncomeMult, 1.5, param: 2),
      description: '+50% income on the Floating Isles',
      requires: ['inc_harbour'],
    ),
    SkillNode(
      id: 'inc_golden',
      name: 'Golden weft',
      branch: SkillBranch.income,
      tier: 5,
      perk: Perk(PerkEffect.incomeMult, 2),
      description: 'Double income everywhere',
      requires: ['inc_isles'],
    ),
    SkillNode(
      id: 'inc_polish',
      name: 'Moonstone polish',
      branch: SkillBranch.income,
      tier: 6,
      perk: Perk(PerkEffect.moonstoneBonusAdd, 0.02),
      description: 'Each moonstone gives +12% instead of +10%',
      requires: ['inc_golden'],
    ),
    SkillNode(
      id: 'inc_starlit',
      name: 'Starlit loom',
      branch: SkillBranch.income,
      tier: 7,
      perk: Perk(PerkEffect.incomeMult, 3),
      description: 'Triple income everywhere',
      requires: ['inc_polish', 'dawn_chorus'],
    ),
    // -------------------------------------------------------- automation
    SkillNode(
      id: 'auto_shift',
      name: 'Night shift',
      branch: SkillBranch.automation,
      tier: 1,
      perk: Perk(PerkEffect.offlineCapHours, 2),
      description: 'Offline earnings cap +2 hours',
    ),
    SkillNode(
      id: 'auto_hands',
      name: 'Early hands',
      branch: SkillBranch.automation,
      tier: 2,
      perk: Perk(PerkEffect.helperCostMult, 0.5),
      description: 'Helpers and keepers cost half as much',
      requires: ['auto_shift'],
    ),
    SkillNode(
      id: 'auto_head',
      name: 'Head start',
      branch: SkillBranch.automation,
      tier: 3,
      perk: Perk(PerkEffect.startLevels, 10, param: 3),
      description:
          'Each night starts with the first 3 looms at level 10, and a well '
          'and Post to match',
      requires: ['auto_hands'],
    ),
    SkillNode(
      id: 'auto_tidy',
      name: 'Tidy workshop',
      branch: SkillBranch.automation,
      tier: 4,
      perk: Perk(PerkEffect.autoBuySeconds, 10),
      description: 'Every 10 seconds, buys a level for your slowest station',
      requires: ['auto_head'],
    ),
    SkillNode(
      id: 'auto_ledger',
      name: 'Dream ledger',
      branch: SkillBranch.automation,
      tier: 5,
      perk: Perk(PerkEffect.offlineMult, 1.5),
      description: 'Offline earnings +50%',
      requires: ['auto_tidy'],
    ),
    SkillNode(
      id: 'auto_crew',
      name: 'Morning crew',
      branch: SkillBranch.automation,
      tier: 6,
      perk: Perk(PerkEffect.startHelpers, 3),
      description: 'Each night starts with helpers on the first 3 looms',
      requires: ['auto_ledger'],
    ),
    SkillNode(
      id: 'auto_owl',
      name: 'Night owl',
      branch: SkillBranch.automation,
      tier: 7,
      perk: Perk(PerkEffect.offlineCapHours, 6),
      description: 'Offline earnings cap +6 hours',
      requires: ['auto_crew'],
    ),
    // ------------------------------------------------- taps and lucid
    SkillNode(
      id: 'luc_fingers',
      name: 'Nimble fingers',
      branch: SkillBranch.lucid,
      tier: 1,
      perk: Perk(PerkEffect.manualMult, 2),
      description: 'Hand-spun cycles pay double',
    ),
    SkillNode(
      id: 'luc_eyes',
      name: 'Lucid eyes',
      branch: SkillBranch.lucid,
      tier: 2,
      perk: Perk(PerkEffect.lucidFrequency, 0.7),
      description: 'Lucid moments come 30% sooner',
      requires: ['luc_fingers'],
    ),
    SkillNode(
      id: 'luc_net',
      name: 'Deep well',
      branch: SkillBranch.lucid,
      tier: 3,
      perk: Perk(PerkEffect.wellRateMult, 1.5),
      description: 'The Moon Well gathers 50% faster',
      requires: ['luc_eyes'],
    ),
    SkillNode(
      id: 'luc_long',
      name: 'Sturdy satchels',
      branch: SkillBranch.lucid,
      tier: 4,
      perk: Perk(PerkEffect.carrierLoadMult, 1.5),
      description: 'Carriers carry 50% more',
      requires: ['luc_net'],
    ),
    SkillNode(
      id: 'luc_restless',
      name: 'Quick hands',
      branch: SkillBranch.lucid,
      tier: 5,
      perk: Perk(PerkEffect.skillCooldownMult, 0.7),
      description: 'Keeper skills recharge 30% faster',
      requires: ['luc_long'],
    ),
    SkillNode(
      id: 'luc_echo',
      name: 'Lucid echo',
      branch: SkillBranch.lucid,
      tier: 6,
      perk: Perk(PerkEffect.lucidMultiplierAdd, 3),
      description: 'Lucid moments give x10 instead of x7',
      requires: ['luc_restless'],
    ),
    SkillNode(
      id: 'luc_jar',
      name: 'Deep jar',
      branch: SkillBranch.lucid,
      tier: 7,
      perk: Perk(PerkEffect.jarCapAdd, 30),
      description: 'The dream jar holds 30 more stars',
      requires: ['luc_echo'],
    ),
    SkillNode(
      id: 'luc_slumber',
      name: 'Sweet slumber',
      branch: SkillBranch.lucid,
      tier: 7,
      perk: Perk(PerkEffect.boostDurationMult, 1.5),
      description: 'Boosts last 50% longer',
      requires: ['luc_echo'],
    ),
    // ------------------------------------------------ helpers and cards
    SkillNode(
      id: 'help_sense',
      name: 'Card sense',
      branch: SkillBranch.helpers,
      tier: 1,
      perk: Perk(PerkEffect.cardDropAdd, 1),
      description: 'An extra helper card from every commission and mission',
    ),
    SkillNode(
      id: 'help_words',
      name: 'Kind words',
      branch: SkillBranch.helpers,
      tier: 2,
      perk: Perk(PerkEffect.cardLevelBonusAdd, 0.05),
      description: 'Each helper card level gives +20% instead of +15%',
      requires: ['help_sense'],
    ),
    SkillNode(
      id: 'help_desk',
      name: 'Extra desk',
      branch: SkillBranch.helpers,
      tier: 3,
      perk: Perk(PerkEffect.commissionSlotAdd, 1),
      description: 'A second commission slot',
      requires: ['help_words'],
    ),
    SkillNode(
      id: 'help_eye',
      name: "Collector's eye",
      branch: SkillBranch.helpers,
      tier: 4,
      perk: Perk(PerkEffect.rareDropMult, 1.5),
      description: 'Rare dreams turn up 50% more often',
      requires: ['help_desk'],
    ),
    SkillNode(
      id: 'help_patron',
      name: 'Patron of dreams',
      branch: SkillBranch.helpers,
      tier: 5,
      perk: Perk(PerkEffect.commissionRewardMult, 1.5),
      description: 'Commission shards and stars +50%',
      requires: ['help_eye'],
    ),
    SkillNode(
      id: 'help_desk2',
      name: 'Third desk',
      branch: SkillBranch.helpers,
      tier: 6,
      perk: Perk(PerkEffect.commissionSlotAdd, 1),
      description: 'A third commission slot',
      requires: ['help_patron'],
    ),
    SkillNode(
      id: 'help_lore',
      name: 'Legend lore',
      branch: SkillBranch.helpers,
      tier: 7,
      perk: Perk(PerkEffect.cardMaxLevelAdd, 5),
      description: 'Helper cards can go 5 levels higher',
      requires: ['help_desk2'],
    ),
    SkillNode(
      id: 'help_kin',
      name: 'Kindred spirits',
      branch: SkillBranch.helpers,
      tier: 7,
      perk: Perk(PerkEffect.companionSlots, 1),
      description: 'A second companion can walk with you',
      requires: ['help_desk2'],
    ),
    // ------------------------------------------------- Dawn and towns
    SkillNode(
      id: 'dawn_song',
      name: 'Shard song',
      branch: SkillBranch.dawn,
      tier: 1,
      perk: Perk(PerkEffect.shardDawnMult, 1.5),
      description: '+50% shards at Dawn',
    ),
    SkillNode(
      id: 'dawn_chorus',
      name: 'Dawn chorus',
      branch: SkillBranch.dawn,
      tier: 2,
      perk: Perk(PerkEffect.moonstoneYieldMult, 1.5),
      description: 'Moonstones counted as if you had earned 50% more',
      requires: ['dawn_song'],
    ),
    SkillNode(
      id: 'dawn_charter',
      name: 'Harbour charter',
      branch: SkillBranch.dawn,
      tier: 3,
      perk: Perk(PerkEffect.townUnlockSooner, 2, param: 1),
      description: 'Harbour City opens 2 Dawns sooner',
      requires: ['dawn_chorus'],
    ),
    SkillNode(
      id: 'dawn_light',
      name: 'Morning light',
      branch: SkillBranch.dawn,
      tier: 4,
      perk: Perk(PerkEffect.startBoostMinutes, 20),
      description: 'Each night starts with a 20-minute boost',
      requires: ['dawn_charter'],
    ),
    SkillNode(
      id: 'dawn_isles',
      name: 'Isle charter',
      branch: SkillBranch.dawn,
      tier: 5,
      perk: Perk(PerkEffect.townUnlockSooner, 4, param: 2),
      description: 'The Floating Isles open 4 Dawns sooner',
      requires: ['dawn_light'],
    ),
    SkillNode(
      id: 'dawn_tide',
      name: 'Tide reader',
      branch: SkillBranch.dawn,
      tier: 6,
      perk: Perk(PerkEffect.highTideMult, 3),
      description: 'High tide bonuses are tripled',
      requires: ['dawn_isles'],
    ),
    SkillNode(
      id: 'dawn_winds',
      name: 'Trade winds',
      branch: SkillBranch.dawn,
      tier: 6,
      perk: Perk(PerkEffect.windBonusAdd, 0.25),
      description: 'Island winds lift neighbours by 50% instead of 25%',
      requires: ['dawn_isles'],
    ),
    SkillNode(
      id: 'dawn_endless',
      name: 'Endless night',
      branch: SkillBranch.dawn,
      tier: 7,
      perk: Perk(PerkEffect.shardDawnMult, 2),
      description: 'Shards at Dawn doubled again',
      requires: ['dawn_tide', 'dawn_winds'],
    ),
  ];

  static final Map<String, SkillNode> byId = {for (final n in nodes) n.id: n};
}
