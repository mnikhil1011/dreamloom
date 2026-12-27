// The whole game for half a year: the town of long_sim.dart with the
// Sleepsea, the Stargarden and the Hourglass Dunes played beside it by the
// players of sea_sim.dart, garden_sim.dart and dune_sim.dart, all in one
// save, opening when the game opens them. Run
// `dart run tool/simulate_world.dart [days]`; CI runs it with --check.

import 'dart:math' as math;

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/engine/islands.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/config/folk.dart';
import 'package:dreamloom/game/engine/folk.dart';
import 'package:dreamloom/game/engine/saga.dart';
import 'package:dreamloom/game/engine/trade.dart';
import 'package:dreamloom/game/model/game_state.dart';

import 'dune_sim.dart';
import 'garden_sim.dart';
import 'long_sim.dart';
import 'sea_sim.dart';

class WorldSimulator extends LongSimulator {
  WorldSimulator(super.profile, {super.verbose});

  bool get _keen => profile.busy;
  late final SeaSimulator _sea = SeaSimulator(
    _keen ? SeaPlayer.regular : SeaPlayer.casual,
  );
  late final GardenSimulator _garden = GardenSimulator(_sea.player);
  late final DuneSimulator _dunes = DuneSimulator(_sea.player);

  /// Dives taken since the session began.
  int _dives = 0;

  @override
  (GameState, int) away(GameState s, DateTime now, int left) {
    final r = _away(s, now, left);
    if (profile.ads == 0) return r;
    var next = r.$1;
    for (final id in s.islands.visited) {
      next = OfferRules.afterHarvest(s, next, id, now);
    }
    return (next, r.$2);
  }

  (GameState, int) _away(GameState s, DateTime now, int left) {
    s = IslandRules.readBottle(s, now);
    s = IslandRules.repairBoat(s, now);
    for (final id in IslandId.values) {
      if (s.islands.visited.contains(id) ||
          !IslandRules.canTravel(s, id, now)) {
        continue;
      }
      s = IslandRules.travel(s, id, now);
      s = switch (id) {
        IslandId.sleepsea => SeaRules.advance(s, now),
        IslandId.stargarden => GardenRules.start(s, now),
        IslandId.dunes => DunesRules.start(s, now),
      };
      s = IslandRules.travel(s, null, now);
    }
    final seen = s.islands.visited;
    for (final id in [null, ...seen]) {
      while (TradeRules.canRaise(s, id)) {
        s = TradeRules.raise(s, id);
      }
    }
    s = SagaRules.hear(s);
    for (final f in Folk.values) {
      s = FolkRules.finish(s, f, now.millisecondsSinceEpoch);
    }
    if (seen.contains(IslandId.dunes)) s = _dunes.visit(s, now);
    if (seen.contains(IslandId.stargarden)) {
      s = _garden.visit(s, now, left > 120 ? 5 : _untilNext(now));
    }
    if (!seen.contains(IslandId.sleepsea)) return (s, 0);
    s = _sea.visit(s, now);
    if (left == 0) _dives = 0;
    if (left < 150 || _dives >= (_keen ? 4 : 1)) return (s, 0);
    final dive = _sea.dive(s, now);
    if (dive == null) return (s, 0);
    _dives++;
    return (dive.$1, dive.$2.ceil());
  }

  int _untilNext(DateTime now) {
    final hour = now.hour + now.minute / 60;
    final next = profile.hours.where((h) => h > hour).firstOrNull;
    return math.max(
      30,
      ((next ?? profile.hours.first + 24) * 60 - hour * 60).round(),
    );
  }

  @override
  List<String> islandNews(GameState a, GameState b) {
    final sa = a.islands.sea, sb = b.islands.sea;
    final ga = a.islands.garden, gb = b.islands.garden;
    final da = a.islands.dunes, db = b.islands.dunes;
    int points(Map<int, int> m) => m.values.fold(
      0,
      (n, v) => n + v.toRadixString(2).replaceAll('0', '').length,
    );
    int look(GameState s, IslandId? id) =>
        TradeRules.look(TradeRules.level(s, id));
    return [
      for (final id in [null, ...IslandId.values])
        if (look(b, id) > look(a, id)) 'landmark: ${id?.name ?? 'town'}',
      if (b.islands.saga > a.islands.saga) 'story ${b.islands.saga}',
      for (final f in Folk.values)
        if (FolkRules.keepsakes(b, f).length > FolkRules.keepsakes(a, f).length)
          'keepsake: ${f.name}',
      for (final id in b.islands.visited.difference(a.islands.visited))
        'island ${id.name}',
      if (sb.reached > sa.reached) 'sea: layer',
      if (sb.records > sa.records) 'sea: record',
      if (sb.dreams.length > sa.dreams.length) 'sea: dream',
      if (sb.goal > sa.goal) 'sea: goal',
      if (sb.starlight > sa.starlight) 'sea: starlight',
      if (sb.companions.length > sa.companions.length) 'sea: companion',
      if (gb.known.length > ga.known.length) 'garden: kind',
      if (points(gb.placed) > points(ga.placed)) 'garden: sky',
      if (gb.goal > ga.goal) 'garden: goal',
      if (gb.starLooms > ga.starLooms) 'garden: star loom',
      if (db.opened.length > da.opened.length) 'dunes: oasis',
      if (db.goal > da.goal) 'dunes: goal',
      if (db.awake && !da.awake) 'dunes: Sandman',
      if (db.weekPaid && !da.weekPaid) 'dunes: Grain’s request',
      if (db.sleepers > da.sleepers) 'dunes: sleepers',
      if (db.wishes > da.wishes) 'dunes: wish',
    ];
  }

  /// Small steps that come nearly every time; alone they don't make a
  /// session new.
  static const small = {
    'card level',
    'keeper',
    'garden: star loom',
    'dunes: sleepers',
    'dunes: wish',
    'sea: record',
  };

  static bool isNew(SessionLog x) => x.unlocks.any((u) => !small.contains(u));
}
