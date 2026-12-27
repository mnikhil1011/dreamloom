import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/events.dart';
import '../../config/islands.dart';
import '../../config/nights.dart';
import '../../config/offers.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import 'dunes.dart';
import 'economy.dart';
import 'offers.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'sleepsea.dart';
import 'stargarden.dart';

/// Timed events: a mini-town of looms on the usual loom loop, earning the
/// event's own currency. Goals pay out the moment they are reached. The
/// event economy is self-contained (no moonstones, perks or boosts), so a
/// new player and a veteran race on the same terms.
abstract final class EventRules {
  /// The event running at [now]; with [s], the player's own Opening Night
  /// comes before the festivals.
  static EventDef? active(DateTime now, [GameState? s]) {
    final ms = now.millisecondsSinceEpoch;
    final start = s?.launch.openingMs ?? 0;
    if (start > 0) {
      final e = GameEvents.opening(start);
      if (e.activeAt(ms)) return e;
    }
    return GameEvents.activeAt(ms);
  }

  /// The player's progress in [e], or null if they haven't joined it.
  static EventProgress? progressIn(GameState s, EventDef e) {
    final p = s.event;
    return p != null && p.id == e.id ? p : null;
  }

  static EventProgress _fresh(EventDef e, int nowMs) => EventProgress(
    id: e.id,
    looms: List.unmodifiable([
      for (var i = 0; i < e.looms.length; i++) EventLoom(level: i == 0 ? 1 : 0),
    ]),
    lastMs: nowMs,
  );

  static double payoutPerCycle(EventDef e, EventLoom l, int i) {
    if (!l.owned) return 0;
    final effect = Economy.milestoneEffect(e.looms[i], l.level);
    return clampValue(e.looms[i].output * l.level * effect.multiplier);
  }

  static double rate(EventDef e, EventLoom l, int i) {
    if (!l.owned) return 0;
    return payoutPerCycle(e, l, i) /
        Economy.milestoneEffect(e.looms[i], l.level).cycle;
  }

  /// Per-second event income of looms with helpers.
  static double automatedRate(EventDef e, EventProgress p) {
    var total = 0.0;
    for (var i = 0; i < p.looms.length && i < e.looms.length; i++) {
      if (p.looms[i].hasHelper) total += rate(e, p.looms[i], i);
    }
    return total;
  }

  static double helperCost(EventDef e, int i) =>
      e.looms[i].baseCost * e.helperCostFactor;

  /// Joins the running event, runs its looms and credits time away
  /// (capped). Ended events are settled up to their end time.
  static GameState tick(GameState s, double dt, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    final ms = now.millisecondsSinceEpoch;
    var p = s.event;
    final e = p == null ? null : GameEvents.byId(p.id);
    final running = active(now, s);
    // Settle an event that ended while the player was away (once), then
    // join the next one if it has started.
    if (p != null && e != null && ms >= e.endMs) {
      final settled = p.lastMs >= e.endMs
          ? s
          : _reachGoals(s.copyWith(event: _offline(e, p, e.endMs)), e);
      if (running == null) return settled;
      return settled.copyWith(event: _fresh(running, ms));
    }
    if (running == null) return s;
    if (p == null || p.id != running.id) {
      return s.copyWith(event: _fresh(running, ms));
    }
    final gapMs = ms - p.lastMs;
    if (gapMs <= 0) {
      return gapMs == 0 ? s : s.copyWith(event: p.copyWith(lastMs: ms));
    }
    p = gapMs > dt * 1000 + 1000
        ? _offline(running, p, ms)
        : _run(running, p, gapMs / 1000, ms);
    return _reachGoals(s.copyWith(event: p), running);
  }

  static EventProgress _run(EventDef e, EventProgress p, double dt, int nowMs) {
    var earned = 0.0;
    final looms = List<EventLoom>.of(p.looms);
    for (var i = 0; i < looms.length && i < e.looms.length; i++) {
      final l = looms[i];
      if (!l.owned) continue;
      final cycle = Economy.milestoneEffect(e.looms[i], l.level).cycle;
      if (l.hasHelper) {
        var prog = l.progress + dt;
        final cycles = (prog / cycle).floor();
        if (cycles > 0) {
          earned += cycles * payoutPerCycle(e, l, i);
          prog -= cycles * cycle;
        }
        looms[i] = l.copyWith(progress: prog, running: true);
      } else if (l.running) {
        final prog = l.progress + dt;
        if (prog >= cycle) {
          earned += payoutPerCycle(e, l, i);
          looms[i] = l.copyWith(progress: 0, running: false);
        } else {
          looms[i] = l.copyWith(progress: prog);
        }
      }
    }
    return p.copyWith(
      looms: List.unmodifiable(looms),
      currency: clampValue(p.currency + earned),
      earned: clampValue(p.earned + earned),
      lastMs: nowMs,
    );
  }

  /// Credits helper looms for the time since [EventProgress.lastMs], up to
  /// the event's offline cap and never past its end.
  static EventProgress _offline(EventDef e, EventProgress p, int nowMs) {
    final end = math.min(nowMs, e.endMs);
    final seconds = math.min(
      math.max(0, end - p.lastMs) / 1000,
      e.offlineCapHours * 3600,
    );
    // Time away earns less than playing here too.
    final earned = clampValue(
      automatedRate(e, p) * seconds * Balance.eventOfflineShare,
    );
    return p.copyWith(
      currency: clampValue(p.currency + earned),
      earned: clampValue(p.earned + earned),
      lastMs: nowMs,
    );
  }

  /// Every goal also pays the money of the island that holds the festival:
  /// about twenty minutes of what it earns. 0 in the town, and for a
  /// player who hasn't been there.
  static double hostGift(GameState s, EventDef e) {
    if (!s.islands.visited.contains(e.host)) return 0;
    return switch (e.host) {
      IslandId.sleepsea => math.max(
        20,
        SeaRules.glowRate(SeaRules.of(s)) * 1200,
      ),
      IslandId.stargarden => math.max(20, GardenRules.dustRate(s) * 1200),
      IslandId.dunes => math.max(20, DunesRules.bestRate(s) * 20),
      null => 0,
    };
  }

  static GameState _payHost(GameState s, EventDef e) {
    final gift = hostGift(s, e);
    if (gift <= 0) return s;
    final i = s.islands;
    return s.copyWith(
      islands: switch (e.host!) {
        IslandId.sleepsea => i.copyWith(
          sea: i.sea.copyWith(
            deepglow: clampValue(i.sea.deepglow + gift),
            lifetimeGlow: clampValue(i.sea.lifetimeGlow + gift),
          ),
        ),
        IslandId.stargarden => i.copyWith(
          garden: i.garden.copyWith(
            dust: clampValue(i.garden.dust + gift),
            lifetimeDust: clampValue(i.garden.lifetimeDust + gift),
          ),
        ),
        IslandId.dunes => i.copyWith(
          dunes: i.dunes.copyWith(
            sand: clampValue(i.dunes.sand + gift),
            lifetimeSand: clampValue(i.dunes.lifetimeSand + gift),
          ),
        ),
      },
    );
  }

  static GameState _reachGoals(GameState s, EventDef e) {
    var p = s.event!;
    var next = s;
    while (p.goalsReached < e.goals.length &&
        p.earned >= e.goals[p.goalsReached].target) {
      final goal = e.goals[p.goalsReached];
      next = Rewards.grant(
        next,
        goal.reward,
        Seeded.hash(Seeded.ofString(e.id), p.goalsReached),
      );
      next = _payHost(next, e);
      if (e.keepsakeAt == p.goalsReached + 1) {
        next = next.copyWith(launch: next.launch.copyWith(keepsake: true));
      }
      p = p.copyWith(goalsReached: p.goalsReached + 1);
      next = next.copyWith(
        event: p,
        stats: next.stats.copyWith(eventGoals: next.stats.eventGoals + 1),
      );
    }
    return next;
  }

  static EventProgress? _running(GameState s, DateTime now) {
    final e = active(now, s);
    return e == null ? null : progressIn(s, e);
  }

  /// Starts a manual cycle of event loom [i].
  static GameState tapLoom(GameState s, int i, DateTime now) {
    final p = _running(s, now);
    if (p == null || i < 0 || i >= p.looms.length) return s;
    final l = p.looms[i];
    if (!l.owned || l.hasHelper || l.running) return s;
    return s.copyWith(
      event: p.withLoom(i, l.copyWith(running: true, progress: 0)),
    );
  }

  /// Cost of [count] more levels of event loom [i] (infinite if not in
  /// an event).
  static double levelCost(GameState s, int i, int count, DateTime now) {
    final e = active(now, s);
    final p = _running(s, now);
    if (e == null || p == null || i < 0 || i >= p.looms.length) {
      return double.infinity;
    }
    return Economy.bulkCost(e.looms[i], p.looms[i].level, count);
  }

  /// Buys [count] levels of event loom [i] with event currency.
  static GameState buyLevels(GameState s, int i, int count, DateTime now) {
    final p = _running(s, now);
    if (p == null || count <= 0) return s;
    final cost = levelCost(s, i, count, now);
    if (cost > p.currency) return s;
    final l = p.looms[i];
    return s.copyWith(
      event: p
          .withLoom(i, l.copyWith(level: l.level + count))
          .copyWith(currency: math.max(0, p.currency - cost)),
    );
  }

  /// Levels of event loom [i] the currency can buy now.
  static int maxAffordable(GameState s, int i, DateTime now) {
    final e = active(now, s);
    final p = _running(s, now);
    if (e == null || p == null || i < 0 || i >= p.looms.length) return 0;
    return Economy.maxAffordable(e.looms[i], p.looms[i].level, p.currency);
  }

  static GameState hireHelper(GameState s, int i, DateTime now) {
    final e = active(now, s);
    final p = _running(s, now);
    if (e == null || p == null || i < 0 || i >= p.looms.length) return s;
    final l = p.looms[i];
    final cost = helperCost(e, i);
    if (!l.owned || l.hasHelper || p.currency < cost) return s;
    return s.copyWith(
      event: p
          .withLoom(i, l.copyWith(hasHelper: true, running: true))
          .copyWith(currency: p.currency - cost),
    );
  }

  /// What one ad brings: [Offers.festivalMinutes] of what the helpers earn.
  static double haste(GameState s, DateTime now) {
    final e = active(now, s);
    final p = _running(s, now);
    return e == null || p == null
        ? 0
        : clampValue(automatedRate(e, p) * Offers.festivalMinutes * 60);
  }

  /// While a helper works there and a goal is left to reach.
  static bool canHaste(GameState s, DateTime now) {
    final e = active(now, s);
    final p = _running(s, now);
    return e != null &&
        p != null &&
        p.goalsReached < e.goals.length &&
        haste(s, now) > 0 &&
        OfferRules.left(s, now, AdPlacement.festivalHaste) > 0;
  }

  /// The ad was watched. When the festival ended meanwhile, some dreamlight
  /// comes instead, as nobody watches an ad for nothing.
  static GameState takeHaste(GameState s, DateTime now) {
    final next = OfferRules.count(s, now, AdPlacement.festivalHaste);
    final e = active(now, s);
    final p = _running(s, now);
    final gift = haste(s, now);
    if (e == null || p == null || gift <= 0) {
      return OfferRules.give(next, Nights.instead, now);
    }
    return _reachGoals(
      next.copyWith(
        event: p.copyWith(
          currency: clampValue(p.currency + gift),
          earned: clampValue(p.earned + gift),
        ),
      ),
      e,
    );
  }

  /// Time left in the running event.
  static Duration timeLeft(DateTime now, [GameState? s]) {
    final e = active(now, s);
    if (e == null) return Duration.zero;
    return Duration(milliseconds: e.endMs - now.millisecondsSinceEpoch);
  }

  /// The next event to start after [now], if any (for a "coming soon").
  static EventDef? upcoming(DateTime now) =>
      GameEvents.nextAfter(now.millisecondsSinceEpoch);
}
