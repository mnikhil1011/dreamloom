import '../../config/folk.dart';
import '../../config/islands.dart';
import '../../config/saga.dart';
import '../model/game_state.dart';
import 'growth.dart';
import 'trade.dart';

/// The season's story: which scene is next, and whether it can be told.
abstract final class SagaRules {
  /// Scenes heard; they come one after the other.
  static int heard(GameState s) => s.islands.saga.clamp(0, Saga.scenes.length);

  static bool over(GameState s) => heard(s) >= Saga.scenes.length;

  /// The scene that waits to be told, or null.
  static SagaScene? waiting(GameState s) {
    if (over(s) || s.tutorialStep < GameState.tutorialDone) return null;
    final next = Saga.scenes[heard(s)];
    if (GrowthRules.level(s) < next.townLevel) return null;
    if (next.visited case final p? when !s.islands.visited.contains(p)) {
      return null;
    }
    if (next.landmark case (final p, final level)
        when !TradeRules.shows(s, p) || TradeRules.level(s, p) < level) {
      return null;
    }
    if (next.teller case final f?) {
      final def = FolkBook.of(f);
      final here = switch (def.station) {
        final st? => s.station(st).keeper,
        null => s.islands.visited.contains(def.home),
      };
      if (!here) return null;
    }
    return next;
  }

  /// Whether [f] has a scene to tell; null asks for the Great Loom.
  static bool tells(GameState s, Folk? f) => switch (waiting(s)) {
    final w? => w.teller == f,
    null => false,
  };

  /// Whether a scene waits at [place]; those at the Loom are on the map.
  static bool waitsAt(GameState s, IslandId? place) => switch (waiting(s)) {
    SagaScene(:final teller?) => FolkBook.of(teller).home == place,
    _ => false,
  };

  /// The scene was heard (or skipped): on to the next.
  static GameState hear(GameState s) {
    if (waiting(s) == null) return s;
    final n = heard(s) + 1;
    return s.copyWith(
      stars: s.stars + (n == Saga.scenes.length ? Saga.lastGems : Saga.gems),
      islands: s.islands.copyWith(saga: n),
    );
  }
}
