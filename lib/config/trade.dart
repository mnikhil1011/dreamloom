/// The trade ring (1.9): each place makes a good that lights up the next
/// one's landmark, round and round, so playing anywhere helps somewhere
/// else and no island is ever finished.
///
///     town --thread--> Sleepsea --pearls--> Stargarden
///       ^                                        |
///       +----hour sand---- Dunes <---starlight---+
library;

import 'islands.dart';

/// Saved by position: only add at the end.
enum TradeGood { thread, pearl, starlight, sand }

class TradeGoodDef {
  const TradeGoodDef({
    required this.name,
    required this.picture,
    required this.from,
    required this.how,
  });

  /// As it reads after a number ("3 calm pearls").
  final String name;

  /// Its islands picture.
  final String picture;

  /// Who makes it: null is the town.
  final IslandId? from;

  /// How to get more, in a few words.
  final String how;
}

/// What a place grows with the good of the place before it.
class LandmarkDef {
  const LandmarkDef({
    required this.place,
    required this.good,
    required this.name,
    required this.line,
    required this.gain,
    required this.town,
  });

  /// Where it stands: null is the town's own, the Great Loom.
  final IslandId? place;
  final TradeGood good;
  final String name;

  /// What it is, in a few words.
  final String line;

  /// What a level adds to its own island, and to the town's dreamlight.
  final double gain;
  final double town;
}

abstract final class Trade {
  static const List<TradeGoodDef> goods = [
    TradeGoodDef(
      name: 'dream thread',
      picture: 'trade_thread',
      from: null,
      how: 'The town spins it, even while you are away.',
    ),
    TradeGoodDef(
      name: 'calm pearls',
      picture: 'trade_pearl',
      from: IslandId.sleepsea,
      how: 'Every dive and every diver brings some up.',
    ),
    TradeGoodDef(
      name: 'starlight',
      picture: 'trade_starlight',
      from: IslandId.stargarden,
      how: 'It drips from the stars you harvest.',
    ),
    TradeGoodDef(
      name: 'hour sand',
      picture: 'trade_sand',
      from: IslandId.dunes,
      how: 'Caravans bring it home with every load.',
    ),
  ];

  static TradeGoodDef goodOf(TradeGood g) => goods[g.index];

  /// In the order of [IslandId], then the town's.
  static const List<LandmarkDef> landmarks = [
    LandmarkDef(
      place: IslandId.sleepsea,
      good: TradeGood.thread,
      name: 'The Drowned Bell',
      line: 'Thread for its rope. Windows light when it rings.',
      gain: 0.04,
      town: 0.01,
    ),
    LandmarkDef(
      place: IslandId.stargarden,
      good: TradeGood.pearl,
      name: 'The Lamp Tree',
      line: 'Every calm pearl becomes a lamp.',
      gain: 0.04,
      town: 0.01,
    ),
    LandmarkDef(
      place: IslandId.dunes,
      good: TradeGood.starlight,
      name: 'The Lantern Road',
      line: 'Starlight for lanterns, so caravans find home.',
      gain: 0.04,
      town: 0.01,
    ),
    LandmarkDef(
      place: null,
      good: TradeGood.sand,
      name: 'The Great Loom',
      line: 'It weaves the night itself. Hour sand mends it.',
      gain: 0,
      town: 0.03,
    ),
  ];

  static LandmarkDef landmarkOf(IslandId? place) =>
      landmarks[place?.index ?? IslandId.values.length];

  static const int maxLevel = 100;

  /// Goods for the level after [level]: the first few come quickly, and it
  /// never stops.
  static int cost(int level) => 3 + level;

  /// Levels at which a landmark changes for all to see.
  static const List<int> looks = [1, 5, 10, 20, 30, 50, 75, 100];

  // --------------------------------------------------- how goods are made

  /// Thread an hour of play, and an hour away (for eight hours at most).
  static const double threadPlay = 12;
  static const double threadAway = 0.5;

  /// What all that was ever done in a place has made of its good. Quick
  /// harvests and short trips come by the thousand later on, so the sum
  /// grows ever slower and no way of playing runs off with it.
  static const double pearlScale = 1.2, pearlPower = 0.8;
  static const double starScale = 2, starPower = 0.5;
  static const double sandScale = 4, sandPower = 0.5;

  /// In hand from the start, so the first landmark lights on arrival.
  static const double firstThread = 5;

  /// The most a game from before the ring is given of each good for all it
  /// had done.
  static const double oldGameGift = 45;
}
