import 'dart:math' as math;

import '../../config/diary.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import 'first_days.dart';

/// The Dream Diary's pages: one each new day the player comes back.
abstract final class DiaryRules {
  static int pages(GameState s) => math.min(s.venues.diary, Diary.pages.length);

  /// Whether someone has a dream to tell. Never on the first day, once a
  /// day after that; a day missed loses nothing.
  static bool due(GameState s, DateTime now) =>
      pages(s) < Diary.pages.length &&
      FirstDays.day(s, now, 2) &&
      localDayIndex(now) != s.venues.diaryDay;

  static GameState turn(GameState s, DateTime now) => !due(s, now)
      ? s
      : s.copyWith(
          venues: s.venues.copyWith(
            diary: pages(s) + 1,
            diaryDay: localDayIndex(now),
          ),
        );

  /// The diary's share of all the town makes.
  static double bonus(GameState s) => 1 + Diary.pageBonus * pages(s);
}
