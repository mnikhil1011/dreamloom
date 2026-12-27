import 'dart:math' as math;

import '../../config/goals.dart';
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
  /// Whether [d]'s plot shows on the map.
  static bool seen(GameState s, VenueDef d) =>
      s.venues.venue(d.id).level > 0 ||
      s.tutorialStep >= GameState.tutorialDone &&
          s.dawnCount >= d.dawns &&
          (s.dawnCount > 0 || s.town > 0
              ? _earlierBuilt(s, d)
              : GoalRules.chapter(s) > opens(d));

  /// Someone past a Dawn gets the plots one after the other.
  static bool _earlierBuilt(GameState s, VenueDef d) {
    for (final e in Venues.all) {
      if (e.id == d.id) return true;
      if (s.venues.venue(e.id).level <= 0) return false;
    }
    return true;
  }

  /// The chapter whose end opens [d]'s plot.
  static int opens(VenueDef d) =>
      Goals.chapters.indexWhere((c) => c.venue == d.id);

  /// The level from which another one would change nothing: never sold.
  static int topLevel(VenueDef d) => switch (d.kind) {
    VenueKind.treat =>
      1 +
          ((Venues.hurryMaxSeconds - Venues.hurrySeconds) /
                  Venues.hurryPerLevel)
              .ceil(),
    VenueKind.tea => ((Venues.teaMax - 1) / Venues.teaBonus).ceil(),
    VenueKind.stars || VenueKind.shards =>
      1 + (math.log(Venues.quickest) / math.log(Venues.quicker)).ceil(),
    _ => VenueState.maxLevel,
  };

  static double? cost(GameState s, VenueDef d) {
    final level = s.venues.venue(d.id).level;
    return level >= topLevel(d)
        ? null
        : clampValue(d.cost * math.pow(d.growth, level));
  }

  static bool canBuild(GameState s, VenueDef d) {
    final c = cost(s, d);
    return c != null && seen(s, d) && s.dreamlight >= c;
  }

  /// Builds it, or adds a level.
  static GameState build(GameState s, VenueDef d) {
    if (!canBuild(s, d)) return s;
    final v = s.venues.venue(d.id);
    return s.copyWith(
      dreamlight: s.dreamlight - cost(s, d)!,
      venues: s.venues.withVenue(d.id, v.copyWith(level: v.level + 1)),
    );
  }

  static GameState start(GameState s, VenueDef d, int show, DateTime now) {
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
  static bool ready(GameState s, VenueDef d, DateTime now) {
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

  /// What a wish, a giggle or the gifts of all guests pay now.
  static double wishPay(GameState s, VenueDef d, DateTime now) {
    final level = math.max(1, s.venues.venue(d.id).level);
    final bonus = 1 + Venues.levelBonus * (level - 1);
    final gifts = d.kind == VenueKind.guests ? guests(s, d, now) : 1;
    return clampValue(
      math.max(20.0, _income(s, now) * d.pays) * bonus * math.max(1, gifts),
    ).roundToDouble();
  }

  /// Guests at the inn with a gift to leave; the first is there when it
  /// opens.
  static int guests(GameState s, VenueDef d, DateTime now) {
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
  static double pay(GameState s, VenueDef d, int i, DateTime now) {
    final level = math.max(1, s.venues.venue(d.id).level);
    final bonus = 1 + Venues.levelBonus * (level - 1);
    return clampValue(math.max(20.0, _income(s, now) * d.shows[i].pays) * bonus)
        .roundToDouble();
  }

  static GameState collect(GameState s, VenueDef d, DateTime now) {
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
    final paid = Engine.addEarnings(s, pay(s, d, v.show, now));
    return _with(
      paid,
      paid.venues
          .withVenue(d.id, VenueState(level: v.level, show: v.show))
          .copyWith(shows: paid.venues.shows + 1),
    );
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

  /// The bandstand's share of all the town makes.
  static double music(GameState s) =>
      1 + Venues.musicBonus * s.venues.venue(Venues.bandstand.id).level;

  /// The clock tower's share of what comes in while the player is away.
  static double away(GameState s) =>
      1 + Venues.awayBonus * s.venues.venue(Venues.clock.id).level;

  /// The tea house's share of what a cheer earns.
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

  /// What a place that works by itself adds, in percent. The clock tower:
  /// how much more comes in while away, compared with a town without it.
  static double percent(GameState s, VenueDef d) =>
      (switch (d.kind) {
            VenueKind.away =>
              Economy.offlineShare(s) /
                  Economy.offlineShare(
                    _with(s, s.venues.withVenue(d.id, const VenueState())),
                  ),
            VenueKind.tea => tea(s),
            VenueKind.keepsakes => keepsakes(s),
            _ => music(s),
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

  /// A tap on someone at work: they hurry a little.
  static GameState cheer(GameState s, DateTime now) {
    final v = s.venues;
    final ms = now.millisecondsSinceEpoch;
    if ((ms - v.cheerMs).abs() < Venues.cheerGapMs) return s;
    final paid = Engine.addEarnings(s, cheerPay(s, now));
    return _with(paid, v.copyWith(cheers: v.cheers + 1, cheerMs: ms));
  }

  static double cheerPay(GameState s, DateTime now) => math
      .max(1, _income(s, now) * Venues.cheerSeconds * tea(s))
      .roundToDouble();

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
  });

  final GoalDef def;

  /// Counted from 0.
  final int number;
  final double have;
  final double need;

  /// Comes with a reward; a new place to build is one itself.
  final bool gift;

  bool get done => have >= need;
  double get fraction => need <= 0 ? 1 : (have / need).clamp(0.0, 1.0);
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
      GoalKind.dawn => s.dawnCount.toDouble(),
    };
  }

  static bool _met(GameState s, int i) {
    final d = defOf(i);
    return !_isEndless(i) && _count(s, d, endless: false) >= d.amount;
  }

  /// The mission now; none before the tutorial is done.
  static GoalView? current(GameState s) {
    final i = s.venues.goal;
    if (i < 0 || s.tutorialStep < GameState.tutorialDone) return null;
    if (_isEndless(i)) {
      // The story is told: a new plot is always the next thing.
      final plot = _plot(s);
      if (plot != null) return GoalView(plot, i, 0, 1, gift: false);
    }
    final d = defOf(i);
    if (d.kind == GoalKind.unlock) {
      // Its bar is the light still to earn.
      final u = Unlocks.byId[d.id]!;
      final (have, need) = UnlockRules.measure(s, u);
      return GoalView(d, i, UnlockRules.isOpen(s, u.id) ? need : have, need);
    }
    final count = _count(s, d, endless: _isEndless(i));
    return GoalView(
      d,
      i,
      _isEndless(i) || d.fresh ? math.max(0, count - s.venues.mark) : count,
      d.amount,
    );
  }

  static GoalDef? _plot(GameState s) {
    for (final d in Venues.all) {
      if (s.venues.venue(d.id).level > 0) continue;
      return VenueRules.seen(s, d) ? Goals.plots[d.id] : null;
    }
    return null;
  }

  /// Finds a player's place in the chain the first time: what they did
  /// before is not asked for again.
  static GameState tick(GameState s) {
    if (s.venues.goal >= 0 || s.tutorialStep < GameState.tutorialDone) {
      return s;
    }
    var i = 0;
    if (s.dawnCount > 0 || s.town > 0) {
      i = Goals.chain.length;
    } else {
      while (i < Goals.chain.length && _met(s, i)) {
        i++;
      }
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
    return _goTo(paid.copyWith(stars: paid.stars + g.def.stars), g.number + 1);
  }

  /// What the next step costs, when it is something to buy.
  static double? cost(GameState s) {
    final g = current(s);
    if (g == null || g.done) return null;
    if (_isEndless(g.number) && g.gift) return null;
    final d = g.def;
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
    final g = current(s);
    if (g == null || g.done) return null;
    final price = cost(s);
    final need = g.def.kind == GoalKind.unlock
        ? Unlocks.byId[g.def.id]!.need
        : null;
    final left = price != null
        ? price - s.dreamlight
        : need == UnlockNeed.earned
        ? g.need - g.have
        // Moonstones grow with the root of the light earned: twice as many
        // take four times the light.
        : need == UnlockNeed.firstDawn && g.have > 0
        ? s.totalEarned * (math.pow(g.need / g.have, 2) - 1)
        : null;
    if (left == null) return null;
    if (left <= 0) return 0;
    final rate = Engine.stationRates(s, now, automatedOnly: true).income;
    return rate <= 0 ? null : left / rate;
  }

  /// A wait this long is a good moment to put the phone down (1.8).
  static const double restSeconds = 300;

  /// Whether the next step can be taken right now.
  static bool canAct(GameState s) {
    final c = cost(s);
    if (c != null) return s.dreamlight >= c;
    return switch (current(s)?.def.kind) {
      GoalKind.cheer ||
      GoalKind.shows ||
      GoalKind.treat ||
      GoalKind.lantern ||
      GoalKind.drops ||
      GoalKind.dawn => true,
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
    // The first Dawn is waiting: nothing is worth buying before it.
    if (current(s)?.def.kind == GoalKind.dawn) return null;
    final want = cost(s);
    if (want != null && s.dreamlight >= want) return place(s);
    if (!Pipeline.postOpen(s)) return null;
    final rates = Engine.stationRates(s, now);
    // Nearly there: spending now would only send the mission's bar back.
    if (want != null && want - s.dreamlight <= rates.income * nearSeconds) {
      return null;
    }
    final slow = rates.bottleneck;
    var at = slow.name;
    double? price;
    if (slow == StationId.looms) {
      for (var i = 0; i < s.looms.length; i++) {
        if (!s.looms[i].owned) continue;
        final c = Engine.costFor(s, i, BuyMode.x1);
        if (price == null || c < price) {
          price = c;
          at = 'loom_$i';
        }
      }
    } else {
      price = StepUps.next(s, slow, now)?.cost;
    }
    if (price == null || s.dreamlight < price) return null;
    return want != null && price > want * 0.35 ? null : at;
  }

  /// The map sprite the mission is about.
  static String? place(GameState s) {
    final g = current(s);
    if (g == null) return null;
    final d = g.def;
    String station(StationId id) => id == StationId.looms ? 'loom_0' : id.name;
    if (_isEndless(g.number) && d.kind == GoalKind.station) return null;
    return switch (d.kind) {
      GoalKind.loom || GoalKind.helper => 'loom_${d.index}',
      GoalKind.station || GoalKind.keeper => station(d.station!),
      GoalKind.cheer => s.looms[0].hasHelper ? 'loom_0' : 'well',
      GoalKind.venue => 'venue_${d.id}',
      GoalKind.shows => 'venue_theater',
      GoalKind.treat => 'venue_${d.id}',
      GoalKind.machine => 'works',
      GoalKind.lantern => 'lantern',
      GoalKind.dawn => 'gate',
      GoalKind.unlock || GoalKind.drops => null,
    };
  }
}
