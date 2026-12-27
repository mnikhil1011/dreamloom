/// Town ranks: every few Town Levels the town promotes the player, for
/// good.
library;

import 'moon_tree.dart';

abstract final class TownRanks {
  static const int every = 4;

  /// Income per rank, and more while away at every fifth rank.
  static const double incomePerRank = 0.03;
  static const int awayEvery = 5;
  static const double awayPerStep = 0.05;

  static const List<String> names = [
    'Sleepyhead',
    'Early Riser',
    'Porch Lighter',
    'Owl’s Friend',
    'Dew Collector',
    'Lamplighter',
    'Curtain Opener',
    'Sunbeam Sorter',
    'Bell Ringer',
    'Horizon Keeper',
    'Morning Marshal',
    'Daybreaker',
    'Sunrise Conductor',
    'Golden Hour Guest',
    'Night Warden',
    'First Light',
  ];

  static int rank(int townLevel) => townLevel < 0 ? 0 : townLevel ~/ every;

  /// The rank's name; past the list it counts on ("First Light 2").
  static String name(int rank) => rank < names.length
      ? names[rank]
      : '${names.last} ${rank - names.length + 2}';

  /// The Town Level the next rank needs.
  static int nextAt(int townLevel) => (rank(townLevel) + 1) * every;

  static List<Perk> perks(int rank) => [
    if (rank > 0) Perk(PerkEffect.incomeMult, 1 + incomePerRank * rank),
    if (rank >= awayEvery)
      Perk(PerkEffect.offlineMult, 1 + awayPerStep * (rank ~/ awayEvery)),
  ];

  /// What [rank] adds over the one before.
  static String gift(int rank) => rank % awayEvery == 0
      ? '+${(incomePerRank * 100).round()}% income, and more while away'
      : '+${(incomePerRank * 100).round()}% income';
}
