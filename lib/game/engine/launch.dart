import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/events.dart';
import '../../config/islands.dart';
import '../../config/night_pass.dart';
import '../../config/packs.dart';
import '../../core/clock.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import '../model/launch_state.dart';
import 'dunes.dart';
import 'engine.dart';
import 'seeded.dart';
import 'sleepsea.dart';
import 'stargarden.dart';

/// The launch extras (1.6): the Night Pass, the island packs and when a
/// player's Opening Night begins.
abstract final class LaunchRules {
  static GameState _with(GameState s, LaunchState l) => s.copyWith(launch: l);

  static GameState tick(GameState s, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return s;
    return _opening(_packs(PassRules.tick(s, now), now), now);
  }

  // ------------------------------------------------------ Opening Night

  static GameState _opening(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if (s.launch.openingMs > 0 ||
        !OpeningNight.openAt(ms) ||
        s.stats.playSeconds < OpeningNight.afterSeconds) {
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

  /// Steps reached so far (0 to 30).
  static int reached(PassState p) =>
      math.min(NightPass.steps, p.points ~/ NightPass.stepPoints);

  static bool canClaim(PassState p, int step, {bool paid = false}) =>
      step >= 1 &&
      step <= reached(p) &&
      (paid
          ? NightPass.paidOn && p.bought && !p.paid.contains(step)
          : !p.free.contains(step));

  /// Rewards waiting to be taken.
  static int ready(GameState s) {
    final p = s.launch.pass;
    var n = 0;
    for (var i = 1; i <= reached(p); i++) {
      if (canClaim(p, i)) n++;
      if (canClaim(p, i, paid: true)) n++;
    }
    return n;
  }

  static GameState tick(GameState s, DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    var next = s;
    final p = s.launch.pass;
    if (p.season == 0 || ms >= endMs(p)) {
      // What was reached but not taken is never lost.
      next = claimAll(next);
      next = _with(
        next,
        PassState(season: p.season + 1, startMs: ms, seen: deeds(next)),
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

  static GameState claim(GameState s, int step, {bool paid = false}) {
    final p = s.launch.pass;
    if (!canClaim(p, step, paid: paid)) return s;
    return Rewards.grant(
      _with(
        s,
        paid
            ? p.copyWith(paid: Set.unmodifiable({...p.paid, step}))
            : p.copyWith(free: Set.unmodifiable({...p.free, step})),
      ),
      paid ? NightPass.paid(step) : NightPass.free(step),
      Seeded.hash(p.season, step, paid ? 607 : 606),
    );
  }

  static GameState claimAll(GameState s) {
    var next = s;
    for (var i = 1; i <= reached(s.launch.pass); i++) {
      next = claim(claim(next, i), i, paid: true);
    }
    return next;
  }

  /// All that [claimAll] would pay, for the button.
  static Reward waiting(GameState s) {
    final p = s.launch.pass;
    var stars = 0, shards = 0, cards = 0;
    for (var i = 1; i <= reached(p); i++) {
      for (final paid in [false, true]) {
        if (!canClaim(p, i, paid: paid)) continue;
        final r = paid ? NightPass.paid(i) : NightPass.free(i);
        stars += r.stars;
        shards += r.shards;
        cards += r.cards;
      }
    }
    return Reward(stars: stars, shards: shards, cards: cards);
  }

  static GameState buy(GameState s) =>
      s.launch.pass.bought ? s : _with(s, s.launch.pass.copyWith(bought: true));
}
