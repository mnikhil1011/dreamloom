import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../core/clock.dart';
import '../model/game_state.dart';
import 'first_days.dart';
import 'perks.dart';

/// Lucid moments: a rare tappable sparkle. Tapping it multiplies all
/// income for a short while.
abstract final class LucidMoments {
  static double minGapSeconds(GameState s) =>
      Lucid.minSeconds * Perks.value(s, PerkEffect.lucidFrequency);

  static double maxGapSeconds(GameState s) =>
      Lucid.maxSeconds * Perks.value(s, PerkEffect.lucidFrequency);

  static int _gapMs(GameState s, RandomSource rng) {
    final min = minGapSeconds(s);
    final span = maxGapSeconds(s) - min;
    return ((min + span * rng.nextDouble().clamp(0.0, 1.0)) * 1000).round();
  }

  static double multiplierValue(GameState s) =>
      Lucid.multiplier + Perks.value(s, PerkEffect.lucidMultiplierAdd);

  static double durationSeconds(GameState s) =>
      Lucid.durationSeconds + Perks.value(s, PerkEffect.lucidDurationAdd);

  static bool visible(GameState s, DateTime now) =>
      now.millisecondsSinceEpoch < s.lucid.visibleUntilMs;

  static bool active(GameState s, DateTime now) =>
      now.millisecondsSinceEpoch < s.lucid.endMs;

  static Duration remaining(GameState s, DateTime now) => Duration(
    milliseconds: math.max(0, s.lucid.endMs - now.millisecondsSinceEpoch),
  );

  /// Income multiplier at [nowMs]: the lucid bonus while it runs, else 1.
  static double multiplierAt(GameState s, int nowMs) =>
      nowMs < s.lucid.endMs ? multiplierValue(s) : 1;

  /// Schedules, shows and hides lucid moments. Same state when nothing
  /// changes.
  static GameState tick(GameState s, DateTime now, RandomSource rng) {
    if (s.lucid.nextMs == 0 && !FirstDays.lucid(s)) return s;
    final ms = now.millisecondsSinceEpoch;
    final l = s.lucid;
    final maxGapMs = (maxGapSeconds(s) * 1000).round();
    final visibleMs = (Lucid.visibleSeconds * 1000).round();
    // First run, or the clock moved back so far that the schedule is
    // meaningless: schedule from now.
    if (l.nextMs == 0 || l.nextMs - ms > maxGapMs + visibleMs) {
      return s.copyWith(
        lucid: LucidState(
          nextMs: ms + _gapMs(s, rng),
          endMs: math.min(l.endMs, ms + (durationSeconds(s) * 1000).round()),
        ),
      );
    }
    if (l.visibleUntilMs - ms > visibleMs) {
      return s.copyWith(lucid: l.copyWith(visibleUntilMs: ms + visibleMs));
    }
    // Likewise a running bonus can't last longer than a fresh one.
    final durationMs = (durationSeconds(s) * 1000).round();
    if (l.endMs - ms > durationMs) {
      return s.copyWith(lucid: l.copyWith(endMs: ms + durationMs));
    }
    if (ms < l.nextMs) return s;
    // Due: show one and schedule the next after it fades.
    return s.copyWith(
      lucid: l.copyWith(
        visibleUntilMs: ms + visibleMs,
        nextMs: ms + visibleMs + _gapMs(s, rng),
      ),
    );
  }

  /// Taps the visible lucid moment: the bonus starts (or restarts) now.
  static GameState tap(GameState s, DateTime now) {
    if (!visible(s, now)) return s;
    final ms = now.millisecondsSinceEpoch;
    return s.copyWith(
      lucid: s.lucid.copyWith(
        visibleUntilMs: ms,
        endMs: ms + (durationSeconds(s) * 1000).round(),
      ),
      stats: s.stats.copyWith(lucidCaught: s.stats.lucidCaught + 1),
    );
  }
}
