/// Timed events. Each is data: a window in UTC, a small set of looms that
/// run on the usual loom loop with their own currency, and goals that pay
/// out the moment they are reached. Add an [EventDef] to [GameEvents.all]
/// to schedule another one; windows must not overlap.
library;

import 'balance.dart';
import 'content.dart';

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

  bool activeAt(int nowMs) => nowMs >= startMs && nowMs < endMs;

  Duration get length => Duration(milliseconds: endMs - startMs);
}

int _utc(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch;

/// Events come round for good (1.5): three days every two weeks, the
/// themes taking turns. Edition 0 is the first Lantern Festival; the
/// rotation runs one edition before it and never ends after it.
abstract final class GameEvents {
  static const int everyDays = 14;
  static const int firstEdition = -1;
  static const int lastEdition = 9999;
  static const int _day = Duration.millisecondsPerDay;

  /// Events with their own dates, before the rotation: the first festival
  /// (its id is in players' saves).
  static final List<EventDef> all = [lanternFestival];

  static final Map<int, EventDef> _editions = {};

  /// The rotation's edition [n].
  static EventDef edition(int n) {
    if (n == 0) return lanternFestival;
    return _editions[n] ??= _themed(
      n.isEven ? lanternFestival : starShower,
      '${n.isEven ? 'lantern' : 'star'}_r$n',
      lanternFestival.startMs + n * everyDays * _day,
    );
  }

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
  );

  static int _editionAt(int nowMs) =>
      ((nowMs - lanternFestival.startMs) / (everyDays * _day)).floor();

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
  static final EventDef starShower = EventDef(
    id: 'star_theme',
    name: 'Star Shower',
    currency: 'stardust',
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
    looms: const [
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
    goals: const [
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
      EventGoal(8e10, Reward(shards: 20, cards: 1, cardRarity: Rarity.epic)),
      EventGoal(2.5e11, Reward(stars: 30, shards: 30)),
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
      EventGoal(1.5e11, Reward(stars: 30, shards: 30)),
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
    final m = RegExp(r'^(lantern|star)_r(-?\d{1,4})$').firstMatch(id);
    if (m == null) return null;
    final n = int.parse(m[2]!);
    return _inRotation(n) && edition(n).id == id ? edition(n) : null;
  }
}
