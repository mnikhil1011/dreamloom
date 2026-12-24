/// One small pack for each island (1.6 launch): offered once, for two days
/// after the first arrival, and only in the Shop.
library;

import 'islands.dart';

abstract final class IslandPacks {
  static const int hours = 48;
  static const double boostHours = 4;

  /// The island's own money: this many minutes of what it earns, and at
  /// least [least].
  static const double minutes = 120;

  /// Paid in place of the island's money where it was never visited.
  static const int starsUnseen = 150;

  static const Map<IslandId, double> least = {
    IslandId.sleepsea: 1200,
    IslandId.stargarden: 1800,
    IslandId.dunes: 1500,
  };

  static const Map<IslandId, String> ids = {
    IslandId.sleepsea: 'pack_sleepsea',
    IslandId.stargarden: 'pack_stargarden',
    IslandId.dunes: 'pack_dunes',
  };

  static IslandId? of(String productId) {
    for (final e in ids.entries) {
      if (e.value == productId) return e.key;
    }
    return null;
  }

  static const Map<IslandId, String> names = {
    IslandId.sleepsea: 'Moonsilver boat',
    IslandId.stargarden: 'Sunrise gondola',
    IslandId.dunes: 'Sunset caravan',
  };

  static const Map<IslandId, String> looks = {
    IslandId.sleepsea: 'A moonsilver look for your boat and diving bell',
    IslandId.stargarden: 'A sunrise look for Ondo’s gondola',
    IslandId.dunes: 'A sunset look for your caravans',
  };
}
