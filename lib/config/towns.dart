/// The three towns. Harbour City and the Floating Isles are the same town
/// under another sky: the same buildings and levels, their own dreams and
/// helpers, and a twist. The player goes there and back through the Moon
/// Gate as often as they like.
library;

import 'balance.dart';

/// What makes a town play differently.
enum TownTwist {
  /// Village: home, steady and warm ([Towns.hearthIncome]).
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
    required this.level,
    required this.twist,
    required this.blurb,
  });

  final String id;
  final String name;

  /// Always eight looms; loom index semantics are per town.
  final List<LoomDef> looms;

  /// The Town Level that opens the way there (through the Moon Gate).
  final int level;
  final TownTwist twist;
  final String blurb;
}

/// Names, colours, emblems and helpers of a later town's looms. Numbers
/// are the Village loom's at the same index.
class _LoomSkin {
  const _LoomSkin(this.id, this.name, this.color, this.helper);

  final String id;
  final String name;
  final int color;
  final String helper;
}

List<LoomDef> _dressed(String town, List<_LoomSkin> skins) => [
  for (var i = 0; i < skins.length; i++)
    LoomDef(
      id: '${town}_${skins[i].id}',
      name: skins[i].name,
      baseCost: Balance.looms[i].baseCost,
      output: Balance.looms[i].output,
      cycleSeconds: Balance.looms[i].cycleSeconds,
      growth: Balance.looms[i].growth,
      color: skins[i].color,
      icon: 'loom_${town}_${skins[i].id}',
      helperName: skins[i].helper,
      helperFactor: Balance.looms[i].helperFactor,
      townLevel: Balance.looms[i].townLevel,
    ),
];

abstract final class Towns {
  static const int village = 0;
  static const int harbour = 1;
  static const int isles = 2;

  static const int harbourLevel = 22;
  static const int islesLevel = 32;

  /// The Village's own twist: everything there makes this much more, and
  /// Town Levels bring more shards. All three towns pay about the same.
  static const double hearthIncome = 1.1;

  // Tides: income x (mid + amp * sin(2 pi t / period)).
  static const double tidePeriodSeconds = 600;
  static const double tideMin = 0.7;
  static const double tideMax = 1.5;

  /// High tide: the bonus can be collected while the tide is at least this.
  static const double highTideThreshold = 1.35;

  /// The high tide bonus pays this many seconds of income.
  static const double highTideRewardSeconds = 45;

  // Winds: each helper adds this to each neighbouring loom's multiplier.
  static const double windNeighbourBonus = 0.06;

  static final List<TownDef> all = [
    const TownDef(
      id: 'village',
      name: 'Dreamloom Village',
      looms: Balance.looms,
      level: 1,
      twist: TownTwist.hearth,
      blurb: 'Home. Everything here makes a little more light.',
    ),
    TownDef(
      id: 'harbour',
      name: 'Harbour City',
      looms: _dressed('harbour', const [
        _LoomSkin('gull', 'Gull-flight dreams', 0xFF9FD8FF, 'Skip'),
        _LoomSkin('chowder', 'Warm-chowder dreams', 0xFFFFD1A8, 'Mags'),
        _LoomSkin('lighthouse', 'Lighthouse dreams', 0xFFFFF09A, 'Beacon'),
        _LoomSkin('mermaid', 'Mermaid dreams', 0xFF8FF0D0, 'Coral'),
        _LoomSkin('treasure', 'Treasure-map dreams', 0xFFE8C07A, 'Patch'),
        _LoomSkin('ferry', 'Night-ferry dreams', 0xFFB0B8FF, 'Wren'),
        _LoomSkin('storm', 'Teacup-storm dreams', 0xFFC6A8FF, 'Squall'),
        _LoomSkin('port', 'Faraway-port dreams', 0xFFFFB0C8, 'Atlas'),
      ]),
      level: harbourLevel,
      twist: TownTwist.tides,
      blurb: 'Income rides the tide. Catch the high tide for a bonus.',
    ),
    TownDef(
      id: 'isles',
      name: 'Floating Isles',
      looms: _dressed('isles', const [
        _LoomSkin('cloud', 'Cloud-hopping dreams', 0xFFE6F4FF, 'Puff'),
        _LoomSkin('kite', 'Kite dreams', 0xFFFFB3A8, 'Tails'),
        _LoomSkin('whale', 'Sky-whale dreams', 0xFF8EC5FF, 'Bluey'),
        _LoomSkin('garden', 'Upside-down garden dreams', 0xFFB8F0A0, 'Fern'),
        _LoomSkin('comet', 'Comet-riding dreams', 0xFFFFE08A, 'Zip'),
        _LoomSkin('aurora', 'Aurora dreams', 0xFFA0FFE0, 'Glim'),
        _LoomSkin('giant', 'Gentle-giant dreams', 0xFFD9B8FF, 'Olo'),
        _LoomSkin('picnic', 'Moon-picnic dreams', 0xFFFFF4C8, 'Selene'),
      ]),
      level: islesLevel,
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
