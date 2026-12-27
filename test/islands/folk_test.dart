import 'dart:convert';

import 'package:dreamloom/config/folk.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/trade.dart';
import 'package:dreamloom/game/engine/folk.dart';
import 'package:dreamloom/game/model/folk_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/trade_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  final t0 = appStart.millisecondsSinceEpoch;
  const hour = 3600 * 1000;

  GameState game({
    Set<IslandId> visited = const {
      IslandId.sleepsea,
      IslandId.stargarden,
      IslandId.dunes,
    },
    TradeState trade = const TradeState(),
  }) => quietGame().copyWith(
    islands: IslandsState(
      boatRepaired: visited.isNotEmpty,
      visited: visited,
      trade: trade,
    ),
  );

  GameState dived(GameState s, int n) => s.copyWith(
    islands: s.islands.copyWith(
      sea: s.islands.sea.copyWith(dives: s.islands.sea.dives + n),
    ),
  );

  /// Everything anybody could count goes up by a lot.
  GameState busy(GameState s) {
    final i = s.islands;
    return s.copyWith(
      venues: s.venues.copyWith(
        cheers: s.venues.cheers + 100,
        drops: s.venues.drops + 100,
        shows: s.venues.shows + 100,
      ),
      islands: i.copyWith(
        sea: i.sea.copyWith(
          dives: i.sea.dives + 100,
          tripsDone: i.sea.tripsDone + 100,
        ),
        garden: i.garden.copyWith(harvests: i.garden.harvests + 100),
        dunes: i.dunes.copyWith(loads: i.dunes.loads + 100),
        trade: i.trade.copyWith(
          levels: [
            for (final l in i.trade.levels)
              l + 5 > Trade.maxLevel ? Trade.maxLevel : l + 5,
          ],
          made: [for (final m in i.trade.made) m + 100],
        ),
      ),
    );
  }

  test('nobody asks before they are met', () {
    final s = game(visited: const {});
    for (final f in Folk.values) {
      expect(FolkRules.mood(s, f, t0), Mood.away, reason: f.name);
    }
    expect(FolkRules.tick(s, t0), same(s));
  });

  test('a favour counts from the moment it is asked', () {
    var s = dived(game(), 50);
    s = FolkRules.tick(s, t0);
    expect(FolkRules.mood(s, Folk.mossback, t0), Mood.wants);
    expect(FolkRules.have(s, Folk.mossback), 0);
    expect(FolkRules.finish(s, Folk.mossback, t0), same(s));
    s = dived(s, 3);
    expect(FolkRules.have(s, Folk.mossback), 3);
    s = dived(s, 30);
    expect(FolkRules.have(s, Folk.mossback), 4);
    expect(FolkRules.mood(s, Folk.mossback, t0), Mood.ready);
    expect(FolkRules.waiting(s, IslandId.sleepsea, t0), 1);
    expect(FolkRules.waiting(s, IslandId.dunes, t0), 0);
    // Asking again changes nothing.
    expect(FolkRules.tick(s, t0), same(s));
  });

  test('thanks pays, then they rest, then they ask the next one', () {
    var s = dived(FolkRules.tick(game(), t0), 4);
    final shards = s.shards;
    s = FolkRules.finish(s, Folk.mossback, t0);
    expect(s.shards, shards + FolkBook.reward.shards);
    expect(FolkRules.of(s, Folk.mossback).done, 1);
    expect(FolkRules.mood(s, Folk.mossback, t0), Mood.happy);
    expect(FolkRules.finish(s, Folk.mossback, t0), same(s));
    final later = t0 + FolkBook.restHours * hour;
    s = FolkRules.tick(s, later);
    expect(FolkRules.mood(s, Folk.mossback, later), Mood.wants);
    expect(FolkRules.favour(s, Folk.mossback).kind, FavourKind.trips);
  });

  test('a clock set back never makes the rest longer', () {
    var s = dived(FolkRules.tick(game(), t0), 4);
    // The phone was ten days ahead when they were thanked.
    s = FolkRules.finish(s, Folk.mossback, t0 + 240 * hour);
    s = FolkRules.tick(s, t0);
    expect(FolkRules.mood(s, Folk.mossback, t0), Mood.happy);
    final later = t0 + FolkBook.restHours * hour;
    s = FolkRules.tick(s, later);
    expect(FolkRules.mood(s, Folk.mossback, later), Mood.wants);
  });

  test('a favour for a place nobody has seen waits quietly', () {
    final chapters = FolkBook.of(Folk.ondo).chapters;
    expect(chapters.first.favours[1].good, TradeGood.pearl);
    var s = game(visited: const {IslandId.stargarden});
    s = s.copyWith(
      islands: s.islands.copyWith(
        folk: [
          for (final f in Folk.values) FolkState(done: f == Folk.ondo ? 1 : 0),
        ],
      ),
    );
    s = FolkRules.tick(s, t0);
    expect(FolkRules.mood(s, Folk.ondo, t0), Mood.happy);
    expect(FolkRules.of(s, Folk.ondo).base, -1);
  });

  test('everybody’s story can be played to its end, and on', () {
    var s = game().copyWith(
      growth: quietGame().growth.copyWith(town: FolkBook.townFrom.toDouble()),
    );
    expect(FolkRules.met(s, Folk.dewey), isFalse);
    for (final id in [StationId.well, StationId.post]) {
      s = s.withStation(id, s.station(id).copyWith(keeper: true));
    }
    s = busy(s);
    var now = t0;
    for (var day = 0; day < 40; day++) {
      s = busy(FolkRules.tick(s, now));
      for (final f in Folk.values) {
        final before = FolkRules.of(s, f).done;
        s = FolkRules.finish(s, f, now);
        expect(FolkRules.of(s, f).done, before + 1, reason: '$f day $day');
      }
      now += 24 * hour;
    }
    for (final f in Folk.values) {
      expect(FolkRules.keepsakes(s, f).length, 2);
      expect(FolkRules.chapter(s, f), isNull);
      expect(FolkRules.lastOfChapter(s, f), isFalse);
    }
  });

  test('a landmark at the very top never blocks a favour', () {
    var s = game(trade: const TradeState(levels: [100, 100, 100, 100]));
    s = s.copyWith(
      islands: s.islands.copyWith(
        folk: [
          for (final f in Folk.values)
            FolkState(done: f == Folk.mossback ? 6 : 0),
        ],
      ),
    );
    expect(FolkRules.favour(s, Folk.mossback).kind, FavourKind.landmark);
    s = FolkRules.tick(s, t0);
    expect(FolkRules.mood(s, Folk.mossback, t0), Mood.ready);
  });

  test('it is saved by name, and broken saves still load', () {
    final all = [
      for (final f in Folk.values)
        FolkState(done: f.index, base: 2.5 * f.index, restUntilMs: 7),
    ];
    final json =
        jsonDecode(jsonEncode(FolkState.writeAll(all))) as Map<String, Object?>;
    expect(FolkState.readAll(json), all);
    expect(FolkState.readAll(json).hashCode, isNotNull);
    expect(FolkState.readAll(null).length, Folk.values.length);
    final odd = FolkState.readAll({
      'dewey': {'done': -4, 'base': 'x', 'rest': null},
      'nobody': 3,
    }).first;
    expect(odd, const FolkState());
    final s = game();
    final i = s.islands.copyWith(folk: all);
    expect(IslandsState.fromJson(i.toJson()), i);
  });

  test('the book: four favours a chapter, short lines, a place for each', () {
    for (final (i, d) in FolkBook.all.indexed) {
      expect(d.id, Folk.values[i]);
      expect(d.chapters, isNotEmpty);
      for (final v in [for (final c in d.chapters) ...c.favours, ...d.small]) {
        expect(v.asks.length, lessThanOrEqualTo(75), reason: v.asks);
        expect(v.thanks.length, lessThanOrEqualTo(60), reason: v.thanks);
        expect(v.good != null, v.kind == FavourKind.goods, reason: v.asks);
      }
      for (final c in d.chapters) {
        expect(c.favours.length, 4);
      }
    }
  });
}
