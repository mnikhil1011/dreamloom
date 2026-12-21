// Balance simulator: plays Dreamloom with a simple greedy strategy using the
// real engine, and reports when each first-day target was reached.
// Run with `dart run tool/simulate.dart`; test/balance_simulation_test.dart
// runs the same simulation in CI and fails if a target is missed.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// Targets from SPEC.md "Balance simulator".
abstract final class SimTargets {
  static const double threeLoomsMinutes = 10;
  static const double firstHelperMinutes = 20;
  static const double firstDawnMinMinutes = 60;
  static const double firstDawnMaxMinutes = 120;
  static const double maxIdleGapMinutes = 15;
  static const int dawnsToCheck = 5;
}

class SimResult {
  SimResult({
    required this.threeLoomsAt,
    required this.firstHelperAt,
    required this.dawnTimes,
    required this.maxGapSeconds,
    required this.log,
  });

  /// Seconds from install, or null if never reached.
  final double? threeLoomsAt;
  final double? firstHelperAt;

  /// Length of each night (seconds from the previous Dawn or install).
  final List<double> dawnTimes;

  /// Longest stretch, in the first run, with nothing affordable to buy.
  final double maxGapSeconds;
  final List<String> log;

  List<String> failures() {
    final f = <String>[];
    final three = threeLoomsAt;
    if (three == null || three > SimTargets.threeLoomsMinutes * 60) {
      f.add(
        '3 looms at ${_m(three)} (target <= ${SimTargets.threeLoomsMinutes} min)',
      );
    }
    final helper = firstHelperAt;
    if (helper == null || helper > SimTargets.firstHelperMinutes * 60) {
      f.add(
        'first helper at ${_m(helper)} (target <= ${SimTargets.firstHelperMinutes} min)',
      );
    }
    if (dawnTimes.isEmpty) {
      f.add('no Dawn reached');
    } else {
      final first = dawnTimes.first;
      if (first < SimTargets.firstDawnMinMinutes * 60 ||
          first > SimTargets.firstDawnMaxMinutes * 60) {
        f.add(
          'first Dawn at ${_m(first)} (target '
          '${SimTargets.firstDawnMinMinutes}-${SimTargets.firstDawnMaxMinutes} min)',
        );
      }
    }
    if (dawnTimes.length < SimTargets.dawnsToCheck) {
      f.add('only ${dawnTimes.length} Dawns reached');
    }
    for (var i = 1; i < dawnTimes.length; i++) {
      if (dawnTimes[i] >= dawnTimes[i - 1]) {
        f.add(
          'Dawn ${i + 1} (${_m(dawnTimes[i])}) not faster than Dawn $i '
          '(${_m(dawnTimes[i - 1])})',
        );
      }
    }
    if (maxGapSeconds > SimTargets.maxIdleGapMinutes * 60) {
      f.add(
        '${_m(maxGapSeconds)} with nothing affordable '
        '(target <= ${SimTargets.maxIdleGapMinutes} min)',
      );
    }
    return f;
  }

  static String _m(double? s) =>
      s == null ? 'never' : '${(s / 60).toStringAsFixed(1)} min';
}

/// A purchase option the greedy player can take.
class _Option {
  _Option(this.label, this.cost, this.gain, this.apply);

  final String label;
  final double cost;

  /// Estimated extra dreamlight per second.
  final double gain;
  final GameState Function(GameState s, DateTime now) apply;

  double get payback => gain <= 0 ? double.infinity : cost / gain;
}

class Simulator {
  Simulator({
    this.tapIntervalSeconds = 2,
    this.verbose = false,
    this.dawnFraction = 0.25,
    this.traceMinutes = 0,
  });

  /// A Dawn is taken once it adds at least this fraction of the moonstones
  /// already owned (and at least the minimum gain).
  final double dawnFraction;

  /// When above 0, logs total earnings and income every N minutes.
  final double traceMinutes;

  /// How often the simulated player re-taps looms that have no helper.
  final double tapIntervalSeconds;
  final bool verbose;

  /// Estimated share of time a manual loom is spinning.
  double _manualEfficiency(int i, GameState s) {
    final cycle = Economy.milestoneEffect(
      Balance.looms[i],
      math.max(1, s.looms[i].level),
    ).cycle;
    return cycle / (cycle + tapIntervalSeconds / 2);
  }

  double _effectiveIncome(GameState s) {
    var total = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      final rate = Economy.loomRate(s, i, boosted: false);
      total += s.looms[i].hasHelper ? rate : rate * _manualEfficiency(i, s);
    }
    return total;
  }

  List<_Option> _options(GameState s, DateTime now) {
    final base = _effectiveIncome(s);
    final options = <_Option>[];
    void add(String label, double? cost, GameState Function(GameState) f) {
      if (cost == null || !cost.isFinite) return;
      final after = f(s.copyWith(dreamlight: Balance.valueCap));
      final gain = _effectiveIncome(after) - base;
      options.add(_Option(label, cost, gain, (st, n) => f(st)));
    }

    for (var i = 0; i < s.looms.length; i++) {
      final loom = s.looms[i];
      // Locked looms further than one step ahead are skipped.
      if (!loom.owned && i > 0 && !s.looms[i - 1].owned) continue;
      add(
        'loom $i lvl ${loom.level + 1}',
        Economy.levelCost(Balance.looms[i], loom.level),
        (st) => Engine.buyLevels(st, i, BuyMode.x1, now),
      );
      if (loom.owned && !loom.hasHelper) {
        add(
          'helper $i',
          Economy.helperCost(Balance.looms[i]),
          (st) => Engine.hireHelper(st, i, now),
        );
      }
      if (loom.owned) {
        add(
          'upgrade $i.${loom.upgrades + 1}',
          Engine.loomUpgradeCost(s, i),
          (st) => Engine.buyLoomUpgrade(st, i, now),
        );
      }
    }
    if (Engine.globalUpgradeUnlocked(s)) {
      add(
        'global upgrade',
        Engine.globalUpgradeCost(s),
        Engine.buyGlobalUpgrade,
      );
    }
    return options;
  }

  bool _anythingAffordable(GameState s, DateTime now) =>
      _options(s, now).any((o) => o.cost <= s.dreamlight);

  /// Runs [dawns] nights. Each night ends with a Dawn as soon as the Dawn
  /// would at least double the moonstones owned (and give at least the
  /// minimum gain), which is how a sensible player plays.
  SimResult run({int dawns = SimTargets.dawnsToCheck, double maxHours = 48}) {
    final start = DateTime.utc(2027, 1, 1);
    var now = start;
    var s = GameState.initial(start.millisecondsSinceEpoch);
    s = Engine.skipTutorial(s, now);
    final rng = FixedRandomSource(0.5);
    const dt = 1.0;
    double? threeLooms;
    double? firstHelper;
    final dawnTimes = <double>[];
    final log = <String>[];
    var nightStart = 0.0;
    var gapStart = 0.0;
    var maxGap = 0.0;
    var sinceTap = tapIntervalSeconds;
    var t = 0.0;
    while (t < maxHours * 3600 && dawnTimes.length < dawns) {
      // Tap manual looms every few seconds.
      sinceTap += dt;
      if (sinceTap >= tapIntervalSeconds) {
        sinceTap = 0;
        for (var i = 0; i < s.looms.length; i++) {
          s = Engine.tapLoom(s, i, now);
        }
      }
      // Greedy: buy the best-payback option whenever it is affordable.
      for (var guard = 0; guard < 1000; guard++) {
        final options = _options(s, now)
          ..sort((a, b) => a.payback.compareTo(b.payback));
        if (options.isEmpty) break;
        final best = options.first;
        if (best.cost > s.dreamlight) break;
        s = best.apply(s, now);
        if (verbose) log.add('${_fmt(t)} buy ${best.label}');
      }
      if (dawnTimes.isEmpty) {
        if (_anythingAffordable(s, now)) {
          gapStart = t;
        } else {
          maxGap = math.max(maxGap, t - gapStart);
        }
      }
      final owned = s.looms.where((l) => l.owned).length;
      if (threeLooms == null && owned >= 3) threeLooms = t;
      if (firstHelper == null && s.looms.any((l) => l.hasHelper)) {
        firstHelper = t;
      }
      final gain = Economy.dawnGain(s);
      if (Economy.canDawn(s) && gain >= dawnFraction * s.moonstones) {
        dawnTimes.add(t - nightStart);
        log.add(
          '${_fmt(t)} Dawn ${dawnTimes.length}: +$gain moonstones '
          '(night ${(dawnTimes.last / 60).toStringAsFixed(1)} min)',
        );
        s = Engine.dawn(s, now);
        nightStart = t;
      }
      if (traceMinutes > 0 && t % (traceMinutes * 60) == 0) {
        log.add(
          '${_fmt(t)} E=${s.totalEarned.toStringAsExponential(2)} '
          'income=${_effectiveIncome(s).toStringAsExponential(2)}/s '
          'looms=${s.looms.map((l) => l.level).join(',')}',
        );
      }
      s = Engine.tick(s, dt, now.add(const Duration(seconds: 1)), rng);
      now = now.add(const Duration(seconds: 1));
      t += dt;
    }
    return SimResult(
      threeLoomsAt: threeLooms,
      firstHelperAt: firstHelper,
      dawnTimes: dawnTimes,
      maxGapSeconds: maxGap,
      log: log,
    );
  }

  static String _fmt(double t) => '${(t / 60).toStringAsFixed(1)}m';
}
