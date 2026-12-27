import '../model/game_state.dart';
import 'engine.dart';
import 'islands.dart';

/// When a part of the game is first heard of (1.8): the first evening is
/// the town and its story, the rest comes over the next days. A town of
/// fifteen levels has it all.
abstract final class FirstDays {
  static const int _grownLevel = 15;

  static bool _grown(GameState s) =>
      s.growth.level >= _grownLevel || s.town > 0;

  /// Day [n] since install has come.
  static bool day(GameState s, DateTime now, int n) =>
      _grown(s) ||
      s.installMs.abs() < 8640000000000000 && IslandRules.day(s, now) >= n;

  /// The Night Pass, offers and the Opening Night festival.
  static bool extras(GameState s, DateTime now) => day(s, now, 2);

  /// Nightmares come from the Nightmare Edge.
  static bool nightmares(GameState s) => UnlockRules.isOpen(s, 'edge');

  /// Golden lucid bubbles, from the third chapter.
  static bool lucid(GameState s) => _grown(s) || GoalRules.chapter(s) >= 2;
}
