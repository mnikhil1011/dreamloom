import 'package:flutter/foundation.dart';

import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';

/// What a beginner sees when (1.8): nothing shows before it is of use.
/// The lessons are the town, the light it pays and Luma's finger; right
/// after them every number, button and shop is there (2.0). Only news and
/// the second story wait for Town Level [settledAt] or the Loomworks.
abstract final class Calm {
  /// Luma still leads the way.
  static bool learning(GameState g) => g.tutorialStep < GameState.tutorialDone;

  static bool _settled(GameState g) =>
      g.growth.level >= settledAt ||
      g.town > 0 ||
      UnlockRules.isOpen(g, 'works');

  static const int settledAt = 6;

  /// The places along the bottom, by tab (HomeTabs), as they stand: none
  /// while learning, then all of them, the Shop too (1.9.1).
  static List<int> dock(GameState g) =>
      learning(g) ? const [] : const [0, 3, 1, 2, 4];

  /// Everything beyond the first steps (FlowStrip shows from the start).
  static bool numbers(GameState g) => !learning(g);

  /// "More" on a building's card.
  static bool cardMore(GameState g) => debugAll || numbers(g);

  /// The Journal.
  static bool journal(GameState g) => debugAll || numbers(g);

  /// Tests of the menus' insides show their buttons on any save.
  @visibleForTesting
  static bool debugAll = false;

  /// Helper cards: from day 3, when the helpers themselves are friends.
  static bool cards(GameState g, DateTime now) =>
      debugAll || FirstDays.day(g, now, 3);

  /// Town news, achievements, and the wreck on the shore: a second story, for when the
  /// first one is understood.
  static bool news(GameState g) => !learning(g) && _settled(g);
}
