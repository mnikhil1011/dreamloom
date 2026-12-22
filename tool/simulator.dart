// Balance simulator: plays Dreamloom with a simple greedy strategy using the
// real engine (the town pipeline: well, looms, Post, keepers, districts),
// and reports when each first-day target and each unlock was reached.
// Run with `dart run tool/simulate.dart`; test/balance_simulation_test.dart
// runs the same simulation in CI and fails if a target is missed.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// Targets from SPEC.md "Balance simulator" and DECISIONS.md "Pacing
/// targets for 1.3".
abstract final class SimTargets {
  static const double threeLoomsMinutes = 10;
  static const double firstHelperMinutes = 20;
  static const double firstDawnMinMinutes = 60;
  static const double firstDawnMaxMinutes = 120;
  static const double maxIdleGapMinutes = 15;
  static const int dawnsToCheck = 5;

  /// Minutes into the first night by which each unlock should have come
  /// (a window: not before [early] x the target, not after [late] x it).
  static const Map<String, double> unlockMinutes = {
    'post': 1,
    'loom_helper': 2.5,
    'well_keeper': 3.5,
    'postmaster': 4.5,
    'works': 6,
    'lantern': 10,
    'boulevard': 12,
    'market': 20,
    'board': 27,
    'library': 35,
    'edge': 60,
    'gate': 90,
  };
  static const double early = 0.5;
  static const double late = 1.6;

  /// Something new at least this often: in the first 30 minutes, and from
  /// there to the end of the second hour.
  static const double firstHalfHourGapMinutes = 5;
  static const double firstTwoHoursGapMinutes = 15;
}

class SimResult {
  SimResult({
    required this.threeLoomsAt,
    required this.firstHelperAt,
    required this.dawnTimes,
    required this.maxGapSeconds,
    required this.unlockTimes,
    required this.newThings,
    required this.log,
  });

  /// Seconds from install, or null if never reached. [firstHelperAt] is
  /// the first automation: a keeper or a loom helper.
  final double? threeLoomsAt;
  final double? firstHelperAt;

  /// Length of each night (seconds from the previous Dawn or install).
  final List<double> dawnTimes;

  /// Longest stretch, in the first run, with nothing affordable to buy.
  final double maxGapSeconds;

  /// Seconds from install when each unlock opened (first night).
  final Map<String, double> unlockTimes;

  /// Seconds from install of every new thing in the first two hours:
  /// unlocks, new looms, keepers hired, Dawns.
  final List<(double, String)> newThings;
  final List<String> log;

  /// The longest wait for something new between [from] and [to] seconds.
  double longestNewGap(double from, double to) {
    var last = from;
    var gap = 0.0;
    for (final (t, _) in newThings) {
      if (t < from) continue;
      if (t > to) break;
      gap = math.max(gap, t - last);
      last = t;
    }
    return math.max(gap, to - last);
  }

  /// The unlock timeline, one line each.
  List<String> timeline() => [
    for (final (t, what) in newThings) '${_m(t).padLeft(9)}  $what',
  ];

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

  /// Unlock and cadence targets (DECISIONS.md "Pacing targets for 1.3").
  List<String> pacingFailures() {
    final f = <String>[];
    for (final e in SimTargets.unlockMinutes.entries) {
      final at = unlockTimes[e.key];
      final lo = e.value * SimTargets.early * 60;
      final hi = e.value * SimTargets.late * 60;
      if (at == null || at < lo || at > hi) {
        f.add(
          '${e.key} at ${_m(at)} (target ~${e.value} min, '
          '${_m(lo)}-${_m(hi)})',
        );
      }
    }
    final early = longestNewGap(0, 30 * 60);
    if (early > SimTargets.firstHalfHourGapMinutes * 60) {
      f.add('${_m(early)} without something new in the first 30 min');
    }
    final later = longestNewGap(30 * 60, 120 * 60);
    if (later > SimTargets.firstTwoHoursGapMinutes * 60) {
      f.add('${_m(later)} without something new in hours 0.5-2');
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
    this.moments = true,
  });

  /// A Dawn is taken once it adds at least this fraction of the moonstones
  /// already owned (and at least the minimum gain).
  final double dawnFraction;

  /// When above 0, logs total earnings and income every N minutes.
  final double traceMinutes;

  /// How often the simulated player re-taps stations without a keeper.
  final double tapIntervalSeconds;
  final bool verbose;

  /// Whether the player taps map moments, uses keeper skills and lights
  /// lanterns (the active player).
  final bool moments;

  /// Share of time a hand-worked station of [cycle] seconds is busy.
  double _eff(double cycle) => cycle / (cycle + tapIntervalSeconds / 2);

  /// Income per second as this player gets it: stations without a keeper
  /// only run while tapped.
  double effectiveIncome(GameState s) {
    final r = Pipeline.rates(s);
    final well = s.well.keeper
        ? r.well
        : r.well * _eff(Stations.wellCycleSeconds);
    var looms = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned) continue;
      final cycle = Economy.milestoneEffect(
        Balance.looms[i],
        math.max(1, s.looms[i].level),
      ).cycle;
      looms += s.looms[i].hasHelper ? r.looms[i] : r.looms[i] * _eff(cycle);
    }
    final post = s.post.keeper
        ? r.post
        : r.post * _eff(Pipeline.tripSeconds(s));
    // A soft minimum: the slowest station counts most, but a station
    // close behind it counts too, so the greedy player sees the value of
    // levelling two stations that are nearly tied.
    if (well <= 0 || looms <= 0 || post <= 0) return 0;
    const p = 6.0;
    final flow = math
        .pow(
          math.pow(well, -p) + math.pow(looms, -p) + math.pow(post, -p),
          -1 / p,
        )
        .toDouble();
    return flow *
        Economy.globalMultiplier(s, boosted: false) *
        Economy.timeMultiplier(s, DateTime.utc(2027)) *
        Pipeline.valueFactor(s, 0);
  }

  List<_Option> _options(GameState s, DateTime now) {
    final base = effectiveIncome(s);
    final options = <_Option>[];
    void add(
      String label,
      double? cost,
      GameState Function(GameState) f, {
      double bonus = 0,
    }) {
      if (cost == null || !cost.isFinite) return;
      // Just affordable: dreamlight in hand opens unlocks, so a richer
      // what-if would count those too.
      final after = f(s.copyWith(dreamlight: math.max(s.dreamlight, cost)));
      if (identical(after.looms, s.looms) &&
          identical(after.stations, s.stations) &&
          identical(after.research, s.research) &&
          identical(after.minigames, s.minigames)) {
        return;
      }
      final gain = effectiveIncome(after) - base + bonus * base;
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
        // A new loom is worth more than its own rate: a new kind of dream.
        bonus: loom.owned ? 0 : 0.2,
      );
      if (loom.owned && !loom.hasHelper) {
        add(
          'helper $i',
          Economy.helperCostFor(s, i),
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
    for (final id in [StationId.well, StationId.post]) {
      add(
        '${id.name} lvl ${s.station(id).level + 1}',
        StationRules.levelCost(s, id),
        (st) => Engine.buyStationLevel(st, id, now),
      );
    }
    add(
      'carrier',
      StationRules.carrierCost(s),
      (st) => Engine.buyCarrier(st, now),
    );
    add('speed', StationRules.speedCost(s), (st) => Engine.buySpeed(st, now));
    // When the well and the Post are tied, a level of one alone adds
    // nothing: a player levels whichever is slowest until the looms are.
    final flowUp = _flowUpgrade(s, now);
    if (flowUp != null) {
      add('balance well and Post', flowUp.$1, (st) => flowUp.$2(st));
    }
    for (final id in keeperStations) {
      if (!StationRules.keeperAvailable(s, id) || s.station(id).keeper) {
        continue;
      }
      add(
        'keeper ${id.name}',
        StationRules.keeperCost(s, id),
        (st) => Engine.hireKeeper(st, id, now),
        // District keepers free the player's hands: count a share.
        bonus: flowStations.contains(id) ? 0 : 0.15,
      );
    }
    for (final m in Machine.values) {
      add(
        'machine ${m.name}',
        StationRules.machineCost(s, m),
        (st) => Engine.buyMachine(st, m, now),
        bonus: m == Machine.ribboner ? 0.05 : 0,
      );
    }
    for (final id in townStations) {
      if (id == StationId.gate || id == StationId.edge) continue;
      add(
        '${id.name} lvl ${s.station(id).level + 1}',
        StationRules.levelCost(s, id),
        (st) => Engine.buyStationLevel(st, id, now),
        bonus: 0.1,
      );
    }
    for (final def in Minigames.shipped) {
      if (s.minigame(def.id).built) continue;
      add(
        'build ${def.id}',
        MinigameRules.buildCost(s, def),
        (st) => Engine.buildMinigame(st, def.id, now),
        // A new minigame: rewards the income figure can't see.
        bonus: 0.3,
      );
    }
    if (!s.research.running) {
      for (final r in StationRules.researchAvailable(s)) {
        add(
          'research ${r.id}',
          r.cost,
          (st) => Engine.startResearch(st, r.id, now),
          // Research pays off later (it runs in real time).
          bonus: 0.3,
        );
      }
    }
    return options;
  }

  /// Levels the slowest of the well and the Post, a few times over, until
  /// the looms are the bottleneck: (total cost, the purchase).
  (double, GameState Function(GameState))? _flowUpgrade(
    GameState s,
    DateTime now,
  ) {
    var g = s.copyWith(dreamlight: Balance.valueCap);
    var cost = 0.0;
    var buys = 0;
    for (; buys < 4; buys++) {
      final slow = Pipeline.rates(g).bottleneck;
      if (slow == StationId.looms) break;
      final level = StationRules.levelCost(g, slow);
      final carrier = slow == StationId.post
          ? StationRules.carrierCost(g)
          : null;
      if (level == null && carrier == null) break;
      if (carrier != null && (level == null || carrier < level)) {
        cost += carrier;
        g = Engine.buyCarrier(g, now);
      } else {
        cost += level!;
        g = Engine.buyStationLevel(g, slow, now);
      }
    }
    if (buys < 2) return null;
    return (
      cost,
      (GameState st) {
        var x = st;
        for (var k = 0; k < buys; k++) {
          final slow = Pipeline.rates(x).bottleneck;
          if (slow == StationId.looms) break;
          final level = StationRules.levelCost(x, slow);
          final carrier = slow == StationId.post
              ? StationRules.carrierCost(x)
              : null;
          x = carrier != null && (level == null || carrier < level)
              ? Engine.buyCarrier(x, now)
              : Engine.buyStationLevel(x, slow, now);
        }
        return x;
      },
    );
  }

  /// Keepers and loom helpers at work.
  static int _automation(GameState s) =>
      s.looms.where((l) => l.hasHelper).length +
      keeperStations.where((id) => s.station(id).keeper).length;

  bool _anythingAffordable(GameState s, DateTime now) =>
      _options(s, now).any((o) => o.cost <= s.dreamlight);

  /// Hand cycles, keeper skills, lanterns and map moments.
  GameState tap(GameState s, DateTime now) {
    var g = Engine.tapWell(s, now);
    for (var i = 0; i < g.looms.length; i++) {
      g = Engine.tapLoom(g, i, now);
    }
    g = Engine.tapPost(g, now);
    if (Pipeline.worksOpen(g)) g = Engine.runLine(g, now);
    if (!moments) return g;
    for (final id in flowStations) {
      g = Engine.useKeeperSkill(g, id, now);
    }
    if (StationRules.lanterns(g) >= 1) {
      g = Engine.lightLantern(g, Pipeline.rates(g).bottleneck, now);
    }
    if (Pipeline.marketOpen(g) && !g.station(StationId.market).keeper) {
      g = Engine.setFeatured(
        g,
        Pipeline.bestKind(g, now.millisecondsSinceEpoch),
      );
    }
    // The limited minigames, at a silver average, whenever a play is in.
    for (final def in Minigames.shipped) {
      if (def.limited && MinigameRules.canStart(g, def.id, now)) {
        g = MinigameRules.simulatePlay(g, def.id, now);
      }
    }
    for (final m in Engine.moments(g, now)) {
      if (m.kind == MomentKind.merchant && m.price > g.dreamlight * 0.2) {
        g = Engine.dismissMoment(g, m.seq, now);
      } else {
        g = Engine.tapMoment(g, m.seq, now);
      }
    }
    return g;
  }

  /// Buys the best-payback option while it is affordable (the long-run
  /// simulator shares this player).
  GameState buyBest(GameState s, DateTime now) {
    for (var guard = 0; guard < 1000; guard++) {
      final options = _options(s, now)
        ..sort((a, b) => a.payback.compareTo(b.payback));
      if (options.isEmpty) break;
      final best = options.first;
      if (best.cost > s.dreamlight) break;
      final next = best.apply(s, now);
      if (identical(next, s)) break;
      s = next;
      // The search is the slow part. After a Dawn (or a long time away)
      // most options cost next to nothing: buy every one that costs under
      // 2% of the dreamlight in hand, in payback order, before searching
      // again.
      for (final o in options.skip(1)) {
        if (o.cost > s.dreamlight * 0.02) continue;
        final again = o.apply(s, now);
        if (!identical(again, s)) s = again;
      }
    }
    return s;
  }

  /// Runs [dawns] nights. Each night ends with a Dawn as soon as the Dawn
  /// would add [dawnFraction] of the moonstones owned (and give at least
  /// the minimum gain), which is how a sensible player plays.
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
    final unlockTimes = <String, double>{};
    final newThings = <(double, String)>[];
    final log = <String>[];
    var nightStart = 0.0;
    var gapStart = 0.0;
    var maxGap = 0.0;
    var sinceTap = tapIntervalSeconds;
    var t = 0.0;
    var owned = 1;
    var keepers = 0;
    final built = <String>{};
    final seenKinds = <MomentKind>{};
    while (t < maxHours * 3600 && dawnTimes.length < dawns) {
      sinceTap += dt;
      if (sinceTap >= tapIntervalSeconds) {
        sinceTap = 0;
        s = tap(s, now);
      }
      // Greedy: buy the best-payback option whenever it is affordable.
      for (var guard = 0; guard < 1000; guard++) {
        final options = _options(s, now)
          ..sort((a, b) => a.payback.compareTo(b.payback));
        if (options.isEmpty) break;
        final best = options.first;
        if (best.cost > s.dreamlight) {
          if (verbose && t % 600 == 0) {
            log.add('${_fmt(t)} saving for ${best.label} (${best.cost})');
          }
          break;
        }
        final next = best.apply(s, now);
        if (identical(next, s)) break;
        s = next;
        if (verbose) log.add('${_fmt(t)} buy ${best.label}');
      }
      if (dawnTimes.isEmpty) {
        if (_anythingAffordable(s, now)) {
          gapStart = t;
        } else {
          maxGap = math.max(maxGap, t - gapStart);
        }
      }
      // Something new: an unlock, a new loom, a keeper, a minigame
      // building, a map-moment kind (first 2 hours).
      if (t <= 2 * 3600) {
        for (final id in s.unlocked) {
          if (unlockTimes.containsKey(id)) continue;
          unlockTimes[id] = t;
          if (t > 0) newThings.add((t, 'unlock $id'));
        }
        final n = s.looms.where((l) => l.owned).length;
        if (n > owned) newThings.add((t, 'loom ${n - 1} bought'));
        owned = n;
        final k = _automation(s);
        if (k > keepers) newThings.add((t, 'keeper or helper hired'));
        keepers = k;
        // A map-moment kind seen for the first time is new too.
        for (final m in Engine.moments(s, now)) {
          if (seenKinds.add(m.kind)) {
            newThings.add((t, 'first ${m.kind.name}'));
          }
        }
        for (final def in Minigames.shipped) {
          if (s.minigame(def.id).built && !built.contains(def.id)) {
            built.add(def.id);
            newThings.add((t, 'built ${def.id}'));
          }
        }
      }
      if (firstHelper == null && _automation(s) > 0) firstHelper = t;
      final n = s.looms.where((l) => l.owned).length;
      if (threeLooms == null && n >= 3) threeLooms = t;

      final gain = Economy.dawnGain(s);
      if (Economy.canDawn(s) && gain >= dawnFraction * s.moonstones) {
        dawnTimes.add(t - nightStart);
        log.add(
          '${_fmt(t)} Dawn ${dawnTimes.length}: +$gain moonstones '
          '(night ${(dawnTimes.last / 60).toStringAsFixed(1)} min)',
        );
        s = Engine.dawn(s, now);
        nightStart = t;
        if (t <= 2 * 3600) newThings.add((t, 'Dawn ${dawnTimes.length}'));
        owned = 1;
        keepers = _automation(s);
      }
      if (traceMinutes > 0 && t % (traceMinutes * 60) == 0) {
        final r = Pipeline.rates(s);
        log.add(
          '${_fmt(t)} E=${s.totalEarned.toStringAsExponential(2)} '
          'income=${effectiveIncome(s).toStringAsExponential(2)}/s '
          'bottleneck=${r.bottleneck.name} '
          'well=${s.well.level} post=${s.post.level}x${s.post.carriers} '
          'looms=${s.looms.map((l) => l.level).join(',')}',
        );
      }
      now = now.add(const Duration(seconds: 1));
      s = Engine.tick(s, dt, now, rng);
      t += dt;
    }
    return SimResult(
      threeLoomsAt: threeLooms,
      firstHelperAt: firstHelper,
      dawnTimes: dawnTimes,
      maxGapSeconds: maxGap,
      unlockTimes: unlockTimes,
      newThings: newThings,
      log: log,
    );
  }

  static String _fmt(double t) => '${(t / 60).toStringAsFixed(1)}m';
}
