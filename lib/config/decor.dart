/// Decorations (1.9): small pretty things, ten for each kind of building.
/// One a day: a new thing for the town every morning, for two months. There
/// is nothing to place: the next one of a kind goes up beside its buildings
/// with one tap.
library;

import 'roster.dart';

class DecorDef {
  const DecorDef(this.name, this.sprite, {this.pack = 'props', this.scale = 1});

  final String name;
  final String sprite;
  final String pack;
  final double scale;

  String get picture => '$pack/$sprite';
}

abstract final class Decor {
  /// In the order they come, the same for every kind of building.
  static const pieces = [
    DecorDef('Lamp post', 'lamp_post_friendly', pack: 'boulevard'),
    DecorDef('Flower box', 'prop_flowerbox', pack: 'showpieces', scale: 1.3),
    DecorDef('Bench', 'prop_bench', pack: 'showpieces', scale: 1.2),
    DecorDef('Blossom tree', 'tree_blossom'),
    DecorDef('Pink banner', 'lamp_post_banner_pink', pack: 'boulevard'),
    DecorDef('Bunting', 'bunting', pack: 'boulevard'),
    DecorDef('Weathervane', 'prop_weathervane', pack: 'showpieces', scale: 1.4),
    DecorDef('Twin lamps', 'lamp_post_double', pack: 'boulevard'),
    DecorDef('Little grove', 'tree_grove'),
    DecorDef('Blue banner', 'lamp_post_banner_blue', pack: 'boulevard'),
  ];

  static const int most = 10;

  /// All together ([most] of every kind) the town makes 30% more.
  static const double share = 0.005;
  static const double townLevels = 0.02;

  /// Its price, in seconds of the town's income.
  static const double priceSeconds = 180;

  /// The Town Level piece [n] of kind [group] opens at.
  static int opensAt(BuildGroup group, int n) => 8 + group.index + 2 * n;
}
