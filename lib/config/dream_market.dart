/// The Dream Market (1.9): every Wednesday, for the day, a few stalls in
/// the Shop swap dreamlight for things that light can't buy otherwise.
/// Each stall once. No money of its own to learn or to save up.
library;

class MarketStall {
  const MarketStall(
    this.id,
    this.name,
    this.picture,
    this.minutes, [
    this.gift = const {},
  ]);

  final String id;
  final String name;

  /// A sprite of the islands' pack.
  final String picture;

  /// The price, in minutes of the town's income.
  final double minutes;

  /// What it gives, by reward id. Island goods and decorations are worked
  /// out by MarketRules.
  final Map<String, double> gift;
}

abstract final class DreamMarket {
  static const int weekday = DateTime.wednesday;
  static const int fromLevel = 12;

  static const decor = MarketStall('decor', 'Decoration', 'opening_lantern', 4);
  static const pearls = MarketStall('pearls', '6 pearls', 'pearl_1', 8, {
    'pearl0': 4,
    'pearl1': 2,
  });
  static const fruit = MarketStall('fruit', '6 starfruit', 'pollinator', 8, {
    'fruit': 6,
  });
  static const sand = MarketStall('sand', 'Hour sand', 'grain', 8);

  static const all = [
    MarketStall('card', 'Helper card', 'menu_cards', 5, {'cards': 1}),
    decor,
    pearls,
    fruit,
    sand,
    MarketStall('shards', '3 moon shards', 'menu_tree', 12, {'shards': 3}),
    MarketStall('rare', 'Rare card', 'menu_rare', 20, {'rare': 1}),
  ];

  /// The sand stall gives this share of all that was ever dug, or
  /// [leastSand].
  static const double sandShare = 0.03;
  static const double leastSand = 30;
}
