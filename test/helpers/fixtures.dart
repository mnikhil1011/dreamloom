import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// A fixed start time used across tests (local midday avoids day-boundary
/// surprises in any time zone).
final DateTime t0 = DateTime(2027, 3, 10, 12);

int ms(DateTime t) => t.millisecondsSinceEpoch;

/// A new game at [t0] with the tutorial finished.
GameState freshGame({DateTime? at}) {
  final now = at ?? t0;
  return Engine.skipTutorial(GameState.initial(ms(now)), now);
}

/// A game where every loom is owned at [level], optionally with helpers.
GameState gameWithLooms({
  int level = 1,
  bool helpers = false,
  int upgrades = 0,
  double dreamlight = 0,
  int moonstones = 0,
  DateTime? at,
}) {
  final base = freshGame(at: at);
  return base.copyWith(
    dreamlight: dreamlight,
    moonstones: moonstones,
    looms: [
      for (var i = 0; i < Balance.looms.length; i++)
        LoomState(level: level, hasHelper: helpers, upgrades: upgrades),
    ],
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
  return base.copyWith(
    dreamlight: dreamlight,
    looms: [
      for (var i = 0; i < Balance.looms.length; i++)
        i == index
            ? LoomState(level: level, hasHelper: helper)
            : const LoomState(),
    ],
  );
}
