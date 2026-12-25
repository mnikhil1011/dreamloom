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

/// A chapter of the first nights: a handful of missions. The last one
/// turns a page of the storybook (one picture, one line) and opens what
/// comes next.
class ChapterDef {
  const ChapterDef(
    this.goals, {
    required this.title,
    required this.line,
    required this.picture,
    this.venue,
  });

  /// How many missions it takes.
  final int goals;
  final String title;
  final String line;

  /// Its page's big picture (a sprite name).
  final String picture;

  /// The place on Dream Street that opens at its end.
  final String? venue;
}

abstract final class Goals {
  static const chapters = <ChapterDef>[
    ChapterDef(
      6,
      title: 'The town wakes',
      line: 'Word spreads: dreams are back! Puppeteers want a stage.',
      picture: 'venues/theater_1_show0',
      venue: 'theater',
    ),
    ChapterDef(
      5,
      title: 'Curtain up',
      line: 'The whole square claps along. More sleepers find their way here.',
      picture: 'luma/luma_happy',
    ),
    ChapterDef(
      6,
      title: 'Wheels in the dark',
      line: 'The old Loomworks hums again. Every loom spins twice as fine.',
      picture: 'loomworks/loomworks_hall_1',
    ),
    ChapterDef(
      7,
      title: 'Gears and ribbons',
      line: 'Every dream gets a polish and a bow. Now the roofs want lanterns!',
      picture: 'loomworks/machine_polisher_1',
    ),
    ChapterDef(
      6,
      title: 'The sleepwalkers',
      line: 'They walk in their slippers, smiling, all the way to the square.',
      picture: 'folk/villager_mint_idle',
    ),
    ChapterDef(
      7,
      title: 'The first Dawn',
      line: 'The sun comes up, and the town keeps what it loves.',
      picture: 'menu_dawn',
    ),
  ];

  /// The chapter mission [i] is in, counted from 0; [chapters]' length
  /// once the story is told.
  static int chapterOf(int i) {
    var left = i;
    for (final (n, c) in chapters.indexed) {
      if (left < c.goals) return n;
      left -= c.goals;
    }
    return chapters.length;
  }

  /// Where mission [i] stands in its chapter: how many are behind it.
  static int stepOf(int i) {
    var left = i;
    for (final c in chapters) {
      if (left < c.goals) return left;
      left -= c.goals;
    }
    return 0;
  }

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
