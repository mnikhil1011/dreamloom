/// The way home (1.9): what waits for a player who was away three days or
/// more. A dream kept for them, half an hour in which the town earns twice
/// while they play, and five small missions, one a day, with a choice of
/// three rewards at the end. Everything is free and nothing runs out: a
/// day not played is no day lost.
library;

import 'content.dart';

/// Where "Go" leads.
enum HomeGo { upgrades, missions, board, town }

class HomeStep {
  const HomeStep(this.metric, this.target, this.text, this.go);

  final MissionMetric metric;

  /// For [MissionMetric.earned]: minutes of the town's income.
  final double target;

  /// `{0}` is the target.
  final String text;
  final HomeGo go;
}

abstract final class Homecoming {
  static const Duration awayFor = Duration(days: 3);

  /// Not again so soon, or staying away would pay.
  static const int againAfterDays = 14;

  /// The dream that was kept.
  static const Reward kept = Reward(stars: 5, shards: 5, cards: 2);

  /// Twice the dreamlight for this long, only while the game is open.
  static const double glowSeconds = 1800;
  static const double glowFactor = 2;

  /// How many missions there are.
  static const int length = 5;

  /// One a day, in order. The last pays the choice.
  static const List<HomeStep> steps = [
    HomeStep(MissionMetric.levelsBought, 10, 'Buy {0} levels', HomeGo.upgrades),
    HomeStep(
      MissionMetric.missionsDone,
      1,
      'Finish a daily mission',
      HomeGo.missions,
    ),
    HomeStep(
      MissionMetric.commissionsDone,
      1,
      'Finish a dream request',
      HomeGo.board,
    ),
    HomeStep(
      MissionMetric.upgradesBought,
      5,
      'Upgrade buildings {0} times',
      HomeGo.upgrades,
    ),
    any,
  ];

  /// Always possible, so it stands in for a step that isn't: a town with
  /// nothing left to buy, or with no Request Board yet.
  static const HomeStep any = HomeStep(
    MissionMetric.earned,
    10,
    'Earn {0} dreamlight',
    HomeGo.town,
  );

  /// For the first four.
  static const List<Reward> rewards = [
    Reward(shards: 4),
    Reward(cards: 2),
    Reward(stars: 4),
    Reward(cards: 1, cardRarity: Rarity.rare),
  ];

  /// One of these on the fifth day.
  static const List<Reward> choice = [
    Reward(stars: 15),
    Reward(shards: 25),
    Reward(cards: 1, cardRarity: Rarity.epic),
  ];
}
