// The town over weeks: players with visits, ads and gems (the seven of the
// 1.9 pacing study), playing the real engine through simulator.dart. Run
// `dart run tool/simulate.dart [days]`; the tests check the same runs.

import 'dart:math' as math;

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';

import 'simulator.dart';

/// How a simulated player plays.
class PlayerProfile {
  const PlayerProfile({
    required this.name,
    required this.hours,
    required this.minutes,
    this.firstMinutes = 35,
    this.tapIntervalSeconds = 3,
    this.ads = 0,
    this.gems = 0,
    this.busy = true,
  });

  static const _five = <double>[8, 12.5, 17, 20, 22.5];

  /// Nobody waits for this player: no ads, no money. Every price is set so
  /// that they finish everything.
  static const free = PlayerProfile(name: 'free', hours: _five, minutes: 8);
  static const watcher = PlayerProfile(
    name: 'watcher',
    hours: _five,
    minutes: 8,
    ads: 6,
  );
  static const payer = PlayerProfile(
    name: 'payer',
    hours: _five,
    minutes: 8,
    gems: 650,
  );
  static const short = PlayerProfile(
    name: 'short',
    hours: [8, 13, 21],
    minutes: 5,
    firstMinutes: 20,
    tapIntervalSeconds: 4,
    busy: false,
  );
  static const heavy = PlayerProfile(
    name: 'heavy',
    hours: [7, 9, 11, 13, 15, 17.5, 20, 22],
    minutes: 22.5,
    firstMinutes: 60,
    tapIntervalSeconds: 2,
    ads: 6,
  );
  static const heavyFree = PlayerProfile(
    name: 'heavy, no ads',
    hours: [7, 9, 11, 13, 15, 17.5, 20, 22],
    minutes: 22.5,
    firstMinutes: 60,
    tapIntervalSeconds: 2,
  );
  static const maximiser = PlayerProfile(
    name: 'maximiser',
    hours: _five,
    minutes: 8,
    ads: 20,
  );

  static const all = [free, watcher, payer, short, heavy, heavyFree, maximiser];

  final String name;

  /// Local hours visits start at, and how long each lasts.
  final List<double> hours;
  final double minutes;

  /// The first evening's visit.
  final double firstMinutes;
  final double tapIntervalSeconds;

  /// Ads a day, most useful first.
  final int ads;

  /// Gems bought with money, there from the first day.
  final int gems;

  /// Taps map moments, plays the minigames and keeps companions.
  final bool busy;
}

/// What a visit brought.
class SessionLog {
  SessionLog(this.day, this.hour);

  final int day;
  final double hour;
  final List<String> unlocks = [];

  bool get meaningful => unlocks.isNotEmpty;
}

class DayRow {
  DayRow(this.day, this.s, this.sessions, this.gems);

  /// Counted from 1.
  final int day;
  final GameState s;
  final List<SessionLog> sessions;

  /// Gems earned that day, without bought ones.
  final int gems;
}

/// One thing that happened: when by the clock and in play time.
typedef SimEvent = ({double days, double play, String what});

class LongSimResult {
  LongSimResult(this.profile);

  final PlayerProfile profile;
  final List<DayRow> days = [];
  final List<SessionLog> sessions = [];
  final List<SimEvent> events = [];

  /// Play seconds of every purchase, and the longest stretch online in
  /// which nothing could be bought: in the first hour and after.
  final List<double> buys = [];
  double firstHourGap = 0;
  double longestGap = 0;

  /// Days from install (a fraction) and play seconds to each Town Level.
  final Map<int, SimEvent> levels = {};

  /// The town's income when it reached each Town Level, what calibrate.dart
  /// sets the prices by.
  final Map<int, double> incomes = {};
  late GameState s;

  double? dayOf(int level) => levels[level]?.days;

  SimEvent? first(String what) {
    for (final e in events) {
      if (e.what.startsWith(what)) return e;
    }
    return null;
  }

  /// Days up to [until] with no building, Town Level, look or decoration.
  List<int> emptyDays(int until) {
    final seen = <int>{
      for (final e in events)
        if (!e.what.startsWith('unlock')) e.days.floor(),
      for (final e in levels.values) e.days.floor(),
    };
    return [
      // The last day is cut short by the end of the run.
      for (var d = 0; d < until && d < days.length - 1; d++)
        if (!seen.contains(d)) d + 1,
    ];
  }

  /// Seconds between buys from [from] to [to] seconds of play; several in
  /// one moment count once.
  List<double> gaps(double from, double to) {
    final out = <double>[];
    double? last;
    for (final t in buys) {
      if (t < from || t > to) continue;
      if (last != null && t - last > 0.5) out.add(t - last);
      last = t;
    }
    return out..sort();
  }
}

/// The simulated player.
class LongSimulator {
  LongSimulator(this.profile, {this.verbose = false});

  final PlayerProfile profile;
  final bool verbose;

  /// The evening of the install.
  static final DateTime installDay = DateTime(2027, 1, 1, 19);

  late final Simulator _player = Simulator(
    tapIntervalSeconds: profile.tapIntervalSeconds,
    moments: profile.busy,
  );

  /// Before putting the phone down: hire whoever is affordable, so the town
  /// runs while away.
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

  /// Every play of the minigames at a silver average; companions.
  GameState games(GameState s, DateTime now) {
    if (!profile.busy) return s;
    for (final def in Minigames.shipped) {
      while (MinigameRules.canStart(s, def.id, now)) {
        final next = MinigameRules.simulatePlay(s, def.id, now);
        if (identical(next, s)) break;
        s = next;
      }
    }
    s = Engine.hatch(s, now).state;
    for (final id in s.companions.levels.keys.toList()) {
      s = Engine.feedCompanion(s, id);
    }
    return s;
  }

  /// Gems go to builders first; what is left skips a wait now and then.
  GameState _spendGems(GameState s, DateTime now) {
    final hired = GrowthRules.hireBuilder(s);
    // The third comes free at Town Level 20: no point in paying for it.
    if (s.growth.builders >= 3) s = hired;
    if (s.growth.builders < Builders.most) return s;
    for (final j in s.growth.jobs) {
      final gems = GrowthRules.skipGems(s, j.id, now)!;
      if (gems <= s.stars * 0.1) s = GrowthRules.skip(s, j.id, now);
    }
    return s;
  }

  // -------------------------------------------------------- housekeeping

  /// Gems by where they came from, days 1 to 7 and after.
  final Map<String, int> gemsFrom = {};
  int _day = 1;

  /// Light by where it came from, in seconds of the income of the moment.
  final Map<String, double> lightFrom = {};

  void _gems(String from, GameState a, GameState b) {
    if (b.dreamlight > a.dreamlight) {
      final key = '${_day <= 7 ? 'week 1' : 'later'} $from';
      lightFrom[key] =
          (lightFrom[key] ?? 0) +
          (b.dreamlight - a.dreamlight) /
              Economy.potentialIncome(a, boosted: false);
    }
    if (b.stars <= a.stars) return;
    final key = '${_day <= 7 ? 'week 1' : 'later'} $from';
    gemsFrom[key] = (gemsFrom[key] ?? 0) + b.stars - a.stars;
  }

  GameState chores(GameState s, DateTime now) {
    var last = s;
    void from(String what) {
      _gems(what, last, s);
      last = s;
    }

    s = Engine.claimChest(s, now);
    from('chest');
    for (final a in Engine.claimableAchievements(s)) {
      s = Engine.claimAchievement(s, a.id);
    }
    from('achievements');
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
    from('missions');
    for (var i = s.commissions.length - 1; i >= 0; i--) {
      if (s.commissions[i].done) s = Engine.claimCommission(s, i, now);
    }
    from('requests');
    for (var guard = 0; guard < 10; guard++) {
      final options = SkillRules.available(s)
          .where((n) => Engine.canBuySkill(s, n.id))
          .toList();
      if (options.isEmpty) break;
      s = Engine.buySkill(s, options.first.id);
    }
    // Ranks once the tree is grown, or when the next node leaves enough.
    for (var guard = 0; guard < 20; guard++) {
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
    s = games(s, now);
    from('games');
    s = _playEvent(s, now);
    from('event');
    return _spendGems(s, now);
  }

  /// Ads watched today, and in all.
  int _adsToday = 0;
  int watched = 0;
  final Map<String, int> watchedKinds = {};

  bool _ad(String kind) {
    if (_adsToday >= profile.ads) return false;
    _adsToday++;
    watched++;
    watchedKinds[kind] = (watchedKinds[kind] ?? 0) + 1;
    return true;
  }

  /// Takes what is offered for an ad now, while there are ads left today:
  /// the boost first, one rush, then whatever else there is.
  GameState _watch(GameState s, DateTime now) {
    if (!OfferRules.settled(s) || _adsToday >= profile.ads) return s;
    if (s.boostEndMs <= now.millisecondsSinceEpoch &&
        OfferRules.boostsLeft(s, now) > 0 &&
        (profile.ads > 6 || (watchedToday['boost'] ?? 0) < 2) &&
        _ad('boost')) {
      watchedToday['boost'] = (watchedToday['boost'] ?? 0) + 1;
      s = Engine.addBoost(
        OfferRules.countBoost(s, now),
        now,
        Balance.boostHours,
      );
    }
    final slow = OfferRules.rushHelps(s, now);
    if (slow != null &&
        (profile.ads > 6 || (watchedToday['rush'] ?? 0) < 1) &&
        _ad('rush')) {
      watchedToday['rush'] = (watchedToday['rush'] ?? 0) + 1;
      s = OfferRules.rush(s, slow, now);
    }
    if (profile.ads <= 6) return s;
    for (final j in s.growth.jobs) {
      if (GrowthRules.canCut(s, j.id, now) && _ad('buildCut')) {
        s = GrowthRules.cut(s, j.id, now);
      }
    }
    if (Engine.freeStarAdsLeft(s, now) > 0 && _ad('gems')) {
      s = Engine.grantFreeStars(s, now);
    }
    for (final place in [null, ...IslandId.values]) {
      final offer = OfferRules.showing(s, place, now);
      if (offer != null && _ad(offer.kind.name)) {
        s = OfferRules.take(s, offer, now);
      }
    }
    for (final kind in Offers.gifts.keys) {
      if (OfferRules.canAsk(s, kind, now) && _ad(kind.name)) {
        s = OfferRules.ask(s, kind, now);
      }
    }
    for (final id in IslandId.values) {
      if (OfferRules.canSpeedUp(s, id, now) && _ad('islandSpeed')) {
        s = OfferRules.speedUp(s, id, now);
      }
    }
    for (final def in Minigames.shipped) {
      if (OfferRules.canAddPlay(s, def.id, now) && _ad('play')) {
        s = OfferRules.addPlay(s, def.id, now);
      }
    }
    return s;
  }

  final Map<String, int> watchedToday = {};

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

  /// Seconds played since the install.
  double _play = 0;
  double _gapStart = 0;

  static final _rng = DartRandomSource(7);

  void _note(LongSimResult r, GameState a, GameState b, DateTime now) {
    if (identical(a, b)) return;
    final days = now.difference(installDay).inSeconds / 86400;
    void event(String what) {
      r.events.add((days: days, play: _play, what: what));
      if (verbose) {
        // ignore: avoid_print
        print(
          'd${days.toStringAsFixed(2)} '
          '${(_play / 60).toStringAsFixed(1)}m TL${b.growth.town.toStringAsFixed(2)} $what',
        );
      }
    }

    for (final j in b.growth.jobs) {
      if (GrowthRules.jobAt(a, j.id) == null) {
        event(
          '${j.kind == BuildKind.build ? 'build' : 'look'} ${j.id} '
          '(${((j.endMs - j.startMs) / 60000).toStringAsFixed(1)} min)',
        );
      }
    }
    final instant =
        b.growth.looks -
        a.growth.looks -
        a.growth.jobs.where((j) => j.kind == BuildKind.look).length;
    if (instant > 0) event('look at once');
    if (DecorRules.all(b) > DecorRules.all(a)) event('decoration');
    if (!identical(a.unlocked, b.unlocked)) {
      for (final id in b.unlocked.difference(a.unlocked)) {
        event('unlock $id');
      }
    }
    for (var l = a.growth.level + 1; l <= b.growth.level; l++) {
      r.levels[l] = (days: days, play: _play, what: 'level $l');
      r.incomes[l] = Economy.potentialIncome(b, boosted: false);
      if (verbose) {
        // ignore: avoid_print
        print(
          'd${days.toStringAsFixed(2)} ${(_play / 60).toStringAsFixed(1)}m '
          '== TOWN LEVEL $l income ${_n(r.incomes[l]!)} flow '
          '${_n(Pipeline.flow(b, automatedOnly: false))} global '
          '${_n(Economy.globalMultiplier(b, boosted: false))} support '
          '${_n(Economy.supportMultiplier(b))} value '
          '${_n(Pipeline.valueFactor(b, 0))} '
          'light ${_n(b.dreamlight)} well ${b.well.level} post '
          '${b.post.level}x${b.post.carriers} looms '
          '${b.looms.map((x) => x.level).join(',')} gems ${b.stars}',
        );
      }
    }
  }

  GameState _visit(
    LongSimResult r,
    GameState s,
    DateTime start,
    double minutes,
  ) {
    var now = start;
    final before = s;
    final report = Engine.computeOffline(s, now);
    if (OfferRules.settled(s) &&
        report.earned > 0 &&
        report.awaySeconds > 3600 &&
        (profile.ads > 6 || (watchedToday['welcome'] ?? 0) < 3) &&
        _ad('welcome')) {
      watchedToday['welcome'] = (watchedToday['welcome'] ?? 0) + 1;
      s = Engine.applyOffline(s, report, now, multiplier: 2);
    } else {
      s = Engine.applyOffline(s, report, now);
    }
    _gems('away', before, s);
    _note(r, before, s, now);
    s = DiaryRules.turn(s, now);
    s = Engine.refreshMissions(s, now);
    final first = _play < 3600;
    final dt = first ? 1 : 2;
    final every = first ? 1 : 6;
    final seconds = (minutes * 60).round();
    var sinceTap = profile.tapIntervalSeconds;
    _gapStart = _play;
    void tick() {
      final a = s;
      now = now.add(Duration(seconds: dt));
      _play += dt;
      s = Engine.tick(s, dt.toDouble(), now, _rng);
      // Luma hands her present over at the end of the lessons.
      if (_play >= 180) s = OfferRules.gift(s, now);
      _gems('levels and builds', a, s);
      _note(r, a, s, now);
    }

    for (var t = 0; t < seconds; t += dt) {
      if (t % (first ? 5 : 30) == 0) {
        final a = s;
        s = chores(s, now);
        if (profile.ads > 0) s = _watch(s, now);
        _note(r, a, s, now);
      }
      if (t % every == 0) {
        final a = s;
        if (Simulator.automation(s) == 0) s = _player.firstHire(s, now);
        s = _player.buyBest(s, now, bought: (_) => r.buys.add(_play));
        _gems('levels and builds', a, s);
        _note(r, a, s, now);
        // Could anything at all be bought? Then this is no wait.
        final gap = _play - _gapStart;
        if (!identical(a, s) || gap > 20 && _affordable(s, now)) {
          _gapStart = _play;
        } else if (_play < 3600) {
          r.firstHourGap = math.max(r.firstHourGap, gap);
        } else {
          r.longestGap = math.max(r.longestGap, gap);
        }
      }
      if (t % 60 == 0) {
        final a = s;
        final spent = away(s, now, seconds - t);
        s = spent.$1;
        _note(r, a, s, now);
        // The town goes on while the player is elsewhere.
        for (var left = spent.$2; left > 0; left -= dt) {
          tick();
          t += dt;
        }
        if (spent.$2 > 0) _gapStart = _play;
      }
      sinceTap += dt;
      if (sinceTap >= profile.tapIntervalSeconds) {
        sinceTap = 0;
        final a = s;
        s = _player.tap(s, now);
        _gems('town', a, s);
        for (var i = 0; i < (s.event?.looms.length ?? 0); i++) {
          s = Engine.eventTapLoom(s, i, now);
        }
        _note(r, a, s, now);
      }
      tick();
    }
    final a = s;
    s = chores(s, now);
    s = away(s, now, 0).$1;
    s = _automate(s, now);
    _note(r, a, s, now);
    return Engine.touch(s, now);
  }

  bool _affordable(GameState s, DateTime now) =>
      _player.options(s, now).any((o) => o.cost <= s.dreamlight);

  /// What the player does on the islands once a minute, and the seconds it
  /// took (world_sim.dart plays them; here the town is all there is).
  /// [left] is what remains of the visit, 0 when it ends.
  (GameState, int) away(GameState s, DateTime now, int left) => (s, 0);

  /// More news of a visit, from the islands.
  List<String> islandNews(GameState a, GameState b) => const [];

  static int _rarities(GameState s) =>
      s.cards.values.fold(0, (sum, c) => sum + c.rarity);

  List<String> _news(GameState a, GameState b) => [
    if (b.growth.level > a.growth.level) 'town level',
    if (b.growth.built > a.growth.built) 'building',
    if (b.growth.looks > a.growth.looks) 'look',
    if (b.growth.landmarks.length > a.growth.landmarks.length) 'landmark',
    if (DecorRules.all(b) > DecorRules.all(a)) 'decoration',
    for (final id in b.unlocked.difference(a.unlocked)) 'unlock $id',
    if (keeperStations.any(
      (id) => b.station(id).keeperLevel > a.station(id).keeperLevel,
    ))
      'keeper',
    if (b.research.done.length > a.research.done.length) 'research',
    if (b.companions.levels.length > a.companions.levels.length) 'companion',
    if (Engine.unlockedTowns(b).length > Engine.unlockedTowns(a).length) 'town',
    if (b.skills.length > a.skills.length) 'skill',
    if (SkillRules.totalRanks(b) > SkillRules.totalRanks(a)) 'moonlit rank',
    if (b.missions.chestSteps > a.missions.chestSteps) 'weekly chest',
    if (HelperCards.totalLevels(b) > HelperCards.totalLevels(a)) 'card level',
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

  /// Gems that came in, spent or not.
  static int _gemsSpent(GameState a, GameState b) {
    var spent = 0;
    for (var n = a.growth.builders + 1; n <= b.growth.builders; n++) {
      if (n > 3) spent += Builders.gems[n]!;
    }
    return spent;
  }

  LongSimResult run({int days = 30}) {
    final r = LongSimResult(profile);
    var s = Engine.skipTutorial(
      GameState.initial(installDay.millisecondsSinceEpoch),
      installDay,
    );
    s = s.copyWith(stars: s.stars + profile.gems);
    final midnight = DateTime(
      installDay.year,
      installDay.month,
      installDay.day,
    );
    for (var d = 0; d < days; d++) {
      _day = d + 1;
      _adsToday = 0;
      watchedToday.clear();
      final todays = <SessionLog>[];
      final dawn = s;
      final from = DateTime(midnight.year, midnight.month, midnight.day + d);
      final visits = <(DateTime, double)>[
        if (d == 0) (installDay, profile.firstMinutes),
        for (final h in profile.hours)
          if (d > 0 || h >= 21)
            (from.add(Duration(minutes: (h * 60).round())), profile.minutes),
      ];
      for (final (start, minutes) in visits) {
        final log = SessionLog(d + 1, start.hour + start.minute / 60);
        final before = s;
        s = _visit(r, s, start, minutes);
        log.unlocks.addAll(_news(before, s));
        todays.add(log);
        r.sessions.add(log);
      }
      r.days.add(
        DayRow(d + 1, s, todays, s.stars - dawn.stars + _gemsSpent(dawn, s)),
      );
    }
    r.s = s;
    return r;
  }

  static String _n(double v) =>
      v < 1e4 ? v.toStringAsFixed(1) : v.toStringAsExponential(2);
}

/// The pacing the game is held to (DECISIONS.md, "1.9 round 2"), from the
/// numbers of the pacing study.
abstract final class Pacing {
  static String _d(double? v) => v?.toStringAsFixed(1) ?? 'never';

  static double _median(List<double> v) => v.isEmpty ? 0 : v[v.length ~/ 2];

  /// What the free player's month misses.
  static List<String> freeFailures(LongSimResult r) {
    final f = <String>[];
    void day(int level, double lo, double hi) {
      final at = r.dayOf(level);
      if (r.days.length < lo) return;
      if (at == null || at < lo || at > hi) {
        f.add('Town Level $level on day ${_d(at)} (target $lo to $hi)');
      }
    }

    void minute(String what, double? at, double lo, double hi) {
      if (at == null || at < lo * 60 || at > hi * 60) {
        f.add(
          '$what at minute ${_d(at == null ? null : at / 60)} '
          '(target $lo to $hi)',
        );
      }
    }

    minute('Town Level 5', r.levels[5]?.play, 3, 13);
    minute('Town Level 10', r.levels[10]?.play, 16, 40);
    minute('first new look', r.first('look')?.play, 0.5, 25);
    day(15, 0.6, 1.3);
    day(30, 4.5, 7.5);
    day(40, 12, 18);
    day(45, 19, 26);
    final early = _median(r.gaps(0, 600));
    if (early < 1 || early > 20) {
      f.add('${_d(early)} s between buys in the first ten minutes');
    }
    if (r.firstHourGap > 180) {
      f.add('${_d(r.firstHourGap)} s with nothing to buy in the first hour');
    }
    // Between two merges the town alone has quieter hours; the islands fill
    // them (simulate_world.dart).
    if (r.longestGap > 500) {
      f.add('${_d(r.longestGap)} s with nothing to buy later');
    }
    final empty = r.emptyDays(30);
    if (empty.isNotEmpty) f.add('days with nothing new: $empty');
    return f;
  }

  /// What is wrong for the others: ads help but never replace playing,
  /// money buys no lead, three short visits keep up, and nobody is through
  /// in a month.
  static List<String> otherFailures(Map<String, LongSimResult> all) {
    final free = all['free'];
    if (free == null) return const [];
    final f = <String>[];
    void ratio(String who, double lo, double hi) {
      final r = all[who];
      if (r == null || free.dayOf(35) == null) return;
      final v = speed(r, free);
      if (v < lo || v > hi) {
        f.add('$who is ${v.toStringAsFixed(2)}x as fast (target $lo to $hi)');
      }
    }

    ratio('watcher', 1.2, 1.7);
    ratio('maximiser', 1.2, 2);
    ratio('payer', 0.95, 1.3);
    ratio('short', 0.55, 1);
    void level(String who, int l, double lo, double hi) {
      final r = all[who];
      if (r == null) return;
      final at = r.dayOf(l) ?? double.infinity;
      if (at < lo || at > hi && r.days.length > hi) {
        f.add('$who is at Town Level $l on day ${at.toStringAsFixed(1)}');
      }
    }

    level('short', 40, 0, 22.5);
    level('heavy', 60, 42, double.infinity);
    return f;
  }

  /// How much sooner [r] reaches the levels than [free]: a mean of day
  /// ratios over the Town Levels from [from] to [to].
  static double speed(
    LongSimResult r,
    LongSimResult free, {
    int from = 25,
    int to = 45,
  }) {
    var sum = 0.0;
    var n = 0;
    for (var l = from; l <= to; l++) {
      final a = r.dayOf(l), b = free.dayOf(l);
      if (a == null || b == null) continue;
      sum += b / a;
      n++;
    }
    return n == 0 ? 0 : sum / n;
  }
}
