/// The mission chain (1.8): one thing to do at a time, always on screen,
/// with a reward. The order is the town's own, so following it is a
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

  /// The Town Level reached.
  town,

  /// A building of the roster built, by id.
  build,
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
    this.fresh = false,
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

  /// Counted from when the mission comes, not from the first ever.
  final bool fresh;
}

/// A chapter of the first nights: a handful of missions. The last one
/// turns a page of the storybook (one picture, one line).
class ChapterDef {
  const ChapterDef(
    this.goals, {
    required this.title,
    required this.line,
    required this.picture,
  });

  /// How many missions it takes.
  final int goals;
  final String title;
  final String line;

  /// Its page's big picture (a sprite name).
  final String picture;
}

abstract final class Goals {
  static const chapters = <ChapterDef>[
    ChapterDef(
      10,
      title: 'The town wakes',
      line: 'Word spreads: dreams are back! Puppeteers want a stage.',
      picture: 'venues/theater_1_show0',
    ),
    ChapterDef(
      14,
      title: 'Curtain up',
      line: 'The whole square claps along. A sleepy frog wants to hear a wish.',
      picture: 'venues/fountain_1_on',
    ),
    ChapterDef(
      9,
      title: 'Wheels in the dark',
      line: 'The old Loomworks hums again. Smell that? Baker Bun is back!',
      picture: 'venues/bakery_1_on',
    ),
    ChapterDef(
      10,
      title: 'Gears and ribbons',
      line: 'Every dream gets a polish and a bow. Now the lantern makers move in!',
      picture: 'showpieces/moon_gate_0',
    ),
    ChapterDef(
      6,
      title: 'The sleepwalkers',
      line: 'They walk in their slippers, smiling, all the way to the square.',
      picture: 'folk/villager_mint_idle',
    ),
    ChapterDef(
      7,
      title: 'Buns and slippers',
      line: 'Even the moon stops by for a bun. The merchants smell it too.',
      picture: 'venues/bakery_1_on',
    ),
    ChapterDef(
      5,
      title: 'Market day',
      line: 'Dreams in every colour, sold by lantern light. A firefly band wants to play!',
      picture: 'venues/bandstand_1_on',
    ),
    ChapterDef(
      7,
      title: 'The edge of the night',
      line: 'The nightmares are only shy. One of them waves.',
      picture: 'edge/watchtower_2',
    ),
    ChapterDef(
      4,
      title: 'Lights over the roofs',
      line: 'The old clock tower stirs. Its moon wants to shine again.',
      picture: 'venues/clock_1_on',
    ),
    ChapterDef(
      6,
      title: 'Closer to the stars',
      line: 'From the hill you can see every sleeping window glow.',
      picture: 'hill/observatory_open',
    ),
    ChapterDef(
      6,
      title: 'Seven looms humming',
      line: 'Seven looms, one lullaby. The town has never dreamed so well.',
      picture: 'showpieces/loom_workshop_t2',
    ),
    ChapterDef(
      6,
      title: 'Brave little lanterns',
      line: 'Every window has a lantern now. The dark does not mind.',
      picture: 'venues/theater_1_show0',
    ),
    ChapterDef(
      3,
      title: 'The Moon Gate',
      line: 'The gate hums open. Far away, waves answer.',
      picture: 'showpieces/moon_gate_2',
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
    GoalDef(GoalKind.cheer, 'Tap a helper to speed them up', amount: 5),
    GoalDef(GoalKind.loom, 'Upgrade the loom again', amount: 10),
    GoalDef(GoalKind.loom, 'Build a second loom', index: 1),
    GoalDef(GoalKind.keeper, 'Hire the Postmaster', station: StationId.post),
    GoalDef(GoalKind.drops, 'Catch the little stars', amount: 3),
    GoalDef(
      GoalKind.station,
      'Upgrade the well again',
      station: StationId.well,
      amount: 6,
    ),
    GoalDef(GoalKind.helper, 'Hire a helper for the new loom', index: 1),
    GoalDef(GoalKind.loom, 'Grow the second loom', index: 1, amount: 5),
    GoalDef(
      GoalKind.station,
      'Upgrade the Post',
      station: StationId.post,
      amount: 8,
    ),
    GoalDef(
      GoalKind.station,
      'Grow the well',
      station: StationId.well,
      amount: 12,
    ),
    GoalDef(GoalKind.loom, 'Build a third loom', index: 2),
    GoalDef(GoalKind.helper, 'Hire a helper for loom three', index: 2),
    GoalDef(GoalKind.loom, 'Grow the second loom more', index: 1, amount: 10),
    GoalDef(GoalKind.loom, 'Grow the third loom', index: 2, amount: 5),
    GoalDef(
      GoalKind.cheer,
      'Hurry your helpers along',
      amount: 10,
      fresh: true,
    ),
    GoalDef(GoalKind.loom, 'Grow the third loom more', index: 2, amount: 10),
    GoalDef(
      GoalKind.station,
      'Give the well a new look',
      station: StationId.well,
      amount: 25,
    ),
    GoalDef(
      GoalKind.drops,
      'Catch the little stars again',
      amount: 3,
      fresh: true,
    ),
    GoalDef(
      GoalKind.station,
      'Give the Post a new look',
      station: StationId.post,
      amount: 25,
    ),
    GoalDef(GoalKind.venue, 'Build the Dream Theater', id: 'theater'),
    GoalDef(GoalKind.shows, 'Put on a puppet show'),
    GoalDef(GoalKind.loom, 'Give the first loom a new look', amount: 25),
    GoalDef(
      GoalKind.loom,
      'Give the second loom a new look',
      index: 1,
      amount: 25,
    ),
    GoalDef(
      GoalKind.loom,
      'Give the third loom a new look',
      index: 2,
      amount: 25,
    ),
    GoalDef(GoalKind.loom, 'Build a fourth loom', index: 3),
    GoalDef(GoalKind.helper, 'Hire a helper for loom four', index: 3),
    GoalDef(GoalKind.unlock, 'Build the Loomworks', id: 'works'),
    GoalDef(GoalKind.machine, 'Upgrade the Loomworks', amount: 2),
    GoalDef(GoalKind.venue, 'Build the Wish Fountain', id: 'fountain'),
    GoalDef(GoalKind.treat, 'Make a wish', id: 'fountain'),
    GoalDef(GoalKind.venue, 'Build the Pillow Bakery', id: 'bakery'),
    GoalDef(GoalKind.treat, 'Share the fresh buns', id: 'bakery'),
    GoalDef(GoalKind.loom, 'Grow the fourth loom', index: 3, amount: 5),
    GoalDef(GoalKind.keeper, 'Hire the Foreman', station: StationId.works),
    GoalDef(GoalKind.loom, 'Build a fifth loom', index: 4),
    GoalDef(GoalKind.helper, 'Hire a helper for loom five', index: 4),
    GoalDef(GoalKind.unlock, 'Build the Lantern Workshop', id: 'lantern'),
    GoalDef(GoalKind.drops, 'Catch four little stars', amount: 4, fresh: true),
    GoalDef(
      GoalKind.station,
      'Make the well big',
      station: StationId.well,
      amount: 30,
    ),
    GoalDef(GoalKind.town, 'Grow the town to Level 10', amount: 10, stars: 2),
    GoalDef(GoalKind.unlock, 'Build Sleepwalk Boulevard', id: 'boulevard'),
    GoalDef(
      GoalKind.keeper,
      'Hire the Night Usher',
      station: StationId.boulevard,
    ),
    GoalDef(GoalKind.loom, 'Grow the fifth loom', index: 4, amount: 5),
    GoalDef(
      GoalKind.station,
      'Make the Post faster',
      station: StationId.post,
      amount: 35,
    ),
    GoalDef(
      GoalKind.station,
      'Make the well even bigger',
      station: StationId.well,
      amount: 40,
    ),
    GoalDef(GoalKind.cheer, 'Speed up your helpers', amount: 10, fresh: true),
    GoalDef(GoalKind.venue, 'Build the Tea House', id: 'teahouse'),
    GoalDef(GoalKind.venue, 'Make the bakery bigger', id: 'bakery', amount: 2),
    GoalDef(GoalKind.drops, 'Catch five little stars', amount: 5, fresh: true),
    GoalDef(
      GoalKind.loom,
      'Grow the third loom even more',
      index: 2,
      amount: 35,
    ),
    GoalDef(
      GoalKind.venue,
      'Upgrade the Dream Theater',
      id: 'theater',
      amount: 3,
    ),
    GoalDef(GoalKind.loom, 'Make the first loom even bigger', amount: 50),
    GoalDef(
      GoalKind.venue,
      'Make the fountain bigger',
      id: 'fountain',
      amount: 2,
    ),
    GoalDef(GoalKind.unlock, 'Build Market Square', id: 'market'),
    GoalDef(GoalKind.keeper, 'Hire the Stallkeeper', station: StationId.market),
    GoalDef(GoalKind.loom, 'Build a sixth loom', index: 5),
    GoalDef(GoalKind.venue, 'Build the Lullaby Bandstand', id: 'bandstand'),
    GoalDef(GoalKind.helper, 'Hire a helper for loom six', index: 5),
    GoalDef(GoalKind.unlock, 'Build the Nightmare Edge', id: 'edge'),
    GoalDef(GoalKind.keeper, 'Hire the Warden', station: StationId.edge),
    GoalDef(
      GoalKind.loom,
      'Give the fourth loom a new look',
      index: 3,
      amount: 25,
    ),
    GoalDef(GoalKind.town, 'Grow the town to Level 15', amount: 15),
    GoalDef(
      GoalKind.loom,
      'Give the fifth loom a new look',
      index: 4,
      amount: 25,
    ),
    GoalDef(
      GoalKind.venue,
      'Make the bandstand bigger',
      id: 'bandstand',
      amount: 2,
    ),
    GoalDef(GoalKind.cheer, 'Speed everyone up', amount: 20, fresh: true),
    GoalDef(GoalKind.venue, 'Build the Moon Clock Tower', id: 'clock'),
    GoalDef(GoalKind.loom, 'Grow the sixth loom', index: 5, amount: 25),
    GoalDef(
      GoalKind.station,
      'Make the well a wonder',
      station: StationId.well,
      amount: 50,
    ),
    GoalDef(GoalKind.venue, 'Make the theater grand', id: 'theater', amount: 6),
    GoalDef(GoalKind.unlock, 'Build the Dream Library', id: 'library'),
    GoalDef(GoalKind.keeper, 'Hire the Astronomer', station: StationId.library),
    GoalDef(GoalKind.venue, 'Raise the Clock Tower', id: 'clock', amount: 2),
    GoalDef(GoalKind.drops, 'Catch ten little stars', amount: 10, fresh: true),
    GoalDef(
      GoalKind.venue,
      'Make the fountain sparkle',
      id: 'fountain',
      amount: 3,
    ),
    GoalDef(
      GoalKind.loom,
      'Grow the second loom to a tower',
      index: 1,
      amount: 50,
    ),
    GoalDef(GoalKind.loom, 'Build a seventh loom', index: 6),
    GoalDef(GoalKind.helper, 'Hire a helper for loom seven', index: 6),
    GoalDef(GoalKind.loom, 'Grow the seventh loom', index: 6, amount: 10),
    GoalDef(
      GoalKind.loom,
      'Grow the third loom to a tower',
      index: 2,
      amount: 50,
    ),
    GoalDef(
      GoalKind.station,
      'Make the Post zoom',
      station: StationId.post,
      amount: 50,
    ),
    GoalDef(GoalKind.venue, 'Make the bakery grand', id: 'bakery', amount: 3),
    GoalDef(GoalKind.town, 'Grow the town to Level 20', amount: 20, stars: 2),
    GoalDef(GoalKind.venue, 'Build the Nightmare Menagerie', id: 'menagerie'),
    GoalDef(GoalKind.venue, 'Build the Sleepy Inn', id: 'inn'),
    GoalDef(
      GoalKind.loom,
      'Grow the fourth loom to a tower',
      index: 3,
      amount: 50,
    ),
    GoalDef(
      GoalKind.venue,
      'Make the bandstand grand',
      id: 'bandstand',
      amount: 3,
    ),
    GoalDef(GoalKind.loom, 'Grow the seventh loom more', index: 6, amount: 25),
    GoalDef(
      GoalKind.loom,
      'Grow the fifth loom to a tower',
      index: 4,
      amount: 50,
    ),
    GoalDef(GoalKind.town, 'Grow the town to Level 22', amount: 22),
    GoalDef(GoalKind.unlock, 'Build the Moon Gate', id: 'gate', stars: 2),
  ];

  /// After the chain: these, one after the other, for ever. Counted from
  /// when each begins.
  static const endless = <GoalDef>[
    GoalDef(GoalKind.shows, 'Put on shows', amount: 2),
    GoalDef(GoalKind.cheer, 'Speed up your helpers', amount: 25),
    GoalDef(GoalKind.drops, 'Catch the little stars', amount: 20),
    GoalDef(GoalKind.station, 'Buy any building upgrades', amount: 10),
  ];

  /// Small ones that fill a wait of more than [smallAfter] seconds for the
  /// mission itself (2.0), in turn: there is always something to do.
  static const small = <GoalDef>[
    GoalDef(GoalKind.cheer, 'Tap your helpers', amount: 5),
    GoalDef(GoalKind.drops, 'Catch the little stars', amount: 3),
    GoalDef(GoalKind.station, 'Buy any building upgrades', amount: 3),
  ];
  static const double smallAfter = 180;

  /// Play seconds between two of them, and what one pays in seconds of the
  /// town's income.
  static const double smallEvery = 120;
  static const double smallPays = 45;

  /// A mission pays this many seconds of the town's income, or more.
  /// The share of the next mission's price a story reward pays at least:
  /// plenty while the town is small, less from the fifth chapter on.
  static double headStart(int i) => chapterOf(i) < 4 ? 0.4 : 0.25;

  static const double paySeconds = 30;

  /// The least it pays, growing along the chain.
  static double least(int i) => 25.0 + 15.0 * i * (i < 16 ? 1 : i / 8);
}
