import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/folk.dart';
import '../../config/islands.dart';
import '../model/folk_state.dart';
import '../model/game_state.dart';
import 'growth.dart';
import 'rewards.dart';
import 'seeded.dart';
import 'trade.dart';

/// How somebody is right now: the bubble over their head.
enum Mood {
  /// Not met yet, or their favour needs a place nobody has been to.
  away,

  /// Content, for the moment.
  happy,

  /// They have a favour to ask.
  wants,

  /// It is done, and they don't know yet.
  ready,
}

/// The folk and their favours (1.9). A favour only watches what the player
/// does anyway; nothing is handed over and nothing runs out.
abstract final class FolkRules {
  static FolkState of(GameState s, Folk f) => s.islands.folk[f.index];

  static GameState _with(GameState s, Folk f, FolkState v) => s.copyWith(
    islands: s.islands.copyWith(
      folk: List.unmodifiable([
        for (final g in Folk.values) g == f ? v : s.islands.folk[g.index],
      ]),
    ),
  );

  static bool met(GameState s, Folk f) {
    final def = FolkBook.of(f);
    final station = def.station;
    return station == null
        ? s.islands.visited.contains(def.home)
        : s.tutorialStep >= GameState.tutorialDone &&
              GrowthRules.level(s) >= FolkBook.townFrom &&
              s.station(station).keeper;
  }

  /// The favour that is next for [f].
  static Favour favour(GameState s, Folk f) {
    final def = FolkBook.of(f);
    var n = of(s, f).done;
    for (final c in def.chapters) {
      if (n < c.favours.length) return c.favours[n];
      n -= c.favours.length;
    }
    return def.small[n % def.small.length];
  }

  /// The chapter being told and how many of its favours are done; null
  /// after the last one.
  static (FolkChapter, int)? chapter(GameState s, Folk f) {
    var n = of(s, f).done;
    for (final c in FolkBook.of(f).chapters) {
      if (n < c.favours.length) return (c, n);
      n -= c.favours.length;
    }
    return null;
  }

  /// The keepsakes of [f] that stand in the world.
  static List<FolkChapter> keepsakes(GameState s, Folk f) {
    var n = of(s, f).done;
    return [
      for (final c in FolkBook.of(f).chapters)
        if ((n -= c.favours.length) >= 0) c,
    ];
  }

  /// Whether the player can get to where [v] is done.
  static bool canDo(GameState s, Favour v) {
    if (v.kind == FavourKind.landmark) return TradeRules.shows(s, v.at);
    final place = v.place;
    if (place != null) return s.islands.visited.contains(place);
    return v.kind == FavourKind.goods
        ? TradeRules.open(s)
        : v.kind != FavourKind.shows || s.venues.shows > 0;
  }

  /// All that was ever done of what [v] counts.
  static double count(GameState s, Favour v) => switch (v.kind) {
    FavourKind.cheers => s.venues.cheers.toDouble(),
    FavourKind.drops => s.venues.drops.toDouble(),
    FavourKind.shows => s.venues.shows.toDouble(),
    FavourKind.goods => TradeRules.of(s).made[v.good!.index],
    FavourKind.dives => s.islands.sea.dives.toDouble(),
    FavourKind.trips => s.islands.sea.tripsDone.toDouble(),
    FavourKind.harvests => s.islands.garden.harvests.toDouble(),
    FavourKind.loads => s.islands.dunes.loads.toDouble(),
    FavourKind.landmark => TradeRules.level(s, v.at).toDouble(),
  };

  /// How many of the favour's amount are done.
  static int have(GameState s, Folk f) {
    final base = of(s, f).base;
    if (base < 0) return 0;
    final v = favour(s, f);
    return (count(s, v) - base + 1e-6).floor().clamp(0, v.amount);
  }

  static Mood mood(GameState s, Folk f, int nowMs) {
    if (!met(s, f)) return Mood.away;
    if (nowMs < of(s, f).restUntilMs) return Mood.happy;
    final v = favour(s, f);
    if (!canDo(s, v)) return Mood.happy;
    return have(s, f) >= v.amount ? Mood.ready : Mood.wants;
  }

  /// Marks where the count stands for whoever has just started to ask. A
  /// landmark already at the very top counts as done.
  static GameState tick(GameState s, int nowMs) {
    var next = s;
    for (final f in Folk.values) {
      var st = of(next, f);
      // A clock set back never makes the rest longer than it was.
      final most = nowMs + _restHours(f, st.done) * 3600 * 1000;
      if (st.restUntilMs > most) {
        st = FolkState(done: st.done, base: st.base, restUntilMs: most);
        next = _with(next, f, st);
      }
      if (st.base >= 0 || nowMs < st.restUntilMs || !met(next, f)) continue;
      final v = favour(next, f);
      if (!canDo(next, v)) continue;
      var from = count(next, v);
      if (v.kind == FavourKind.landmark &&
          TradeRules.cost(next, v.at) == null) {
        from = math.max(0, from - v.amount);
      }
      next = _with(next, f, st.asked(from));
    }
    return next;
  }

  /// Whether the favour being done now closes a chapter.
  static bool lastOfChapter(GameState s, Folk f) => switch (chapter(s, f)) {
    (final c, final n) => n == c.favours.length - 1,
    null => false,
  };

  static Reward reward(GameState s, Folk f) =>
      lastOfChapter(s, f) ? FolkBook.chapterReward : FolkBook.reward;

  /// How long [f] is happy after the [done]th favour.
  static int _restHours(Folk f, int done) => done >= FolkBook.of(f).told
      ? FolkBook.smallRestHours
      : FolkBook.restHours;

  /// Hears the thanks: the reward, and some rest before the next one.
  static GameState finish(GameState s, Folk f, int nowMs) {
    if (mood(s, f, nowMs) != Mood.ready) return s;
    final n = of(s, f).done + 1;
    final hours = _restHours(f, n);
    return Rewards.grant(
      _with(s, f, FolkState(done: n, restUntilMs: nowMs + hours * 3600 * 1000)),
      reward(s, f),
      Seeded.hash(f.index, n, 919),
    );
  }

  /// The folk who live at [place] and wait to say thanks.
  static int waiting(GameState s, IslandId? place, int nowMs) => Folk.values
      .where(
        (f) => FolkBook.of(f).home == place && mood(s, f, nowMs) == Mood.ready,
      )
      .length;
}
