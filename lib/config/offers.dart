import 'balance.dart';
import 'tuning.dart';

/// Rules of the optional rewarded offers (1.6 launch, the earning plan).
/// Every one is a button or a small strip the player can ignore; only
/// Welcome back opens by itself.
abstract final class Offers {
  /// Times a day each offer can be taken. Those tied to an island or a
  /// minigame count for each one by itself.
  static const Map<AdPlacement, int> perDay = {
    AdPlacement.dailyChest: 1,
    AdPlacement.minigamePlay: 1,
    AdPlacement.islandSpeed: 3,
    AdPlacement.islandHarvest: 1,
    AdPlacement.dreamVisitor: 10,
    AdPlacement.rush: 6,
    AdPlacement.nightShower: 2,
    AdPlacement.wheelSpin: 1,
    AdPlacement.festivalHaste: 3,
    AdPlacement.lightGift: 4,
    AdPlacement.cardGift: 2,
    AdPlacement.fillGap: 3,
    AdPlacement.passPoints: 3,
  };

  /// What the player can ask for whenever they like (1.9.1).
  static const Map<AdPlacement, Map<String, double>> gifts = {
    AdPlacement.lightGift: {'minutes': 15},
    AdPlacement.cardGift: {'cards': 2},
  };

  /// The dreamlight gift of a town that just began.
  static const double leastGiftMinutes = 3;

  /// Ads the player asks for by a button of their own: there from the end
  /// of the tutorial. Those that come by themselves wait [quietSeconds].
  static const Set<AdPlacement> asked = {
    AdPlacement.lightGift,
    AdPlacement.cardGift,
    AdPlacement.rush,
    AdPlacement.minigamePlay,
    AdPlacement.fillGap,
    AdPlacement.passPoints,
  };

  /// An ad pays what a price is short of, up to this many minutes of income.
  static const double fillMinutes = 10;

  /// Points of the Night Pass for one ad.
  static const int passPoints = 5;

  /// More plays of a minigame for gems, after the one by ad: the price of
  /// each one of the day.
  static const List<int> playGems = [10, 20];

  /// So often a day an offer is paid though no ad could be shown.
  static const int onUsPerDay = 3;

  /// Ads in one sitting; after that the game stops offering them until the
  /// player has been away for [sessionGap]. A day has [dailyCeiling].
  static const int perSession = 12;
  static const Duration sessionGap = Duration(minutes: 30);

  /// The rush button glows when the next buy is this far off, in seconds.
  static const double rushGlowFrom = 60;
  static const double rushGlowTo = 300;

  /// All ads of a day together; past it the offers hide until tomorrow.
  static int get dailyCeiling => Tuning.offersADay.value.round();

  /// None comes by itself in a new player's first minutes.
  static double get quietSeconds => Tuning.offersAfter.value * 60;

  /// A present before the first offer: this many hours of 2x, handed over
  /// at the first press of the 2x button.
  static const double giftHours = 1;
  static const String giftHint = 'gift-2x';

  /// How much one speed-up takes off an island's timers.
  static const int speedMinutes = 30;

  /// Minutes of play between two visitors, and how long one stays.
  static const double visitorMinMinutes = 8;
  static const double visitorMaxMinutes = 10;

  /// The same in the first hour.
  static const double visitorEarlyMin = 3;
  static const double visitorEarlyMax = 5;
  static const double visitorEarlySeconds = 3600;
  static const int visitorSeconds = 60;

  /// What visitors carry, in turn. "minutes" are minutes of income,
  /// "double" minutes of 2x.
  static const List<Map<String, double>> visitorGifts = [
    {'minutes': 30},
    {'double': 30},
    {'shards': 3},
    {'minutes': 30},
    {'cards': 1},
  ];

  /// How long the other strips wait to be taken, in seconds.
  static const Map<AdPlacement, int> openSeconds = {
    AdPlacement.nightmare: 20,
    AdPlacement.dailyChest: 120,
    AdPlacement.islandHarvest: 45,
    AdPlacement.dreamVisitor: visitorSeconds,
  };

  /// Minutes of play in which the main event pays double, for one ad.
  static const int festivalMinutes = 30;

  /// Smallest harvest worth offering twice: pearls, stars, minutes of a
  /// caravan's work don't matter below it.
  static const int harvestMin = 3;
}
