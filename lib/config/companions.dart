import 'moon_tree.dart';

/// Dream pets boost dreams, friendly ghosts nightmare work, guardians
/// both (and are rarer).
enum CompanionFamily { pet, ghost, guardian }

/// A companion. Its perks grow with its level (1 to [Companions.maxLevel]):
/// a multiplier perk is 1 + step x level, an additive one step x level.
class CompanionDef {
  const CompanionDef({
    required this.id,
    required this.name,
    required this.family,
    required this.description,
    required this.perks,
  });

  final String id;
  final String name;
  final CompanionFamily family;
  final String description;

  /// (effect, step per level).
  final List<(PerkEffect, double)> perks;
}

abstract final class Companions {
  static const int maxLevel = 5;

  /// A tamed nightmare sleeps this long in the Nook (or until Dawn).
  static const double hatchHours = 8;

  /// Tamed nightmares waiting in the Nook at most.
  static const int nookSize = 3;

  /// Chances of each family when a tamed nightmare wakes.
  static const Map<CompanionFamily, double> odds = {
    CompanionFamily.pet: 0.45,
    CompanionFamily.ghost: 0.45,
    CompanionFamily.guardian: 0.10,
  };

  /// A repeat copy is this much feed (levels) for the one already owned;
  /// at max level it becomes [duplicateEssence] nightmare essence.
  static const int duplicateLevels = 1;
  static const int duplicateEssence = 10;

  /// Feeding a pet one level costs this many seconds of income per level
  /// it has; a ghost this much essence per level; a guardian both.
  static const double petFeedSeconds = 600;
  static const int ghostFeedEssence = 6;

  /// Active slots without the Moon Tree's second one.
  static const int baseSlots = 1;

  static const List<CompanionDef> all = [
    CompanionDef(
      id: 'puddlemoth',
      name: 'Puddlemoth',
      family: CompanionFamily.pet,
      description: 'More moonlight at the Moon Well',
      perks: [(PerkEffect.wellRateMult, 0.05)],
    ),
    CompanionDef(
      id: 'snorebat',
      name: 'Snorebat',
      family: CompanionFamily.pet,
      description: 'Every carrier takes one more dream per delivery',
      perks: [(PerkEffect.carrierLoadAdd, 1)],
    ),
    CompanionDef(
      id: 'glimmerling',
      name: 'Glimmerling',
      family: CompanionFamily.pet,
      description: 'Rare dreams turn up more often',
      perks: [(PerkEffect.rareDropMult, 0.05)],
    ),
    CompanionDef(
      id: 'boo_hum',
      name: 'Boo-Hum',
      family: CompanionFamily.ghost,
      description: 'More from Bottle the Nightmare',
      perks: [(PerkEffect.bottleYieldMult, 0.2)],
    ),
    CompanionDef(
      id: 'sheetling',
      name: 'Sheetling',
      family: CompanionFamily.ghost,
      description: 'More sparks in Nightmare Run',
      perks: [(PerkEffect.runRewardMult, 0.1)],
    ),
    CompanionDef(
      id: 'lantern_shade',
      name: 'Lantern Shade',
      family: CompanionFamily.ghost,
      description: 'Wards on the Edge hold the mist off longer',
      perks: [(PerkEffect.wardSecondsMult, 0.2)],
    ),
    CompanionDef(
      id: 'halo_drift',
      name: 'Halo Drift',
      family: CompanionFamily.guardian,
      description: 'More dreams and more nightmare essence',
      perks: [(PerkEffect.incomeMult, 0.03), (PerkEffect.essenceMult, 0.1)],
    ),
    CompanionDef(
      id: 'starwing',
      name: 'Starwing',
      family: CompanionFamily.guardian,
      description: 'Helper skills recharge faster',
      perks: [(PerkEffect.skillCooldownMult, -0.05)],
    ),
    CompanionDef(
      id: 'dawnfeather',
      name: 'Dawnfeather',
      family: CompanionFamily.guardian,
      description: 'More dream shards at Dawn',
      perks: [(PerkEffect.shardDawnMult, 0.05)],
    ),
  ];

  static final Map<String, CompanionDef> byId = {for (final c in all) c.id: c};

  /// The perks of [id] at [level].
  static List<Perk> perksAt(String id, int level) {
    final c = byId[id];
    if (c == null || level <= 0) return const [];
    final l = level.clamp(1, maxLevel);
    return [
      for (final (effect, step) in c.perks)
        Perk(
          effect,
          effect == PerkEffect.carrierLoadAdd ? step * l : 1 + step * l,
        ),
    ];
  }
}
