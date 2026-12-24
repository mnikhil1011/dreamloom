// Long-run balance simulator: plays 30+ days of Dreamloom with the real
// engine for an "active" and a "casual" player, using every content
// system (towns, Moon Tree, cards, missions, commissions, rare dreams,
// lucid moments, high tides, events). Run `dart run tool/simulate_long.dart`;
// test/balance_long_test.dart runs it in CI and checks the pacing targets.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/dawn_ranks.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';

import 'simulator.dart';

/// How a simulated player plays.
class PlayerProfile {
  const PlayerProfile({
    required this.name,
    required this.sessionHours,
    required this.sessionMinutes,
    required this.tapIntervalSeconds,
    this.shortDayEvery = 0,
    this.moments = false,
    this.minigames = false,
    this.ads = false,
  });

  /// Two kinds of player the pacing targets are written for.
  static const active = PlayerProfile(
    name: 'active',
    sessionHours: [7.5, 11, 14.5, 18, 21.5],
    sessionMinutes: 30,
    tapIntervalSeconds: 2,
    moments: true,
    minigames: true,
  );

  /// The active player who also takes every offer there is for an ad.
  static const watcher = PlayerProfile(
    name: 'watcher',
    sessionHours: [7.5, 11, 14.5, 18, 21.5],
    sessionMinutes: 30,
    tapIntervalSeconds: 2,
    moments: true,
    minigames: true,
    ads: true,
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

  /// Taps map moments, uses keeper skills and lights lanterns.
  final bool moments;

  /// Plays the limited minigames every day (silver average) and keeps
  /// companions.
  final bool minigames;

  /// Watches an ad for everything that is offered.
  final bool ads;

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

  /// The town player (tool/simulator.dart): stations, keepers, machines,
  /// research and looms by payback; hand cycles, skills, lanterns and map
  /// moments for the active player.
  late final Simulator _player = Simulator(
    tapIntervalSeconds: profile.tapIntervalSeconds,
    moments: profile.moments,
  );

  /// Buys the best-payback option repeatedly while affordable.
  GameState _buy(GameState s, DateTime now) {
    s = _player.buyBest(s, now);
    final cap = Engine.offlineCapUpgradeCost(s);
    if (cap != null && cap < s.dreamlight * 0.2) {
      s = Engine.buyOfflineCapUpgrade(s);
    }
    return s;
  }

  bool _playedFreeGame = false;

  /// Before putting the phone down: hire the well and Post keepers and
  /// loom helpers that are affordable, so the town runs while away.
  static GameState _automate(GameState s, DateTime now) {
    for (final id in [StationId.well, StationId.post]) {
      if (StationRules.canHireKeeper(s, id)) {
        s = Engine.hireKeeper(s, id, now);
      }
    }
    for (var i = 0; i < s.looms.length; i++) {
      if (Engine.canHire(s, i)) s = Engine.hireHelper(s, i, now);
    }
    return s;
  }

  /// The active player plays the limited minigames every day at a silver
  /// average, and Bottle the Nightmare now and then; builds the buildings
  /// once Nightmare Edge opens; hatches and feeds companions.
  GameState _nightmareWork(GameState s, DateTime now) {
    if (!profile.minigames) return s;
    for (final def in Minigames.shipped) {
      if (!s.minigame(def.id).built) {
        final cost = MinigameRules.buildCost(s, def);
        if (cost != null && cost < s.dreamlight * 0.3) {
          s = Engine.buildMinigame(s, def.id, now);
        }
      }
      if (def.limited) {
        while (MinigameRules.canStart(s, def.id, now)) {
          final next = MinigameRules.simulatePlay(s, def.id, now);
          if (identical(next, s)) break;
          s = next;
        }
      } else if (!_playedFreeGame && MinigameRules.canStart(s, def.id, now)) {
        // Unlimited games (Bottle the Nightmare): once a session.
        s = MinigameRules.simulatePlay(s, def.id, now);
        _playedFreeGame = true;
      }
    }
    s = Engine.hatch(s, now).state;
    for (final id in s.companions.levels.keys.toList()) {
      s = Engine.feedCompanion(s, id);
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
    s = Engine.claimDailyBonus(s);
    for (var i = 0; i < 5; i++) {
      s = Engine.openWeeklyChest(s);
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
    // Ranks once the tree is grown, or when the next node leaves enough.
    for (var guard = 0; guard < (buySkills ? 20 : 0); guard++) {
      final open =
          SkillBranch.values.where((b) => SkillRules.canRankUp(s, b)).toList()
            ..sort(
              (a, b) => SkillRules.rankCost(
                s,
                a,
              ).compareTo(SkillRules.rankCost(s, b)),
            );
      if (open.isEmpty) break;
      final node = SkillRules.available(s).firstOrNull;
      final spare = s.shards - (node?.cost ?? 0);
      if (spare < SkillRules.rankCost(s, open.first)) break;
      s = Engine.rankUpBranch(s, open.first);
    }
    for (final id in s.cards.keys.toList()) {
      while (Engine.canLevelUpCard(s, id)) {
        s = Engine.levelUpCard(s, id);
      }
    }
    if (Engine.lucidVisible(s, now)) s = Engine.tapLucid(s, now);
    if (s.nightmareVisible) s = Engine.tapNightmare(s, now).state;
    if (Engine.highTideAvailable(s, now)) s = Engine.collectHighTide(s, now);
    s = _nightmareWork(s, now);
    return _playEvent(s, now);
  }

  /// Takes what is offered for an ad now.
  GameState _watch(GameState s, DateTime now) {
    // One when the last has run out, as a player would.
    if (OfferRules.settled(s) && s.boostEndMs <= now.millisecondsSinceEpoch) {
      s = Engine.addBoost(s, now, Balance.boostHours);
      watched++;
    }
    if (OfferRules.settled(s) && Engine.freeStarAdsLeft(s, now) > 0) {
      s = Engine.grantFreeStars(s, now);
      watched++;
    }
    for (final place in [null, ...IslandId.values]) {
      final offer = OfferRules.showing(s, place, now);
      if (offer == null) continue;
      s = OfferRules.take(s, offer, now);
      watched++;
      watchedKinds[offer.kind.name] = (watchedKinds[offer.kind.name] ?? 0) + 1;
    }
    for (final id in IslandId.values) {
      if (!OfferRules.canSpeedUp(s, id, now)) continue;
      s = OfferRules.speedUp(s, id, now);
      watched++;
    }
    for (final def in Minigames.shipped) {
      if (!def.limited || !OfferRules.canAddPlay(s, def.id, now)) continue;
      s = OfferRules.addPlay(s, def.id, now);
      watched++;
    }
    return s;
  }

  /// Ads watched in all.
  int watched = 0;
  final Map<String, int> watchedKinds = {};

  GameState _playEvent(GameState s, DateTime now) {
    final e = Engine.activeEvent(now, s);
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
    _playedFreeGame = false;
    s = Engine.refreshMissions(s, now);
    var dawns = 0;
    // Two-second steps: the engine is exact over any step up to its
    // limit, and the 30-day runs stay quick.
    const dt = 2;
    final seconds = (minutes * 60).round();
    var sinceTap = profile.tapIntervalSeconds;
    for (var t = 0; t < seconds; t += dt) {
      if (t % 6 == 0) {
        s = _chores(s, now);
        if (profile.ads) s = _watch(s, now);
        // The payback search is the slow part: every 18 s is enough.
        if (t % 18 == 0) s = _buy(s, now);
        final gain = Economy.dawnGain(s);
        if (Economy.canDawn(s) && gain >= dawnFraction * s.moonstones) {
          if (trace) {
            // ignore: avoid_print
            print(
              'dawn ${s.dawnCount + 1} at ${now.toIso8601String()} t=$t '
              'M=${s.moonstones} +$gain run=${s.runEarned.toStringAsExponential(2)} '
              'E=${s.totalEarned.toStringAsExponential(2)} '
              'cards=${HelperCards.totalLevels(s)} lv=${s.looms.map((l) => l.level).join(',')} '
              'value=${Pipeline.valueFactor(s, now.millisecondsSinceEpoch).toStringAsFixed(2)} '
              'well=${s.well.level} post=${s.post.level}',
            );
          }
          s = Engine.dawn(s, now, town: _bestTown(s));
          dawns++;
          s = _buy(s, now);
        }
      }
      if (t % 60 == 0) {
        final spent = away(s, now, seconds - t);
        s = spent.$1;
        // The town goes on while the player is elsewhere.
        for (var left = spent.$2; left > 0; left -= dt) {
          now = now.add(const Duration(seconds: dt));
          s = Engine.tick(s, dt.toDouble(), now, rng);
          t += dt;
        }
      }
      sinceTap += dt;
      if (sinceTap >= profile.tapIntervalSeconds) {
        sinceTap = 0;
        s = _player.tap(s, now);
        for (var i = 0; i < (s.event?.looms.length ?? 0); i++) {
          s = Engine.eventTapLoom(s, i, now);
        }
      }
      now = now.add(const Duration(seconds: dt));
      s = Engine.tick(s, dt.toDouble(), now, rng);
    }
    s = _chores(s, now);
    s = away(s, now, 0).$1;
    s = _automate(s, now);
    return (s: Engine.touch(s, now), dawns: dawns);
  }

  /// What the player does on the islands once a minute, and the seconds it
  /// took ([WorldSimulator] plays them; here the town is all there is).
  /// [left] is what remains of the session, 0 when it ends.
  (GameState, int) away(GameState s, DateTime now, int left) => (s, 0);

  /// More news of a session, from the islands.
  List<String> islandNews(GameState a, GameState b) => const [];

  static int _cardLevels(GameState s) => HelperCards.totalLevels(s);
  static int _rarities(GameState s) =>
      s.cards.values.fold(0, (sum, c) => sum + c.rarity);
  static int _everOwned(GameState s) =>
      s.stats.townBestOwned.fold(0, (a, b) => a + b);

  List<String> _unlocks(GameState a, GameState b) => [
    for (final id in b.unlocked.difference(a.unlocked)) 'unlock $id',
    if (keeperStations
        .where((id) => b.station(id).keeperLevel > a.station(id).keeperLevel)
        .isNotEmpty)
      'keeper',
    if (b.research.done.length > a.research.done.length) 'research',
    if (b.companions.levels.length > a.companions.levels.length) 'companion',
    if (_everOwned(b) > _everOwned(a)) 'loom',
    if (Engine.unlockedTowns(b).length > Engine.unlockedTowns(a).length) 'town',
    if (b.skills.length > a.skills.length) 'skill',
    if (SkillRules.totalRanks(b) > SkillRules.totalRanks(a)) 'moonlit rank',
    if (DawnRanks.rank(b.dawnCount) > DawnRanks.rank(a.dawnCount)) 'dawn rank',
    if (b.missions.chestSteps > a.missions.chestSteps) 'weekly chest',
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
    ...islandNews(a, b),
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
        mark('all districts', Engine.districts(s).every((x) => x.open), d + 1);
        mark('first companion', s.companions.levels.isNotEmpty, d + 1);
        mark('5 research', s.research.done.length >= 5, d + 1);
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
