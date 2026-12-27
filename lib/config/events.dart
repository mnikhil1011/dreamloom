/// Timed events. Each is data: a window in UTC, a small set of looms that
/// run on the usual loom loop with their own currency, and goals that pay
/// out the moment they are reached. Add an [EventDef] to [GameEvents.all]
/// to schedule another one; windows must not overlap.
library;

import 'dart:convert';

import 'tuning.dart';
import 'balance.dart';
import 'content.dart';
import 'islands.dart';

class EventGoal {
  const EventGoal(this.target, this.reward);

  /// Event currency earned in total during the event.
  final double target;
  final Reward reward;
}

class EventDef {
  const EventDef({
    required this.id,
    required this.name,
    required this.currency,
    required this.startMs,
    required this.endMs,
    required this.looms,
    required this.goals,
    required this.blurb,
    this.icon = 'event_lantern_moon',
    this.color = 0xFFFFC27A,
    this.thanks = 'The festival is over. Thank you for every lantern!',
    this.verb = 'Launch',
    this.verbs = 'launches',
    this.first = 'Light',
    this.helperCostFactor = 40,
    this.offlineCapHours = 8,
    this.host,
    this.keepsakeAt = 0,
  });

  final String id;
  final String name;

  /// Plural name of the event currency, e.g. "lanterns".
  final String currency;

  /// UTC window, start inclusive, end exclusive.
  final int startMs;
  final int endMs;

  /// The event's mini-town (up to 8 looms).
  final List<LoomDef> looms;

  /// In increasing order of target.
  final List<EventGoal> goals;
  final String blurb;

  /// The event's picture, its colour (ARGB) and its goodbye line.
  final String icon;
  final int color;
  final String thanks;

  /// What goals ask for: "Launch 3K lanterns".
  final String verb;

  /// "Flicker launches 3/s", and the word on a loom's first buy.
  final String verbs;
  final String first;

  /// Helper cost = factor x the loom's base cost.
  final double helperCostFactor;

  /// Event looms with helpers keep earning while away, up to this long.
  final double offlineCapHours;

  /// The island it is held on (1.6), or null for the town. Everyone can
  /// play it; whoever has been there also earns that island's money.
  final IslandId? host;

  /// The goal that also gives a keepsake for the town; 0 = none.
  final int keepsakeAt;

  bool activeAt(int nowMs) => nowMs >= startMs && nowMs < endMs;

  Duration get length => Duration(milliseconds: endMs - startMs);
}

int _utc(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch;

/// Events come round for good (1.5): three days every two weeks. Since 1.9
/// they are weekends, Friday to Sunday, from [firstWeekend] on, in the order
/// of [order]. Edition 0 is the first Lantern Festival, with its own dates
/// before the weekends begin; one edition runs before it.
abstract final class GameEvents {
  static const int everyDays = 14;
  static const int firstEdition = -1;
  static const int lastEdition = 9999;
  static const int _day = Duration.millisecondsPerDay;

  /// Events with their own dates, before the weekends: the first festival
  /// (its id is in players' saves).
  static final List<EventDef> all = [lanternFestival];

  /// Friday 5 February 2027.
  static final int firstWeekend = _utc(2027, 2, 5);

  /// The town and the islands take turns; the lanterns and the theater are
  /// the rare ones.
  static const List<String> order = [
    'star',
    'lantern',
    'sea',
    'fair',
    'star',
    'theater',
    'sea',
    'fair',
  ];

  static int _first = firstWeekend;
  static List<String> _order = order;

  /// By id: a weekend's id says its theme and its first day.
  static final Map<String, EventDef> _editions = {};

  /// Edition [n]: from 1 on, the weekends.
  static EventDef edition(int n) {
    if (n == 0) return lanternFestival;
    if (n < 0) return _old('star', n);
    return _weekend(_order[(n - 1) % _order.length], _startOf(n));
  }

  static int _startOf(int n) => _first + ((n - 1) * everyDays + _shift) * _day;

  static EventDef _weekend(String theme, int startMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(startMs, isUtc: true);
    final id = '${theme}_${d.toIso8601String().substring(0, 10)}';
    return _editions[id] ??= _themed(themes[theme]!, id, startMs);
  }

  /// An edition of the rotation before 1.9, which a save may still hold.
  static EventDef _old(String theme, int n) {
    final id = '${theme}_r$n';
    return _editions[id] ??= _themed(
      themes[theme]!,
      id,
      lanternFestival.startMs + n * everyDays * _day,
    );
  }

  /// Other weekends from Remote Config (`event_calendar`, "weekends"):
  /// the first Friday and the order of the themes. What can't be read
  /// stays as built.
  static void apply(String json) {
    reset();
    Object? raw;
    try {
      raw = jsonDecode(json);
    } on FormatException {
      return;
    }
    if (raw is! Map) return;
    final w = raw['weekends'];
    if (w is! Map) return;
    final from = w['first'];
    if (from is String) _first = _dayMs(from) ?? firstWeekend;
    final list = w['order'];
    if (list is List &&
        list.isNotEmpty &&
        list.length <= 52 &&
        list.every(themes.containsKey)) {
      _order = List.unmodifiable(list.cast<String>());
    }
  }

  static void reset() {
    _first = firstWeekend;
    _order = order;
  }

  /// "2027-02-05" as UTC, or null. Nothing before day [earliest] of January
  /// 2027: by then the first Lantern Festival is over, and [_shift] can take
  /// 13 days off the first Friday.
  static int? _dayMs(String text, {int earliest = 32}) {
    final m = RegExp(r'^(20\d\d)-(\d\d)-(\d\d)$').firstMatch(text);
    if (m == null) return null;
    final [y, mo, d] = [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
    final t = DateTime.utc(y, mo, d);
    if (t.month != mo || t.day != d) return null;
    final ms = t.millisecondsSinceEpoch;
    return ms < _utc(2027, 1, earliest) ? null : ms;
  }

  static final Map<String, EventDef> themes = {
    'lantern': lanternFestival,
    'star': starShower,
    'sea': pearlRegatta,
    'fair': caravanFair,
    'theater': theaterNight,
  };

  static final Map<int, EventDef> _openings = {};

  /// The Opening Night of a player whose week began at [startMs].
  static EventDef opening(int startMs) => _openings[startMs] ??= _themed(
    OpeningNight.theme,
    '${OpeningNight.id}_$startMs',
    startMs,
  );

  static EventDef _themed(EventDef theme, String id, int startMs) => EventDef(
    id: id,
    name: theme.name,
    currency: theme.currency,
    startMs: startMs,
    endMs: startMs + theme.endMs - theme.startMs,
    looms: theme.looms,
    goals: theme.goals,
    blurb: theme.blurb,
    icon: theme.icon,
    color: theme.color,
    thanks: theme.thanks,
    verb: theme.verb,
    verbs: theme.verbs,
    first: theme.first,
    helperCostFactor: theme.helperCostFactor,
    offlineCapHours: theme.offlineCapHours,
    host: theme.host,
    keepsakeAt: theme.keepsakeAt,
  );

  static int _editionAt(int nowMs) {
    final n = 1 + ((nowMs - _startOf(1)) / (everyDays * _day)).floor();
    if (n >= 1) return n;
    final old = ((nowMs - lanternFestival.startMs) / (everyDays * _day))
        .floor();
    return old < 0 ? old : 0;
  }

  static int get _shift => Tuning.festivalShift.value.round();

  static bool _inRotation(int n) => n >= firstEdition && n <= lastEdition;

  /// The first event that starts after [nowMs], if one is planned.
  static EventDef? nextAfter(int nowMs) {
    EventDef? next;
    void offer(EventDef e) {
      if (e.startMs > nowMs && (next == null || e.startMs < next!.startMs)) {
        next = e;
      }
    }

    all.forEach(offer);
    final n = _editionAt(nowMs);
    final soon = n + 1 < firstEdition ? firstEdition : n + 1;
    if (_inRotation(soon)) offer(edition(soon));
    return next;
  }

  /// The Star Shower's theme (its editions take their dates from the
  /// rotation).
  static final EventDef starShower = const EventDef(
    id: 'star_theme',
    host: IslandId.stargarden,
    name: 'Star Shower',
    currency: 'sparkles',
    startMs: 0,
    endMs: 3 * _day,
    icon: 'event_star_comet',
    verb: 'Catch',
    verbs: 'catches',
    first: 'Wake',
    color: 0xFF9FD8FF,
    thanks: 'The last star has landed. Thank you for every wish!',
    blurb:
        'For three nights the sky drops more stars than anyone can count. '
        'Catch them, polish them and hang them back up for prizes.',
    looms: [
      LoomDef(
        id: 'star_spark',
        name: 'Sparks',
        baseCost: 15,
        output: 3,
        cycleSeconds: 2,
        growth: 1.08,
        color: 0xFFFFE7A3,
        icon: 'event_star_spark',
        helperName: 'Glint',
      ),
      LoomDef(
        id: 'star_jar',
        name: 'Star jars',
        baseCost: 600,
        output: 110,
        cycleSeconds: 6,
        growth: 1.10,
        color: 0xFF9FD8FF,
        icon: 'event_star_jar',
        helperName: 'Pip',
      ),
      LoomDef(
        id: 'star_comet',
        name: 'Tame comets',
        baseCost: 18000,
        output: 2800,
        cycleSeconds: 15,
        growth: 1.10,
        color: 0xFFC9A6FF,
        icon: 'event_star_comet',
        helperName: 'Tilly',
      ),
      LoomDef(
        id: 'star_crown',
        name: 'Constellations',
        baseCost: 600000,
        output: 78000,
        cycleSeconds: 40,
        growth: 1.09,
        color: 0xFFFFB4D2,
        icon: 'event_star_crown',
        helperName: 'Luma',
      ),
    ],
    goals: [
      EventGoal(1.5e3, Reward(shards: 4)),
      EventGoal(3e4, Reward(stars: 10, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 20, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 60, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 20)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 30, shards: 30)),
    ],
  );

  /// The Sleepsea's festival (1.6).
  static final EventDef pearlRegatta = const EventDef(
    id: 'sea_theme',
    host: IslandId.sleepsea,
    name: 'Pearl Regatta',
    currency: 'ribbons',
    startMs: 0,
    endMs: 3 * _day,
    icon: 'event_sea_cup',
    verb: 'Win',
    verbs: 'wins',
    first: 'Launch',
    color: 0xFF7FE0F0,
    thanks: 'The last boat is home. Thank you for every ribbon!',
    blurb:
        'For three nights small boats race over the water by moonlight. '
        'Launch them, cheer them on and win ribbons for prizes.',
    looms: [
      LoomDef(
        id: 'sea_shell',
        name: 'Shell boats',
        baseCost: 15,
        output: 3,
        cycleSeconds: 2,
        growth: 1.08,
        color: 0xFFFFB4C8,
        icon: 'event_sea_shell',
        helperName: 'Coral',
      ),
      LoomDef(
        id: 'sea_buoy',
        name: 'Singing buoys',
        baseCost: 600,
        output: 110,
        cycleSeconds: 6,
        growth: 1.10,
        color: 0xFFFF8F9E,
        icon: 'event_sea_buoy',
        helperName: 'Bobbin',
      ),
      LoomDef(
        id: 'sea_swan',
        name: 'Swan boats',
        baseCost: 18000,
        output: 2800,
        cycleSeconds: 15,
        growth: 1.10,
        color: 0xFFF4F0FF,
        icon: 'event_sea_swan',
        helperName: 'Pearl',
      ),
      LoomDef(
        id: 'sea_cup',
        name: 'The big race',
        baseCost: 600000,
        output: 78000,
        cycleSeconds: 40,
        growth: 1.09,
        color: 0xFFFFD36E,
        icon: 'event_sea_cup',
        helperName: 'Luma',
      ),
    ],
    goals: [
      EventGoal(1.5e3, Reward(shards: 4)),
      EventGoal(3e4, Reward(stars: 10, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 20, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 60, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 20)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 30, shards: 30)),
    ],
  );

  /// The Hourglass Dunes' festival (1.6).
  static final EventDef caravanFair = const EventDef(
    id: 'fair_theme',
    host: IslandId.dunes,
    name: 'Caravan Fair',
    currency: 'fair tokens',
    startMs: 0,
    endMs: 3 * _day,
    icon: 'event_fair_wheel',
    verb: 'Win',
    verbs: 'wins',
    first: 'Open',
    color: 0xFFFFC27A,
    thanks: 'The last tent is packed. Thank you for every token!',
    blurb:
        'For three nights travellers put up tents, stalls and a big wheel. '
        'Open the stalls and win fair tokens for prizes.',
    looms: [
      LoomDef(
        id: 'fair_dates',
        name: 'Sugared dates',
        baseCost: 15,
        output: 3,
        cycleSeconds: 2,
        growth: 1.08,
        color: 0xFFE09A5F,
        icon: 'event_fair_dates',
        helperName: 'Honey',
      ),
      LoomDef(
        id: 'fair_box',
        name: 'Music boxes',
        baseCost: 600,
        output: 110,
        cycleSeconds: 6,
        growth: 1.10,
        color: 0xFFB98AE8,
        icon: 'event_fair_box',
        helperName: 'Chime',
      ),
      LoomDef(
        id: 'fair_carpet',
        name: 'Carpet rides',
        baseCost: 18000,
        output: 2800,
        cycleSeconds: 15,
        growth: 1.10,
        color: 0xFFFF8F9E,
        icon: 'event_fair_carpet',
        helperName: 'Tassel',
      ),
      LoomDef(
        id: 'fair_wheel',
        name: 'The big wheel',
        baseCost: 600000,
        output: 78000,
        cycleSeconds: 40,
        growth: 1.09,
        color: 0xFFFFD36E,
        icon: 'event_fair_wheel',
        helperName: 'Luma',
      ),
    ],
    goals: [
      EventGoal(1.5e3, Reward(shards: 4)),
      EventGoal(3e4, Reward(stars: 10, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 20, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 60, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 20)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 30, shards: 30)),
    ],
  );

  /// The Dream Theater's own festival (1.9).
  static final EventDef theaterNight = const EventDef(
    id: 'theater_theme',
    name: 'Dream Theater Night',
    currency: 'roses',
    startMs: 0,
    endMs: 3 * _day,
    icon: 'event_theater_mask',
    verb: 'Win',
    verbs: 'wins',
    first: 'Open',
    color: 0xFFFF9FB0,
    thanks: 'The curtain is down. Thank you for every rose!',
    blurb:
        'For three nights the Dream Theater plays on every corner of the '
        'town. Raise the curtains and catch the roses for prizes.',
    looms: [
      LoomDef(
        id: 'theater_puppet',
        name: 'Sock puppets',
        baseCost: 15,
        output: 3,
        cycleSeconds: 2,
        growth: 1.08,
        color: 0xFFFFC27A,
        icon: 'event_theater_puppet',
        helperName: 'Button',
      ),
      LoomDef(
        id: 'theater_shadow',
        name: 'Shadow plays',
        baseCost: 600,
        output: 110,
        cycleSeconds: 6,
        growth: 1.10,
        color: 0xFFB98AE8,
        icon: 'event_theater_shadow',
        helperName: 'Dusk',
      ),
      LoomDef(
        id: 'theater_violin',
        name: 'Moonlight bands',
        baseCost: 18000,
        output: 2800,
        cycleSeconds: 15,
        growth: 1.10,
        color: 0xFF9FD8FF,
        icon: 'event_theater_violin',
        helperName: 'Viola',
      ),
      LoomDef(
        id: 'theater_mask',
        name: 'The grand show',
        baseCost: 600000,
        output: 78000,
        cycleSeconds: 40,
        growth: 1.09,
        color: 0xFFFFD36E,
        icon: 'event_theater_mask',
        helperName: 'Luma',
      ),
    ],
    goals: [
      EventGoal(1.5e3, Reward(shards: 4)),
      EventGoal(3e4, Reward(stars: 10, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 20, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 60, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 20)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 30, shards: 30)),
    ],
  );

  static final EventDef lanternFestival = EventDef(
    id: 'lantern_2027',
    name: 'Lantern Festival',
    currency: 'lanterns',
    startMs: _utc(2027, 1, 15),
    endMs: _utc(2027, 1, 18),
    blurb:
        'For three nights the town floats lanterns for every dream it '
        'ever had. Fold, light and launch them for festival prizes.',
    looms: const [
      LoomDef(
        id: 'lantern_paper',
        name: 'Paper lanterns',
        baseCost: 10,
        output: 2,
        cycleSeconds: 2,
        growth: 1.08,
        color: 0xFFFFC27A,
        icon: 'event_lantern_paper',
        helperName: 'Fold',
      ),
      LoomDef(
        id: 'lantern_river',
        name: 'River lanterns',
        baseCost: 400,
        output: 70,
        cycleSeconds: 6,
        growth: 1.10,
        color: 0xFF8FD8FF,
        icon: 'event_lantern_river',
        helperName: 'Drift',
      ),
      LoomDef(
        id: 'lantern_sky',
        name: 'Sky lanterns',
        baseCost: 12000,
        output: 1800,
        cycleSeconds: 15,
        growth: 1.10,
        color: 0xFFFF9FB0,
        icon: 'event_lantern_sky',
        helperName: 'Wisp',
      ),
      LoomDef(
        id: 'lantern_moon',
        name: 'Moon lanterns',
        baseCost: 400000,
        output: 50000,
        cycleSeconds: 40,
        growth: 1.09,
        color: 0xFFFFF1A8,
        icon: 'event_lantern_moon',
        helperName: 'Luma',
      ),
    ],
    goals: const [
      EventGoal(1e3, Reward(stars: 10)),
      EventGoal(2e4, Reward(shards: 5, cards: 1)),
      EventGoal(2e5, Reward(stars: 20)),
      EventGoal(2e6, Reward(shards: 10, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(2e7, Reward(stars: 40)),
      EventGoal(1e8, Reward(shards: 25, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        4e8,
        Reward(stars: 60, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1e10, Reward(stars: 20)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 30, shards: 30)),
    ],
  );

  /// The event running at [nowMs], or null.
  static EventDef? activeAt(int nowMs) {
    for (final e in all) {
      if (e.activeAt(nowMs)) return e;
    }
    final n = _editionAt(nowMs);
    if (_inRotation(n) && edition(n).activeAt(nowMs)) return edition(n);
    return null;
  }

  static EventDef? byId(String id) {
    for (final e in all) {
      if (e.id == id) return e;
    }
    final own = RegExp('^${OpeningNight.id}_(\\d{1,15})\$').firstMatch(id);
    if (own != null) return opening(int.parse(own[1]!));
    final w = RegExp(r'^([a-z]+)_(\d{4}-\d\d-\d\d)$').firstMatch(id);
    if (w != null) {
      final ms = _dayMs(w[2]!, earliest: 18);
      return ms == null || !themes.containsKey(w[1])
          ? null
          : _weekend(w[1]!, ms);
    }
    // Before 1.9 the four themes took turns; before 1.6 only the lanterns
    // and the stars did.
    final m = RegExp(r'^(lantern|star|sea|fair)_r(-?\d{1,4})$').firstMatch(id);
    if (m == null) return null;
    final n = int.parse(m[2]!);
    if (n == 0 || !_inRotation(n)) return null;
    final theme = n < 0
        ? 'star'
        : const ['lantern', 'star', 'sea', 'fair'][n % 4];
    return m[1] == theme || m[1] == (n.isEven ? 'lantern' : 'star')
        ? _old(m[1]!, n)
        : null;
  }
}

/// The launch event (1.6): a week of its own for every player, from their
/// first day, while the game is new.
abstract final class OpeningNight {
  static const String id = 'opening';
  static const int days = 7;

  /// It begins once the player knows the town.
  static const double afterSeconds = 600;

  /// Players who start after this don't get one: 60 days after the public
  /// launch. 0 = no end yet (closed and open tests). Set by remote tuning.
  static int get untilMs =>
      Tuning.openingUntil.value.round() * Duration.millisecondsPerDay;

  static bool openAt(int nowMs) => untilMs == 0 || nowMs < untilMs;

  static final EventDef theme = EventDef(
    id: 'opening_theme',
    name: 'Opening Night',
    currency: 'cheers',
    startMs: 0,
    endMs: days * Duration.millisecondsPerDay,
    icon: 'event_lantern_sky',
    verb: 'Win',
    verbs: 'wins',
    first: 'Open',
    color: 0xFFFFD36E,
    keepsakeAt: 7,
    thanks:
        'The curtain falls. Thank you for being there from the first night!',
    blurb:
        'The town puts on a show for its first dreamers. For seven nights, '
        'win cheers for prizes and a lantern only first-nighters own.',
    looms: GameEvents.lanternFestival.looms,
    goals: [
      ...GameEvents.lanternFestival.goals,
      const EventGoal(2e12, Reward(shards: 25)),
      const EventGoal(1e13, Reward(stars: 30, cards: 2)),
      const EventGoal(
        4e13,
        Reward(stars: 50, shards: 30, cards: 1, cardRarity: Rarity.epic),
      ),
    ],
  );
}
