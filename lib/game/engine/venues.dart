import 'dart:math' as math;

import '../../core/i18n.dart';
import '../../config/goals.dart';
import '../../config/balance.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../model/game_state.dart';
import '../model/venues_state.dart';
import 'economy.dart';
import 'engine.dart';

/// The town's income a second as rewards count it, hands included. A lucid
/// moment is left out: a show or a mission saved for one would pay the
/// better part of a night.
double _income(GameState s, DateTime now) =>
    Engine.stationRates(s.copyWith(lucid: const LucidState()), now).income;

GameState _with(GameState s, VenuesState v) => s.copyWith(venues: v);

/// The places people visit: build, put a show on, take what it earned.
abstract final class VenueRules {
  /// [d] as it stands in this town: the choice made on its plot (the
  /// first one until then). Every rule goes by it.
  static VenueDef face(GameState s, VenueDef d) {
    final base = Venues.byId[d.id]!;
    if (base.choices.isEmpty) return base;
    final pick = s.growth.picks[Roster.venueId(d.id)];
    for (final c in base.choices) {
      if (c.pick == pick) return c;
    }
    return base.choices.first;
  }

  static BuildingDef plotOf(VenueDef d) => Roster.byId[Roster.venueId(d.id)]!;

  /// Whether [d]'s plot shows on the map: it stands, or can be built.
  static bool seen(GameState s, VenueDef d) =>
      s.venues.venue(d.id).level > 0 ||
      s.tutorialStep >= GameState.tutorialDone && s.growth.level >= d.level;

  /// Every level lifts the whole town a little (Stations.supportIncome),
  /// up to the last look.
  static int topLevel(VenueDef d) => Balance.maxSupportLevel;

  /// What building it costs, or its next level; null at the last one.
  static double? cost(GameState s, VenueDef d) {
    final level = s.venues.venue(d.id).level;
    final plot = plotOf(d);
    return level <= 0
        ? GrowthRules.buildCost(s, plot)
        : level >= topLevel(d)
        ? null
        : StationRules.supportCost(GrowthRules.baseCost(s, plot), level);
  }

  static bool canBuild(GameState s, VenueDef d) {
    if (s.venues.venue(d.id).level <= 0) {
      return seen(s, d) && GrowthRules.canBuild(s, plotOf(d));
    }
    final c = cost(s, d);
    return c != null && s.dreamlight >= c;
  }

  /// Sends a builder to its plot, or adds a level.
  static GameState build(
    GameState s,
    VenueDef d,
    DateTime now, {
    String? pick,
  }) {
    if (!canBuild(s, d)) return s;
    final v = s.venues.venue(d.id);
    if (v.level <= 0) return GrowthRules.build(s, plotOf(d), now, pick: pick);
    final paid = GrowthRules.pay(s, cost(s, d)!);
    return paid.copyWith(
      venues: paid.venues.withVenue(d.id, v.copyWith(level: v.level + 1)),
      stats: paid.stats.copyWith(stationLevels: paid.stats.stationLevels + 1),
    );
  }

  static GameState start(GameState s, VenueDef venue, int show, DateTime now) {
    final d = face(s, venue);
    final v = s.venues.venue(d.id);
    if (d.kind != VenueKind.show ||
        v.level <= 0 ||
        v.playing ||
        show < 0 ||
        show >= d.shows.length) {
      return s;
    }
    final def = d.shows[show];
    if (v.level < def.level) return s;
    final ms = now.millisecondsSinceEpoch;
    return _with(
      s,
      s.venues.withVenue(
        d.id,
        v.copyWith(show: show, startMs: ms, endMs: ms + def.seconds * 1000),
      ),
    );
  }

  /// The show is over, or the wish or the tray is ready (a clock set back
  /// ends the wait too, never blocks it).
  static bool ready(GameState s, VenueDef venue, DateTime now) {
    final d = face(s, venue);
    final v = s.venues.venue(d.id);
    final ms = now.millisecondsSinceEpoch;
    if (d.kind.steady) return false;
    if (d.kind.waits && v.level > 0 && !v.playing) return true;
    return v.playing && (ms >= v.endMs || ms < v.startMs - 60000);
  }

  static Duration left(GameState s, VenueDef d, DateTime now) => Duration(
    milliseconds: math.max(
      0,
      s.venues.venue(d.id).endMs - now.millisecondsSinceEpoch,
    ),
  );

  /// What a place's level and the other places do to its pay.
  static double _bonus(GameState s, int level) {
    var places = 0;
    for (final d in Venues.all) {
      if (s.venues.venue(d.id).level <= 0) continue;
      if (const {
        VenueKind.show,
        VenueKind.wish,
        VenueKind.guests,
      }.contains(face(s, d).kind)) {
        places++;
      }
    }
    return (1 +
            Venues.levelBonus * math.min(level - 1, Venues.levelBonusMost)) *
        math.sqrt(math.min(1, Venues.crowd / math.max(1, places)));
  }

  /// What a wish, a giggle or the gifts of all guests pay now.
  static double wishPay(GameState s, VenueDef venue, DateTime now) {
    final d = face(s, venue);
    final level = math.max(1, s.venues.venue(d.id).level);
    final bonus = _bonus(s, level);
    final gifts = d.kind == VenueKind.guests ? guests(s, d, now) : 1;
    return clampValue(
      math.max(20.0, _income(s, now) * d.pays) * bonus * math.max(1, gifts),
    ).roundToDouble();
  }

  /// Guests at the inn with a gift to leave; the first is there when it
  /// opens.
  static int guests(GameState s, VenueDef venue, DateTime now) {
    final d = face(s, venue);
    final v = s.venues.venue(d.id);
    if (v.level <= 0) return 0;
    if (!v.playing) return 1;
    final ms = now.millisecondsSinceEpoch - v.startMs;
    return ready(s, d, now)
        ? (ms ~/ (d.everySeconds * 1000)).clamp(1, Venues.rooms)
        : 0;
  }

  /// How long the next one takes, in seconds.
  static int waitOf(VenueDef d, int level) => switch (d.kind) {
    VenueKind.stars || VenueKind.shards =>
      (d.everySeconds *
              math.max(
                Venues.quickest,
                math.pow(Venues.quicker, math.max(0, level - 1)),
              ))
          .round(),
    _ => d.everySeconds,
  };

  /// What show [i] would earn now.
  static double pay(GameState s, VenueDef venue, int i, DateTime now) {
    final d = face(s, venue);
    final level = math.max(1, s.venues.venue(d.id).level);
    final bonus = _bonus(s, level);
    return clampValue(
      math.max(
            20.0,
            _income(s, now) * d.shows[i.clamp(0, d.shows.length - 1)].pays,
          ) *
          bonus,
    ).roundToDouble();
  }

  static GameState collect(GameState s, VenueDef venue, DateTime now) {
    final d = face(s, venue);
    if (!ready(s, d, now)) return s;
    final v = s.venues.venue(d.id);
    final ms = now.millisecondsSinceEpoch;
    if (d.kind != VenueKind.show) {
      final next = v.copyWith(
        startMs: ms,
        endMs: ms + waitOf(d, v.level) * 1000,
        times: v.times + 1,
      );
      if (d.kind == VenueKind.treat) {
        return _with(
          s,
          s.venues
              .withVenue(d.id, next)
              .copyWith(hurryMs: ms + hurrySeconds(v.level) * 1000),
        );
      }
      final paid = switch (d.kind) {
        VenueKind.stars => s.copyWith(stars: s.stars + 1),
        VenueKind.shards => s.copyWith(
          shards: s.shards + 1,
          stats: s.stats.copyWith(shardsEarned: s.stats.shardsEarned + 1),
        ),
        _ => Engine.addEarnings(s, wishPay(s, d, now)),
      };
      return _with(paid, paid.venues.withVenue(d.id, next));
    }
    final show = d.shows[v.show.clamp(0, d.shows.length - 1)];
    final paid = RareDreams.addMeter(
      Engine.addEarnings(s, pay(s, d, v.show, now)),
      show.rare * RareDreams.meanThreshold(s),
    );
    return _with(
      paid,
      paid.venues
          .withVenue(d.id, VenueState(level: v.level, show: v.show))
          .copyWith(shows: paid.venues.shows + 1),
    );
  }

  /// Before [venue] changes or goes into a landmark: what waits there is
  /// collected, and a show that still runs is paid too, so nothing is lost.
  static GameState settle(GameState s, VenueDef venue, DateTime now) {
    final v = s.venues.venue(venue.id);
    if (!v.playing) return s;
    final ms = now.millisecondsSinceEpoch;
    if (face(s, venue).kind != VenueKind.show) return collect(s, venue, now);
    final over = v.copyWith(endMs: math.min(v.endMs, ms));
    return collect(_with(s, s.venues.withVenue(venue.id, over)), venue, now);
  }

  static int hurrySeconds(int level) => math.min(
    Venues.hurryMaxSeconds,
    Venues.hurrySeconds + Venues.hurryPerLevel * (level - 1),
  );

  /// The buns still work (a clock set back never makes them last).
  static bool hurrying(GameState s, int nowMs) =>
      nowMs < s.venues.hurryMs &&
      s.venues.hurryMs - nowMs <= Venues.hurryMaxSeconds * 1000;

  static double hurryAt(GameState s, int nowMs) =>
      hurrying(s, nowMs) ? Venues.hurry : 1;

  /// What the places that work by themselves (homes, the bandstand...)
  /// add to all the town makes, together.
  static double music(GameState s) {
    var m = 1.0;
    for (final d in Venues.all) {
      m *= share(s, d);
    }
    return m;
  }

  /// What place [venue] alone multiplies all the town makes by.
  static double share(GameState s, VenueDef venue) {
    final level = s.venues.venue(venue.id).level;
    if (level <= 0) return 1;
    return shareAt(s, face(s, venue), level);
  }

  /// The same for [d] at [level], wherever it stands.
  static double shareAt(GameState s, VenueDef d, int level) {
    if (level <= 0 || d.kind != VenueKind.music) return 1;
    return 1 +
        d.share +
        d.perLevel * (level - 1) +
        (d.perFun > 0 ? d.perFun * level * funOwned(s) : 0);
  }

  /// Fun buildings that stand.
  static int funOwned(GameState s) {
    var n = 0;
    for (final b in Roster.all) {
      if (b.tab == BuildGroup.fun && GrowthRules.isBuilt(s, b.id)) n++;
    }
    return n;
  }

  /// What is left of a build's time with the Builders' Lodge.
  static double lodge(GameState s) => math.max(
    Venues.quickestBuild,
    1 - Venues.buildBonus * s.venues.venue(Venues.lodge.id).level,
  );

  /// The clock tower's share of what comes in while the player is away.
  static double away(GameState s) =>
      1 + Venues.awayBonus * s.venues.venue(Venues.clock.id).level;

  /// How much longer a tap lasts with the tea house.
  static double tea(GameState s) => math.min(
    Venues.teaMax,
    1 + Venues.teaBonus * s.venues.venue(Venues.teahouse.id).level,
  );

  /// The museum's share of all the town makes.
  static double keepsakes(GameState s) =>
      1 +
      Venues.keepsakeBonus *
          s.venues.venue(Venues.museum.id).level *
          RareDreams.found(s);

  /// The archive's share of all the town makes.
  static double archive(GameState s) =>
      1 +
      Venues.archiveBonus *
          s.venues.venue(Venues.archive.id).level *
          math.min(Venues.archiveMost, s.stats.commissionsDone);

  static double _awayWorth(GameState s) =>
      Economy.offlineShare(s) * Economy.supportMultiplier(s);

  /// What a place that works by itself adds, in percent. The clock tower:
  /// how much more comes in while away, compared with a town without it.
  static double percent(GameState s, VenueDef d) =>
      (switch (face(s, d).kind) {
            VenueKind.away =>
              _awayWorth(s) /
                  _awayWorth(
                    _with(s, s.venues.withVenue(d.id, const VenueState())),
                  ),
            VenueKind.tea => tea(s),
            VenueKind.keepsakes => keepsakes(s),
            VenueKind.archive => archive(s),
            VenueKind.builds => 2 - lodge(s),
            _ => share(s, d),
          } -
          1) *
      100;

  /// [percent] in words: "12", or "0.4" while it is small.
  static String percentText(GameState s, VenueDef d) {
    final p = percent(s, d);
    return p > 0 && p < 9.95 && (p - p.round()).abs() > 0.04
        ? p.toStringAsFixed(1)
        : '${p.round()}';
  }

  /// The share of the playing income that comes in while away, now and with
  /// one more level of the clock tower, as shown: "39.6%".
  static (String, String) awayShares(GameState s) {
    final v = s.venues.venue(Venues.clock.id);
    return (
      shareText(Economy.offlineShare(s)),
      shareText(
        Economy.offlineShare(
          _with(
            s,
            s.venues.withVenue(Venues.clock.id, v.copyWith(level: v.level + 1)),
          ),
        ),
      ),
    );
  }

  static String shareText(double share) =>
      '${(share * 100).toStringAsFixed(1)}%';

  // ---------------------------------------------------------- dream drops

  /// Whether a drop floats at [slot]. They come once Luma is done, and
  /// wait. A clock set back never keeps one away for longer than usual.
  static bool drop(GameState s, int slot, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return false;
    if (slot < 0 || slot >= Venues.dropSlots) return false;
    final at = s.venues.dropMs.elementAtOrNull(slot) ?? 0;
    final left = at - now.millisecondsSinceEpoch;
    return left <= 0 || left > Venues.dropSeconds * 1000;
  }

  static bool golden(GameState s, int slot) => s.venues.golden == slot;

  static double dropPay(GameState s, int slot, DateTime now) {
    final gold = golden(s, slot);
    return clampValue(
      math.max(
        gold ? 40 : 2,
        _income(s, now) *
            (gold ? Venues.goldenPaySeconds : Venues.dropPaySeconds),
      ),
    ).roundToDouble();
  }

  static GameState catchDrop(GameState s, int slot, DateTime now) {
    if (!drop(s, slot, now)) return s;
    final paid = Engine.addEarnings(s, dropPay(s, slot, now));
    final v = paid.venues;
    final caught = v.drops + 1;
    return _with(
      paid,
      v.copyWith(
        drops: caught,
        dropMs: List.unmodifiable([
          for (var i = 0; i < Venues.dropSlots; i++)
            i == slot
                ? now.millisecondsSinceEpoch + Venues.dropSeconds * 1000
                : v.dropMs.elementAtOrNull(i) ?? 0,
        ]),
        // The next golden one grows where this one was; it is the fifth
        // first, so that a new player meets one soon.
        golden: caught % Venues.goldenEvery == 4
            ? slot
            : v.golden == slot
            ? -1
            : null,
      ),
    );
  }
}

/// The mission on screen, with how far it is.
class GoalView {
  const GoalView(
    this.def,
    this.number,
    this.have,
    this.need, {
    this.gift = true,
    this.small = false,
  });

  final GoalDef def;

  /// Counted from 0.
  final int number;
  final double have;
  final double need;

  /// Comes with a reward; a new place to build is one itself.
  final bool gift;

  /// One of the small ones that fill a wait: the story goes on after it.
  final bool small;

  bool get done => have >= need;

  /// The next Town Level fills its bar from the last one.
  double get fraction => need <= 0
      ? 1
      : def.kind == GoalKind.town
      ? (have - need + 1).clamp(0.0, 1.0)
      : (have / need).clamp(0.0, 1.0);
}

abstract final class GoalRules {
  static GoalDef defOf(int i) => i < Goals.chain.length
      ? Goals.chain[i]
      : Goals.endless[(i - Goals.chain.length) % Goals.endless.length];

  /// The chapter being played, counted from 0.
  static int chapter(GameState s) =>
      Goals.chapterOf(math.max(0, s.venues.goal));

  static bool _isEndless(int i) => i >= Goals.chain.length;

  /// Where mission [d] stands. Endless ones count what was ever done.
  static double _count(GameState s, GoalDef d, {required bool endless}) {
    if (endless && d.kind == GoalKind.station) {
      return (s.stats.levelsBought + s.stats.stationLevels).toDouble();
    }
    return switch (d.kind) {
      GoalKind.loom => s.looms[d.index].level.toDouble(),
      GoalKind.station => StationRules.level(s, d.station!).toDouble(),
      GoalKind.helper => s.looms[d.index].hasHelper ? 1 : 0,
      GoalKind.keeper => s.station(d.station!).keeper ? 1 : 0,
      GoalKind.cheer => s.venues.cheers.toDouble(),
      GoalKind.venue => s.venues.venue(d.id!).level.toDouble(),
      GoalKind.shows => s.venues.shows.toDouble(),
      GoalKind.treat => s.venues.venue(d.id!).times.toDouble(),
      GoalKind.unlock => UnlockRules.isOpen(s, d.id!) ? 1 : 0,
      GoalKind.machine =>
        (s.station(StationId.works).track(Machine.polisher) +
                s.station(StationId.works).track(Machine.bottler))
            .toDouble(),
      GoalKind.lantern => s.stats.lanternsLit.toDouble(),
      GoalKind.drops => s.venues.drops.toDouble(),
      GoalKind.town => s.growth.town,
      GoalKind.build => GrowthRules.isBuilt(s, d.id!) ? 1 : 0,
    };
  }

  static bool _met(GameState s, int i) {
    final d = defOf(i);
    return !_isEndless(i) && _count(s, d, endless: false) >= d.amount;
  }

  static GoalDef _smallDef(int n) => Goals.small[n % Goals.small.length];

  /// What is on the card now: a small one while a wait is filled, else the
  /// mission itself.
  static GoalView? current(GameState s) {
    final n = s.venues.small;
    if (n < 0) return mission(s);
    if (s.venues.goal < 0 || s.tutorialStep < GameState.tutorialDone) {
      return null;
    }
    final d = _smallDef(n);
    return GoalView(
      d,
      s.venues.goal,
      math.max(0, _count(s, d, endless: true) - s.venues.smallMark),
      d.amount,
      small: true,
    );
  }

  /// Starts a small one in a long wait, and drops one nobody began as soon
  /// as the mission can go on.
  static GameState fill(GameState s, DateTime now) {
    final v = s.venues;
    if (v.goal < 0 || s.tutorialStep < GameState.tutorialDone) return s;
    final play = s.stats.playSeconds;
    if (v.small >= 0) {
      final g = current(s)!;
      // Done meanwhile (its builder finished): its reward comes first.
      final ready =
          (mission(s)?.done ?? false) ||
          (waitSeconds(s, now) ?? double.infinity) <= 0;
      return g.have <= 0 && ready
          ? _with(s, v.copyWith(small: -1, nextSmall: play))
          : s;
    }
    // Looked at once every few seconds: it costs a little to work out.
    if (play < v.nextSmall) return s;
    final long = _waitsLong(s, now);
    // The one after the last, kept in the count of what was done.
    final n = ((play / Goals.smallEvery).floor()) % 999999;
    return _with(
      s,
      long
          ? v.copyWith(
              small: n,
              smallMark: _count(s, _smallDef(n), endless: true),
            )
          : v.copyWith(nextSmall: play + 10),
    );
  }

  /// Whether nothing can be done for the mission for a while: saving up, or
  /// its builder is at work.
  static bool _waitsLong(GameState s, DateTime now) {
    final g = mission(s);
    if (g == null || g.done) return false;
    final job = GrowthRules.jobAt(s, building(s, g.def)?.id ?? '');
    return job != null
        ? GrowthRules.left(job, now).inSeconds > Goals.smallAfter
        : (waitSeconds(s, now) ?? 0) > Goals.smallAfter;
  }

  /// The mission now; none before the tutorial is done.
  static GoalView? mission(GameState s) {
    final i = s.venues.goal;
    if (i < 0 || s.tutorialStep < GameState.tutorialDone) return null;
    if (_isEndless(i)) {
      // The story is told: a new plot is always the next thing.
      final plot = _plot(s);
      if (plot != null) return GoalView(plot, i, 0, 1, gift: false);
    }
    final d = defOf(i);
    // A building that isn't open yet: growing the town is what to do.
    if (building(s, d) case final b? when GrowthRules.level(s) < b.level) {
      return GoalView(
        GoalDef(
          GoalKind.town,
          tr('Grow the town to Level {0}', [b.level]),
          amount: b.level.toDouble(),
        ),
        i,
        s.growth.town,
        b.level.toDouble(),
        gift: false,
      );
    }
    final count = _count(s, d, endless: _isEndless(i));
    return GoalView(
      d,
      i,
      _isEndless(i) || d.fresh ? math.max(0, count - s.venues.mark) : count,
      d.amount,
    );
  }

  /// The first building that can be bought, once the story is told.
  static GoalDef? _plot(GameState s) {
    for (final b in Roster.all) {
      final stage = GrowthRules.stage(s, b);
      if (stage == BuildingStage.open || stage == BuildingStage.building) {
        return _plots[b.id] ??= GoalDef(
          GoalKind.build,
          'Build the ${b.name}',
          id: b.id,
        );
      }
    }
    return null;
  }

  static final Map<String, GoalDef> _plots = {};

  /// The building mission [d] is about, when it is still to be built.
  static BuildingDef? building(GameState s, GoalDef d) {
    final b =
        Roster.byId[switch (d.kind) {
          GoalKind.loom => Roster.loomId(d.index),
          GoalKind.venue => Roster.venueId(d.id!),
          GoalKind.unlock || GoalKind.build => d.id!,
          _ => '',
        }];
    return b == null || GrowthRules.isBuilt(s, b.id) ? null : b;
  }

  /// Finds a player's place in the chain the first time: what they did
  /// before is not asked for again.
  static GameState tick(GameState s) {
    if (s.venues.goal >= 0 || s.tutorialStep < GameState.tutorialDone) {
      return s;
    }
    var i = 0;
    while (i < Goals.chain.length && _met(s, i)) {
      i++;
    }
    return _goTo(s, i);
  }

  static GameState _goTo(GameState s, int i) => _with(
    s,
    s.venues.copyWith(
      goal: i,
      mark: _isEndless(i) || defOf(i).fresh
          ? _count(s, defOf(i), endless: _isEndless(i))
          : 0,
    ),
  );

  /// In the story a reward pays part of the next mission, so its bar never
  /// starts empty and nobody waits long for the next good thing.
  static double _headStart(GameState s) {
    final next = s.venues.goal + 1;
    if (next >= Goals.chain.length) return 0;
    return (cost(_goTo(s, next)) ?? 0) * Goals.headStart(next);
  }

  static double reward(GameState s, DateTime now) {
    if (s.venues.small >= 0) {
      return math.max(25, _income(s, now) * Goals.smallPays).roundToDouble();
    }
    final i = s.venues.goal;
    return clampValue(
      math.max(
        Goals.least(math.min(i, Goals.chain.length)),
        // Without the buns: a promise doesn't shrink when they are eaten.
        math.max(
          _income(_with(s, s.venues.copyWith(hurryMs: 0)), now) *
              Goals.paySeconds,
          _headStart(s),
        ),
      ),
    ).roundToDouble();
  }

  static GameState claim(GameState s, DateTime now) {
    final g = current(s);
    if (g == null || !g.done) return s;
    final paid = Engine.addEarnings(s, reward(s, now));
    if (g.small) {
      return _with(
        paid,
        paid.venues.copyWith(
          small: -1,
          nextSmall: s.stats.playSeconds + Goals.smallEvery,
        ),
      );
    }
    return _goTo(paid.copyWith(stars: paid.stars + g.def.stars), g.number + 1);
  }

  /// What the next step costs, when it is something to buy.
  static double? cost(GameState s) {
    final g = mission(s);
    if (g == null || g.done) return null;
    if (_isEndless(g.number) && g.gift) return null;
    final d = g.def;
    if (building(s, d) case final b?) {
      return GrowthRules.stage(s, b) == BuildingStage.open
          ? GrowthRules.buildCost(s, b)
          : null;
    }
    return switch (d.kind) {
      GoalKind.loom => Engine.costFor(s, d.index, BuyMode.x1),
      GoalKind.station => StationRules.levelCost(s, d.station!),
      GoalKind.helper => Economy.helperCostFor(s, d.index),
      GoalKind.keeper => StationRules.keeperCost(s, d.station!),
      GoalKind.venue => VenueRules.cost(s, Venues.byId[d.id]!),
      GoalKind.machine => switch (StationRules.nextMachine(s)) {
        final m? => StationRules.machineCost(s, m),
        null => null,
      },
      _ => null,
    };
  }

  /// How long until the next step can be paid for with what the helpers
  /// make by themselves; null when it is not a matter of waiting.
  static double? waitSeconds(GameState s, DateTime now) {
    final g = mission(s);
    if (g == null || g.done) return null;
    final price = cost(s);
    final left = price == null ? null : price - s.dreamlight;
    if (left == null) return null;
    if (left <= 0) return 0;
    final rate = Engine.stationRates(s, now, automatedOnly: true).income;
    return rate <= 0 ? null : HomecomingRules.secondsFor(s, left, rate);
  }

  /// A wait this long is a good moment to put the phone down (1.8).
  static const double restSeconds = 300;

  /// Whether the next step can be taken right now.
  static bool canAct(GameState s) {
    final c = cost(s);
    final d = (c == null ? current(s) : mission(s))?.def;
    if (c != null) {
      return s.dreamlight >= c &&
          (building(s, d!) == null || GrowthRules.freeBuilders(s) > 0);
    }
    return switch (d?.kind) {
      GoalKind.cheer ||
      GoalKind.shows ||
      GoalKind.treat ||
      GoalKind.lantern ||
      GoalKind.drops => true,
      _ => false,
    };
  }

  /// With this little left to wait for the mission, the hand rests.
  static const double nearSeconds = 15;

  /// The one thing worth buying now, as its map sprite; none while it is
  /// better to save up. The mission first, then whatever holds the flow
  /// up, if that hardly delays the mission.
  static String? bestBuy(GameState s, DateTime now) {
    if (s.tutorialStep < GameState.tutorialDone) return null;
    final want = cost(s);
    if (want != null && s.dreamlight >= want) {
      return canAct(s) ? _placeOf(s, mission(s)) : null;
    }
    if (!Pipeline.postOpen(s)) return null;
    // As the town runs by itself: a tap must not move the arrow.
    final rates = Engine.stationRates(TapRules.still(s), now);
    // Nearly there: spending now would only send the mission's bar back.
    if (want != null && want - s.dreamlight <= rates.income * nearSeconds) {
      return null;
    }
    final slow = rates.bottleneck;
    if (slow == StationId.looms) {
      final (at, price) = _bestLoom(s, now);
      if (at >= 0 && _small(s, price, want)) return Roster.loomId(at);
    } else if (!_busy(s, slow.name)) {
      final price = StepUps.next(s, slow, now)?.cost;
      if (price != null && _small(s, price, want)) return slow.name;
    }
    return want == null ? null : _sooner(s, want, rates.income, now);
  }

  /// The loom whose next level brings most for its price, and that price.
  /// While that one is still too dear, the best that can be paid now, if it
  /// is nearly as good; -1 when it is better to save.
  static (int, double) _bestLoom(GameState s, DateTime now) {
    var top = 0.0;
    var worth = 0.0;
    var best = -1;
    var price = 0.0;
    var cheap = -1;
    var least = double.infinity;
    for (var i = 0; i < s.looms.length; i++) {
      if (!s.looms[i].owned || _busy(s, Roster.loomId(i))) continue;
      final step = StepUps.next(s, StationId.looms, now, loom: i);
      if (step == null) continue;
      if (step.cost < least) {
        least = step.cost;
        cheap = i;
      }
      final w = StepUps.income(s, step, now) / math.max(step.cost, 1e-9);
      if (w > top) top = w;
      if (step.cost <= s.dreamlight && w > worth) {
        worth = w;
        best = i;
        price = step.cost;
      }
    }
    if (top <= 0) return (cheap, least);
    return worth >= top * 0.25 ? (best, price) : (-1, 0);
  }

  /// Affordable, and no dent in what the mission needs.
  static bool _small(GameState s, double price, double? want) =>
      s.dreamlight >= price && (want == null || price <= want * 0.04);

  /// Whether builders are at [id], or its next level is a new look and
  /// they are all out: a hand there would point at a button that waits.
  static bool _busy(GameState s, String id) {
    if (GrowthRules.jobAt(s, id) != null) return true;
    final loom = Roster.loomOf(id);
    final look = loom >= 0
        ? Economy.lookNext(s.looms[loom].level)
        : StationRules.lookNext(s, StationId.values.byName(id));
    return look && !GrowthRules.canStartLook(s);
  }

  /// The upgrade that brings the mission closest although it costs a good
  /// part of it: it earns its price back before the mission would be paid.
  static String? _sooner(
    GameState s,
    double want,
    double income,
    DateTime now,
  ) {
    if (income <= 0) return null;
    final left = want - s.dreamlight;
    var best = left / income;
    String? at;
    void look(StationId id, String place, {int loom = 0}) {
      if (_busy(s, place)) return;
      final step = StepUps.next(s, id, now, loom: loom);
      if (step == null || step.cost > s.dreamlight) return;
      // With the small steps it makes room for: a big well shows its worth
      // once the Post has caught up.
      var g = step.next;
      var spent = step.cost;
      for (var more = 0; ; more++) {
        final r = Engine.stationRates(TapRules.still(g), now);
        final wait = (left + spent) / math.max(r.income, 1e-9);
        if (wait < best * 0.98) {
          best = wait;
          at = place;
        }
        if (more == 6) break;
        final slow = r.bottleneck;
        if (slow == StationId.looms || _busy(g, slow.name)) break;
        final then = StepUps.next(g, slow, now);
        if (then == null || then.cost > step.cost * 0.3) break;
        g = then.next;
        spent += then.cost;
      }
    }

    for (var i = 0; i < s.looms.length; i++) {
      if (s.looms[i].owned) look(StationId.looms, Roster.loomId(i), loom: i);
    }
    look(StationId.well, 'well');
    look(StationId.post, 'post');
    look(StationId.works, 'works');
    return at;
  }

  /// Where the next upgrade does the most: the cheapest loom when the looms
  /// are the slowest step, else that station.
  static String growSpot(GameState s) {
    final slow = Pipeline.rates(s).bottleneck;
    if (slow != StationId.looms) return slow.name;
    var at = 0;
    for (var i = 1; i < s.looms.length; i++) {
      if (s.looms[i].owned &&
          Engine.costFor(s, i, BuyMode.x1) <
              Engine.costFor(s, at, BuyMode.x1)) {
        at = i;
      }
    }
    return 'loom_$at';
  }

  /// The map sprite the mission is about.
  static String? place(GameState s) => _placeOf(s, current(s));

  static String? _placeOf(GameState s, GoalView? g) {
    if (g == null) return null;
    final d = g.def;
    String station(StationId id) => id == StationId.looms ? 'loom_0' : id.name;
    if (d.kind == GoalKind.station && (g.small || _isEndless(g.number))) {
      return null;
    }
    return switch (d.kind) {
      GoalKind.loom || GoalKind.helper => 'loom_${d.index}',
      GoalKind.station || GoalKind.keeper => station(d.station!),
      GoalKind.cheer => s.looms[0].hasHelper ? 'loom_0' : 'well',
      GoalKind.venue => 'venue_${d.id}',
      GoalKind.shows => 'venue_theater',
      GoalKind.treat => 'venue_${d.id}',
      GoalKind.machine => 'works',
      GoalKind.lantern => 'lantern',
      GoalKind.unlock || GoalKind.build => d.id,
      GoalKind.town => growSpot(s),
      GoalKind.drops => null,
    };
  }
}
