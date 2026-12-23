/// The three towns. The Village is today's eight looms
/// ([Balance.looms]); Harbour City and the Floating Isles reuse the loom
/// loop with their own looms, bigger numbers and a twist.
library;

import 'balance.dart';

/// What makes a town play differently.
enum TownTwist {
  /// Village: the Moon Tree grows here, so Dawns in the Village give
  /// [Towns.villageShardBonus] times the shards.
  hearth,

  /// Harbour City: income rises and falls with the tide
  /// ([Towns.tideMin]..[Towns.tideMax] over [Towns.tidePeriodSeconds]); at
  /// high tide a bonus can be collected once per tide.
  tides,

  /// Floating Isles: every hired helper also boosts the looms next to it
  /// by [Towns.windNeighbourBonus].
  winds,
}

class TownDef {
  const TownDef({
    required this.id,
    required this.name,
    required this.looms,
    required this.unlockDawns,
    required this.twist,
    required this.blurb,
    this.unlockDays = 0,
  });

  final String id;
  final String name;

  /// Always eight looms; loom index semantics are per town.
  final List<LoomDef> looms;

  /// Dawns needed before a night may be spent here.
  final int unlockDawns;

  /// Whole days since install also needed. Dawns alone would let a
  /// Dawn-every-few-minutes player race through every town on day one.
  final int unlockDays;
  final TownTwist twist;
  final String blurb;
}

/// Names, colours, emblems and helpers of a later town's looms. Numbers
/// come from the Village loom at the same index, scaled.
class _LoomSkin {
  const _LoomSkin(this.id, this.name, this.color, this.helper);

  final String id;
  final String name;
  final int color;
  final String helper;
}

List<LoomDef> _scaled(String town, List<_LoomSkin> skins, double scale) => [
  for (var i = 0; i < skins.length; i++)
    LoomDef(
      id: '${town}_${skins[i].id}',
      name: skins[i].name,
      baseCost: Balance.looms[i].baseCost * scale,
      output: Balance.looms[i].output * scale,
      cycleSeconds: Balance.looms[i].cycleSeconds,
      growth: Balance.looms[i].growth,
      color: skins[i].color,
      icon: 'loom_${town}_${skins[i].id}',
      helperName: skins[i].helper,
      helperFactor: Balance.looms[i].helperFactor,
    ),
];

abstract final class Towns {
  static const int village = 0;
  static const int harbour = 1;
  static const int isles = 2;

  /// Costs and outputs of Harbour looms are this many times the Village's.
  /// Nights pace the same (cost and output scale together) but earn
  /// more, so Dawns give about sqrt(scale) times the moonstones.
  static const double harbourScale = 8;
  static const double islesScale = 80;

  static const int harbourUnlockDawns = 14;
  static const int harbourUnlockDays = 1;
  static const int islesUnlockDawns = 30;
  static const int islesUnlockDays = 6;

  /// Village Dawns give this many times the shards.
  static const double villageShardBonus = 1.5;

  // Tides: income x (mid + amp * sin(2 pi t / period)).
  static const double tidePeriodSeconds = 600;
  static const double tideMin = 0.6;
  static const double tideMax = 1.8;

  /// High tide: the bonus can be collected while the tide is at least this.
  static const double highTideThreshold = 1.6;

  /// The high tide bonus pays this many seconds of income.
  static const double highTideRewardSeconds = 45;

  // Winds: each helper adds this to each neighbouring loom's multiplier.
  static const double windNeighbourBonus = 0.25;

  static final List<TownDef> all = [
    const TownDef(
      id: 'village',
      name: 'Dreamloom Village',
      looms: Balance.looms,
      unlockDawns: 0,
      twist: TownTwist.hearth,
      blurb: 'Where the Moon Tree grows: Dawns here give 50% more shards.',
    ),
    TownDef(
      id: 'harbour',
      name: 'Harbour City',
      looms: _scaled('harbour', const [
        _LoomSkin('gull', 'Gull-flight dreams', 0xFF9FD8FF, 'Skip'),
        _LoomSkin('chowder', 'Warm-chowder dreams', 0xFFFFD1A8, 'Mags'),
        _LoomSkin('lighthouse', 'Lighthouse dreams', 0xFFFFF09A, 'Beacon'),
        _LoomSkin('mermaid', 'Mermaid dreams', 0xFF8FF0D0, 'Coral'),
        _LoomSkin('treasure', 'Treasure-map dreams', 0xFFE8C07A, 'Patch'),
        _LoomSkin('ferry', 'Night-ferry dreams', 0xFFB0B8FF, 'Wren'),
        _LoomSkin('storm', 'Teacup-storm dreams', 0xFFC6A8FF, 'Squall'),
        _LoomSkin('port', 'Faraway-port dreams', 0xFFFFB0C8, 'Atlas'),
      ], harbourScale),
      unlockDawns: harbourUnlockDawns,
      unlockDays: harbourUnlockDays,
      twist: TownTwist.tides,
      blurb: 'Income rides the tide. Catch the high tide for a bonus.',
    ),
    TownDef(
      id: 'isles',
      name: 'Floating Isles',
      looms: _scaled('isles', const [
        _LoomSkin('cloud', 'Cloud-hopping dreams', 0xFFE6F4FF, 'Puff'),
        _LoomSkin('kite', 'Kite dreams', 0xFFFFB3A8, 'Tails'),
        _LoomSkin('whale', 'Sky-whale dreams', 0xFF8EC5FF, 'Bluey'),
        _LoomSkin('garden', 'Upside-down garden dreams', 0xFFB8F0A0, 'Fern'),
        _LoomSkin('comet', 'Comet-riding dreams', 0xFFFFE08A, 'Zip'),
        _LoomSkin('aurora', 'Aurora dreams', 0xFFA0FFE0, 'Glim'),
        _LoomSkin('giant', 'Gentle-giant dreams', 0xFFD9B8FF, 'Olo'),
        _LoomSkin('picnic', 'Moon-picnic dreams', 0xFFFFF4C8, 'Selene'),
      ], islesScale),
      unlockDawns: islesUnlockDawns,
      unlockDays: islesUnlockDays,
      twist: TownTwist.winds,
      blurb: 'Island winds: every helper lifts the looms beside it.',
    ),
  ];

  /// Every loom in every town, for id lookups (cards).
  static final List<LoomDef> allLooms = [for (final t in all) ...t.looms];

  static final Map<String, LoomDef> loomById = {
    for (final l in allLooms) l.id: l,
  };

  /// Town index of a loom id, or -1.
  static int townOfLoom(String loomId) {
    for (var t = 0; t < all.length; t++) {
      if (all[t].looms.any((l) => l.id == loomId)) return t;
    }
    return -1;
  }
}
