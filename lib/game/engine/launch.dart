import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/events.dart';
import '../../config/islands.dart';
import '../../config/night_pass.dart';
import '../../config/packs.dart';
import '../../config/surveys.dart';
import '../../config/tuning.dart';
import '../../core/clock.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import '../model/launch_state.dart';
import 'dunes.dart';
import 'engine.dart';
import 'islands.dart';
import 'seeded.dart';
import 'sleepsea.dart';
import 'stargarden.dart';

/// The launch extras (1.6): the Night Pass, the island packs and when a
/// player's Opening Night begins.
abstract final class LaunchRules {
  static GameState _with(GameState s, LaunchState l) => s.copyWith(launch: l);

  static GameState tick(GameState s, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    // From the end of the lessons on (2.0): the pass, the packs and the
    // Opening Night are there on the first evening.
    final next = _clockBack(s, now);
    return _opening(_packs(PassRules.tick(next, now), now), now);
  }

  /// The phone's clock ran ahead and was put right: what began on that far
  /// day begins now, with everything earned in it kept.
  static GameState _clockBack(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    final l = s.launch;
    final packEnd = ms + IslandPacks.hours * Duration.millisecondsPerHour;
    final packs = l.packUntil.values.any((v) => v > packEnd);
    if (l.pass.startMs <= ms &&
        l.openingMs <= ms &&
        l.reviewMs <= ms &&
        !packs) {
      return s;
    }
    var event = s.event;
    if (l.openingMs > ms && event?.id == GameEvents.opening(l.openingMs).id) {
      event = event!.movedTo(GameEvents.opening(ms).id, ms);
    }
    return s.copyWith(
      event: event,
      launch: l.copyWith(
        pass: l.pass.copyWith(startMs: math.min(l.pass.startMs, ms)),
        openingMs: math.min(l.openingMs, ms),
        reviewMs: math.min(l.reviewMs, ms),
        packUntil: packs
            ? Map.unmodifiable({
                for (final e in l.packUntil.entries)
                  e.key: math.min(e.value, packEnd),
              })
            : null,
      ),
    );
  }

  // ------------------------------------------------------ Opening Night

  static GameState _opening(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if (s.launch.openingMs > 0 || !OpeningNight.openAt(ms)) {
      return s;
    }
    // A festival the player is in runs out first.
    final p = s.event;
    final e = p == null ? null : GameEvents.byId(p.id);
    if (e != null && e.activeAt(ms)) return s;
    return _with(s, s.launch.copyWith(openingMs: ms));
  }

  // -------------------------------------------------------------- packs

  static GameState _packs(GameState s, DateTime now) {
    final l = s.launch;
    Map<IslandId, int>? until;
    for (final id in s.islands.visited) {
      if (l.packUntil.containsKey(id)) continue;
      until ??= {...l.packUntil};
      until[id] =
          now.millisecondsSinceEpoch +
          IslandPacks.hours * Duration.millisecondsPerHour;
    }
    return until == null
        ? s
        : _with(s, l.copyWith(packUntil: Map.unmodifiable(until)));
  }

  static bool packOffered(GameState s, IslandId id, DateTime now) =>
      !s.launch.packs.contains(id) &&
      (s.launch.packUntil[id] ?? 0) > now.millisecondsSinceEpoch;

  /// The money a pack holds: what is said is what is paid.
  static double packMoney(GameState s, IslandId id) {
    final rate = switch (id) {
      IslandId.sleepsea => SeaRules.glowRate(SeaRules.of(s)) * 60,
      IslandId.stargarden => GardenRules.dustRate(s) * 60,
      IslandId.dunes => DunesRules.bestRate(s),
    };
    return clampValue(
      math.max(IslandPacks.least[id]!, rate * IslandPacks.minutes),
    );
  }

  static GameState givePack(GameState s, IslandId id, DateTime now) {
    if (s.launch.packs.contains(id)) return s;
    // A payment that comes through on a phone whose game hasn't been there
    // yet: that island has no purse, so it pays in stars.
    if (!s.islands.visited.contains(id)) {
      return Engine.addBoost(
        ownPack(s.copyWith(stars: s.stars + IslandPacks.starsUnseen), id),
        now,
        IslandPacks.boostHours,
      );
    }
    final money = packMoney(s, id);
    final i = s.islands;
    final paid = s.copyWith(
      islands: switch (id) {
        IslandId.sleepsea => i.copyWith(
          sea: i.sea.copyWith(
            deepglow: clampValue(i.sea.deepglow + money),
            lifetimeGlow: clampValue(i.sea.lifetimeGlow + money),
          ),
        ),
        IslandId.stargarden => i.copyWith(
          garden: i.garden.copyWith(
            dust: clampValue(i.garden.dust + money),
            lifetimeDust: clampValue(i.garden.lifetimeDust + money),
          ),
        ),
        IslandId.dunes => i.copyWith(
          dunes: i.dunes.copyWith(
            sand: clampValue(i.dunes.sand + money),
            lifetimeSand: clampValue(i.dunes.lifetimeSand + money),
          ),
        ),
      },
    );
    return Engine.addBoost(ownPack(paid, id), now, IslandPacks.boostHours);
  }

  /// The look alone, which is what a restore brings back.
  static GameState ownPack(GameState s, IslandId id) => _with(
    s,
    s.launch.copyWith(packs: Set.unmodifiable({...s.launch.packs, id})),
  );
}

abstract final class PassRules {
  /// Everything done on the islands so far that counts.
  static int deeds(GameState s) =>
      s.islands.sea.dives +
      s.islands.sea.tripsDone +
      s.islands.garden.harvests +
      s.islands.dunes.handTrips;

  static GameState _with(GameState s, PassState p) =>
      s.copyWith(launch: s.launch.copyWith(pass: p));

  static int endMs(PassState p) =>
      p.startMs + NightPass.days * Duration.millisecondsPerDay;

  static bool running(GameState s) => s.launch.pass.season > 0;

  /// The season's last days, when a payment counts for the next one.
  static bool sellsNext(GameState s, DateTime now) =>
      running(s) &&
      endMs(s.launch.pass) - now.millisecondsSinceEpoch <=
          NightPass.lastDays * Duration.millisecondsPerDay;

  /// The hint that marks a season's short card as seen, while that card is
  /// due: once when a season begins, and three days before the end for
  /// whoever has the pass. Nothing else of the pass opens by itself.
  static String? card(GameState s, DateTime now) {
    final p = s.launch.pass;
    if (p.season == 0 || s.growth.level < NightPass.cardFrom) return null;
    final ms = now.millisecondsSinceEpoch;
    const day = Duration.millisecondsPerDay;
    final (key, due) = sellsNext(s, now)
        ? ('pass-end-${p.season}', p.bought && reached(p) < NightPass.steps)
        : (
            'pass-new-${p.season}',
            !p.bought && ms - p.startMs < NightPass.lastDays * day,
          );
    return due && !s.hintsSeen.contains(key) ? key : null;
  }

  /// The products to offer now, for the season they would count for.
  static List<String> offers(GameState s, DateTime now) {
    if (!running(s)) return const [];
    final p = s.launch.pass;
    final next = sellsNext(s, now);
    final midnight = next ? p.aheadMidnight > 0 : p.midnight;
    final night = next ? p.ahead > 0 : p.bought;
    return midnight
        ? const []
        : night
        ? const [NightPass.upgradeId]
        : const [NightPass.productId, NightPass.midnightId];
  }

  /// Steps reached so far (0 to 30).
  static int reached(PassState p) =>
      math.min(NightPass.steps, p.points ~/ NightPass.stepPoints);

  static bool canClaim(PassState p, int step, {bool midnight = false}) =>
      step >= 1 &&
      step <= reached(p) &&
      (midnight
          ? p.midnight && !p.midnightTaken.contains(step)
          : p.bought && !p.taken.contains(step));

  /// Rewards waiting to be taken; none without the pass.
  static int ready(GameState s) {
    final p = s.launch.pass;
    var n = 0;
    for (var i = 1; i <= reached(p); i++) {
      if (canClaim(p, i)) n++;
      if (canClaim(p, i, midnight: true)) n++;
    }
    return n;
  }

  static GameState tick(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    var next = s;
    final p = s.launch.pass;
    if (p.season == 0 || ms >= endMs(p)) {
      final first = p.season == 0;
      // What a bought pass reached but did not take is never lost.
      next = claimAll(next);
      next = _with(
        next,
        PassState(
          season: p.season + 1,
          startMs: ms,
          seen: deeds(next),
          // Bought before the first season began (a payment that came
          // through on a new phone), or paid for ahead: it counts now.
          bought: first
              ? p.bought || p.ahead > 0
              : p.ahead + p.aheadMidnight > 0,
          midnight: first
              ? p.midnight || p.aheadMidnight > 0
              : p.aheadMidnight > 0,
          ahead: first && p.bought ? p.ahead : math.max(0, p.ahead - 1),
          aheadMidnight: first && p.midnight
              ? p.aheadMidnight
              : math.max(0, p.aheadMidnight - 1),
        ),
      );
    }
    return _islands(next, now);
  }

  static GameState _islands(GameState s, DateTime now) {
    final p = s.launch.pass;
    final n = deeds(s);
    if (n == p.seen) return s;
    final day = localDayIndex(now);
    final today = day > p.day ? 0 : p.today;
    final give = p.seen < 0
        ? 0
        : math.min(
            math.max(0, n - p.seen) * NightPass.perIsland,
            NightPass.islandADay - today,
          );
    return add(
      _with(
        s,
        p.copyWith(seen: n, day: math.max(day, p.day), today: today + give),
      ),
      give,
    );
  }

  static GameState add(GameState s, int points) {
    final p = s.launch.pass;
    if (points <= 0 || p.season == 0 || p.points >= NightPass.points) return s;
    return _with(
      s,
      p.copyWith(points: math.min(NightPass.points, p.points + points)),
    );
  }

  static GameState claim(GameState s, int step, {bool midnight = false}) {
    final p = s.launch.pass;
    if (!canClaim(p, step, midnight: midnight)) return s;
    return Rewards.grant(
      _with(
        s,
        midnight
            ? p.copyWith(
                midnightTaken: Set.unmodifiable({...p.midnightTaken, step}),
              )
            : p.copyWith(taken: Set.unmodifiable({...p.taken, step})),
      ),
      NightPass.gift(step, midnight: midnight),
      Seeded.hash(p.season, step, midnight ? 607 : 606),
    );
  }

  static GameState claimAll(GameState s) {
    var next = s;
    for (var i = 1; i <= reached(s.launch.pass); i++) {
      next = claim(claim(next, i), i, midnight: true);
    }
    return next;
  }

  /// All that [claimAll] would pay, for the button.
  static Reward waiting(GameState s) {
    final p = s.launch.pass;
    var stars = 0, shards = 0, cards = 0;
    for (var i = 1; i <= reached(p); i++) {
      for (final midnight in [false, true]) {
        if (!canClaim(p, i, midnight: midnight)) continue;
        final r = NightPass.gift(i, midnight: midnight);
        stars += r.stars;
        shards += r.shards;
        cards += r.cards;
      }
    }
    return Reward(stars: stars, shards: shards, cards: cards);
  }

  /// A payment for the first row, the second, or both. A row this season
  /// already has counts for the next one: nobody pays for nothing. So does
  /// any payment in the season's last days ([sellsNext]).
  static GameState buy(
    GameState s,
    DateTime now, {
    bool night = true,
    bool midnight = false,
  }) {
    final p = s.launch.pass;
    // The upgrade joins the Night Pass it was sold for, even when a cash
    // payment clears late.
    final late = !night && p.bought && !p.midnight && p.ahead == 0;
    if (sellsNext(s, now) && !late) {
      return _with(
        s,
        p.copyWith(
          ahead: p.ahead + (night ? 1 : 0),
          aheadMidnight: p.aheadMidnight + (midnight ? 1 : 0),
        ),
      );
    }
    return _with(
      s,
      p.copyWith(
        bought: true,
        midnight: p.midnight || midnight,
        ahead: p.ahead + (night && p.bought ? 1 : 0),
        aheadMidnight: p.aheadMidnight + (midnight && p.midnight ? 1 : 0),
      ),
    );
  }
}

/// When to ask for a review on the store: after something lovely, a month
/// apart at least, and never for a reward.
abstract final class ReviewRules {
  static const int everyDays = 30;

  /// The first island, or a town of ten levels: it may be asked soon.
  static GameState happy(GameState before, GameState s, DateTime now) {
    final arrived =
        before.islands.visited.isEmpty && s.islands.visited.isNotEmpty;
    final grown = before.growth.level < 10 && s.growth.level >= 10;
    if (!arrived && !grown) return s;
    final l = s.launch;
    final since = now.millisecondsSinceEpoch - l.reviewMs;
    if (l.reviewDue ||
        (l.reviewMs > 0 && since < everyDays * Duration.millisecondsPerDay)) {
      return s;
    }
    return s.copyWith(launch: l.copyWith(reviewDue: true));
  }

  static bool due(GameState s) =>
      s.launch.reviewDue && Tuning.review.value >= 1;

  static GameState asked(GameState s, DateTime now) => s.copyWith(
    launch: s.launch.copyWith(
      reviewDue: false,
      reviewMs: now.millisecondsSinceEpoch,
    ),
  );
}

/// The day 3 and day 10 questions.
abstract final class SurveyRules {
  /// The survey to offer now, if any: only the latest one due.
  static int? due(GameState s, DateTime now) {
    if (Tuning.surveys.value < 1 || s.tutorialStep < GameState.tutorialDone) {
      return null;
    }
    final day = IslandRules.day(s, now);
    for (final d in Surveys.days.reversed) {
      if (day >= d) return s.launch.surveys.contains(d) ? null : d;
    }
    return null;
  }

  static GameState done(GameState s, int day, {required bool answered}) {
    if (!Surveys.days.contains(day) || s.launch.surveys.contains(day)) return s;
    return s.copyWith(
      stars: s.stars + (answered ? Surveys.stars : 0),
      launch: s.launch.copyWith(
        surveys: Set.unmodifiable({...s.launch.surveys, day}),
      ),
    );
  }
}

/// The steps every new player should come to, in the order they usually
/// do: where the numbers say people stop (1.6 launch).
abstract final class Funnel {
  static final Map<String, bool Function(GameState)> steps = {
    'tutorial_done': (s) => s.tutorialStep >= GameState.tutorialDone,
    'first_helper': (s) => s.looms.any((l) => l.hasHelper),
    'loomworks': (s) => UnlockRules.isOpen(s, 'works'),
    'play_30_min': (s) => s.stats.playSeconds >= 1800,
    'town_5': (s) => s.growth.level >= 5,
    'town_10': (s) => s.growth.level >= 10,
    'sleepsea': (s) => s.islands.visited.contains(IslandId.sleepsea),
    'first_dive': (s) => s.islands.sea.dives >= 1,
    'pass_step_5': (s) => PassRules.reached(s.launch.pass) >= 5,
    'town_20': (s) => s.growth.level >= 20,
    'stargarden': (s) => s.islands.visited.contains(IslandId.stargarden),
    'dunes': (s) => s.islands.visited.contains(IslandId.dunes),
  };

  static Set<String> reached(GameState s) => {
    for (final e in steps.entries)
      if (e.value(s)) e.key,
  };
}
