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

  /// Wishes made or trays shared at place [GoalDef.id], ever.
  treat,

  /// An unlock (Unlocks.schedule) reached.
  unlock,

  /// The Loomworks' Polisher at a level.
  machine,

  /// Lanterns lit, ever.
  lantern,

  /// Dream drops caught.
  drops,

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
      7,
      title: 'The town wakes',
      line: 'Word spreads: dreams are back! Puppeteers want a stage.',
      picture: 'venues/theater_1_show0',
      venue: 'theater',
    ),
    ChapterDef(
      5,
      title: 'Curtain up',
      line: 'The whole square claps along. A sleepy frog wants to hear a wish.',
      picture: 'venues/fountain_1_on',
      venue: 'fountain',
    ),
    ChapterDef(
      7,
      title: 'Wheels in the dark',
      line: 'The old Loomworks hums again. Smell that? Baker Bun is back!',
      picture: 'venues/bakery_1_on',
      venue: 'bakery',
    ),
    ChapterDef(
      10,
      title: 'Gears and ribbons',
      line: 'Every dream gets a polish and a bow. Now a firefly band wants to play!',
      picture: 'venues/bandstand_1_on',
      venue: 'bandstand',
    ),
    ChapterDef(
      6,
      title: 'The sleepwalkers',
      line: 'They walk in their slippers, smiling, all the way to the square.',
      picture: 'folk/villager_mint_idle',
    ),
    ChapterDef(
      4,
      title: 'Lights over the roofs',
      line: 'The old clock tower stirs. Its moon wants to shine again.',
      picture: 'venues/clock_1_on',
      venue: 'clock',
    ),
    ChapterDef(
      5,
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
    GoalDef(GoalKind.drops, 'Catch the little stars', amount: 3),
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
    GoalDef(GoalKind.venue, 'Build the Wish Fountain', id: 'fountain'),
    GoalDef(GoalKind.treat, 'Make a wish', id: 'fountain'),
    GoalDef(GoalKind.loom, 'Build a third loom', index: 2),
    GoalDef(
      GoalKind.station,
      'Grow the well',
      station: StationId.well,
      amount: 10,
      stars: 5,
    ),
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
    GoalDef(GoalKind.venue, 'Build the Pillow Bakery', id: 'bakery', stars: 5),
    GoalDef(GoalKind.treat, 'Share the fresh buns', id: 'bakery'),
    GoalDef(
      GoalKind.station,
      'Make the Post faster',
      station: StationId.post,
      amount: 25,
    ),
    GoalDef(GoalKind.loom, 'Build a fourth loom', index: 3, stars: 5),
    GoalDef(
      GoalKind.venue,
      'Upgrade the Dream Theater',
      id: 'theater',
      amount: 3,
    ),
    GoalDef(GoalKind.keeper, 'Hire the Foreman', station: StationId.works),
    GoalDef(
      GoalKind.station,
      'Make the well even bigger',
      station: StationId.well,
      amount: 25,
    ),
    GoalDef(GoalKind.helper, 'Hire a helper for loom four', index: 3),
    GoalDef(
      GoalKind.venue,
      'Build the Lullaby Bandstand',
      id: 'bandstand',
      stars: 5,
    ),
    GoalDef(
      GoalKind.unlock,
      'Earn light for the Lantern Workshop',
      id: 'lantern',
      stars: 5,
    ),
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
    GoalDef(GoalKind.loom, 'Grow the third loom', index: 2, amount: 25),
    GoalDef(
      GoalKind.unlock,
      'Earn light for Market Square',
      id: 'market',
      stars: 5,
    ),
    GoalDef(GoalKind.loom, 'Build a seventh loom', index: 6),
    GoalDef(
      GoalKind.venue,
      'Build the Moon Clock Tower',
      id: 'clock',
      stars: 5,
    ),
    GoalDef(
      GoalKind.unlock,
      'Earn light for Stargazing Hill',
      id: 'library',
      stars: 5,
    ),
    GoalDef(GoalKind.loom, 'Build the last loom', index: 7),
    GoalDef(
      GoalKind.venue,
      'Raise the Clock Tower',
      id: 'clock',
      amount: 3,
      stars: 5,
    ),
    GoalDef(GoalKind.dawn, 'Greet your first Dawn', stars: 10),
  ];

  /// Past the story a new plot is the next mission, by venue id.
  static const plots = {
    'theater': GoalDef(
      GoalKind.venue,
      'Build the Dream Theater',
      id: 'theater',
    ),
    'fountain': GoalDef(
      GoalKind.venue,
      'Build the Wish Fountain',
      id: 'fountain',
    ),
    'bakery': GoalDef(GoalKind.venue, 'Build the Pillow Bakery', id: 'bakery'),
    'bandstand': GoalDef(
      GoalKind.venue,
      'Build the Lullaby Bandstand',
      id: 'bandstand',
    ),
    'clock': GoalDef(GoalKind.venue, 'Build the Moon Clock Tower', id: 'clock'),
  };

  /// After the chain: these, one after the other, for ever. Counted from
  /// when each begins.
  static const endless = <GoalDef>[
    GoalDef(GoalKind.shows, 'Put on shows', amount: 3, stars: 1),
    GoalDef(GoalKind.cheer, 'Cheer on your workers', amount: 25, stars: 1),
    GoalDef(GoalKind.drops, 'Catch the little stars', amount: 20, stars: 1),
    GoalDef(
      GoalKind.station,
      'Buy any building upgrades',
      amount: 10,
      stars: 1,
    ),
  ];

  /// A mission pays this many seconds of the town's income, or more.
  /// The share of the next mission's price a story reward pays at least:
  /// plenty while the town is small, a nudge from the fifth chapter on.
  static double headStart(int i) => chapterOf(i) < 4 ? 0.4 : 0.1;

  static const double paySeconds = 30;

  /// The least it pays, growing along the chain.
  static double least(int i) => 25.0 + 15.0 * i * (i < 16 ? 1 : i / 8);
}
