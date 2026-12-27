import 'dart:math' as math;

/// The real moon over the player's window, worked out on the phone (1.9):
/// no server, no permission. New and full moons are right to a few
/// minutes (Jean Meeus, Astronomical Algorithms, chapter 49), which is
/// plenty for "tonight".
abstract final class Moon {
  static const double _month = 29.530588861;

  /// Noon of 1 January 2000, where the counting of moons starts.
  static final double _epochMs = DateTime.utc(
    2000,
    1,
    1,
    12,
  ).millisecondsSinceEpoch.toDouble();

  static double _sin(double degrees) => math.sin(degrees * math.pi / 180);

  /// The moment of new moon [k] (whole) or the full moon after it (k + ½).
  static DateTime _at(double k) {
    final full = k != k.floorToDouble();
    final t = k / 1236.85;
    final e = 1 - 0.002516 * t;
    final sun = 2.5534 + 29.10535670 * k;
    final moon = 201.5643 + 385.81693528 * k + 0.0107582 * t * t;
    final f = 160.7108 + 390.67050284 * k - 0.0016118 * t * t;
    // Days after noon of 1 January 2000.
    final days =
        5.09766 +
        _month * k +
        0.00015437 * t * t +
        (full ? -0.40614 : -0.40720) * _sin(moon) +
        (full ? 0.17302 : 0.17241) * e * _sin(sun) +
        0.0161 * _sin(2 * moon) +
        0.0104 * _sin(2 * f) +
        0.0074 * e * _sin(moon - sun) -
        0.00515 * e * _sin(moon + sun) +
        0.00208 * e * e * _sin(2 * sun) -
        0.00111 * _sin(moon - 2 * f) -
        0.00057 * _sin(moon + 2 * f) +
        0.00056 * e * _sin(2 * moon + sun) -
        0.00042 * _sin(3 * moon) +
        0.00042 * e * _sin(sun + 2 * f) +
        0.00038 * e * _sin(sun - 2 * f) -
        0.00024 * e * _sin(2 * moon - sun);
    // Astronomers' clocks run about 70 seconds ahead of ours.
    return DateTime.fromMillisecondsSinceEpoch(
      (_epochMs + days * Duration.millisecondsPerDay - 70000).round(),
      isUtc: true,
    );
  }

  static double _moons(DateTime t) =>
      (t.millisecondsSinceEpoch - _epochMs) /
      Duration.millisecondsPerDay /
      _month;

  /// The new or full moon nearest to [t].
  static DateTime nearest(DateTime t, {required bool full}) {
    final about = _moons(t).round();
    final shift = full ? 0.5 : 0.0;
    DateTime? best;
    for (var i = -2; i <= 2; i++) {
      final m = _at(about + i + shift);
      if (best == null || m.difference(t).abs() < best.difference(t).abs()) {
        best = m;
      }
    }
    return best!;
  }

  /// The first new or full moon at or after [t].
  static DateTime next(DateTime t, {required bool full}) {
    final about = _moons(t).floor();
    final shift = full ? 0.5 : 0.0;
    for (var i = -2; ; i++) {
      final m = _at(about + i + shift);
      if (!m.isBefore(t)) return m;
    }
  }

  /// How far the moon is through its month at [t]: 0 new, 0.25 first
  /// quarter, 0.5 full, 0.75 last quarter.
  static double phase(DateTime t) {
    final after = next(t, full: false);
    final before = nearest(
      after.subtract(const Duration(days: 29, hours: 12)),
      full: false,
    );
    final full = next(before, full: true);
    double part(DateTime a, DateTime b) =>
        t.difference(a).inSeconds / b.difference(a).inSeconds;
    final p = t.isBefore(full)
        ? part(before, full) / 2
        : 0.5 + part(full, after) / 2;
    return p.clamp(0.0, 1.0);
  }

  /// The lit part of the disc, 0 to 1.
  static double light(double phase) => (1 - math.cos(phase * 2 * math.pi)) / 2;

  static const List<String> names = [
    'New moon',
    'Waxing crescent',
    'First quarter',
    'Waxing moon',
    'Full moon',
    'Waning moon',
    'Last quarter',
    'Waning crescent',
  ];

  static String name(double phase) => names[(phase * 8).round() % 8];

  /// The local day whose night is nearest to the new or full moon
  /// [instant]: a full moon at four in the morning belongs to the evening
  /// before.
  static DateTime nightOf(DateTime instant) {
    final l = instant.toLocal();
    final day = l.hour < 12 ? l.day - 1 : l.day;
    return DateTime(l.year, l.month, day);
  }
}
