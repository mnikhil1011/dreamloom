/// Places people visit (1.8). Each is built once with dreamlight, then has
/// something to do: put a show on, watch it, take what it earned. A new
/// kind of place is one more entry here, its art and its spot on the map.
library;

import 'roster.dart' show BuildGroup;

class ShowDef {
  const ShowDef({
    required this.name,
    required this.icon,
    required this.seconds,
    required this.pays,
    this.level = 1,
    this.rare = 0,
  });

  final String name;

  /// Its picture (a sprite name).
  final String icon;
  final int seconds;

  /// What it earns, in seconds of the town's income.
  final int pays;

  /// The place's level that brings it.
  final int level;

  /// How much of the way to the next rare dream it is worth, as a share.
  final double rare;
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
  keepsakes,

  /// Builders are quicker.
  builds;

  /// Works by itself: nothing to tap for, nothing to wait for.
  bool get steady =>
      this == music ||
      this == away ||
      this == tea ||
      this == keepsakes ||
      this == builds;

  /// Something to take is ready every so often.
  bool get waits => !steady && this != show;
}

/// The way of playing a choice suits.
enum PlayWay {
  /// Pays most while the player taps and watches.
  wakeful,

  /// Pays evenly, also while they are away.
  steady,

  /// Less dreamlight, more rare dreams and shards.
  curious,
}

class VenueDef {
  const VenueDef({
    required this.id,
    required this.name,
    required this.level,
    required this.line,
    this.kind = VenueKind.show,
    this.icon = 'show_puppet',
    this.shows = const [],
    this.everySeconds = 0,
    this.pays = 0,
    this.tab = BuildGroup.fun,
    this.share = 0,
    this.perLevel = 0,
    this.perFun = 0,
    this.thanks,
    this.choices = const [],
    this.pick = '',
    this.pickName = '',
    this.way = PlayWay.steady,
  });

  /// Saved: never rename.
  final String id;
  final String name;

  /// The Town Level it opens at.
  final int level;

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

  /// The tab of the Build and Upgrades menus it stands in.
  final BuildGroup tab;

  /// [VenueKind.music]: its share of all the town makes at level 1, what
  /// each further level adds, and what each Fun building owned adds a level.
  final double share;
  final double perLevel;
  final double perFun;

  /// What pops up when something is taken here: "... +{0} dreamlight".
  final String? thanks;

  /// A plot with a choice (1.9): what can stand here, all of the same [id]
  /// and level. What is chosen is saved by its [pick].
  final List<VenueDef> choices;

  /// Saved: never rename.
  final String pick;

  /// The name on its card.
  final String pickName;
  final PlayWay way;
}

abstract final class Venues {
  static const _puppets = [
    ShowDef(name: 'Puppet show', icon: 'show_puppet', seconds: 20, pays: 12),
    ShowDef(
      name: 'Sock story',
      icon: 'show_socks',
      seconds: 90,
      pays: 40,
      level: 3,
    ),
    ShowDef(
      name: 'Puppet parade',
      icon: 'show_parade',
      seconds: 300,
      pays: 100,
      level: 6,
    ),
  ];

  static const theater = VenueDef(
    id: 'theater',
    name: 'Dream Theater',
    level: 4,
    line: 'Put on shows. Sleepers pay in dreamlight!',
    shows: _puppets,
    choices: [
      VenueDef(
        id: 'theater',
        name: 'Dream Theater',
        level: 4,
        line: 'Short shows, one after the other.',
        pick: 'puppet',
        pickName: 'Puppet troupe',
        way: PlayWay.wakeful,
        shows: _puppets,
      ),
      VenueDef(
        id: 'theater',
        name: 'Dream Theater',
        level: 4,
        line: 'Long shows with a big pay at the end.',
        pick: 'opera',
        pickName: 'Opera troupe',
        icon: 'show_opera',
        shows: [
          ShowDef(
            name: 'Little aria',
            icon: 'show_aria',
            seconds: 60,
            pays: 26,
          ),
          ShowDef(
            name: 'Dream opera',
            icon: 'show_opera',
            seconds: 1200,
            pays: 260,
            level: 3,
          ),
          ShowDef(
            name: 'Moon gala',
            icon: 'show_gala',
            seconds: 3600,
            pays: 540,
            level: 6,
          ),
        ],
      ),
      VenueDef(
        id: 'theater',
        name: 'Dream Theater',
        level: 4,
        line: 'Shows that bring rare dreams sooner.',
        pick: 'shadow',
        pickName: 'Shadow troupe',
        way: PlayWay.curious,
        icon: 'show_nightmare',
        shows: [
          ShowDef(
            name: 'Shadow cat',
            icon: 'show_cat',
            seconds: 60,
            pays: 20,
            rare: 0.02,
          ),
          ShowDef(
            name: 'Nightmare play',
            icon: 'show_nightmare',
            seconds: 300,
            pays: 60,
            level: 3,
            rare: 0.06,
          ),
          ShowDef(
            name: 'Dance of shadows',
            icon: 'show_shadows',
            seconds: 1200,
            pays: 150,
            level: 6,
            rare: 0.15,
          ),
        ],
      ),
    ],
  );

  static const well2 = VenueDef(
    id: 'well2',
    name: 'Second Well',
    level: 5,
    line: 'Another well. You pick which!',
    tab: BuildGroup.gather,
    kind: VenueKind.wish,
    choices: [
      VenueDef(
        id: 'well2',
        name: 'Sky Well',
        level: 5,
        line: 'Bursts of starlight to tap, every two minutes.',
        tab: BuildGroup.gather,
        pick: 'sky',
        pickName: 'Sky Well',
        way: PlayWay.wakeful,
        kind: VenueKind.wish,
        icon: 'pick_star',
        everySeconds: 120,
        pays: 10,
        thanks: 'Starlight! +{0} dreamlight',
      ),
      VenueDef(
        id: 'well2',
        name: 'Water Well',
        level: 5,
        line: 'A calm flow. The whole town earns more, always.',
        tab: BuildGroup.gather,
        pick: 'water',
        pickName: 'Water Well',
        kind: VenueKind.music,
        icon: 'pick_drop',
        share: 0.05,
        perLevel: 0.006,
      ),
      VenueDef(
        id: 'well2',
        name: 'Mist Well',
        level: 5,
        line: 'Tame nightmares turn its fog into shards.',
        tab: BuildGroup.gather,
        pick: 'mist',
        pickName: 'Mist Well',
        way: PlayWay.curious,
        kind: VenueKind.shards,
        icon: 'street_shard',
        everySeconds: 1800,
        thanks: 'Out of the mist: +1 shard',
      ),
    ],
  );

  static const hammocks = VenueDef(
    id: 'hammocks',
    name: 'Hammock Row',
    level: 8,
    line: 'More sleepers, more dreams. The whole town earns more.',
    tab: BuildGroup.homes,
    kind: VenueKind.music,
    icon: 'pick_home',
    share: 0.04,
    perLevel: 0.005,
  );

  static const post2 = VenueDef(
    id: 'post2',
    name: 'Second Post',
    level: 9,
    line: 'Another post. You pick which!',
    tab: BuildGroup.deliver,
    kind: VenueKind.wish,
    choices: [
      VenueDef(
        id: 'post2',
        name: 'Postcard Office',
        level: 9,
        line: 'Quick little postcards to send with a tap.',
        tab: BuildGroup.deliver,
        pick: 'cards',
        pickName: 'Postcard Office',
        way: PlayWay.wakeful,
        kind: VenueKind.wish,
        icon: 'pick_card',
        everySeconds: 90,
        pays: 8,
        thanks: 'Postcards sent! +{0} dreamlight',
      ),
      VenueDef(
        id: 'post2',
        name: 'Letter Post',
        level: 9,
        line: 'Big slow parcels. They wait for you, also while you are away.',
        tab: BuildGroup.deliver,
        pick: 'letters',
        pickName: 'Letter Post',
        kind: VenueKind.guests,
        icon: 'street_gift',
        everySeconds: 1800,
        pays: 80,
        thanks: 'Parcels delivered! +{0} dreamlight',
      ),
      VenueDef(
        id: 'post2',
        name: 'Voice Booth',
        level: 9,
        line: 'Sends lullabies. Every Fun building makes it better.',
        tab: BuildGroup.deliver,
        pick: 'voice',
        pickName: 'Voice Booth',
        way: PlayWay.curious,
        kind: VenueKind.music,
        icon: 'street_lullaby',
        share: 0.025,
        perLevel: 0.002,
        perFun: 0.0006,
      ),
    ],
  );

  static const grove = VenueDef(
    id: 'grove',
    name: 'Moth Lantern Grove',
    level: 10,
    line: 'Moths carry light to its lanterns. Tap to pour it out!',
    tab: BuildGroup.gather,
    kind: VenueKind.wish,
    icon: 'pick_moth',
    everySeconds: 420,
    pays: 32,
    thanks: 'Flutter, flutter! +{0} dreamlight',
  );

  static const lodge = VenueDef(
    id: 'lodge',
    name: 'Builders’ Lodge',
    level: 10,
    line: 'Warm soup for builders. Everything is built sooner!',
    tab: BuildGroup.helpers,
    kind: VenueKind.builds,
    icon: 'pick_hammer',
  );

  static const dyes = VenueDef(
    id: 'dyes',
    name: 'Dye House',
    level: 12,
    line: 'Colours for the dreams. You pick which!',
    tab: BuildGroup.weave,
    kind: VenueKind.wish,
    choices: [
      VenueDef(
        id: 'dyes',
        name: 'Dye House',
        level: 12,
        line: 'Quick colours: a bright batch every three minutes.',
        tab: BuildGroup.weave,
        pick: 'dusk',
        pickName: 'Dusk dyes',
        way: PlayWay.wakeful,
        kind: VenueKind.wish,
        icon: 'pick_dusk',
        everySeconds: 180,
        pays: 15,
        thanks: 'Fresh colours! +{0} dreamlight',
      ),
      VenueDef(
        id: 'dyes',
        name: 'Dye House',
        level: 12,
        line: 'Slow, deep colours. All dreams are worth more, always.',
        tab: BuildGroup.weave,
        pick: 'dawn',
        pickName: 'Dawn dyes',
        kind: VenueKind.music,
        icon: 'pick_dawn',
        share: 0.05,
        perLevel: 0.006,
      ),
    ],
  );

  static const planes = VenueDef(
    id: 'planes',
    name: 'Paper-plane Launch',
    level: 14,
    line: 'Fold a dream, throw it, and wait for the thank-you.',
    tab: BuildGroup.deliver,
    icon: 'plane_white',
    shows: [
      ShowDef(name: 'Short hop', icon: 'plane_white', seconds: 45, pays: 20),
      ShowDef(
        name: 'Over the hills',
        icon: 'plane_pink',
        seconds: 300,
        pays: 80,
        level: 3,
      ),
      ShowDef(
        name: 'Round the moon',
        icon: 'plane_gold',
        seconds: 1800,
        pays: 280,
        level: 6,
      ),
    ],
  );

  static const houses = VenueDef(
    id: 'houses',
    name: 'Nightcap Townhouses',
    level: 15,
    line: 'Tall homes for good sleepers. The whole town earns more.',
    tab: BuildGroup.homes,
    kind: VenueKind.music,
    icon: 'pick_home',
    share: 0.05,
    perLevel: 0.005,
  );

  static const net = VenueDef(
    id: 'net',
    name: 'Starfall Net',
    level: 18,
    line: 'It catches falling stars, also while you are away.',
    tab: BuildGroup.gather,
    kind: VenueKind.guests,
    icon: 'pick_star',
    everySeconds: 1800,
    pays: 28,
    thanks: 'A net full of stars! +{0} dreamlight',
  );

  static const mill = VenueDef(
    id: 'mill',
    name: 'Spool Mill',
    level: 20,
    line: 'Winds thread for every loom. The whole town earns more.',
    tab: BuildGroup.weave,
    kind: VenueKind.music,
    icon: 'pick_spool',
    share: 0.06,
    perLevel: 0.006,
  );

  static const fountain = VenueDef(
    id: 'fountain',
    name: 'Wish Fountain',
    level: 7,
    line: 'A wish comes true every few minutes.',
    kind: VenueKind.wish,
    icon: 'street_wish',
    everySeconds: 300,
    pays: 25,
  );

  static const bakery = VenueDef(
    id: 'bakery',
    name: 'Pillow Bakery',
    level: 8,
    line: 'Fresh buns! Everyone works faster for a while.',
    tab: BuildGroup.helpers,
    kind: VenueKind.treat,
    icon: 'street_bun',
    everySeconds: 240,
  );

  static const bandstand = VenueDef(
    id: 'bandstand',
    name: 'Lullaby Bandstand',
    level: 13,
    line: 'Its music helps the whole town, always.',
    kind: VenueKind.music,
    icon: 'street_lullaby',
    share: 0.01,
    perLevel: 0.01,
  );

  static const clock = VenueDef(
    id: 'clock',
    name: 'Moon Clock Tower',
    level: 16,
    line: 'It wakes the helpers on time. More light while you are away!',
    tab: BuildGroup.helpers,
    kind: VenueKind.away,
    icon: 'street_clock',
  );

  static const teahouse = VenueDef(
    id: 'teahouse',
    name: 'Keepers’ Tea House',
    level: 11,
    line: 'A cup of tea, and your taps speed helpers up for longer.',
    tab: BuildGroup.helpers,
    kind: VenueKind.tea,
    icon: 'street_tea',
  );

  static const menagerie = VenueDef(
    id: 'menagerie',
    name: 'Nightmare Menagerie',
    level: 20,
    line: 'Tickle the little nightmares. Their giggles are pure light!',
    kind: VenueKind.wish,
    icon: 'street_giggle',
    everySeconds: 1200,
    pays: 90,
    thanks: 'Hee hee! +{0} dreamlight',
  );

  static const inn = VenueDef(
    id: 'inn',
    name: 'Sleepy Inn',
    level: 21,
    line: 'Guests stay the night and leave a gift. Also while you are away!',
    tab: BuildGroup.helpers,
    kind: VenueKind.guests,
    icon: 'street_gift',
    everySeconds: 3600,
    pays: 40,
    thanks: 'Gifts from your guests! +{0} dreamlight',
  );

  static const pier = VenueDef(
    id: 'pier',
    name: 'Star-fishing Pier',
    level: 24,
    line: 'Captain Reel fishes for fallen stars. Reel them in!',
    kind: VenueKind.stars,
    icon: 'goods_star',
    everySeconds: 900,
  );

  static const mender = VenueDef(
    id: 'mender',
    name: 'Dream Mender',
    level: 27,
    line: 'Old Thimble stitches torn dreams into shards.',
    tab: BuildGroup.helpers,
    kind: VenueKind.shards,
    icon: 'street_shard',
    everySeconds: 2400,
  );

  static const museum = VenueDef(
    id: 'museum',
    name: 'Keepsake Museum',
    level: 38,
    line: 'Every rare dream you find helps the whole town.',
    kind: VenueKind.keepsakes,
    icon: 'street_keepsake',
  );

  static const fairground = VenueDef(
    id: 'fairground',
    name: 'Nightmare Fairground',
    level: 34,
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
  );

  /// In the order they open.
  static const all = [
    theater,
    well2,
    fountain,
    bakery,
    hammocks,
    post2,
    grove,
    lodge,
    teahouse,
    dyes,
    bandstand,
    planes,
    houses,
    clock,
    net,
    mill,
    menagerie,
    inn,
    pier,
    mender,
    fairground,
    museum,
  ];

  static final Map<String, VenueDef> byId = {for (final v in all) v.id: v};

  /// Each level adds this share to what shows earn.
  static const double levelBonus = 0.05;

  /// While the buns last everything earns this much more, for
  /// [hurrySeconds] and a little longer with every level.
  static const double hurry = 1.25;
  static const int hurrySeconds = 60;
  static const int hurryPerLevel = 5;
  static const int hurryMaxSeconds = 205;

  /// Each level of the Builders' Lodge takes this share off a build, down
  /// to [quickestBuild] of it.
  static const double buildBonus = 0.01;
  static const double quickestBuild = 0.7;

  /// Each level of the tea house adds this share to how long a tap
  /// hurries a building, up
  /// to [teaMax] times.
  static const double teaBonus = 1 / 30;
  static const double teaMax = 2;

  /// Each level of the museum adds this share to all the town makes, for
  /// every rare dream found.
  static const double keepsakeBonus = 0.0004;

  /// Rooms at the inn: so many guests can wait with their gifts.
  static const int rooms = 8;

  /// The pier and the mender get a little quicker with every level, down
  /// to [quickest] of the first wait.
  static const double quicker = 0.976;
  static const double quickest = 0.5;

  /// Each level of the clock tower adds this share to what the town earns
  /// while the player is away.
  static const double awayBonus = 0.05;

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
