import 'balance.dart';
import 'tuning.dart';

/// Rules of the optional rewarded offers (1.6 launch, the earning plan).
/// Every one is a button or a small strip the player can ignore; only
/// Welcome back opens by itself.
abstract final class Offers {
  /// Times a day each offer can be taken. Those tied to an island or a
  /// minigame count for each one by itself. A blessing comes once with
  /// every Dawn, so it has no limit of its own.
  static const Map<AdPlacement, int> perDay = {
    AdPlacement.dawnBlessing: 99,
    AdPlacement.dailyChest: 1,
    AdPlacement.minigamePlay: 1,
    AdPlacement.islandSpeed: 3,
    AdPlacement.islandHarvest: 1,
    AdPlacement.dreamVisitor: 4,
  };

  /// All the new offers together; past it they hide until tomorrow.
  static int get dailyCeiling => Tuning.offersADay.value.round();

  /// None of them in a new player's first half hour of play.
  static double get quietSeconds => Tuning.offersAfter.value * 60;

  /// The Dawn blessing: a share of the Dawn's moonstones, at least one.
  static const double blessingShare = 0.1;

  /// How much one speed-up takes off an island's timers.
  static const int speedMinutes = 30;

  /// Minutes of play between two visitors, and how long one stays.
  static const double visitorMinMinutes = 15;
  static const double visitorMaxMinutes = 25;
  static const int visitorSeconds = 60;

  /// What visitors carry, in turn. "minutes" are minutes of income.
  static const List<Map<String, double>> visitorGifts = [
    {'minutes': 15},
    {'cards': 2},
    {'shards': 2},
  ];

  /// How long the other strips wait to be taken, in seconds.
  static const Map<AdPlacement, int> openSeconds = {
    AdPlacement.nightmare: 20,
    AdPlacement.dawnBlessing: 300,
    AdPlacement.dailyChest: 120,
    AdPlacement.islandHarvest: 45,
    AdPlacement.dreamVisitor: visitorSeconds,
  };

  /// Smallest harvest worth offering twice: pearls, stars, minutes of a
  /// caravan's work don't matter below it.
  static const int harvestMin = 3;
}
