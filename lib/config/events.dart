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

  /// Helper cost = factor x the loom's base cost.
  final double helperCostFactor;

  /// Event looms with helpers keep earning while away, up to this long.
  final double offlineCapHours;

  bool activeAt(int nowMs) => nowMs >= startMs && nowMs < endMs;

  Duration get length => Duration(milliseconds: endMs - startMs);
}

int _utc(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch;

abstract final class GameEvents {
  /// The first event that starts after [nowMs], if one is planned.
  static EventDef? nextAfter(int nowMs) {
    EventDef? next;
    for (final e in all) {
      if (e.startMs > nowMs && (next == null || e.startMs < next.startMs)) {
        next = e;
      }
    }
    return next;
  }

  static final List<EventDef> all = [lanternFestival];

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
    ],
  );

  /// The event running at [nowMs], or null.
  static EventDef? activeAt(int nowMs) {
    for (final e in all) {
      if (e.activeAt(nowMs)) return e;
    }
    return null;
  }

  static EventDef? byId(String id) {
    for (final e in all) {
      if (e.id == id) return e;
    }
    return null;
  }
}
