/// Town Level, builders, build times, prices and gem skips (1.9). The town
/// is never wiped: everything opens at a Town Level and is bought with
/// dreamlight, and prices are written as time of income at that level, so
/// one table ([TownLevels.income]) sets them all.
library;

import 'dart:math' as math;

/// A point of a line drawn through a few known values.
typedef Point = (double, double);

/// The value at [x] on straight lines between [points] (sorted); flat past
/// the ends. With [log] the lines are straight on a logarithmic scale.
double lerpPoints(List<Point> points, double x, {bool log = false}) {
  if (x <= points.first.$1) return points.first.$2;
  for (var i = 1; i < points.length; i++) {
    final (x1, y1) = points[i];
    if (x > x1) continue;
    final (x0, y0) = points[i - 1];
    final t = (x - x0) / (x1 - x0);
    return log ? y0 * math.pow(y1 / y0, t).toDouble() : y0 + (y1 - y0) * t;
  }
  return points.last.$2;
}

abstract final class TownLevels {
  /// About the level a loom that opens at [opens] has in a town of
  /// [level]: what an old save's looms are brought to.
  static int usualLoom(int level, int opens) =>
      ((level - opens) * 4 + 1).clamp(1, 200);

  static const int max = 60;

  /// Dreamlight spent, in seconds of the town's income, that fills the bar
  /// of each level. Level 10 is a brake on purpose: the first evening ends
  /// there, and the next day still has places to open.
  static List<Point> steps = const [
    (1, 270),
    (2, 451),
    (3, 653),
    (5, 678),
    (7, 849),
    (9, 2499),
    (10, 15922),
    (11, 20500),
    (12, 14500),
    (15, 15747),
    (20, 46463),
    (25, 39661),
    (30, 1.1e+5),
    (40, 7.0e+5),
    (45, 9.0e+5),
    (50, 1.2e+6),
    (60, 1.1e+7),
  ];

  static double step(int level) => lerpPoints(steps, level.toDouble());

  /// Small gifts to the bar, in levels.
  static const double perBuilding = 0.1;
  static const double perLook = 0.05;
  static const double perMission = 0.02;
  static const double perDaily = 0.05;

  /// Well rested: every hour away after the first [restAfter] saves up this
  /// much of a level, up to
  /// [restMost]. While it lasts, spending fills the bar twice as fast. So
  /// three short visits a day keep up with many long ones.
  static const double restPerHour = 1 / 20;
  static const double restAfter = 3;
  static const double restMost = 0.4;
  static const int restFrom = 11;

  /// What a town makes a second when it reaches a level, as the simulator
  /// plays it (tool/calibrate.dart prints this table). Prices follow it.
  static List<Point> income = const [
    (1, 1.0),
    (2, 10.9),
    (3, 175),
    (4, 1229),
    (5, 2900),
    (6, 24061),
    (7, 34422),
    (8, 130000.0),
    (9, 280000.0),
    (10, 810000.0),
    (11, 1.9e+7),
    (12, 1.4e+8),
    (13, 3.5e+8),
    (15, 1.3e+10),
    (17, 1.5e+11),
    (19, 3.2e+12),
    (22, 2.5e+13),
    (25, 6.5e+14),
    (28, 2.0e+15),
    (30, 2.4e+15),
    (35, 6.6e+22),
    (40, 2.6e+27),
    (45, 1.3e+33),
    (50, 1.6e+34),
    (60, 5.3e+36),
  ];

  static double incomeAt(num level) =>
      lerpPoints(income, level.toDouble(), log: true);

  /// What a new building costs, in seconds of income at its level.
  static const List<Point> _price = [
    (1, 20),
    (5, 60),
    (10, 150),
    (15, 360),
    (20, 720),
    (30, 1800),
    (40, 4500),
    (45, 7200),
    (60, 18000),
  ];

  /// The price of a building that opens at [level].
  static double price(num level) =>
      _round(incomeAt(level) * lerpPoints(_price, level.toDouble()));

  /// Two digits are enough for a price tag.
  static double _round(double v) {
    if (v <= 0 || !v.isFinite) return v;
    final unit = math
        .pow(10, math.max(0, (math.log(v) / math.ln10).floor() - 1))
        .toDouble();
    return (v / unit).roundToDouble() * unit;
  }

  /// Dream shards for reaching [level].
  static int shards(int level) => 6 + 2 * level;

  /// Gems are rare (1.9.1): some at every fifth level.
  static int gemsAt(int level) => level % 5 == 0 ? 3 : 0;
}

/// What builders do and how long it takes.
abstract final class Builders {
  /// How many work from the start, and at most.
  static const int start = 2;
  static const int most = 5;

  /// The third comes by itself at this Town Level.
  static const int freeThirdAt = 20;

  /// Gems for the third, the fourth and the fifth.
  static const Map<int, int> gems = {3: 250, 4: 600, 5: 1200};

  /// Seconds for a new building, by the Town Level it opens at.
  static const List<Point> _build = [
    (1, 15),
    (3, 45),
    (5, 120),
    (8, 300),
    (10, 600),
    (15, 1800),
    (30, 2 * 3600),
    (45, 5 * 3600),
    (60, 9 * 3600),
  ];

  /// Seconds for a new look, by the Town Level now. Before
  /// [looksTakeTimeAt] a look is there at once.
  static const int looksTakeTimeAt = 8;
  static const List<Point> _look = [
    (8, 240),
    (15, 1200),
    (30, 4500),
    (45, 4 * 3600),
    (60, 6 * 3600),
  ];

  /// The very first build shows what builders do, almost at once.
  static const int quickBuilds = 1;
  static const double quickSeconds = 8;

  static double buildSeconds(int level) => lerpPoints(_build, level.toDouble());

  static double lookSeconds(int townLevel) =>
      townLevel < looksTakeTimeAt ? 0 : lerpPoints(_look, townLevel.toDouble());

  /// Gems to finish now what has this long to go: nothing for the
  /// last moments.
  static const double freeSeconds = 10;
  static const List<Point> _skip = [
    (10, 1),
    (60, 2),
    (5 * 60, 4),
    (15 * 60, 7),
    (3600, 20),
    (4 * 3600, 60),
    (8 * 3600, 100),
    (12 * 3600, 140),
  ];

  static int skipGems(double seconds) =>
      seconds <= freeSeconds ? 0 : gemsFor(seconds);

  /// What [seconds] of time are worth in gems: of building, and of the
  /// town's income (light.dart).
  static int gemsFor(double seconds) => seconds <= _skip.last.$1
      ? lerpPoints(_skip, seconds).ceil()
      : (_skip.last.$2 * seconds / _skip.last.$1).ceil();

  /// An ad takes this much off a build.
  static const double adSeconds = 1800;
  static const int adsPerBuild = 4;
  static const int adsPerDay = 12;

  /// Moon tea: every builder ten times as fast for an hour.
  static const int teaGems = 150;
  static const double teaSpeed = 10;
  static const double teaSeconds = 3600;
}
