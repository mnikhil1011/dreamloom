/// Places people visit (1.8). Each is built once with dreamlight, then has
/// something to do: put a show on, watch it, take what it earned. A new
/// kind of place is one more entry here, its art and its spot on the map.
library;

class ShowDef {
  const ShowDef({
    required this.name,
    required this.icon,
    required this.seconds,
    required this.pays,
    this.level = 1,
  });

  final String name;

  /// Its picture (a sprite name).
  final String icon;
  final int seconds;

  /// What it earns, in seconds of the town's income.
  final int pays;

  /// The place's level that brings it.
  final int level;
}

/// What there is to do at a place.
enum VenueKind {
  /// Start a show, watch it, take what it earned.
  show,

  /// Something is ready every few minutes: a tap takes it, for light.
  wish,

  /// As [wish], but what is ready makes everyone hurry for a while.
  treat,

  /// Helps the whole town, always, by itself.
  music,

  /// The town earns more while the player is away.
  away,

  /// Taps on helpers earn more.
  tea,

  /// A guest checks in every hour, also while the player is away, and
  /// leaves a gift: up to [Venues.inn]'s eight rooms.
  guests,

  /// As [wish], but it gives a star.
  stars,

  /// As [wish], but it gives a shard.
  shards,

  /// Every rare dream found helps the whole town.
  keepsakes;

  /// Works by itself: nothing to tap for, nothing to wait for.
  bool get steady =>
      this == music || this == away || this == tea || this == keepsakes;

  /// Something to take is ready every so often.
  bool get waits => !steady && this != show;
}

class VenueDef {
  const VenueDef({
    required this.id,
    required this.name,
    required this.cost,
    required this.growth,
    required this.line,
    this.kind = VenueKind.show,
    this.icon = 'show_puppet',
    this.shows = const [],
    this.everySeconds = 0,
    this.pays = 0,
    this.dawns = 0,
  });

  /// Saved: never rename.
  final String id;
  final String name;

  /// To build it; each level after costs [growth] times the one before.
  final double cost;
  final double growth;

  /// What it is for, in a few words.
  final String line;
  final VenueKind kind;

  /// The picture of what it gives (a sprite name).
  final String icon;
  final List<ShowDef> shows;

  /// [VenueKind.wish] and [VenueKind.treat]: how long until the next one.
  final int everySeconds;

  /// What a wish (or one guest) pays, in seconds of the town's income.
  final int pays;

  /// Its plot comes after this many Dawns (0 = with a chapter).
  final int dawns;
}

abstract final class Venues {
  static const theater = VenueDef(
    id: 'theater',
    name: 'Dream Theater',
    cost: 150,
    growth: 2.4,
    line: 'Put on shows. Sleepers pay in dreamlight!',
    shows: [
      ShowDef(name: 'Puppet show', icon: 'show_puppet', seconds: 20, pays: 12),
      ShowDef(
        name: 'Nightmare play',
        icon: 'show_nightmare',
        seconds: 180,
        pays: 60,
        level: 3,
      ),
      ShowDef(
        name: 'Dream opera',
        icon: 'show_opera',
        seconds: 1200,
        pays: 240,
        level: 6,
      ),
    ],
  );

  static const fountain = VenueDef(
    id: 'fountain',
    name: 'Wish Fountain',
    cost: 1200,
    growth: 2.4,
    line: 'A wish comes true every few minutes.',
    kind: VenueKind.wish,
    icon: 'street_wish',
    everySeconds: 300,
    pays: 25,
  );

  static const bakery = VenueDef(
    id: 'bakery',
    name: 'Pillow Bakery',
    cost: 6000,
    growth: 2.4,
    line: 'Fresh buns! Everyone works faster for a while.',
    kind: VenueKind.treat,
    icon: 'street_bun',
    everySeconds: 240,
  );

  static const bandstand = VenueDef(
    id: 'bandstand',
    name: 'Lullaby Bandstand',
    cost: 85000,
    growth: 6,
    line: 'Its music helps the whole town, always.',
    kind: VenueKind.music,
    icon: 'street_lullaby',
  );

  static const clock = VenueDef(
    id: 'clock',
    name: 'Moon Clock Tower',
    cost: 2e7,
    growth: 6,
    line: 'It wakes the helpers on time. More light while you are away!',
    kind: VenueKind.away,
    icon: 'street_clock',
  );

  // The second half of the street: a new place every few Dawns.

  static const teahouse = VenueDef(
    id: 'teahouse',
    name: 'Keepers’ Tea House',
    cost: 1e8,
    growth: 6,
    line: 'A cup of tea, and helpers love your taps even more.',
    kind: VenueKind.tea,
    icon: 'street_tea',
    dawns: 1,
  );

  static const menagerie = VenueDef(
    id: 'menagerie',
    name: 'Nightmare Menagerie',
    cost: 1e9,
    growth: 2.4,
    line: 'Tickle the little nightmares. Their giggles are pure light!',
    kind: VenueKind.wish,
    icon: 'street_giggle',
    everySeconds: 1200,
    pays: 90,
    dawns: 2,
  );

  static const inn = VenueDef(
    id: 'inn',
    name: 'Sleepy Inn',
    cost: 1e10,
    growth: 2.4,
    line: 'Guests stay the night and leave a gift. Also while you are away!',
    kind: VenueKind.guests,
    icon: 'street_gift',
    everySeconds: 3600,
    pays: 40,
    dawns: 4,
  );

  static const pier = VenueDef(
    id: 'pier',
    name: 'Star-fishing Pier',
    cost: 1e11,
    growth: 3,
    line: 'Captain Reel fishes for fallen stars. Reel them in!',
    kind: VenueKind.stars,
    icon: 'goods_star',
    everySeconds: 900,
    dawns: 7,
  );

  static const mender = VenueDef(
    id: 'mender',
    name: 'Dream Mender',
    cost: 1e12,
    growth: 3,
    line: 'Old Thimble stitches torn dreams into shards.',
    kind: VenueKind.shards,
    icon: 'street_shard',
    everySeconds: 2400,
    dawns: 10,
  );

  static const museum = VenueDef(
    id: 'museum',
    name: 'Keepsake Museum',
    cost: 1e13,
    growth: 6,
    line: 'Every rare dream you find helps the whole town.',
    kind: VenueKind.keepsakes,
    icon: 'street_keepsake',
    dawns: 14,
  );

  static const fairground = VenueDef(
    id: 'fairground',
    name: 'Nightmare Fairground',
    cost: 1e14,
    growth: 2.4,
    line: 'Tame nightmares love rides. Start one!',
    shows: [
      ShowDef(name: 'Carousel', icon: 'street_carousel', seconds: 30, pays: 18),
      ShowDef(
        name: 'Big wheel',
        icon: 'street_wheel',
        seconds: 300,
        pays: 90,
        level: 3,
      ),
      ShowDef(
        name: 'Roller coaster',
        icon: 'street_coaster',
        seconds: 1800,
        pays: 300,
        level: 6,
      ),
    ],
    dawns: 18,
  );

  /// In the order they open.
  static const all = [
    theater,
    fountain,
    bakery,
    bandstand,
    clock,
    teahouse,
    menagerie,
    inn,
    pier,
    mender,
    museum,
    fairground,
  ];

  static final Map<String, VenueDef> byId = {for (final v in all) v.id: v};

  /// Each level adds this share to what shows earn.
  static const double levelBonus = 0.05;

  /// While the buns last everything earns this much more, for
  /// [hurrySeconds] and a little longer with every level.
  static const double hurry = 1.25;
  static const int hurrySeconds = 60;
  static const int hurryPerLevel = 5;
  static const int hurryMaxSeconds = 150;

  /// Each level of the bandstand adds this share to all the town makes.
  static const double musicBonus = 0.02;

  /// Each level of the tea house adds this share to what a cheer earns, up
  /// to [teaMax] times.
  static const double teaBonus = 0.1;
  static const double teaMax = 2;

  /// Each level of the museum adds this share to all the town makes, for
  /// every rare dream found.
  static const double keepsakeBonus = 0.0004;

  /// Rooms at the inn: so many guests can wait with their gifts.
  static const int rooms = 8;

  /// The pier and the mender get a little quicker with every level, down
  /// to [quickest] of the first wait.
  static const double quicker = 0.97;
  static const double quickest = 0.5;

  /// Each level of the clock tower adds this share to what the town earns
  /// while the player is away.
  static const double awayBonus = 0.05;

  // ------------------------------------------------------------- cheering

  /// A tap on someone at work: they hurry, for this many seconds of the
  /// town's income, at most once every [cheerGapMs].
  static const double cheerSeconds = 0.2;
  static const int cheerGapMs = 330;

  // ---------------------------------------------------------- dream drops

  /// Small dreams that got away float over the square and wait for a tap,
  /// for as long as it takes: each of the [dropSlots] places has a new one
  /// [dropSeconds] after the last was caught.
  static const int dropSlots = 5;
  static const int dropSeconds = 45;

  /// What one is worth, in seconds of the town's income; a golden one is
  /// every [goldenEvery]th.
  static const double dropPaySeconds = 1.5;
  static const double goldenPaySeconds = 25;
  static const int goldenEvery = 15;
}
