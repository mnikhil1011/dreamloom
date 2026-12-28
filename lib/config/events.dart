/// Timed events. Each is data: a window in UTC, a small set of looms that
/// run on the usual loom loop with their own currency, and goals that pay
/// out the moment they are reached.
library;

import 'dart:convert';
import 'dart:math' as math;

import '../core/clock.dart';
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
    this.tier = 0,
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

  /// 0 the first time; more once the theme was finished to gold.
  final int tier;

  bool activeAt(int nowMs) => nowMs >= startMs && nowMs < endMs;

  Duration get length => Duration(milliseconds: endMs - startMs);
}

int _utc(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch;

/// The main event of every week (2.0): Thursday to Sunday, in the player's
/// own time, so that it starts and ends at midnight wherever they are. The
/// rest of the week belongs to the Dream Rush and the Lantern Wheel
/// (config/week.dart).
abstract final class GameEvents {
  static const int days = 4;
  static const int _day = Duration.millisecondsPerDay;

  /// Events with dates of their own that a save from before 2.0 may hold.
  static final List<EventDef> all = [lanternFestival];

  /// The themes take turns, a week each.
  static const List<String> order = [
    'star',
    'lantern',
    'sea',
    'fair',
    'theater',
  ];

  static List<String> _order = order;

  /// A theme once finished to gold comes back harder, up to this often.
  static const int topTier = 3;

  /// How many times further its goals are, for each step.
  static const double tierFactor = 8;

  /// The days since 1970 of the Monday of [time]'s week, in local time.
  static int mondayOf(DateTime time) =>
      localDayIndex(time) - (time.toLocal().weekday - 1);

  /// Local midnight at the start of day [index] (days since 1970).
  static DateTime dayStart(int index) {
    final d = DateTime.utc(1970, 1, 1 + index);
    return DateTime(d.year, d.month, d.day);
  }

  /// The main event of the week whose Monday is day [monday].
  static EventDef ofWeek(int monday) => _weekly(
    _order[(monday - _firstMonday) ~/ 7 % _order.length],
    monday + 3,
    0,
  );

  /// Monday 1 February 2027, when the turns of the themes begin.
  static final int _firstMonday =
      DateTime.utc(2027, 2, 1).millisecondsSinceEpoch ~/ _day;

  /// The [n]th main event from there, starting with 1.
  static EventDef edition(int n) => ofWeek(_firstMonday + 7 * (n - 1));

  /// By id, for as long as its window is the same: another time zone moves
  /// it.
  static final Map<String, EventDef> _editions = {};

  static EventDef _weekly(String theme, int thursday, int tier) {
    final date = DateTime.utc(1970, 1, 1 + thursday).toIso8601String();
    final id = '${theme}_${date.substring(0, 10)}${tier > 0 ? '_t$tier' : ''}';
    final start = dayStart(thursday).millisecondsSinceEpoch;
    final end = dayStart(thursday + days).millisecondsSinceEpoch;
    final known = _editions[id];
    if (known != null && known.startMs == start && known.endMs == end) {
      return known;
    }
    return _editions[id] = _themed(themes[theme]!, id, start, end, tier);
  }

  /// The same week's event, [tier] steps harder.
  static EventDef harder(EventDef e, int tier) {
    final m = _weeklyId.firstMatch(e.id);
    if (m == null || tier == e.tier) return e;
    return byId('${m[1]}_${m[2]}${tier > 0 ? '_t$tier' : ''}') ?? e;
  }

  static final RegExp _weeklyId = RegExp(
    r'^([a-z]+)_(\d{4}-\d\d-\d\d)(?:_t(\d))?$',
  );

  /// The theme of an event's id, e.g. 'star'.
  static String themeOf(String id) => id.split('_').first;

  static EventDef _old(String theme, String id, int startMs) =>
      _editions[id] ??= _themed(
        themes[theme]!,
        id,
        startMs,
        startMs + 3 * _day,
        0,
      );

  /// Another order of the themes from Remote Config (`event_calendar`,
  /// "weekends"). What can't be read stays as built.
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
    final list = w['order'];
    if (list is List &&
        list.isNotEmpty &&
        list.length <= 52 &&
        list.every(themes.containsKey)) {
      _order = List.unmodifiable(list.cast<String>());
    }
  }

  static void reset() => _order = order;

  /// "2027-02-05" as days since 1970, or null.
  static int? _dayOf(String text) {
    final [y, mo, d] = [for (final n in text.split('-')) int.parse(n)];
    final t = DateTime.utc(y, mo, d);
    return t.month != mo || t.day != d
        ? null
        : t.millisecondsSinceEpoch ~/ _day;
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
    startMs + OpeningNight.days * _day,
    0,
  );

  static EventDef _themed(
    EventDef theme,
    String id,
    int startMs,
    int endMs,
    int tier,
  ) => EventDef(
    id: id,
    name: theme.name,
    currency: theme.currency,
    startMs: startMs,
    endMs: endMs,
    tier: tier,
    looms: theme.looms,
    goals: tier == 0
        ? theme.goals
        : [
            for (final g in theme.goals)
              EventGoal(
                g.target * math.pow(tierFactor, tier),
                Reward(
                  stars: g.reward.stars,
                  shards: g.reward.shards + 3 * tier,
                  cards: g.reward.cards,
                  cardRarity: g.reward.cardRarity,
                ),
              ),
          ],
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

  /// The first main event that starts after [nowMs].
  static EventDef nextAfter(int nowMs) {
    final now = DateTime.fromMillisecondsSinceEpoch(nowMs);
    final e = ofWeek(mondayOf(now));
    return e.startMs > nowMs ? e : ofWeek(mondayOf(now) + 7);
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
      EventGoal(3e4, Reward(stars: 1, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 2, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 4, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 8, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 2)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 3, shards: 30)),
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
      EventGoal(3e4, Reward(stars: 1, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 2, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 4, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 8, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 2)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 3, shards: 30)),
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
      EventGoal(3e4, Reward(stars: 1, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 2, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 4, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 8, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 2)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 3, shards: 30)),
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
      EventGoal(3e4, Reward(stars: 1, cards: 1)),
      EventGoal(3e5, Reward(shards: 8)),
      EventGoal(3e6, Reward(stars: 2, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(3e7, Reward(shards: 20)),
      EventGoal(1.5e8, Reward(stars: 4, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        6e8,
        Reward(stars: 8, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1.5e10, Reward(stars: 2)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 3, shards: 30)),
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
      EventGoal(1e3, Reward(stars: 1)),
      EventGoal(2e4, Reward(shards: 5, cards: 1)),
      EventGoal(2e5, Reward(stars: 2)),
      EventGoal(2e6, Reward(shards: 10, cards: 1, cardRarity: Rarity.rare)),
      EventGoal(2e7, Reward(stars: 4)),
      EventGoal(1e8, Reward(shards: 25, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(
        4e8,
        Reward(stars: 8, shards: 30, cards: 1, cardRarity: Rarity.legendary),
      ),
      // Three more (1.5), so the last day still has something to reach.
      EventGoal(1e10, Reward(stars: 2)),
      EventGoal(5e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(1e11, Reward(stars: 3, shards: 30)),
    ],
  );

  /// The main event running at [nowMs], or null from Monday to Wednesday.
  static EventDef? activeAt(int nowMs) {
    final e = ofWeek(mondayOf(DateTime.fromMillisecondsSinceEpoch(nowMs)));
    return e.activeAt(nowMs) ? e : null;
  }

  static EventDef? byId(String id) {
    for (final e in all) {
      if (e.id == id) return e;
    }
    final own = RegExp('^${OpeningNight.id}_(\\d{1,15})\$').firstMatch(id);
    if (own != null) return opening(int.parse(own[1]!));
    final w = _weeklyId.firstMatch(id);
    if (w != null) {
      final day = _dayOf(w[2]!);
      final tier = int.parse(w[3] ?? '0');
      if (day == null || !themes.containsKey(w[1]) || tier > topTier) {
        return null;
      }
      return switch ((day + 3) % 7) {
        3 => _weekly(w[1]!, day, tier),
        // The weekends of 1.9 began on a Friday, everywhere at once.
        4 when tier == 0 => _old(w[1]!, id, day * _day),
        _ => null,
      };
    }
    // Before 1.9 the four themes took turns; before 1.6 only the lanterns
    // and the stars did.
    final m = RegExp(r'^(lantern|star|sea|fair)_r(-?\d{1,4})$').firstMatch(id);
    if (m == null) return null;
    final n = int.parse(m[2]!);
    if (n == 0 || n < -1) return null;
    final theme = n < 0
        ? 'star'
        : const ['lantern', 'star', 'sea', 'fair'][n % 4];
    return m[1] == theme || m[1] == (n.isEven ? 'lantern' : 'star')
        ? _old(m[1]!, id, lanternFestival.startMs + n * 14 * _day)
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
      const EventGoal(1e13, Reward(stars: 3, cards: 2)),
      const EventGoal(
        4e13,
        Reward(stars: 25, shards: 30, cards: 1, cardRarity: Rarity.epic),
      ),
    ],
  );
}
