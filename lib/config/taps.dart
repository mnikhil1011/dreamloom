/// The tap boost (1.9), in place of cheers: a tap on a building someone
/// works in hurries it for a moment, only while the game is open.
abstract final class Taps {
  /// Each tap adds this share of speed, for [seconds] (longer with the
  /// tea house), up to [most] taps at once.
  static const double bonus = 0.1;
  static const double seconds = 10;
  static const int most = 5;

  /// One tap counts every this long at one building. Faster ones bounce
  /// it and add nothing, so nobody has to mash.
  static const int gapMs = 2000;

  /// A dream mote floats over a building after this much play, and waits
  /// there. Caught, it makes the building x[moteMultiplier] for a while.
  static const double moteEverySeconds = 150;
  static const double moteMultiplier = 3;
  static const double moteSeconds = 15;

  /// This share of them brings a drop of dreamlight instead: so many
  /// seconds of the town's income.
  static const double moteLightShare = 0.5;
  static const double moteLightSeconds = 60;
}
