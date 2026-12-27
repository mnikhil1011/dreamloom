import '../../config/homecoming.dart';
import 'content_state.dart';

/// The way home (1.9), config/homecoming.dart.
class HomecomingState {
  const HomecomingState({
    this.startDay = -1,
    this.waiting = false,
    this.glow = 0,
    this.taken = Homecoming.length,
    this.step = -1,
    this.baseline = 0,
    this.target = 0,
    this.day = -1,
  });

  /// The local day of the last return; -1 = never.
  final int startDay;

  /// The dream that was kept is still to be opened.
  final bool waiting;

  /// Seconds of play left with twice the dreamlight.
  final double glow;

  /// Missions done and paid; all of them = no way home under way.
  final int taken;

  /// The mission set: its place in Homecoming.steps, [any] when another
  /// stands in for it, -1 while none is.
  final int step;
  static const int any = 99;

  /// What the mission counts from, and to.
  final double baseline;
  final double target;

  /// The local day the last mission was paid on: the next comes after it.
  final int day;

  bool get under => !waiting && taken < Homecoming.length;

  HomecomingState copyWith({
    int? startDay,
    bool? waiting,
    double? glow,
    int? taken,
    int? step,
    double? baseline,
    double? target,
    int? day,
  }) => HomecomingState(
    startDay: startDay ?? this.startDay,
    waiting: waiting ?? this.waiting,
    glow: glow ?? this.glow,
    taken: taken ?? this.taken,
    step: step ?? this.step,
    baseline: baseline ?? this.baseline,
    target: target ?? this.target,
    day: day ?? this.day,
  );

  Map<String, Object?> toJson() => {
    'startDay': startDay,
    'waiting': waiting,
    'glow': glow,
    'taken': taken,
    'step': step,
    'baseline': baseline,
    'target': target,
    'day': day,
  };

  factory HomecomingState.fromJson(Map<String, Object?> json) {
    final step = readInt(json['step'], -1);
    final target = readAmount(json['target']);
    final known =
        (step == any || step >= 0 && step < Homecoming.length) && target > 0;
    final glow = readAmount(json['glow']);
    return HomecomingState(
      startDay: readInt(json['startDay'], -1),
      waiting: readBool(json['waiting']),
      glow: glow > Homecoming.glowSeconds ? Homecoming.glowSeconds : glow,
      taken: readIntIn(json['taken'], 0, Homecoming.length, Homecoming.length),
      step: known ? step : -1,
      baseline: readAmount(json['baseline']),
      target: known ? target : 0,
      day: readInt(json['day'], -1),
    );
  }
}
