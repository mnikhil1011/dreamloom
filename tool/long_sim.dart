// Long-run balance simulator: plays 30+ days of Dreamloom with the real
// engine for an "active" and a "casual" player, using every content
// system (towns, Moon Tree, cards, missions, commissions, rare dreams,
// lucid moments, high tides, events). Run `dart run tool/simulate_long.dart`;
// test/balance_long_test.dart runs it in CI and checks the pacing targets.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';

/// How a simulated player plays.
class PlayerProfile {
  const PlayerProfile({
    required this.name,
    required this.sessionHours,
    required this.sessionMinutes,
    required this.tapIntervalSeconds,
    this.shortDayEvery = 0,
  });

  /// Two kinds of player the pacing targets are written for.
  static const active = PlayerProfile(
    name: 'active',
    sessionHours: [7.5, 11, 14.5, 18, 21.5],
    sessionMinutes: 30,
    tapIntervalSeconds: 2,
  );

  static const casual = PlayerProfile(
    name: 'casual',
    sessionHours: [8, 13, 21],
    sessionMinutes: 7,
    tapIntervalSeconds: 4,
    shortDayEvery: 3,
  );

  final String name;

  /// Local hours sessions start at.
  final List<double> sessionHours;
  final double sessionMinutes;
  final double tapIntervalSeconds;

  /// Every Nth day, the middle session is skipped (0 = never).
  final int shortDayEvery;

  List<double> hoursOn(int day) {
    if (shortDayEvery > 0 && day % shortDayEvery == shortDayEvery - 1) {
      return [
        for (var i = 0; i < sessionHours.length; i++)
          if (i != sessionHours.length ~/ 2) sessionHours[i],
      ];
    }
    return sessionHours;
  }
}

/// What a session brought.
class SessionLog {
  SessionLog(this.day, this.hour);

  final int day;
  final double hour;
  final List<String> unlocks = [];
  int dawns = 0;

  bool get meaningful => unlocks.isNotEmpty;
}

class DayRow {
  DayRow(this.day, this.s, this.sessions);

  final int day;
  final GameState s;
  final List<SessionLog> sessions;
}

class LongSimResult {
  LongSimResult(this.profile, this.days, this.sessions, this.firstDay, this.s);

  final PlayerProfile profile;
  final List<DayRow> days;
  final List<SessionLog> sessions;

  /// First day (1-based) each milestone was reached.
  final Map<String, int> firstDay;
  final GameState s;

  /// Sessions in the first [days] days with nothing new.
  List<SessionLog> dullSessions(int days) => [
    for (final x in sessions)
      if (x.day <= days && !x.meaningful) x,
  ];
}

/// The simulated player.
class LongSimulator {
  LongSimulator(
    this.profile, {
    this.dawnFraction = 0.25,
    this.buySkills = true,
    this.useTowns = true,
    this.trace = false,
  });

  final bool trace;

  final PlayerProfile profile;
  final double dawnFraction;

  /// Experiments: turn off the Moon Tree or later towns.
  final bool buySkills;
  final bool useTowns;

  static final DateTime installDay = DateTime(2027, 1, 1);

  // ------------------------------------------------------------- buying

  double _manualEfficiency(GameState s, int i) {
    final cycle = Economy.milestoneEffect(
      Engine.loomDef(s, i),
      math.max(1, s.looms[i].level),
    ).cycle;
    return cycle / (cycle + profile.tapIntervalSeconds / 2);
  }

  double _income(GameState s) {
    var total = 0.0;
    for (var i = 0; i < s.looms.length; i++) {
      final rate = Economy.loomRate(s, i, boosted: false);
      total += s.looms[i].hasHelper ? rate : rate * _manualEfficiency(s, i);
    }
    return total;
  }

  /// Buys the best-payback option repeatedly while affordable.
  GameState _buy(GameState s, DateTime now) {
    for (var guard = 0; guard < 300; guard++) {
      final base = _income(s);
      GameState? best;
      var bestPayback = double.infinity;
      var bestCost = double.infinity;
      void consider(double? cost, GameState Function() apply) {
        if (cost == null || !cost.isFinite) return;
        final after = apply();
        final gain = _income(after) - base;
        if (gain <= 0) return;
        final payback = cost / gain;
        if (payback < bestPayback) {
          bestPayback = payback;
          bestCost = cost;
          best = after;
        }
      }

      final rich = s.copyWith(dreamlight: Balance.valueCap);
      for (var i = 0; i < s.looms.length; i++) {
        final loom = s.looms[i];
        if (!loom.owned && i > 0 && !s.looms[i - 1].owned) continue;
        consider(
          Economy.levelCost(Engine.loomDef(s, i), loom.level),
          () => Engine.buyLevels(rich, i, BuyMode.x1, now),
        );
        if (loom.owned && !loom.hasHelper) {
          consider(
            Economy.helperCostFor(s, i),
            () => Engine.hireHelper(rich, i, now),
          );
        }
        if (loom.owned) {
          consider(
            Engine.loomUpgradeCost(s, i),
            () => Engine.buyLoomUpgrade(rich, i, now),
          );
        }
      }
      if (Engine.globalUpgradeUnlocked(s)) {
        consider(
          Engine.globalUpgradeCost(s),
          () => Engine.buyGlobalUpgrade(rich),
        );
      }
      final pick = best;
      if (pick == null || bestCost > s.dreamlight) break;
      // Replay the chosen purchase on the real state (same action).
      final spent = s.dreamlight - bestCost;
      s = pick.copyWith(dreamlight: math.max(0.0, spent));
    }
    final cap = Engine.offlineCapUpgradeCost(s);
    if (cap != null && cap < s.dreamlight * 0.2) {
      s = Engine.buyOfflineCapUpgrade(s);
    }
    return s;
  }

  // -------------------------------------------------------- housekeeping

  GameState _chores(GameState s, DateTime now) {
    s = Engine.claimChest(s, now);
    for (final a in Engine.claimableAchievements(s)) {
      s = Engine.claimAchievement(s, a.id);
    }
    for (var i = 0; i < s.missions.daily.length; i++) {
      s = Engine.claimMission(s, weekly: false, index: i);
    }
    for (var i = 0; i < s.missions.weekly.length; i++) {
      s = Engine.claimMission(s, weekly: true, index: i);
    }
    for (var i = s.commissions.length - 1; i >= 0; i--) {
      final c = s.commissions[i];
      if (c.done) {
        s = Engine.claimCommission(s, i, now);
      } else if (!c.accepted) {
        s = Engine.acceptCommission(s, i, now);
      }
    }
    for (var guard = 0; guard < (buySkills ? 10 : 0); guard++) {
      final options = SkillRules.available(s)
          .where((n) => Engine.canBuySkill(s, n.id))
          .toList();
      if (options.isEmpty) break;
      s = Engine.buySkill(s, options.first.id);
    }
    for (final id in s.cards.keys.toList()) {
      while (Engine.canLevelUpCard(s, id)) {
        s = Engine.levelUpCard(s, id);
      }
    }
    if (Engine.lucidVisible(s, now)) s = Engine.tapLucid(s, now);
    if (s.nightmareVisible) s = Engine.tapNightmare(s, now).state;
    if (Engine.highTideAvailable(s, now)) s = Engine.collectHighTide(s, now);
    return _playEvent(s, now);
  }

  GameState _playEvent(GameState s, DateTime now) {
    final e = Engine.activeEvent(now);
    if (e == null) return s;
    final p = EventRules.progressIn(s, e);
    if (p == null) return s;
    for (var i = 0; i < p.looms.length; i++) {
      s = Engine.eventTapLoom(s, i, now);
      s = Engine.eventHireHelper(s, i, now);
    }
    for (var guard = 0; guard < 200; guard++) {
      final ev = EventRules.progressIn(s, e)!;
      var best = -1;
      var bestPayback = double.infinity;
      for (var i = 0; i < ev.looms.length; i++) {
        if (!ev.looms[i].owned && i > 0 && !ev.looms[i - 1].owned) continue;
        final cost = EventRules.levelCost(s, i, 1, now);
        final l = ev.looms[i];
        final gain =
            EventRules.rate(e, l.copyWith(level: l.level + 1), i) -
            EventRules.rate(e, l, i);
        final payback = gain <= 0 ? double.infinity : cost / gain;
        if (payback < bestPayback) {
          bestPayback = payback;
          best = i;
        }
      }
      if (best < 0) break;
      final next = Engine.eventBuyLevels(s, best, 1, now);
      if (identical(next, s)) break;
      s = next;
    }
    return s;
  }

  // ------------------------------------------------------------ playing

  int _bestTown(GameState s) =>
      useTowns ? Engine.dawnTowns(s).reduce(math.max) : 0;

  ({GameState s, int dawns}) _session(
    GameState s,
    DateTime start,
    double minutes,
    RandomSource rng,
  ) {
    var now = start;
    final report = Engine.computeOffline(s, now);
    if (trace) {
      // ignore: avoid_print
      print(
        'session ${now.toIso8601String()} offline '
        '${(report.creditedSeconds / 3600).toStringAsFixed(1)}h '
        '${report.earned.toStringAsExponential(2)}',
      );
    }
    s = Engine.applyOffline(s, report, now);
    s = Engine.refreshMissions(s, now);
    var dawns = 0;
    const dt = 1.0;
    final seconds = (minutes * 60).round();
    var sinceTap = profile.tapIntervalSeconds;
    for (var t = 0; t < seconds; t++) {
      if (t % 5 == 0) {
        s = _chores(s, now);
        s = _buy(s, now);
        final gain = Economy.dawnGain(s);
        if (Economy.canDawn(s) && gain >= dawnFraction * s.moonstones) {
          if (trace) {
            // ignore: avoid_print
            print(
              'dawn ${s.dawnCount + 1} at ${now.toIso8601String()} t=$t '
              'M=${s.moonstones} +$gain run=${s.runEarned.toStringAsExponential(2)} '
              'E=${s.totalEarned.toStringAsExponential(2)} '
              'cards=${HelperCards.totalLevels(s)} lv=${s.looms.map((l) => l.level).join(',')}',
            );
          }
          s = Engine.dawn(s, now, town: _bestTown(s));
          dawns++;
          s = _buy(s, now);
        }
      }
      sinceTap += dt;
      if (sinceTap >= profile.tapIntervalSeconds) {
        sinceTap = 0;
        for (var i = 0; i < s.looms.length; i++) {
          s = Engine.tapLoom(s, i, now);
        }
        for (var i = 0; i < (s.event?.looms.length ?? 0); i++) {
          s = Engine.eventTapLoom(s, i, now);
        }
      }
      now = now.add(const Duration(seconds: 1));
      s = Engine.tick(s, dt, now, rng);
    }
    s = _chores(s, now);
    return (s: Engine.touch(s, now), dawns: dawns);
  }

  static int _cardLevels(GameState s) => HelperCards.totalLevels(s);
  static int _rarities(GameState s) =>
      s.cards.values.fold(0, (sum, c) => sum + c.rarity);
  static int _everOwned(GameState s) =>
      s.stats.townBestOwned.fold(0, (a, b) => a + b);

  List<String> _unlocks(GameState a, GameState b) => [
    if (_everOwned(b) > _everOwned(a)) 'loom',
    if (Engine.unlockedTowns(b).length > Engine.unlockedTowns(a).length) 'town',
    if (b.skills.length > a.skills.length) 'skill',
    if (_cardLevels(b) > _cardLevels(a)) 'card level',
    if (b.cards.length > a.cards.length) 'new helper card',
    if (_rarities(b) > _rarities(a)) 'helper promoted',
    if (b.collection.length > a.collection.length) 'rare dream',
    if (Perks.completedSets(b).length > Perks.completedSets(a).length) 'set',
    if (b.claimedAchievements.length > a.claimedAchievements.length)
      'achievement',
    if ((b.event?.goalsReached ?? 0) > (a.event?.goalsReached ?? 0) &&
        b.event?.id == a.event?.id)
      'event goal',
  ];

  LongSimResult run({int days = 30}) {
    final rng = DartRandomSource(7);
    final first = installDay.add(
      Duration(minutes: (profile.sessionHours.first * 60).round()),
    );
    var s = Engine.skipTutorial(
      GameState.initial(first.millisecondsSinceEpoch),
      first,
    );
    final rows = <DayRow>[];
    final sessions = <SessionLog>[];
    final firstDay = <String, int>{};
    void mark(String key, bool reached, int day) {
      if (reached) firstDay.putIfAbsent(key, () => day);
    }

    for (var d = 0; d < days; d++) {
      final todays = <SessionLog>[];
      for (final hour in profile.hoursOn(d)) {
        final start = installDay.add(
          Duration(days: d, minutes: (hour * 60).round()),
        );
        final log = SessionLog(d + 1, hour);
        final before = s;
        final r = _session(s, start, profile.sessionMinutes, rng);
        s = r.s;
        log.dawns = r.dawns;
        log.unlocks.addAll(_unlocks(before, s));
        todays.add(log);
        sessions.add(log);
        mark('harbour', Engine.unlockedTowns(s).contains(1), d + 1);
        mark('isles', Engine.unlockedTowns(s).contains(2), d + 1);
        mark('first dawn', s.dawnCount >= 1, d + 1);
        mark('first set', Perks.completedSets(s).isNotEmpty, d + 1);
        mark('10 skills', s.skills.length >= 10, d + 1);
        mark('epic helper', HelperCards.helpersOfRarity(s, 2) > 0, d + 1);
        mark(
          'event done',
          s.event != null &&
              s.event!.goalsReached ==
                  GameEvents.byId(s.event!.id)!.goals.length,
          d + 1,
        );
      }
      rows.add(DayRow(d + 1, s, todays));
    }
    return LongSimResult(profile, rows, sessions, firstDay, s);
  }

  /// A plain-text table of the run (one row per day).
  static String table(LongSimResult r) {
    final b = StringBuffer()
      ..writeln('${r.profile.name} player')
      ..writeln(
        '| Day | Dawns | Town | Moonstones | Shards | Skills | Card lvls '
        '| Rare | Sets | Achiev. | Missions | Comm. | Unlocks this day |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
    var lastDawns = 0;
    for (final d in r.days) {
      final s = d.s;
      final unlocks = <String, int>{};
      for (final x in d.sessions) {
        for (final u in x.unlocks) {
          unlocks[u] = (unlocks[u] ?? 0) + 1;
        }
      }
      b.writeln(
        '| ${d.day} | ${s.dawnCount} (+${s.dawnCount - lastDawns}) | ${s.townDef.id} | ${_n(s.moonstones)} '
        '| ${s.shards}/${s.stats.shardsEarned} | ${s.skills.length}/'
        '${MoonTree.nodes.length} | ${HelperCards.totalLevels(s)} '
        '| ${s.collection.length}/${Collections.allDreams.length} '
        '| ${Perks.completedSets(s).length} '
        '| ${s.claimedAchievements.length}/${Balance.achievements.length} '
        '| ${s.stats.missionsDone} | ${s.stats.commissionsDone} '
        '| ${unlocks.entries.map((e) => '${e.key} x${e.value}').join(', ')} |',
      );
      lastDawns = s.dawnCount;
    }
    b.writeln('First reached (day): ${r.firstDay}');
    final dull = r.dullSessions(14);
    b.writeln(
      'Sessions in days 1-14 with nothing new: ${dull.length} '
      '${dull.map((x) => 'd${x.day}@${x.hour}').join(' ')}',
    );
    return b.toString();
  }

  static String _n(int v) =>
      v < 1e6 ? '$v' : v.toDouble().toStringAsExponential(2);
}
