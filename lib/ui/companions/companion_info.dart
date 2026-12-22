import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/companions.dart';
import '../../config/moon_tree.dart';

/// Each family's colour: mint pets, lavender ghosts, golden guardians.
Color familyColor(CompanionFamily f) => switch (f) {
  CompanionFamily.pet => const Color(0xFF8FF0D0),
  CompanionFamily.ghost => const Color(0xFFB9A8FF),
  CompanionFamily.guardian => Palette.moonGold,
};

String familyName(CompanionFamily f) => switch (f) {
  CompanionFamily.pet => 'Dream pet',
  CompanionFamily.ghost => 'Friendly ghost',
  CompanionFamily.guardian => 'Guardian',
};

IconData familyIcon(CompanionFamily f) => switch (f) {
  CompanionFamily.pet => Icons.pets_rounded,
  CompanionFamily.ghost => Icons.nights_stay_rounded,
  CompanionFamily.guardian => Icons.auto_awesome_rounded,
};

/// A funny line about each companion.
const Map<String, String> companionFlavour = {
  'puddlemoth': 'Splashes about in moonlight puddles and calls it work.',
  'snorebat': 'Snores so loudly that the dreams deliver themselves.',
  'glimmerling': 'A fallen star who insists it meant to land here.',
  'boo_hum': 'Hums lullabies at nightmares until they giggle.',
  'sheetling': 'Used to be a bedsheet. Still a little crumpled about it.',
  'lantern_shade': 'Scared of the dark, so it brought its own lamp.',
  'halo_drift': 'Floats about humming "it will all be fine". It usually is.',
  'starwing': 'Grants wishes, but only small ones, like warm socks.',
  'dawnfeather': 'Wakes the sun every morning with a very polite cough.',
};

/// What a perk does at its value, in a few words ("+5% moonlight").
String perkText(PerkEffect effect, double value) {
  final pct = ((value - 1) * 100).round();
  return switch (effect) {
    PerkEffect.wellRateMult => '+$pct% moonlight at the Moon Well',
    PerkEffect.carrierLoadAdd =>
      '+${value.round()} dream${value.round() == 1 ? '' : 's'} per delivery',
    PerkEffect.rareDropMult => '+$pct% rare-dream luck',
    PerkEffect.bottleYieldMult => '+$pct% from Bottle the Nightmare',
    PerkEffect.runRewardMult => '+$pct% from Nightmare Run',
    PerkEffect.wardSecondsMult => '+$pct% ward time on the Edge',
    PerkEffect.incomeMult => '+$pct% dreams',
    PerkEffect.essenceMult => '+$pct% nightmare essence',
    PerkEffect.skillCooldownMult => 'Keeper skills recharge ${-pct}% faster',
    PerkEffect.shardDawnMult => '+$pct% shards at Dawn',
    _ => '',
  };
}

/// Every perk of companion [id] at [level], as short lines.
List<String> companionEffects(String id, int level) => [
  for (final p in Companions.perksAt(id, level)) perkText(p.effect, p.value),
];
