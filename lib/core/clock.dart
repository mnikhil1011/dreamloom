import 'dart:math' as math;

/// Source of the current time. The engine never reads the clock itself; the
/// app passes times in, so tests can use [FakeClock].
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

class FakeClock implements Clock {
  FakeClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration d) => _now = _now.add(d);

  void set(DateTime value) => _now = value;
}

/// Source of randomness, injectable for deterministic tests.
abstract interface class RandomSource {
  /// A value in [0, 1).
  double nextDouble();
}

class DartRandomSource implements RandomSource {
  DartRandomSource([int? seed]) : _random = math.Random(seed);

  final math.Random _random;

  @override
  double nextDouble() => _random.nextDouble();
}

/// Always returns the same value; handy for tests.
class FixedRandomSource implements RandomSource {
  const FixedRandomSource(this.value);

  final double value;

  @override
  double nextDouble() => value;
}

/// Day number used for daily resets, based on the player's local date.
int localDayIndex(DateTime time) {
  final local = time.toLocal();
  return DateTime.utc(
        local.year,
        local.month,
        local.day,
      ).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}
