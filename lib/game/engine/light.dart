import 'dart:math' as math;

import '../../config/growth.dart';
import '../model/game_state.dart';
import 'engine.dart';

/// Dreamlight for gems (1.9.1): bags of it in the Shop, and exactly what is
/// missing wherever a price is out of reach. Both cost what the time to earn
/// it would, by the same table as hurrying a builder.
abstract final class LightRules {
  /// Hours of income in each bag of the Shop.
  static const List<double> bags = [1, 8, 24];

  static double _income(GameState s, DateTime now) =>
      math.max(1, Engine.rewardIncome(s, now));

  static double bag(GameState s, int i, DateTime now) =>
      _income(s, now) * bags[i] * 3600;

  static int bagGems(int i) => Builders.gemsFor(bags[i] * 3600);

  static GameState buyBag(GameState s, int i, DateTime now) =>
      _buy(s, bag(s, i, now), bagGems(i));

  /// Gems for [missing] dreamlight; at least one.
  static int fillGems(GameState s, double missing, DateTime now) =>
      Builders.gemsFor(math.max(1, missing / _income(s, now)));

  /// Further away than this many hours of income gems are not offered:
  /// something nearer is the better buy.
  static const double farHours = 24;

  /// The gems that finish [cost] now, for its button; null when it can be
  /// paid already or is too far away.
  static int? shortGems(GameState s, double cost, DateTime now) {
    final missing = cost - s.dreamlight;
    return missing <= 0 || missing > _income(s, now) * 3600 * farHours
        ? null
        : fillGems(s, missing, now);
  }

  /// Pays gems so that the player has [cost].
  static GameState fill(GameState s, double cost, DateTime now) {
    // A hair more, so that rounding never leaves it short.
    final missing = cost - s.dreamlight;
    return missing <= 0
        ? s
        : _buy(s, missing * (1 + 1e-9), fillGems(s, missing, now));
  }

  static GameState _buy(GameState s, double light, int gems) => gems > s.stars
      ? s
      : Engine.addEarnings(s.copyWith(stars: s.stars - gems), light);
}
