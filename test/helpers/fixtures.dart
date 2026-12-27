import 'package:dreamloom/config/towns.dart';

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// A fixed start time used across tests (local midday avoids day-boundary
/// surprises in any time zone).
final DateTime t0 = DateTime(2027, 3, 10, 12);

/// What the Village adds to everything it makes.
const double home = Towns.hearthIncome;

/// What the ranks of a town of ten levels ([withTown]) add to the looms.
const double grown = 1.06;

int ms(DateTime t) => t.millisecondsSinceEpoch;

/// A new game at [t0] with the tutorial finished.
GameState freshGame({DateTime? at}) {
  final now = at ?? t0;
  // Without the gift of gems, so tests can count.
  return Engine.skipTutorial(
    GameState.initial(ms(now)),
    now,
  ).copyWith(stars: 0);
}

/// A game where every loom is owned at [level], optionally with helpers.
GameState gameWithLooms({
  int level = 1,
  bool helpers = false,
  double dreamlight = 0,
  int moonstones = 0,
  DateTime? at,
}) {
  final base = freshGame(at: at);
  return withTown(
    base.copyWith(
      dreamlight: dreamlight,
      moonstones: moonstones,
      looms: [
        for (var i = 0; i < Balance.looms.length; i++)
          LoomState(level: level, hasHelper: helpers),
      ],
    ),
  );
}

/// Only loom [index] is owned (at [level]).
GameState gameWithOneLoom(
  int index, {
  int level = 1,
  bool helper = false,
  double dreamlight = 0,
  DateTime? at,
}) {
  final base = freshGame(at: at);
  return withTown(
    base.copyWith(
      dreamlight: dreamlight,
      looms: [
        for (var i = 0; i < Balance.looms.length; i++)
          i == index
              ? LoomState(level: level, hasHelper: helper)
              : const LoomState(),
      ],
    ),
  );
}

/// Unlocks that make a test town work like the town before stations:
/// the Post, keepers, lucid moments (Lantern Workshop) and commissions
/// (Request Board). The districts that change income (Loomworks, Market,
/// Nightmare Edge) stay closed unless a test reaches them.
const Set<String> classicUnlocks = {
  'well',
  'loom',
  'post',
  'well_keeper',
  'loom_helper',
  'postmaster',
  'lantern',
  'board',
};

/// [s] with the Post built and the well and Post fitted to its looms (so
/// the looms are the bottleneck, as before stations). With [keepers] (by
/// default: when any loom has a helper) the Well-keeper and Postmaster are
/// hired, so helper looms earn on their own exactly as before.
GameState withTown(GameState s, {bool? keepers}) {
  final hire = keepers ?? s.looms.any((l) => l.hasHelper);
  var next = s.copyWith(
    unlocked: {...s.unlocked, ...classicUnlocks},
    // As grown as a town with these buildings is.
    growth: s.growth.copyWith(town: math.max(s.growth.town, 10)),
  );
  next = next
      .withStation(
        StationId.well,
        next.well.copyWith(keeper: hire, keeperLevel: hire ? 1 : 0),
      )
      .withStation(
        StationId.post,
        next.post.copyWith(
          level: 1,
          carriers: Stations.startCarriers,
          keeper: hire,
          keeperLevel: hire ? 1 : 0,
        ),
      );
  final fit = Pipeline.fitLevels(next);
  next = next
      .withStation(StationId.well, next.well.copyWith(level: fit.well))
      .withStation(StationId.post, next.post.copyWith(level: fit.post));
  return next.withStation(
    StationId.well,
    next.well.copyWith(stock: Pipeline.wellCap(next)),
  );
}
