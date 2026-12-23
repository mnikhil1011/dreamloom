/// Dawn ranks (1.5): every ten Dawns the town promotes the player, for
/// good, so late Dawns still lead somewhere.
library;

import 'moon_tree.dart';

abstract final class DawnRanks {
  static const int every = 10;

  /// Income per rank, and offline hours at every fifth rank.
  static const double incomePerRank = 0.03;
  static const int hoursEvery = 5;

  static const List<String> names = [
    'Sleepyhead',
    'Early Riser',
    'Porch Lighter',
    'Rooster’s Friend',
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
    'Dawn Warden',
    'First Light',
  ];

  static int rank(int dawns) => dawns < 0 ? 0 : dawns ~/ every;

  /// The rank's name; past the list it counts on ("First Light 2").
  static String name(int rank) => rank < names.length
      ? names[rank]
      : '${names.last} ${rank - names.length + 2}';

  /// Dawns the next rank needs.
  static int nextAt(int dawns) => (rank(dawns) + 1) * every;

  static List<Perk> perks(int rank) => [
    if (rank > 0) Perk(PerkEffect.incomeMult, 1 + incomePerRank * rank),
    if (rank >= hoursEvery)
      Perk(PerkEffect.offlineCapHours, (rank ~/ hoursEvery).toDouble()),
  ];

  /// What [rank] adds over the one before.
  static String gift(int rank) => rank % hoursEvery == 0
      ? '+${(incomePerRank * 100).round()}% income and +1 hour away'
      : '+${(incomePerRank * 100).round()}% income';
}
