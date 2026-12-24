/// The mission chain (1.8): one thing to do at a time, always on screen,
/// with a reward. The order is the first night's, so following it is a
/// good way to play. The save keeps a position: only add at the end.
library;

import 'stations.dart';

enum GoalKind {
  /// Loom [GoalDef.index] at level [GoalDef.amount] (1 builds it).
  loom,

  /// Station at a level.
  station,

  /// Loom [GoalDef.index]'s helper hired.
  helper,

  /// The station's keeper hired.
  keeper,

  /// Workers cheered on, ever.
  cheer,

  /// Place built to a level.
  venue,

  /// Shows seen to the end, ever.
  shows,

  /// An unlock (Unlocks.schedule) reached.
  unlock,

  /// The Loomworks' Polisher at a level.
  machine,

  /// Lanterns lit, ever.
  lantern,

  /// The first Dawn greeted.
  dawn,
}

class GoalDef {
  const GoalDef(
    this.kind,
    this.text, {
    this.index = 0,
    this.station,
    this.id,
    this.amount = 1,
    this.stars = 0,
  });

  final GoalKind kind;

  /// What to do, in a few words.
  final String text;
  final int index;
  final StationId? station;

  /// The venue or the unlock.
  final String? id;
  final double amount;

  /// Stars on top of the dreamlight.
  final int stars;
}

abstract final class Goals {
  static const chain = <GoalDef>[
    GoalDef(GoalKind.loom, 'Upgrade the loom', amount: 5),
    GoalDef(
      GoalKind.station,
      'Upgrade the well',
      station: StationId.well,
      amount: 3,
    ),
    GoalDef(GoalKind.keeper, 'Hire a Well-keeper', station: StationId.well),
    GoalDef(
      GoalKind.cheer,
      'Tap a worker to cheer them on',
      amount: 5,
      stars: 5,
    ),
    GoalDef(GoalKind.loom, 'Build a second loom', index: 1),
    GoalDef(GoalKind.keeper, 'Hire the Postmaster', station: StationId.post),
    GoalDef(GoalKind.venue, 'Build the Dream Theater', id: 'theater', stars: 5),
    GoalDef(GoalKind.shows, 'Put on a puppet show'),
    GoalDef(GoalKind.helper, 'Hire a helper for the new loom', index: 1),
    GoalDef(GoalKind.loom, 'Grow the first loom', amount: 10),
    GoalDef(
      GoalKind.station,
      'Upgrade the Post',
      station: StationId.post,
      amount: 5,
    ),
    GoalDef(GoalKind.loom, 'Build a third loom', index: 2),
    GoalDef(
      GoalKind.station,
      'Grow the well',
      station: StationId.well,
      amount: 10,
      stars: 5,
    ),
    GoalDef(GoalKind.shows, 'Put on more shows', amount: 4),
    GoalDef(GoalKind.loom, 'Grow the second loom', index: 1, amount: 10),
    GoalDef(GoalKind.helper, 'Hire a helper for loom three', index: 2),
    GoalDef(GoalKind.unlock, 'Earn light to open the Loomworks', id: 'works'),
    GoalDef(GoalKind.machine, 'Upgrade the Polisher', amount: 2),
    GoalDef(
      GoalKind.station,
      'Grow the Post',
      station: StationId.post,
      amount: 10,
    ),
    GoalDef(GoalKind.loom, 'Build a fourth loom', index: 3, stars: 5),
    GoalDef(GoalKind.keeper, 'Hire the Foreman', station: StationId.works),
    GoalDef(GoalKind.helper, 'Hire a helper for loom four', index: 3),
    GoalDef(
      GoalKind.venue,
      'Upgrade the Dream Theater',
      id: 'theater',
      amount: 3,
    ),
    GoalDef(GoalKind.loom, 'Grow the third loom', index: 2, amount: 10),
    GoalDef(
      GoalKind.unlock,
      'Earn light for the Lantern Workshop',
      id: 'lantern',
      stars: 5,
    ),
    GoalDef(GoalKind.lantern, 'Light a lantern'),
    GoalDef(GoalKind.loom, 'Build a fifth loom', index: 4),
    GoalDef(GoalKind.loom, 'Make the first loom even bigger', amount: 25),
    GoalDef(
      GoalKind.unlock,
      'Earn light for Sleepwalk Boulevard',
      id: 'boulevard',
      stars: 5,
    ),
    GoalDef(
      GoalKind.keeper,
      'Hire the Night Usher',
      station: StationId.boulevard,
    ),
    GoalDef(GoalKind.loom, 'Build a sixth loom', index: 5),
    GoalDef(
      GoalKind.station,
      'Make the well even bigger',
      station: StationId.well,
      amount: 25,
    ),
    GoalDef(
      GoalKind.unlock,
      'Earn light for Market Square',
      id: 'market',
      stars: 5,
    ),
    GoalDef(GoalKind.loom, 'Build a seventh loom', index: 6),
    GoalDef(
      GoalKind.unlock,
      'Earn light for Stargazing Hill',
      id: 'library',
      stars: 5,
    ),
    GoalDef(GoalKind.loom, 'Build the last loom', index: 7),
    GoalDef(GoalKind.dawn, 'Greet your first Dawn', stars: 10),
  ];

  /// After the chain: these, one after the other, for ever. Counted from
  /// when each begins.
  static const endless = <GoalDef>[
    GoalDef(GoalKind.shows, 'Put on shows', amount: 3, stars: 1),
    GoalDef(GoalKind.cheer, 'Cheer on your workers', amount: 25, stars: 1),
    GoalDef(
      GoalKind.station,
      'Buy any building upgrades',
      amount: 10,
      stars: 1,
    ),
  ];

  /// A mission pays this many seconds of the town's income, or more.
  static const double paySeconds = 30;

  /// The least it pays, growing along the chain.
  static double least(int i) => 25.0 + 15.0 * i * (i < 16 ? 1 : i / 8);
}
