import 'dart:convert';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/garden_goals.dart';
import 'package:dreamloom/game/engine/islands.dart';
import 'package:dreamloom/game/engine/sea_haul.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  /// A Wednesday.
  final t0 = DateTime(2027, 5, 5, 9);
  DateTime at(num minutes) =>
      t0.add(Duration(milliseconds: (minutes * 60000).round()));

  GameState game([
    GardenState Function(GardenState s)? change,
    SeaState sea = const SeaState(),
  ]) {
    final g = GardenRules.start(
      quietGame().copyWith(
        islands: IslandsState(
          boatRepaired: true,
          visited: const {IslandId.sleepsea, IslandId.stargarden},
          sea: sea,
        ),
      ),
      t0,
    );
    return change == null
        ? g
        : g.copyWith(
            islands: g.islands.copyWith(garden: change(g.islands.garden)),
          );
  }

  GardenState of(GameState g) => GardenRules.of(g);
  final dew = Stargarden.kind(0, 0), ember = Stargarden.kind(1, 0);
  final slow = Stargarden.kind(0, 6); // eight hours

  group('the Starbook', () {
    test('96 kinds in 8 families, every name its own', () {
      expect(Stargarden.kindCount, 96);
      final names = {
        for (var k = 0; k < Stargarden.kindCount; k++) Stargarden.nameOf(k),
      };
      expect(names, hasLength(96));
      for (final f in Stargarden.families) {
        expect(f.kinds, hasLength(Stargarden.perFamily));
      }
    });

    test('every kind can be bred, and a pair makes one kind only', () {
      final pairs = <String>{};
      for (final p in Stargarden.parents) {
        if (p == null) continue;
        expect(p.$1, isNot(p.$2));
        final key = ([p.$1, p.$2]..sort()).join('+');
        expect(pairs.add(key), isTrue, reason: key);
      }
      final known = {...Stargarden.starters};
      for (var grew = true; grew;) {
        grew = false;
        for (var k = 0; k < Stargarden.kindCount; k++) {
          final p = Stargarden.parents[k];
          if (p != null && known.contains(p.$1) && known.contains(p.$2)) {
            grew = known.add(k) || grew;
          }
        }
      }
      expect(known, hasLength(96));
    });

    test('there is always a new kind in reach of the greenhouses built', () {
      for (var houses = 0; houses < 6; houses++) {
        // Everything these greenhouses allow leads on to the next one.
        final families = Stargarden.familiesAt(houses);
        final next = Stargarden.kind(families, 0);
        final (a, b) = Stargarden.parents[next]!;
        expect(Stargarden.familyOf(a), lessThan(families));
        expect(Stargarden.familyOf(b), lessThan(families));
      }
    });

    test('18 kinds want a pearl, 12 a shower and some a season', () {
      final needs = [
        for (var k = 0; k < Stargarden.kindCount; k++) Stargarden.needOf(k),
      ];
      expect(needs.whereType<NeedsPearl>(), hasLength(18));
      expect(needs.whereType<NeedsShower>(), hasLength(12));
      expect(needs.whereType<NeedsSeason>(), hasLength(6));
    });
  });

  group('growing', () {
    test('plant, wait, harvest: a star, stardust, and it grows again', () {
      var g = GardenRules.plant(game(), 0, dew, t0);
      expect(of(g).seedsOf(dew), 2);
      expect(GardenRules.ripe(of(g), 0, at(4.9)), isFalse);
      expect(GardenRules.harvest(g, 0, at(4.9)), same(g));
      expect(GardenRules.ripe(of(g), 0, at(5)), isTrue);
      g = GardenRules.harvest(g, 0, at(6));
      expect(of(g).starsOf(dew), 1);
      expect(of(g).dust, closeTo(Stargarden.dustOf(dew), 1e-9));
      expect(of(g).plots[0].kind, dew);
      expect(GardenRules.progress(of(g), 0, at(6)), 0);
    });

    test('changing a plot gives the seed back and harvests what is ripe', () {
      var g = GardenRules.plant(game(), 0, dew, t0);
      g = GardenRules.plant(g, 0, ember, at(1));
      expect(of(g).seedsOf(dew), 3);
      expect(of(g).harvests, 0);
      g = GardenRules.plant(g, 0, dew, at(7));
      expect(of(g).harvests, 1);
      expect(of(g).starsOf(ember), 1);
      expect(of(g).seedsOf(ember), greaterThanOrEqualTo(3));
    });

    test('the starters never run out of seeds', () {
      var g = game((s) => s.copyWith(seeds: const {}));
      for (var i = 0; i < 4; i++) {
        g = GardenRules.plant(g, i, dew, t0);
      }
      expect(of(g).plots.every((p) => p.kind == dew), isTrue);
      expect(of(g).seedsOf(dew), 0);
      // An unknown kind, or one without a greenhouse, can't be planted.
      expect(GardenRules.canPlant(of(g), slow), isFalse);
      final far = Stargarden.kind(5, 0);
      final h = game(
        (s) => s.copyWith(known: {...s.known, far}, seeds: {far: 2}),
      );
      expect(GardenRules.canPlant(of(h), far), isFalse);
    });

    test('misting saves time once per star', () {
      var g = GardenRules.plant(game(), 0, dew, t0);
      g = GardenRules.mist(g, 0, t0);
      expect(GardenRules.left(of(g), 0, t0).inSeconds, 270);
      expect(GardenRules.mist(g, 0, t0), same(g));
      expect(of(g).mists, 1);
    });

    test('a clock set back never loses a star or pays twice', () {
      var g = GardenRules.plant(game(), 0, dew, t0);
      g = GardenRules.advance(g, at(-600));
      expect(GardenRules.left(of(g), 0, at(-600)).inMinutes, 5);
      expect(GardenRules.ready(of(g), at(-600)), 0);
    });
  });

  test('a clock set back a month: crosses and runs take their own time', () {
    const month = 30 * 1440;
    var g = game(
      (s) => s.copyWith(
        crosses: [
          GardenCross(
            a: 0,
            b: 12,
            startMs: at(month).millisecondsSinceEpoch,
            seconds: 600,
          ),
          null,
          null,
        ],
        run: GardenRun(at(month).millisecondsSinceEpoch, 60),
      ),
    );
    g = GardenRules.advance(g, t0);
    expect(GardenRules.crossDone(of(g), 0, at(9)), isFalse);
    expect(GardenRules.crossDone(of(g), 0, at(10)), isTrue);
    expect(GardenRules.runBack(of(g), at(60)), isTrue);
  });

  group('gardeners', () {
    GameState tended({int barn = 0}) => game(
      (s) => s.copyWith(
        levels: {
          GardenUpgrade.gardener: 1,
          if (barn > 0) GardenUpgrade.barn: barn,
        },
      ),
    );

    test('one long absence pays what many short ones do', () {
      var a = GardenRules.plant(tended(barn: 6), 0, dew, t0);
      var b = a;
      a = GardenRules.advance(a, at(33));
      for (var m = 1; m <= 33; m++) {
        b = GardenRules.advance(b, at(m));
      }
      expect(jsonEncode(of(a).toJson()), jsonEncode(of(b).toJson()));
      expect(of(a).plots[0].stored, 6);
    });

    test('the barn has a cap, and one ripe star waits outside it', () {
      var g = GardenRules.plant(tended(), 0, dew, t0);
      g = GardenRules.advance(g, at(10000));
      expect(of(g).plots[0].stored, Stargarden.barnAt(0));
      expect(GardenRules.ready(of(g), at(10000)), 3);
      // A later look finds the same, not more.
      g = GardenRules.advance(g, at(20000));
      expect(GardenRules.ready(of(g), at(20000)), 3);
      g = GardenRules.harvestAll(g, at(20000));
      expect(of(g).harvests, 3);
      expect(of(g).starsOf(dew), 3);
      expect(GardenRules.ready(of(g), at(20000)), 0);
    });

    test('plots without a gardener wait for the player', () {
      final g = GardenRules.advance(
        GardenRules.plant(game(), 0, dew, t0),
        at(500),
      );
      expect(GardenRules.ready(of(g), at(500)), 1);
    });
  });

  group('the Pollinator', () {
    GameState withStars([Map<int, int>? stars, int houses = 0]) => game(
      (s) => s.copyWith(
        stars: stars ?? {dew: 2, ember: 2},
        levels: {if (houses > 0) GardenUpgrade.greenhouse: houses},
      ),
    );

    test('the first cross is quick and always a new kind', () {
      var g = GardenRules.cross(withStars(), ember, dew, t0);
      expect(of(g).starsOf(dew), 1);
      expect(GardenRules.openCross(g, 0, at(0.1)), same(g));
      g = GardenRules.openCross(g, 0, at(0.5));
      final child = Stargarden.childOf(dew, ember)!;
      expect(of(g).known, contains(child));
      expect(of(g).seedsOf(child), Stargarden.crossSeeds);
      expect(of(g).crosses, everyElement(isNull));
      expect(of(g).crossed, 1);
    });

    test('it says why not, and takes nothing', () {
      final g = withStars();
      expect(GardenRules.crossBlock(g, dew, dew, t0), CrossBlock.noPair);
      expect(GardenRules.cross(g, dew, dew, t0), same(g));
      final none = withStars({dew: 1});
      expect(GardenRules.crossBlock(none, dew, ember, t0), CrossBlock.noStar);
      final busy = GardenRules.cross(g, dew, ember, t0);
      expect(GardenRules.crossBlock(busy, dew, ember, t0), CrossBlock.busy);
      // Petal Pip needs the Petalstars' greenhouse.
      final (a, b) = Stargarden.parents[Stargarden.kind(2, 0)]!;
      expect(
        GardenRules.crossBlock(withStars({a: 1, b: 1}), a, b, t0),
        CrossBlock.noHouse,
      );
    });

    test('a Seastar takes a pearl, a Cometstar a shower', () {
      final sea = Stargarden.parents[Stargarden.kind(6, 0)]!;
      var g = withStars({sea.$1: 1, sea.$2: 1}, 6);
      expect(
        GardenRules.crossBlock(g, sea.$1, sea.$2, t0),
        CrossBlock.needsPearl,
      );
      g = g.copyWith(
        islands: g.islands.copyWith(
          sea: const SeaState(pearls: [0, 3, 1, 0, 0, 0]),
        ),
      );
      g = GardenRules.cross(g, sea.$1, sea.$2, t0);
      expect(g.islands.sea.pearls, [0, 2, 1, 0, 0, 0]);

      final comet = Stargarden.parents[Stargarden.kind(7, 0)]!;
      final h = withStars({comet.$1: 1, comet.$2: 1}, 6);
      expect(
        GardenRules.crossBlock(h, comet.$1, comet.$2, t0),
        CrossBlock.needsShower,
      );
      final saturday = DateTime(2027, 5, 8, 9);
      expect(
        GardenRules.crossBlock(h, comet.$1, comet.$2, saturday),
        CrossBlock.none,
      );
    });

    test('every season comes round within four weeks', () {
      expect({
        for (var d = 0; d < 28; d++)
          GardenRules.season(t0.add(Duration(days: d))),
      }, hasLength(4));
    });
  });

  group('constellations', () {
    GameState placed(int count) => game(
      (s) => s.copyWith(
        placed: {
          for (var c = 0; c < count; c++)
            c: (1 << Stargarden.sky[c].points.length) - 1,
        },
      ),
    );

    test('24, with points and lines that fit', () {
      expect(Stargarden.sky, hasLength(24));
      expect({for (final c in Stargarden.sky) c.name}, hasLength(24));
      for (final c in Stargarden.sky) {
        expect(c.points.length, inInclusiveRange(3, 8));
        for (final (x, y) in c.points) {
          expect(x, inInclusiveRange(5, 95));
          expect(y, inInclusiveRange(5, 95));
        }
        for (final (a, b) in c.lines) {
          expect(a, inExclusiveRange(-1, c.points.length));
          expect(b, inExclusiveRange(-1, c.points.length));
          expect(a, isNot(b));
        }
        // Every point is on a line.
        expect({
          for (final (a, b) in c.lines) ...[a, b],
        }, hasLength(c.points.length));
      }
    });

    test('placing the last star lifts every place', () {
      var g = game((s) => s.copyWith(stars: {dew: 1, ember: 1}));
      g = GardenRules.place(g, 0, 0);
      g = GardenRules.place(g, 0, 1);
      expect(GardenRules.finished(of(g), 0), isFalse);
      expect(GardenRules.townBonus(g), 1);
      final last = Stargarden.wants[0][2];
      expect(GardenRules.place(g, 0, 2), same(g)); // no such star yet
      g = g.copyWith(
        islands: g.islands.copyWith(garden: of(g).copyWith(stars: {last: 1})),
      );
      final income = Economy.globalMultiplier(g, boosted: false);
      final stars = g.stars;
      g = GardenRules.place(g, 0, 2);
      expect(GardenRules.finished(of(g), 0), isTrue);
      expect(g.stars, stars + 10);
      expect(GardenRules.townBonus(g), closeTo(1.02 * 1.05, 1e-9));
      expect(
        Economy.globalMultiplier(g, boosted: false),
        closeTo(income * 1.02 * 1.05, income * 1e-9),
      );
      expect(IslandRules.constellations(g), 1);
      // The reef hears of it with the next tick.
      g = SeaRules.tick(g, t0);
      expect(g.islands.sea.boost, closeTo(1.02, 1e-9));
    });

    test('three are open at a time, in order', () {
      expect(GardenRules.openSky(of(placed(0))), [0, 1, 2]);
      expect(GardenRules.openSky(of(placed(3))), [3, 4, 5]);
      expect(GardenRules.openSky(of(placed(24))), isEmpty);
    });
  });

  group('starfruit', () {
    GameState rich(int fruit, [SeaState sea = const SeaState()]) =>
        game((s) => s.copyWith(fruit: fruit), sea);

    test('star looms lift the town for good', () {
      var g = rich(8);
      g = GardenRules.buyStarLoom(g);
      expect(of(g).fruit, 0);
      expect(GardenRules.townBonus(g), closeTo(1.03, 1e-9));
      expect(GardenRules.buyStarLoom(g), same(g));
    });

    test('keepers rest at once, research an hour sooner', () {
      var g = rich(20);
      expect(GardenRules.refreshSkills(g, t0), isNull);
      g = g.withStation(
        StationId.well,
        g.well.copyWith(
          keeper: true,
          skillReadyMs: at(10).millisecondsSinceEpoch,
        ),
      );
      final next = GardenRules.refreshSkills(g, t0)!;
      expect(next.well.skillReadyMs, t0.millisecondsSinceEpoch);
      expect(of(next).fruit, 14);
      expect(GardenRules.hurryResearch(g, t0), isNull);
      final long = Research.all.reduce((a, b) => a.minutes > b.minutes ? a : b);
      final busy = g.copyWith(
        research: g.research.copyWith(
          activeId: long.id,
          startMs: t0.millisecondsSinceEpoch,
          endMs: at(90).millisecondsSinceEpoch,
        ),
      );
      final sooner = GardenRules.hurryResearch(busy, t0)!;
      expect(sooner.research.endMs, at(30).millisecondsSinceEpoch);
    });

    test('starlight opens the Starlit Deep, where seeds drift', () {
      const heart = SeaState(reached: 5, levels: {SeaUpgrade.hull: 5});
      var g = rich(40, heart);
      expect(SeaRules.canDive(g.islands.sea, Sleepsea.starlitLayer), isFalse);
      g = GardenRules.buyStarlight(g);
      expect(SeaRules.canDive(g.islands.sea, Sleepsea.starlitLayer), isTrue);
      final setup = SeaRules.setup(g, Sleepsea.starlitLayer);
      expect(setup.starlit, isTrue);
      expect(setup.layer, 5);
      final run = DiveRun(setup);
      expect(run.metres, 6500);
      for (var i = 0; i < 300; i++) {
        run.tick(0.1);
      }
      expect(run.water.any((f) => f.find.kind == FindKind.seed), isTrue);
      run.held.add(const SeaFind(FindKind.seed));
      run.surface();
      final home = SeaRules.land(g, run, t0);
      expect(SeaHaul.between(g, home).seeds, hasLength(1));
    });
  });

  test('Ondo’s run: gone, back, unpacked once', () {
    var g = GardenRules.sendRun(game(), 60, t0);
    expect(GardenRules.sendRun(g, 60, t0), same(g));
    expect(GardenRules.unpackRun(g, at(59)), same(g));
    final seeds = of(g).seeds.values.fold(0, (a, b) => a + b);
    g = GardenRules.unpackRun(g, at(60));
    expect(of(g).seeds.values.fold(0, (a, b) => a + b), seeds + 2);
    expect(of(g).run, isNull);
    expect(of(g).runsDone, 1);
  });

  test('a moth pays, but only one a minute', () {
    var g = GardenRules.greet(game(), t0);
    expect(of(g).moths, 1);
    expect(of(g).dust, 5);
    expect(GardenRules.greet(g, at(0.5)), same(g));
    g = GardenRules.greet(g, at(1));
    expect(of(g).moths, 2);
  });

  test(
    'Collect takes harvests and runs, and leaves a new kind for its show',
    () {
      var g = game((s) => s.copyWith(stars: {dew: 1, ember: 1}));
      g = GardenRules.plant(g, 0, dew, t0);
      g = GardenRules.cross(g, dew, ember, t0);
      g = GardenRules.sendRun(g, 60, t0);
      expect(GardenRules.waiting(g, at(61)), 3);
      g = GardenRules.collectAll(g, at(61));
      expect(of(g).harvests, 1);
      expect(of(g).runsDone, 1);
      expect(GardenRules.waiting(g, at(61)), 1);
    },
  );

  test('the engine runs the garden, live and away', () {
    final g = GardenRules.plant(game(), 0, dew, t0);
    final live = Engine.tick(g, 0.1, at(6), DartRandomSource(1));
    expect(GardenRules.ready(of(live), at(6)), 1);
    // Arriving hands over the first seeds with the next tick.
    final fresh = quietGame().copyWith(
      islands: const IslandsState(visited: {IslandId.stargarden}),
    );
    expect(
      Engine.tick(fresh, 0.1, t0, DartRandomSource(1)).islands.garden.plots,
      hasLength(4),
    );
  });

  test('goals can be claimed in order, once', () {
    var g = GardenRules.plant(game(), 0, dew, t0);
    expect(GardenGoals.ready(of(g)), isTrue);
    g = GardenGoals.claim(g);
    expect(of(g).dust, 20);
    expect(GardenGoals.claim(g), same(g));
  });

  test('a save keeps the garden, and a damaged one stays playable', () {
    var g = game((s) => s.copyWith(stars: {dew: 3, ember: 3}, dust: 1e5));
    g = GardenRules.buy(g, GardenUpgrade.plots);
    g = GardenRules.plant(g, 5, ember, t0);
    g = GardenRules.cross(g, dew, ember, t0);
    g = GardenRules.place(g, 0, 0);
    final json =
        jsonDecode(jsonEncode(g.islands.toJson())) as Map<String, Object?>;
    expect(IslandsState.fromJson(json).garden, of(g));

    final bad = GardenState.fromJson({
      'startedMs': 5,
      'dust': double.nan,
      'known': [3, 999, 'x'],
      'plots': [
        {'kind': 400, 'stored': 9},
        {'kind': 3, 'startMs': -4, 'stored': 99999},
      ],
      'crosses': [
        {'a': 0, 'b': 0},
        7,
      ],
      'placed': {'0': 9999, '70': 1},
      'run': {'minutes': 3},
      'levels': {'plots': 99},
    });
    expect(bad.dust, 0);
    expect(bad.known, {...Stargarden.starters, 3});
    expect(bad.plots, hasLength(24));
    expect(bad.plots[0].kind, isNull);
    expect(bad.plots[1].stored, lessThanOrEqualTo(12));
    expect(bad.crosses, everyElement(isNull));
    expect(bad.placed, {0: 7});
    expect(bad.run, isNull);
  });

  test('the testers’ boost pays for every greenhouse', () {
    var g = game();
    for (var i = 0; i < 6; i++) {
      g = GardenRules.testBoost(g, t0);
      g = GardenRules.buy(g, GardenUpgrade.greenhouse);
    }
    expect(GardenRules.houses(of(g)), 8);
  });
}
