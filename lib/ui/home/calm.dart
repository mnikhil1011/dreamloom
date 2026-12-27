import 'package:flutter/foundation.dart';

import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';

/// What a beginner sees when (1.8): nothing shows before it is of use.
/// The first minutes are the town, the light it pays and Luma's finger;
/// bars, buttons and news come one by one. Whoever has played on (Town
/// Level [settledAt], or the Loomworks) has everything, whatever the
/// version they come from.
abstract final class Calm {
  /// Luma still leads the way.
  static bool learning(GameState g) => g.tutorialStep < GameState.tutorialDone;

  static bool _settled(GameState g) =>
      g.growth.level >= settledAt ||
      g.town > 0 ||
      UnlockRules.isOpen(g, 'works');

  static const int settledAt = 6;

  /// The places along the bottom, by tab (HomeTabs), as they stand: none
  /// while learning, then the town, what to build and upgrade and the
  /// helpers, then the Shop.
  static List<int> dock(GameState g) => learning(g)
      ? const []
      : _settled(g)
      ? const [0, 3, 1, 2, 4]
      : const [0, 3, 1, 2];

  /// The stock numbers in a row under the counter: the piles in the town
  /// tell a beginner the same.
  static bool numbers(GameState g) => !learning(g) && _settled(g);

  /// "More" on a building's card.
  static bool cardMore(GameState g) => debugAll || numbers(g);

  /// The Journal: once the town has grown, or something in it was opened.
  static bool journal(GameState g) => debugAll || numbers(g);

  /// Tests of the menus' insides show their buttons on any save.
  @visibleForTesting
  static bool debugAll = false;

  /// Helper cards: from day 3, when the helpers themselves are friends.
  static bool cards(GameState g, DateTime now) =>
      debugAll || FirstDays.day(g, now, 3);

  /// Town news, achievements, and the wreck on the shore: a second story, for when the
  /// first one is understood.
  static bool news(GameState g) => numbers(g);
}
