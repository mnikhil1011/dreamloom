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
  away;

  /// Works by itself: nothing to tap for, nothing to wait for.
  bool get steady => this == music || this == away;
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

  /// What a wish pays, in seconds of the town's income.
  final int pays;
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
    cost: 102000,
    growth: 6,
    line: 'Its music helps the whole town, always.',
    kind: VenueKind.music,
    icon: 'street_lullaby',
  );

  static const clock = VenueDef(
    id: 'clock',
    name: 'Moon Clock Tower',
    cost: 3e7,
    growth: 6,
    line: 'It wakes the helpers on time. More light while you are away!',
    kind: VenueKind.away,
    icon: 'street_clock',
  );

  /// In the order they open.
  static const all = [theater, fountain, bakery, bandstand, clock];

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
