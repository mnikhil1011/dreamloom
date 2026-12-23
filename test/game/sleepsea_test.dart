import 'dart:convert';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/game/engine/dive.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/sea_goals.dart';
import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sea_sim.dart';
import '../helpers/app_harness.dart';

void main() {
  final t0 = DateTime(2027, 5, 1, 9);
  DateTime at(num seconds) =>
      t0.add(Duration(milliseconds: (seconds * 1000).round()));

  GameState game([SeaState sea = const SeaState()]) => quietGame().copyWith(
    islands: IslandsState(
      boatRepaired: true,
      visited: const {IslandId.sleepsea},
      sea: sea.copyWith(
        lastMs: sea.lastMs == 0 ? t0.millisecondsSinceEpoch : null,
      ),
    ),
  );
  SeaState sea(GameState g) => SeaRules.of(g);

  /// [levels] of upgrades, [planted] and [pearls] by grade.
  SeaState state({
    Map<SeaUpgrade, int> levels = const {},
    List<int> planted = const [0, 0, 0, 0, 0, 0],
    List<int> pearls = const [0, 0, 0, 0, 0, 0],
    double deepglow = 0,
    int reached = 0,
  }) => SeaState(
    levels: levels,
    planted: planted,
    pearls: pearls,
    deepglow: deepglow,
    reached: reached,
  );

  group('the reef', () {
    test('many short visits pay what one long one does', () {
      final g = game(state(planted: [8, 4, 0, 0, 0, 0]));
      final long = SeaRules.advance(g, at(5 * 3600));
      var short = g;
      for (var i = 1; i <= 300; i++) {
        short = SeaRules.advance(short, at(i * 60));
      }
      expect(sea(short).tank, closeTo(sea(long).tank, 1e-6));
      expect(sea(long).tank, closeTo((0.8 + 1.6) * 5 * 3600, 1e-6));
    });

    test('it stops at eight hours, longer with tide pools', () {
      final g = game(state(planted: [10, 0, 0, 0, 0, 0]));
      expect(sea(SeaRules.advance(g, at(90 * 3600))).tank, 8 * 3600.0);
      final pool = game(
        state(planted: [10, 0, 0, 0, 0, 0], levels: {SeaUpgrade.pool: 8}),
      );
      expect(sea(SeaRules.advance(pool, at(90 * 3600))).tank, 24 * 3600.0);
    });

    test('a clock set back pays nothing and loses nothing', () {
      final g = SeaRules.advance(
        game(state(planted: [10, 0, 0, 0, 0, 0])),
        at(3600),
      );
      final back = SeaRules.advance(g, at(-90000));
      expect(sea(back).tank, sea(g).tank);
      final later = SeaRules.advance(back, at(-90000 + 60));
      expect(sea(later).tank, closeTo(sea(g).tank + 60, 1e-6));
    });

    test('a full reef swaps its plainest pearl out, and nothing is lost', () {
      final g = game(
        state(planted: [20, 0, 0, 0, 0, 0], pearls: [1, 2, 0, 0, 0, 0]),
      );
      expect(SeaRules.canPlant(sea(g), 0), isFalse);
      final next = SeaRules.plantBest(g);
      expect(sea(next).planted, [18, 2, 0, 0, 0, 0]);
      expect(sea(next).pearls, [3, 0, 0, 0, 0, 0]);
    });

    test('collecting moves it to the bank once; a tender does it live', () {
      final g = SeaRules.advance(
        game(state(planted: [10, 0, 0, 0, 0, 0])),
        at(100),
      );
      final got = SeaRules.collect(g);
      expect(sea(got).deepglow, closeTo(100, 1e-6));
      expect(sea(got).lifetimeGlow, closeTo(100, 1e-6));
      expect(sea(got).tank, 0);
      expect(identical(SeaRules.collect(got), got), isTrue);
      final tended = SeaRules.tick(
        game(
          state(planted: [10, 0, 0, 0, 0, 0], levels: {SeaUpgrade.tender: 1}),
        ),
        at(100),
      );
      expect(sea(tended).deepglow, closeTo(100, 1e-6));
    });
  });

  group('upgrades', () {
    test('cost what they say, once, and stop at their limit', () {
      for (final u in SeaUpgrade.values) {
        final def = Sleepsea.upgrades[u]!;
        final cost = Sleepsea.costOf(u, 0);
        final g = game(state(deepglow: cost + 5, reached: def.needsLayer));
        final next = SeaRules.buy(g, u);
        expect(sea(next).level(u), 1, reason: u.name);
        expect(sea(next).deepglow, closeTo(5, 1e-6), reason: u.name);
        final short = game(state(deepglow: cost - 1, reached: 5));
        expect(identical(SeaRules.buy(short, u), short), isTrue);
        final full = game(state(deepglow: 1e30, levels: {u: def.max}));
        expect(identical(SeaRules.buy(full, u), full), isTrue);
      }
    });

    test('every price grows', () {
      for (final u in SeaUpgrade.values) {
        for (var i = 1; i < Sleepsea.upgrades[u]!.max && i < 40; i++) {
          // The first Deep Record is a little cheaper than the way to it.
          if (u == SeaUpgrade.hull && i == 5) continue;
          expect(
            Sleepsea.costOf(u, i),
            greaterThan(Sleepsea.costOf(u, i - 1)),
            reason: '${u.name} $i',
          );
        }
      }
    });

    test('a berth brings its diver, whose card levels like any other', () {
      final g = SeaRules.buy(game(state(deepglow: 1e6)), SeaUpgrade.berths);
      expect(HelperCards.of(g, 'crew_pim').level, 1);
      expect(HelperCards.known('crew_nobody'), isFalse);
    });

    test('polishing: three into one, no finer than the deepest layer', () {
      final g = game(
        state(pearls: [7, 0, 0, 0, 0, 0], levels: {SeaUpgrade.workshop: 5}),
      );
      expect(SeaRules.canPolish(sea(g), 0), isFalse);
      final deep = game(sea(g).copyWith(reached: 1));
      final next = SeaRules.polish(deep, 0);
      expect(sea(next).pearls, [4, 1, 0, 0, 0, 0]);
    });
  });

  group('town links', () {
    test('inlays and ranks lift the town\'s income, and Dawn keeps them', () {
      final before = game(state(pearls: [0, 0, 3, 0, 0, 0]));
      final g = SeaRules.sendHome(before, 2, 99);
      expect(sea(g).pearls[2], 0);
      expect(sea(g).inlay, 48);
      expect(
        Economy.globalMultiplier(g, boosted: false) /
            Economy.globalMultiplier(before, boosted: false),
        closeTo(SeaRules.inlayBonus(sea(g)), 1e-9),
      );
      expect(SeaRules.inlayBonus(sea(g)), greaterThan(1));
    });

    test('inlay levels: the next one needs what it says', () {
      for (var l = 1; l < 50; l++) {
        expect(Sleepsea.inlayLevel(Sleepsea.inlayNeed(l) * 1.0001), l);
        expect(Sleepsea.inlayLevel(Sleepsea.inlayNeed(l) * 0.999), l - 1);
      }
    });

    test('a Dawn sends a tide and resets nothing down there', () {
      final g = game(
        state(planted: [10, 0, 0, 0, 0, 0], deepglow: 7, reached: 2),
      ).copyWith(runEarned: 1e15, totalEarned: 1e15, lastDawnMs: 0);
      expect(Economy.canDawn(g), isTrue);
      final next = Engine.dawn(g, at(3600));
      expect(sea(next).tides, 1);
      expect(sea(next).deepglow, greaterThan(7));
      expect(sea(next).planted, sea(g).planted);
      expect(sea(next).reached, 2);
    });

    test('before the first ride the sea does nothing at all', () {
      final g = quietGame();
      expect(identical(SeaRules.tick(g, at(1e6)), g), isTrue);
      expect(SeaRules.townBonus(g), 1);
      expect(identical(SeaRules.dawnTide(g, 1e5, at(5)), g), isTrue);
    });
  });

  group('the crew', () {
    GameState withBerth() =>
        SeaRules.buy(game(state(deepglow: 1e6)), SeaUpgrade.berths);

    test('a trip takes its time, and its haul never changes', () {
      var g = SeaRules.send(withBerth(), 0, 10, at(0));
      expect(identical(SeaRules.send(g, 0, 10, at(1)), g), isTrue);
      expect(identical(SeaRules.unpack(g, 0, at(599)), g), isTrue);
      final haul = SeaRules.tripHaul(g, 0);
      expect(haul.length, Sleepsea.trips[10]);
      final early = SeaRules.unpack(g, 0, at(600));
      final late = SeaRules.unpack(g, 0, at(86400));
      expect(sea(early).pearls, sea(late).pearls);
      expect(sea(early).bagCount, haul.length);
      g = early;
      expect(sea(g).trips.first, isNull);
      expect(identical(SeaRules.unpack(g, 0, at(9e5)), g), isTrue);
    });

    test('no berth, no trip; a clock set back shows at most the trip', () {
      final g = game();
      expect(identical(SeaRules.send(g, 0, 10, at(0)), g), isTrue);
      const t = CrewTrip(startMs: 1 << 40, minutes: 30, layer: 0);
      expect(SeaRules.tripLeft(t, DateTime(2000)), const Duration(minutes: 30));
    });

    // QA: the countdown said "at most 10 min" but never moved, and the
    // diver stayed away until the old clock's date came round again.
    test('a clock set back a month: the diver is home after the trip', () {
      var g = SeaRules.send(withBerth(), 0, 10, at(30 * 86400));
      g = SeaRules.advance(g, at(30 * 86400));
      g = SeaRules.tick(g, at(0));
      expect(SeaRules.tripBack(sea(g), 0, at(599)), isFalse);
      expect(SeaRules.tripBack(sea(g), 0, at(600)), isTrue);
      // A small step back changes nothing for one already under way.
      g = SeaRules.advance(SeaRules.send(withBerth(), 0, 10, at(0)), at(60));
      g = SeaRules.advance(g, at(50));
      expect(sea(g).trips.first!.startMs, at(0).millisecondsSinceEpoch);
    });

    test('the map counts what is ready', () {
      var g = SeaRules.send(withBerth(), 0, 10, at(0));
      expect(SeaRules.waiting(g, at(5)), 0);
      expect(SeaRules.waiting(g, at(700)), 1);
      g = SeaRules.dawnTide(g, 10, at(20));
      expect(SeaRules.waiting(g, at(700)), 2);
    });
  });

  group('a dive', () {
    DiveRun run(GameState g, [int layer = 0]) =>
        DiveRun(SeaRules.setup(g, layer));

    test('the same dive and the same taps bring the same haul', () {
      final a = run(game()), b = run(game());
      SeaSimulator.play(a, 0.5);
      SeaSimulator.play(b, 0.5);
      expect(
        [for (final f in a.haul()) (f.kind, f.value, f.id)],
        [for (final f in b.haul()) (f.kind, f.value, f.id)],
      );
    });

    test('the first dive has a sunken dream within reach', () {
      final r = run(game());
      SeaSimulator.play(r, 0.9);
      expect(r.haul().map((f) => f.kind), contains(FindKind.dream));
    });

    test('nothing shows without the lamp or a ping, and the ping fades', () {
      final r = run(game())..tick(0.1);
      final far = r.water.firstWhere((f) => !r.visible(f) && f.y < 0.95);
      expect(r.grab(far), isFalse);
      while (!r.visible(far)) {
        r.ping();
        r.tick(0.1);
      }
      expect(r.visible(far), isTrue);
    });

    test('the claw does one thing at a time and the hold has a limit', () {
      final r = run(game());
      while (!r.holdFull) {
        r
          ..tick(0.1)
          ..ping();
        final f = r.water.where(r.visible).firstOrNull;
        if (f == null) continue;
        if (r.grab(f)) expect(r.grab(f), isFalse);
      }
      expect(r.held.length + 1, lessThanOrEqualTo(Sleepsea.holdSize(0) + 2));
      expect(r.over, isFalse);
    });

    test('out of air: a quarter of the pearls slips away, no dream does', () {
      final r = run(game());
      r.held.addAll([
        for (var i = 0; i < 8; i++) SeaFind(FindKind.pearl, value: i % 3),
        const SeaFind(FindKind.dream, id: 'kite_sea'),
      ]);
      r.tick(1000);
      expect(r.over && r.ranOut, isTrue);
      final h = r.haul();
      expect(h.where((f) => f.kind == FindKind.pearl).length, 6);
      expect(h.where((f) => f.kind == FindKind.dream).length, 1);
      expect(h.map((f) => f.value).where((v) => v == 2).length, 2);
    });

    test('surfacing early keeps the air; the tank fills up again', () {
      final g = game();
      final r = run(g)..tick(15);
      r.surface();
      final home = SeaRules.land(g, r, at(15));
      expect(sea(home).air, closeTo(45 / 60, 1e-9));
      expect(sea(home).dives, 1);
      expect(sea(SeaRules.advance(home, at(15 + 75))).air, closeTo(1, 1e-9));
      final empty = SeaRules.land(g, run(g)..tick(100), at(60));
      expect(SeaRules.canDive(sea(empty), 0), isFalse);
      expect(
        SeaRules.canDive(sea(SeaRules.advance(empty, at(60 + 80))), 0),
        isTrue,
      );
    });

    test('a tide is a full tank, used only when it helps', () {
      final g = game(const SeaState(air: 0.1, tides: 1));
      expect(SeaRules.canDive(sea(g), 0), isTrue);
      expect(SeaRules.setup(g, 0).startAir, 60);
      final after = SeaRules.land(
        g,
        run(g)
          ..tick(10)
          ..surface(),
        at(10),
      );
      expect(sea(after).tides, 0);
      expect(sea(after).air, 0.1);
      final full = game(const SeaState(tides: 1));
      expect(SeaRules.usesTide(sea(full)), isFalse);
    });

    test('a layer opens with the hull, and a current never skips it', () {
      final g = game(state(levels: {SeaUpgrade.hull: 4}, reached: 3));
      expect(SeaRules.canDive(sea(g), 4), isTrue);
      expect(SeaRules.canDive(sea(g), 5), isFalse);
      final r = run(g, 4)..layer = 5;
      expect(sea(SeaRules.land(g, r..surface(), at(1))).reached, 4);
    });

    test('below the Heart every hull level is a record', () {
      final g = game(state(levels: {SeaUpgrade.hull: 8}, reached: 5));
      final r = run(g, 5);
      expect(r.setup.record, 3);
      expect(r.metres, 7500);
      expect(sea(SeaRules.land(g, r..surface(), at(1))).records, 3);
    });

    test('the chest opens in order; a wrong shell starts it over', () {
      final r = run(game());
      r.events
        ..clear()
        ..add(DiveEvent(DiveEventKind.chest, 0, 20, 3));
      r
        ..tick(0.1)
        ..tapEvent(part: 0);
      expect(r.tapEvent(part: 2), isFalse);
      expect(r.event!.tapped, 0);
      r
        ..tapEvent(part: 0)
        ..tapEvent(part: 1);
      expect(r.tapEvent(part: 2), isTrue);
      expect(r.held, hasLength(1));
    });

    test('the Inkmare dims the lamp until it is shooed off', () {
      final r = run(game())..tick(0.1);
      final sight = r.sight;
      r.events
        ..clear()
        ..add(DiveEvent(DiveEventKind.inkmare, 0, 20, 5));
      expect(r.sight, lessThan(sight));
      for (var i = 0; i < 5; i++) {
        r.tapEvent();
      }
      expect(r.sight, sight);
    });
  });

  group('finds', () {
    test('five pages in order make a postcard, once', () {
      var g = game();
      final stars = g.stars;
      for (var i = 0; i < 5; i++) {
        g = SeaRules.bring(g, const [SeaFind(FindKind.page, id: 'lamp')], i);
        expect(sea(g).pages['lamp'], (1 << (i + 1)) - 1);
      }
      expect(g.stars, stars + 15);
      final again = SeaRules.bring(g, const [
        SeaFind(FindKind.page, id: 'lamp'),
      ], 9);
      expect(again.stars, g.stars);
      expect(sea(again).deepglow, greaterThan(sea(g).deepglow));
    });

    test('companions grow to level five and no further', () {
      var g = game();
      for (var i = 0; i < 9; i++) {
        g = SeaRules.bring(g, const [
          SeaFind(FindKind.friend, id: 'bubblefin'),
        ], i);
      }
      expect(sea(g).companions['bubblefin'], Sleepsea.companionMax);
      expect(SeaRules.setup(g, 0).tankSeconds, closeTo(75, 1e-9));
    });

    test('goals pay once and in order', () {
      var g = game(const SeaState(dives: 1));
      g = SeaGoals.claim(g);
      expect(sea(g).goal, 1);
      expect(sea(g).deepglow, SeaGoals.all.first.glow);
      expect(identical(SeaGoals.claim(g), g), isTrue);
      expect(SeaGoals.next(SeaState(goal: SeaGoals.all.length)), isNull);
    });

    test('odds always add up, and luck makes the best likelier', () {
      for (var l = 0; l < Sleepsea.layers.length; l++) {
        for (final luck in [0.0, 0.7, 3.0]) {
          final o = Sleepsea.gradeOdds(l, luck);
          expect(o.fold(0.0, (a, b) => a + b), closeTo(1, 1e-9));
        }
        if (l > 0) {
          expect(
            Sleepsea.gradeOdds(l, 1)[l],
            greaterThan(Sleepsea.gradeOdds(l, 0)[l]),
          );
        }
      }
    });
  });

  group('the save', () {
    test('everything comes back', () {
      final sim = SeaSimulator(SeaPlayer.regular)..run(6);
      final s = sim.days.last.state;
      final back = SeaState.fromJson(
        (jsonDecode(jsonEncode(s.toJson())) as Map).cast<String, Object?>(),
      );
      expect(back, s);
      expect(back.trips.where((t) => t != null), isNotEmpty);
    });

    test('damage never makes an impossible reef', () {
      final s = SeaState.fromJson({
        'planted': [999, 999, 999, 5, -3, 'x'],
        'pearls': 'nope',
        'levels': {'hull': 999999, 'air': -4, 'wings': 3, 'plots': 0},
        'reached': 77,
        'air': double.nan,
        'trips': [
          {'minutes': 17},
          null,
          5,
        ],
        'dreams': ['kite_sea', 'made_up', 4],
        'pages': {'lamp': 9999, 'zzz': 3},
        'companions': {'bubblefin': 99},
        'deepglow': double.infinity,
      });
      expect(s.plantedCount, 20);
      expect(s.planted[3], 5);
      expect(s.level(SeaUpgrade.hull), 200);
      expect(s.level(SeaUpgrade.air), 0);
      expect(s.reached, 5);
      expect(s.air, 1);
      expect(s.trips, [null, null, null, null]);
      expect(s.dreams, {'kite_sea'});
      expect(s.pages, {'lamp': 31});
      expect(s.companions, {'bubblefin': 5});
      expect(s.deepglow, 0);
    });
  });

  test('words: every story has five pages of at most 90 letters', () {
    for (final s in Sleepsea.stories) {
      expect(s.pages, hasLength(5));
      for (final p in s.pages) {
        expect(p.length, lessThanOrEqualTo(90), reason: p);
      }
    }
    expect(
      Sleepsea.dreams.map((d) => d.id).toSet(),
      hasLength(Sleepsea.dreams.length),
    );
  });

  test('the testers\' boost opens a layer a tap', () {
    var g = quietGame().copyWith(
      islands: const IslandsState(visited: {IslandId.sleepsea}),
    );
    for (var layer = 1; layer < Sleepsea.layers.length; layer++) {
      g = SeaRules.testBoost(g);
      expect(SeaRules.canBuy(SeaRules.of(g), SeaUpgrade.hull), isTrue);
      g = SeaRules.buy(g, SeaUpgrade.hull);
      expect(SeaRules.deepestLayer(SeaRules.of(g)), layer);
    }
  });
}
