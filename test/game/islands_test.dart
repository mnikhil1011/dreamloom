import 'dart:convert';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/islands.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  final install = DateTime(2027, 3, 1, 21, 30);
  DateTime onDay(int d) => DateTime(2027, 3, d, 9);

  GameState game({int level = 1, double light = 0}) => quietGame().copyWith(
    installMs: install.millisecondsSinceEpoch,
    growth: GrowthState(town: level.toDouble()),
    dreamlight: light,
  );

  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  test('an island that is not built never shows', () {
    Islands.previewUnbuilt = false;
    for (final d in Islands.all.where((d) => !d.built)) {
      expect(
        IslandRules.stage(game(level: 60), d.id, onDay(300)),
        IslandStage.hidden,
      );
    }
  });

  test('days follow the player\'s calendar, and a clock set back is day 1', () {
    expect(IslandRules.day(game(), install), 1);
    expect(IslandRules.day(game(), onDay(2)), 2);
    expect(IslandRules.day(game(), onDay(45)), 45);
    expect(IslandRules.day(game(), DateTime(2020)), 1);
  });

  test('the wreck shows from Town Level 8, the bottle a little later', () {
    final g = game(level: 8);
    expect(IslandRules.wreckShows(game(), install), isFalse);
    expect(IslandRules.wreckShows(g, install), isTrue);
    expect(IslandRules.bottleShows(g, install), isFalse);
    final grown = game(level: Islands.bottleLevel);
    expect(IslandRules.bottleShows(grown, onDay(1)), isTrue);
    final read = IslandRules.readBottle(grown, onDay(2));
    expect(read.islands.bottleRead, isTrue);
    expect(IslandRules.bottleShows(read, onDay(2)), isFalse);
    final learning = g.copyWith(tutorialStep: 0);
    expect(IslandRules.wreckShows(learning, install), isFalse);
  });

  test('the boat needs its Town Level and the dreamlight', () {
    final rich = game(level: 12, light: 1e30);
    expect(
      IslandRules.canRepairBoat(game(level: 11, light: 1e30), onDay(3)),
      isFalse,
    );
    expect(IslandRules.canRepairBoat(game(level: 12), onDay(3)), isFalse);
    expect(IslandRules.canRepairBoat(rich, onDay(3)), isTrue);
    final done = IslandRules.repairBoat(rich, onDay(3));
    expect(done.islands.boatRepaired, isTrue);
    expect(done.dreamlight, rich.dreamlight - IslandRules.boatCost(rich));
    expect(identical(IslandRules.repairBoat(done, onDay(3)), done), isTrue);
    expect(IslandRules.wreckShows(done, onDay(3)), isFalse);
    expect(IslandRules.buttonShows(rich), isFalse);
    expect(IslandRules.buttonShows(done), isTrue);
  });

  test('no travel before the boat, nor to an island that is not ready', () {
    final before = game(level: 12, light: 1e30);
    for (final id in IslandId.values) {
      expect(
        identical(IslandRules.travel(before, id, onDay(3)), before),
        isTrue,
      );
    }
    final g = IslandRules.repairBoat(before, onDay(3));
    expect(IslandRules.travel(g, IslandId.dunes, onDay(99)), same(g));
    final there = IslandRules.travel(g, IslandId.sleepsea, onDay(3));
    expect(there.islands.place, IslandId.sleepsea);
    expect(
      IslandRules.stage(there, IslandId.sleepsea, onDay(3)),
      IslandStage.open,
    );
    final home = IslandRules.travel(there, null, onDay(3));
    expect(home.islands.place, isNull);
    // Open for good, even with a clock set back.
    expect(IslandRules.canTravel(home, IslandId.sleepsea, install), isTrue);
  });

  test('a new Town Level leaves the islands alone', () {
    final g = game(level: 15).copyWith(
      totalEarned: 1e15,
      islands: const IslandsState(
        boatRepaired: true,
        bottleRead: true,
        visited: {IslandId.sleepsea},
        place: IslandId.sleepsea,
      ),
    );
    final after = GrowthRules.addLevels(g, 1);
    expect(after.growth.level, g.growth.level + 1);
    // The Sleepsea gets a tide (see sleepsea_test); nothing is reset.
    expect(after.islands.copyWith(sea: g.islands.sea), g.islands);
    expect(after.islands.sea.tides, 1);
  });

  test('saves round-trip, and damaged ones load safely', () {
    final g = game().copyWith(
      islands: const IslandsState(
        boatRepaired: true,
        visited: {IslandId.sleepsea},
        place: IslandId.sleepsea,
      ),
    );
    expect(decodeSave(encodeSave(g)).islands, g.islands);
    IslandsState read(Object? islands) =>
        decodeSave(jsonEncode({...g.toJson(), 'islands': islands})).islands;
    expect(read(null), const IslandsState());
    expect(read('x'), const IslandsState());
    expect(
      read({'visited': 7, 'place': 'atlantis', 'boatRepaired': 'yes'}),
      const IslandsState(),
    );
    // On an island never travelled to: back in the town.
    expect(read({'boatRepaired': true, 'place': 'dunes'}).place, isNull);
    // The store build ignores a tester's skipped days.
    expect(
      decodeSave(jsonEncode({...g.toJson(), 'testSkipDays': 40})).testSkipDays,
      0,
    );
  });
}
