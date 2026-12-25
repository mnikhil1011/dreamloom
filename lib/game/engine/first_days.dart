import '../model/game_state.dart';
import 'engine.dart';
import 'islands.dart';

/// When a part of the game is first heard of (1.8): the first evening is
/// the town and its story, the rest comes over the next days. Whoever has
/// greeted a Dawn has it all.
abstract final class FirstDays {
  /// Day [n] since install has come.
  static bool day(GameState s, DateTime now, int n) =>
      s.dawnCount > 0 ||
      s.town > 0 ||
      s.installMs.abs() < 8640000000000000 && IslandRules.day(s, now) >= n;

  /// The Night Pass, offers and the Opening Night festival.
  static bool extras(GameState s, DateTime now) => day(s, now, 2);

  /// Nightmares come from the Nightmare Edge.
  static bool nightmares(GameState s) =>
      s.dawnCount > 0 || s.town > 0 || UnlockRules.isOpen(s, 'edge');

  /// Golden lucid bubbles, from the third chapter.
  static bool lucid(GameState s) =>
      s.dawnCount > 0 || s.town > 0 || GoalRules.chapter(s) >= 2;
}
