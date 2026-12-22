import 'dart:math' as math;

/// Caps the busy layer (walkers, particles, fireflies, bloom) by measured
/// frame time, so cheap phones stay smooth and good phones look lively.
///
/// Feed it frame times ([record]); it keeps a smoothed average. If frames
/// run over [targetMs] for a while it steps the quality down; if they stay
/// well under for longer it steps back up. Steps are slow on purpose, so
/// one hiccup (a GC, a decode) does not flicker the crowd.
class FrameBudget {
  FrameBudget({
    this.targetMs = 16.7,
    this.level = 3,
    this.minLevel = 0,
    this.maxLevel = 3,
  });

  /// The frame time to stay under (16.7 for 60 Hz).
  final double targetMs;
  final int minLevel;
  final int maxLevel;

  /// 0 (bare) .. 3 (full).
  int level;

  double _avg = 0;
  int _over = 0;
  int _under = 0;
  int _samples = 0;

  double get averageMs => _avg;
  int get samples => _samples;

  void record(double frameMs) {
    _samples++;
    _avg = _samples == 1 ? frameMs : _avg * 0.9 + frameMs * 0.1;
    if (_avg > targetMs * 1.05) {
      _over++;
      _under = 0;
      if (_over >= 20 && level > minLevel) {
        level--;
        _over = 0;
        _avg = targetMs; // give the new level a fair start
      }
    } else if (_avg < targetMs * 0.6) {
      _under++;
      _over = 0;
      if (_under >= 180 && level < maxLevel) {
        level++;
        _under = 0;
      }
    } else {
      _over = math.max(0, _over - 1);
      _under = 0;
    }
  }

  /// Walkers drawn at most.
  int get walkerCap => const [4, 8, 14, 24][level];

  /// Live particles at most.
  int get particleCap => const [12, 40, 90, 160][level];

  /// Fireflies drawn.
  int get fireflyCap => const [6, 14, 24, 36][level];

  /// Whether the half-resolution bloom pass is drawn.
  bool get softGlow => level >= 1;

  /// Whether the mist drifts with its texture (else flat blobs).
  bool get mistTexture => level >= 2;
}
