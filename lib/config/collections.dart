/// Rare dreams: 54 collectables in 9 themed sets. Loom cycles fill a hidden
/// "dream luck" meter; when it passes a seeded threshold a rare dream drops.
/// A completed set gives a permanent [Perk].
library;

import 'moon_tree.dart';

class RareDream {
  const RareDream(this.id, this.name);

  final String id;
  final String name;
}

class DreamSet {
  const DreamSet({
    required this.id,
    required this.name,
    required this.dreams,
    required this.bonus,
    required this.bonusText,
    this.late = false,
  });

  final String id;
  final String name;
  final List<RareDream> dreams;
  final Perk bonus;
  final String bonusText;

  /// Its dreams come only after every other set is complete.
  final bool late;
}

abstract final class Collections {
  /// Loom-seconds of running time before the first drop, on average
  /// (so the first find comes in the first session).
  static const double meterFirst = 900;

  /// Before the k-th drop (k from 1): [meterBase] x (1 + (k - 1) x
  /// [meterGrowth]). Each threshold is drawn from 0.5x to 1.5x of that.
  static const double meterBase = 40000;
  static const double meterGrowth = 0.04;

  /// Chance that a drop is picked from the dreams not found yet (else any
  /// of them, so duplicates happen).
  static const double unfoundBias = 0.6;

  /// Offline time fills the meter at this fraction of the online rate.
  static const double offlineMeterFactor = 0.1;

  /// A duplicate find turns into this many shards.
  static const int duplicateShards = 1;

  static const List<DreamSet> sets = [
    DreamSet(
      id: 'cosy',
      name: 'Cosy Corners',
      dreams: [
        RareDream('cosy_fort', 'Blanket-fort kingdom'),
        RareDream('cosy_rain', 'Rain on a tin roof'),
        RareDream('cosy_cocoa', 'The cocoa that never cools'),
        RareDream('cosy_sock', 'The sock that came back'),
        RareDream('cosy_bread', 'Warm-bread morning'),
        RareDream('cosy_cat', 'Cat in a sunbeam'),
      ],
      bonus: Perk(PerkEffect.incomeMult, 1.25),
      bonusText: '+25% income everywhere',
    ),
    DreamSet(
      id: 'creatures',
      name: 'Kind Creatures',
      dreams: [
        RareDream('crit_dragon', 'A very polite dragon'),
        RareDream('crit_snail', 'The snail express'),
        RareDream('crit_owl', 'Owl librarian'),
        RareDream('crit_hedgehog', 'Dancing hedgehog'),
        RareDream('crit_whale', 'Whale lullaby'),
        RareDream('crit_penguin', 'Penguin postman'),
      ],
      bonus: Perk(PerkEffect.cardLevelBonusAdd, 0.03),
      bonusText: 'Helper card levels give +3% more',
    ),
    DreamSet(
      id: 'sky',
      name: 'Sky Wanders',
      dreams: [
        RareDream('sky_plane', 'Paper-plane pilot'),
        RareDream('sky_balloon', 'Breakfast in a balloon'),
        RareDream('sky_trampoline', 'Cloud trampoline'),
        RareDream('sky_kite', 'A kite with opinions'),
        RareDream('sky_stairs', 'Stairs to the moon'),
        RareDream('sky_upward', 'Falling upward'),
      ],
      bonus: Perk(PerkEffect.lucidFrequency, 0.85),
      bonusText: 'Lucid moments come 15% sooner',
    ),
    DreamSet(
      id: 'sea',
      name: 'Deep Blue',
      dreams: [
        RareDream('sea_tea', "The lighthouse keeper's tea"),
        RareDream('sea_jelly', 'Jellyfish lanterns'),
        RareDream('sea_bottle', 'A letter in a bottle'),
        RareDream('sea_library', 'The sunken library'),
        RareDream('sea_octopus', 'Octopus orchestra'),
        RareDream('sea_marbles', 'A tide of marbles'),
      ],
      bonus: Perk(PerkEffect.offlineMult, 1.1),
      bonusText: 'Helpers earn more while you are away',
    ),
    DreamSet(
      id: 'small',
      name: 'Small Wonders',
      dreams: [
        RareDream('small_fiver', 'Finding a fiver in your coat'),
        RareDream('small_pancake', 'The perfect pancake flip'),
        RareDream('small_lights', 'Green lights all the way'),
        RareDream('small_snow', 'Snow day'),
        RareDream('small_change', 'Exact change'),
        RareDream('small_biscuit', 'The last biscuit, saved for you'),
      ],
      bonus: Perk(PerkEffect.levelShardMult, 1.2),
      bonusText: '+20% shards from Town Levels',
    ),
    DreamSet(
      id: 'grand',
      name: 'Grand Adventures',
      dreams: [
        RareDream('grand_pirate', 'Pirate grandma'),
        RareDream('grand_train', 'A train through the stars'),
        RareDream('grand_castle', 'Castle made of pillows'),
        RareDream('grand_hero', 'Tea with your hero'),
        RareDream('grand_school', 'Flying school'),
        RareDream('grand_party', "A dragon's birthday party"),
      ],
      bonus: Perk(PerkEffect.moonstoneBonusAdd, 0.005),
      bonusText: 'Each moonstone gives +0.5% more',
    ),
    // One per town (1.5). Their dreams come once the six sets above are
    // all complete.
    DreamSet(
      id: 'town_village',
      name: 'Village Lullabies',
      late: true,
      dreams: [
        RareDream('vill_gate', 'The gate that says goodnight'),
        RareDream('vill_well', 'A wish the well kept'),
        RareDream('vill_goose', 'The goose who runs the council'),
        RareDream('vill_quilt', 'A quilt the size of a field'),
        RareDream('vill_bell', 'The bell that only whispers'),
        RareDream('vill_jam', 'Jam sandwiches by moonlight'),
      ],
      bonus: Perk(PerkEffect.townIncomeMult, 1.5, param: 0),
      bonusText: '+50% income in the Village',
    ),
    DreamSet(
      id: 'town_harbour',
      name: 'Harbour Tales',
      late: true,
      dreams: [
        RareDream('harb_knot', 'The knot that ties itself'),
        RareDream('harb_gull', 'A gull who gives your chips back'),
        RareDream('harb_fog', 'Fog you can fold'),
        RareDream('harb_ferry', 'The last ferry waits for you'),
        RareDream('harb_crab', 'Crab with a tiny umbrella'),
        RareDream('harb_map', 'A map that draws the sea'),
      ],
      bonus: Perk(PerkEffect.townIncomeMult, 1.5, param: 1),
      bonusText: '+50% income in Harbour City',
    ),
    DreamSet(
      id: 'town_isles',
      name: 'Isle Whispers',
      late: true,
      dreams: [
        RareDream('isle_bridge', 'A bridge made of humming'),
        RareDream('isle_goat', 'The goat above the clouds'),
        RareDream('isle_echo', 'An echo with good advice'),
        RareDream('isle_rain', 'Rain that falls up'),
        RareDream('isle_garden', 'The garden that drifts to breakfast'),
        RareDream('isle_star', 'A star on a string'),
      ],
      bonus: Perk(PerkEffect.townIncomeMult, 1.5, param: 2),
      bonusText: '+50% income in the Sky Isles',
    ),
  ];

  /// Dreams of the first six sets, and of the late ones.
  static final List<RareDream> earlyDreams = [
    for (final set in sets)
      if (!set.late) ...set.dreams,
  ];

  static final List<RareDream> allDreams = [
    for (final set in sets) ...set.dreams,
  ];
}
