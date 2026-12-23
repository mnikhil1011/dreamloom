import 'dart:convert';

import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/dune_goals.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/dune_sim.dart';

void main() {
  final t0 = DuneSimulator.arrival;
  DateTime at(num minutes) =>
      t0.add(Duration(milliseconds: (minutes * 60000).round()));
  DunesState of(GameState g) => DunesRules.of(g);
  GameState edit(GameState g, DunesState Function(DunesState) f) =>
      g.copyWith(islands: g.islands.copyWith(dunes: f(of(g))));
  GameState fresh({int stars = 1}) =>
      DunesRules.start(DuneSimulator.fresh(stars: stars), t0);

  /// Mid-game: [masters] masters, four rings, plenty of everything.
  GameState mid({int masters = 2, int stars = 12}) => edit(
    fresh(stars: stars),
    (s) => s.copyWith(
      sand: 1e6,
      sleep: 500,
      opened: {0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 14, 15},
      levels: {
        DuneUpgrade.caravans: 3,
        if (masters > 0) DuneUpgrade.masters: masters,
        DuneUpgrade.saddles: 5,
      },
      caravans: List.filled(4, Caravan.idle),
      loads: 50,
      handTrips: 20,
    ),
  );

  group('the map', () {
    test('30 oases, six rings, every good and a buried one in each', () {
      expect(Dunes.oases.length, 30);
      expect(Dunes.goods.length, Good.values.length);
      expect(Dunes.oases.map((o) => o.name).toSet().length, 30);
      for (var r = 0; r < Dunes.rings; r++) {
        final here = Dunes.oases.where((o) => o.ring == r).toList();
        expect(here.where((o) => o.good == Good.sleep), isNotEmpty);
        expect(here.length, greaterThanOrEqualTo(4));
        if (r > 0) expect(Dunes.buriedOf(r), isNotNull);
      }
      expect(Dunes.oases[Dunes.sleepingDune].name, 'The Sleeping Dune');
      expect(Dunes.clues, 8);
    });

    test('further out costs more, takes longer and pays more', () {
      for (var r = 1; r < Dunes.rings; r++) {
        expect(Dunes.stopSand[r], greaterThan(Dunes.stopSand[r - 1] * 3));
        expect(Dunes.ringMinutes[r], greaterThan(Dunes.ringMinutes[r - 1]));
        // Worth more a minute too, or nobody would go.
        expect(
          Dunes.stopSand[r] / Dunes.ringMinutes[r],
          greaterThan(Dunes.stopSand[r - 1] / Dunes.ringMinutes[r - 1]),
        );
        expect(Dunes.ringStars[r], greaterThan(Dunes.ringStars[r - 1]));
      }
      expect(Dunes.ringStars.last, lessThan(Stargarden.sky.length));
      var last = 0.0;
      for (final o in Dunes.ordinary.skip(2)) {
        if (Dunes.oases[o].ring > Dunes.oases[o - 1].ring) {
          expect(Dunes.openCost[o], greaterThan(last / 9), reason: '$o');
        } else {
          expect(Dunes.openCost[o], greaterThan(last), reason: '$o');
        }
        last = Dunes.openCost[o];
      }
    });

    test('opens with stars, a road and sand', () {
      var g = fresh(stars: 1);
      expect(of(g).opened, {0, 1});
      expect(DunesRules.block(g, 2), SpringBlock.sand);
      expect(DunesRules.block(g, 4), SpringBlock.stars);
      expect(DunesRules.block(g, 8), SpringBlock.buried);
      expect(DunesRules.nextSpring(g), 2);
      expect(DunesRules.openSpring(g, 2), g);
      g = edit(g, (s) => s.copyWith(sand: 1e9));
      g = DunesRules.openSpring(g, 2);
      expect(of(g).opened, contains(2));
      expect(of(g).sand, 1e9 - Dunes.openCost[2]);
      expect(DunesRules.openSpring(g, 2), g, reason: 'only once');
      expect(DunesRules.openSpring(g, 8), g, reason: 'buried');
      g = edit(fresh(stars: 24), (s) => s.copyWith(sand: 1e15));
      expect(DunesRules.block(g, 4), SpringBlock.none);
      expect(DunesRules.block(g, 9), SpringBlock.road);
    });
  });

  group('caravans', () {
    test('the first trip is short, and the load is sold at home', () {
      var g = fresh();
      final p = DunesRules.plan(g, 0, 1, t0);
      expect(p.mixed, isTrue);
      expect(p.duration.inSeconds, Dunes.firstTripSeconds);
      g = DunesRules.send(g, 0, 1, t0);
      expect(of(g).caravans.single.out, isTrue);
      expect(DunesRules.freeCaravan(of(g)), isNull);
      expect(DunesRules.fill(of(g), 0, t0), 0);
      expect(DunesRules.sell(g, 0, at(0.1)), g, reason: 'still out');
      expect(DunesRules.waiting(g, at(0.3)), 1);
      g = DunesRules.sellAll(g, at(0.3));
      expect(of(g).sand, closeTo(p.load.sand, 1e-9));
      expect(of(g).loads, 1);
      expect(of(g).mixed, 1);
      expect(of(g).caravans.single.out, isFalse);
      expect(DunesRules.canRepeat(of(g)), [0]);
      g = DunesRules.repeatAll(g, at(4));
      expect(of(g).handTrips, 2);
    });

    test('an emptied oasis fills again', () {
      final g = DunesRules.send(fresh(), 0, 1, t0);
      expect(DunesRules.fill(of(g), 0, at(1.25)), closeTo(0.5, 0.01));
      expect(DunesRules.fill(of(g), 0, at(60)), 1);
      expect(DunesRules.fullIn(of(g), 0, at(1.5)).inSeconds, 60);
      final half = DunesRules.plan(g, 0, 1, at(1.25)).load.sand;
      final full = DunesRules.plan(g, 0, 1, at(60)).load.sand;
      expect(half, closeTo(full / 2, full * 0.01));
    });

    test('can’t be sent twice, nowhere, or on roads not open', () {
      final g = fresh();
      expect(DunesRules.send(g, 0, 0, t0), g);
      expect(DunesRules.send(g, 0, 5, t0), g);
      final out = DunesRules.send(g, 0, 1, t0);
      expect(DunesRules.send(out, 0, 1, t0), out);
      final m = mid();
      expect(DunesRules.send(m, 0, 1, t0, caravan: 9), m);
    });

    test('masters go again and again, up to a full yard', () {
      var g = DunesRules.send(mid(), 0, 1, t0, caravan: 0);
      final trip = of(g).caravans[0].tripMs / 60000;
      g = DunesRules.advance(g, at(trip * 2.5));
      expect(of(g).caravans[0].yard.loads, 2);
      expect(of(g).caravans[0].out, isTrue);
      g = DunesRules.advance(g, at(2000));
      final cap = DunesRules.yardCap(of(g));
      expect(DunesRules.waitingLoads(of(g), 0, at(2000)), cap);
      final sold = DunesRules.sellAll(g, at(2000));
      expect(of(sold).loads, 50 + cap);
      // And off it goes, without a tap.
      expect(of(sold).caravans[0].out, isTrue);
      expect(of(sold).caravans[0].startMs, at(2000).millisecondsSinceEpoch);
    });

    test('one long absence pays exactly what many short ones do', () {
      var start = mid();
      start = DunesRules.send(start, 0, 1, t0, caravan: 0);
      start = DunesRules.send(start, 2, 5, t0, caravan: 1);
      start = DunesRules.send(start, 9, 10, t0, caravan: 3);
      final once = DunesRules.advance(start, at(300));
      var many = start;
      for (var m = 1; m <= 1200; m++) {
        many = DunesRules.advance(many, at(m / 4));
      }
      expect(
        jsonEncode(of(many).toJson()['caravans']),
        jsonEncode(of(once).toJson()['caravans']),
      );
      expect(of(many).emptied, of(once).emptied);
    });

    test('a clock set back or far ahead does no harm', () {
      final g = DunesRules.send(mid(), 0, 1, t0, caravan: 0);
      final back = DunesRules.advance(g, at(-600));
      expect(of(back).caravans[0].startMs, at(-600).millisecondsSinceEpoch);
      expect(DunesRules.fill(of(back), 0, at(-600)), 0);
      final watch = Stopwatch()..start();
      final far = DunesRules.advance(g, at(1e7));
      expect(watch.elapsedMilliseconds, lessThan(500));
      expect(
        DunesRules.waitingLoads(of(far), 0, at(1e7)),
        DunesRules.yardCap(of(far)),
      );
    });

    test('every bonus makes a load bigger', () {
      final g = mid(masters: 1);
      double worth(
        GameState x, {
        Extra e = Extra.none,
        int grade = 0,
        int? c,
      }) => DunesRules.plan(
        x,
        0,
        1,
        t0,
        extra: e,
        grade: grade,
        caravan: c,
      ).load.sand;
      final base = worth(g);
      for (final u in [
        DuneUpgrade.saddles,
        DuneUpgrade.stalls,
        DuneUpgrade.keepers,
      ]) {
        final up = edit(
          g,
          (s) => s.copyWith(levels: {...s.levels, u: s.level(u) + 1}),
        );
        expect(worth(up), greaterThan(base), reason: u.name);
      }
      expect(worth(g, e: Extra.dreams), closeTo(base * 1.5, 1e-6));
      expect(worth(g, e: Extra.fruit), closeTo(base * 2, 1e-6));
      expect(
        worth(g, e: Extra.pearl, grade: 3),
        greaterThan(worth(g, e: Extra.pearl)),
      );
      final carded = HelperCards.add(g, 'dune_pasha', Rarity.common, 1);
      final trained = carded.copyWith(
        cards: {
          ...carded.cards,
          'dune_pasha': const CardState(level: 4, copies: 0),
        },
      );
      expect(worth(trained, c: 0), closeTo(base * 1.3, 1e-6));
      expect(worth(trained, c: 1), closeTo(base, 1e-6));
      final awake = edit(g, (s) => s.copyWith(awake: true, wishes: 10));
      expect(worth(awake), closeTo(base * 1.25 * 1.1, 1e-6));
    });

    test('the best route is the best', () {
      final g = mid();
      final (a, b) = DunesRules.bestRoute(g, t0)!;
      final top = DunesRules.plan(g, a, b, t0).sandAMinute;
      for (final i in of(g).opened) {
        for (final j in of(g).opened) {
          if (i == j) continue;
          expect(
            DunesRules.plan(g, i, j, t0).sandAMinute,
            lessThanOrEqualTo(top + 1e-9),
          );
        }
      }
      final (c, d) = DunesRules.bestRoute(g, t0, sleep: true)!;
      expect(DunesRules.plan(g, c, d, t0).load.sleep, greaterThan(0));
    });
  });

  group('a clock that ran ahead and was put right', () {
    // A year ahead: one storm find, one crate and one request, then back.
    const year = 365 * 24 * 60;
    GameState ahead({bool claim = true}) {
      var g = DunesRules.advance(mid(), at(year));
      expect(DunesRules.findWaits(of(g), at(year)), isTrue);
      g = DunesRules.dig(g, at(year));
      g = DunesRules.send(g, 0, 1, at(year), extra: Extra.dreams);
      final need = Dunes.weekNeed(DunesRules.ask(of(g)));
      g = edit(g, (s) => s.copyWith(weekHave: need));
      return claim ? DunesRules.claimWeek(g, at(year)) : g;
    }

    test('storms leave something to dig up again', () {
      var now = 60.0;
      final g = DunesRules.advance(ahead(), at(now));
      while (now < 60 * 8 && !DunesRules.findWaits(of(g), at(now))) {
        now += 10;
      }
      expect(DunesRules.findWaits(of(g), at(now)), isTrue);
    });

    test('crates of dreams keep coming', () {
      final g = DunesRules.advance(ahead(), at(60));
      expect(
        DunesRules.crates(of(g), at(60 + Dunes.crateMinutes + 1)),
        greaterThan(0),
      );
    });

    test('Grain asks again next week, and pays nothing twice', () {
      final g = DunesRules.advance(ahead(), at(60));
      expect(of(g).letters, 1);
      expect(DunesRules.claimWeek(g, at(60)), g);
      final next = DunesRules.advance(g, at(7 * 24 * 60 + 60));
      expect(of(next).week, 1);
      expect(of(next).weekHave, 0);
      expect(of(next).weekPaid, isFalse);
    });

    test('thanks not collected yet still wait', () {
      final g = DunesRules.advance(ahead(claim: false), at(60));
      final paid = DunesRules.advance(DunesRules.claimWeek(g, at(60)), at(61));
      expect(of(paid).letters, 1);
      final next = DunesRules.advance(paid, at(7 * 24 * 60 + 60));
      expect(of(next).week, 1);
      expect(of(next).weekPaid, isFalse);
    });

    test('work on a request isn’t counted for another one', () {
      var g = DunesRules.advance(mid(), at(7 * 24 * 60 + 1));
      expect(DunesRules.ask(of(g)), WeekAsk.mixed);
      g = edit(g, (s) => s.copyWith(weekHave: 12));
      final back = DunesRules.advance(g, at(60));
      expect(DunesRules.ask(of(back)), WeekAsk.hand);
      expect(of(back).weekHave, 0);
    });

    test('someone who arrived while it was ahead gets storms too', () {
      final late = DunesRules.start(DuneSimulator.fresh(stars: 1), at(year));
      final g = DunesRules.advance(late, at(0));
      expect(DunesRules.findWaits(of(g), at(60)), isTrue);
    });
  });

  group('extras from the other places', () {
    test('crates of dreams: one on arrival, then one every four hours', () {
      var g = mid(masters: 0);
      expect(DunesRules.crates(of(g), t0), 1);
      g = DunesRules.send(g, 0, 1, t0, extra: Extra.dreams);
      expect(DunesRules.crates(of(g), t0), 0);
      expect(DunesRules.send(g, 2, 3, t0, extra: Extra.dreams), g);
      expect(DunesRules.crates(of(g), at(239)), 0);
      expect(DunesRules.crates(of(g), at(241)), 1);
      expect(DunesRules.crates(of(g), at(9999)), Dunes.crateMax);
      // A part of the next crate is never lost.
      final two = at(600);
      expect(DunesRules.crates(of(g), two), 2);
      g = DunesRules.send(g, 2, 3, two, extra: Extra.dreams);
      expect(DunesRules.crates(of(g), two), 1);
      expect(DunesRules.crates(of(g), at(721)), 2);
    });

    test('a pearl and starfruit are used up', () {
      var g = mid(masters: 0);
      expect(DunesRules.finestPearl(g), isNull);
      expect(DunesRules.send(g, 0, 1, t0, extra: Extra.pearl), g);
      expect(DunesRules.send(g, 0, 1, t0, extra: Extra.fruit), g);
      g = g.copyWith(
        islands: g.islands.copyWith(
          sea: g.islands.sea.copyWith(pearls: const [1, 0, 2, 0, 0, 0]),
          garden: g.islands.garden.copyWith(fruit: 7),
        ),
      );
      expect(DunesRules.finestPearl(g), 2);
      g = DunesRules.send(g, 0, 1, t0, extra: Extra.pearl, grade: 2);
      expect(g.islands.sea.pearls, const [1, 0, 1, 0, 0, 0]);
      g = DunesRules.send(g, 2, 3, t0, extra: Extra.fruit);
      expect(g.islands.garden.fruit, 2);
      expect(of(g).handTrips, 22);
    });
  });

  group('the market', () {
    test('prices shift every few hours; one good is wanted', () {
      final s = of(mid());
      final seen = <Good>{};
      for (var b = 0; b < 200; b++) {
        final now = at(b * 60 * Dunes.priceHours + 1);
        final w = DunesRules.wanted(s, now);
        seen.add(w);
        for (final g in Good.values) {
          final p = DunesRules.price(s, g, now);
          expect(p, inInclusiveRange(0.7, 2));
          if (g == w) expect(p, Dunes.wantedPrice);
        }
      }
      expect(seen, {Good.shells, Good.tea, Good.honey, Good.glass, Good.silk});
      expect(DunesRules.wanted(of(fresh()), t0), isIn([Good.shells, Good.tea]));
      expect(DunesRules.pricesFor(s, at(60)).inHours, 3);
    });

    test('contracts count what is sold, pay, and are followed by others', () {
      var g = mid(masters: 0);
      expect(of(g).contracts.length, Dunes.contractSlots);
      final c = of(g).contracts.first!;
      // Bring exactly that good, over and over.
      final stops = [
        for (final o in of(g).opened)
          if (Dunes.oases[o].good == c.good) o,
      ];
      expect(stops.length, greaterThanOrEqualTo(1));
      expect(DunesRules.claimContract(g, 0, t0), g);
      var now = 0.0;
      while (!of(g).contracts.first!.done) {
        g = DunesRules.send(g, stops.first, 2, at(now));
        now += 60;
        g = DunesRules.sellAll(g, at(now));
        expect(now, lessThan(600));
      }
      final stars = g.stars;
      final sand = of(g).sand;
      g = DunesRules.claimContract(g, 0, at(now));
      expect(of(g).contractsDone, 1);
      expect(g.stars, stars + Dunes.contractStars);
      expect(of(g).sand, greaterThan(sand));
      final next = of(g).contracts.first!;
      expect(next.seq, isNot(c.seq));
      expect(DunesRules.contractHere(next, at(now)), isFalse);
      expect(
        DunesRules.contractHere(next, at(now + 60 * Dunes.contractGapHours)),
        isTrue,
      );
    });

    test('claiming one order leaves the others alone', () {
      final late = at(Dunes.contractHours * 60 - 60);
      final had = of(mid()).contracts;
      final one = had[1]!.withHave(1);
      // An hour before the other two run out.
      final g = DunesRules.claimContract(
        edit(
          mid(),
          (s) => s.copyWith(contracts: [had[0]!.withHave(99), one, had[2]]),
        ),
        0,
        late,
      );
      final now = of(g).contracts;
      expect(now[0]!.seq, isNot(had[0]!.seq));
      expect(DunesRules.contractHere(now[0]!, late), isFalse);
      expect(now[1]!.toJson(), one.toJson());
      expect(now[2]!.toJson(), had[2]!.toJson());
    });

    test('an order left too long makes way for another', () {
      final g = mid();
      final later = DunesRules.advance(g, at(60 * 21));
      expect(of(later).contracts.first!.seq, isNot(of(g).contracts.first!.seq));
    });

    test('Grain’s request: counts, pays once, and turns with the week', () {
      var g = mid();
      expect(DunesRules.ask(of(g)), WeekAsk.hand);
      for (var i = 0; i < 12; i++) {
        g = DunesRules.send(g, 0, 1, at(i * 60), caravan: 3);
        g = DunesRules.sellAll(g, at(i * 60 + 59));
      }
      expect(DunesRules.weekDone(of(g)), isTrue);
      final paid = DunesRules.claimWeek(g, at(800));
      expect(of(paid).letters, 1);
      expect(DunesRules.clues(of(paid)), DunesRules.clues(of(g)) + 1);
      expect(paid.stars, g.stars + Dunes.weekStars);
      expect(DunesRules.claimWeek(paid, at(801)), paid);
      final next = DunesRules.advance(paid, at(60 * 24 * 7 + 5));
      expect(of(next).week, 1);
      expect(of(next).weekHave, 0);
      // Unclaimed thanks wait, however long.
      final waits = DunesRules.advance(g, at(60 * 24 * 30));
      expect(DunesRules.weekDone(of(waits)), isTrue);
      expect(of(DunesRules.claimWeek(waits, at(60 * 24 * 30))).week, 4);
    });
  });

  group('sandstorms', () {
    test('a detour while one blows, and a find when it has passed', () {
      final g = mid();
      expect(DunesRules.storm(of(g), at(21)), isNull);
      final st = DunesRules.storm(of(g), at(23))!;
      expect(st.blows, isTrue);
      final inside = of(g).opened
          .where((o) => DunesRules.inStorm(of(g), o, at(23)))
          .toList();
      for (final o in inside) {
        expect(Dunes.oases[o].ring, st.ring);
      }
      if (inside.isNotEmpty) {
        final other = of(g).opened.firstWhere((o) => !inside.contains(o));
        final now = DunesRules.plan(g, inside.first, other, at(23));
        final calm = DunesRules.plan(g, inside.first, other, at(10));
        expect(now.stormy, isTrue);
        expect(
          now.duration.inMilliseconds,
          closeTo(calm.duration.inMilliseconds * Dunes.stormSlow, 2),
        );
      }
      expect(DunesRules.findWaits(of(g), at(30)), isFalse);
      expect(DunesRules.findWaits(of(g), at(50)), isTrue);
    });

    test('the first storm uncovers the first buried oasis', () {
      var g = fresh();
      g = DunesRules.dig(g, at(50));
      expect(of(g).opened, contains(Dunes.buriedOf(1)));
      expect(of(g).finds, 1);
      expect(DunesRules.findWaits(of(g), at(51)), isFalse);
      expect(DunesRules.dig(g, at(51)), g);
      // Storms missed don't pile up.
      g = DunesRules.dig(g, at(60 * 24 * 3));
      expect(DunesRules.findWaits(of(g), at(60 * 24 * 3 + 1)), isFalse);
    });

    test('digging finds every buried oasis but the last', () {
      var g = edit(
        fresh(stars: 24),
        (s) => s.copyWith(opened: {...Dunes.ordinary}),
      );
      for (var i = 0; i < 40; i++) {
        g = DunesRules.dig(g, at(50 + i * 180));
      }
      expect(of(g).opened.length, 29);
      expect(of(g).opened, isNot(contains(Dunes.sleepingDune)));
    });
  });

  group('sleep sand', () {
    test('lifts the town, the reef and the star beds for good', () {
      var g = mid();
      final town = Economy.globalMultiplier(g, boosted: false);
      g = DunesRules.spread(g, Lull.town, t0);
      expect(of(g).sleepers, 1);
      expect(of(g).sleep, 500 - Dunes.lullCost(Lull.town, 0));
      expect(
        Economy.globalMultiplier(g, boosted: false),
        closeTo(town * 1.03, town * 1e-9),
      );
      final reef = DunesRules.seaBonus(g);
      g = DunesRules.spread(g, Lull.coral, t0);
      expect(DunesRules.seaBonus(g), closeTo(reef + Dunes.coralLull, 1e-9));
      final before = GardenRules.growMs(g.islands.garden, 0, 0);
      g = DunesRules.spread(g, Lull.crops, t0);
      expect(GardenRules.growMs(g.islands.garden, 0, 0), lessThan(before));
      final poor = edit(g, (s) => s.copyWith(sleep: 0));
      for (final l in Lull.values) {
        expect(DunesRules.spread(poor, l, t0), poor);
        var rich = edit(g, (s) => s.copyWith(sleep: 1 << 40));
        for (var i = 0; i < 80; i++) {
          rich = DunesRules.spread(rich, l, t0);
        }
        expect(DunesRules.lullLevel(rich, l), Dunes.lulls[l]!.max);
      }
    });
  });

  group('the Great Hourglass', () {
    test('fills with play anywhere, and a little while away', () {
      var g = fresh();
      final start = of(g).bank;
      g = DunesRules.play(g, 60);
      expect(of(g).bank, closeTo(start + 2, 1e-9));
      g = DunesRules.away(g, 600);
      expect(of(g).bank, closeTo(start + 2.8, 1e-9));
      expect(of(DunesRules.away(g, 1e9)).bank, 30);
      // The live game does it by itself, wherever the player is.
      final ticked = Engine.tick(g, 1, at(1), DartRandomSource(1));
      expect(of(ticked).bank, greaterThan(of(g).bank));
    });

    test('flipped for the town it pays that much income', () {
      final g = mid()
          .withLoom(0, const LoomState(level: 20, hasHelper: true))
          .copyWith();
      final r = DunesRules.flip(g, null, t0);
      expect(r.minutes, 15);
      expect(
        r.dreamlight,
        closeTo(Economy.potentialIncome(g, boosted: false) * 900, 1e-3),
      );
      expect(of(r.state).bank, 0);
      expect(of(r.state).flips, 1);
      expect(DunesRules.flip(r.state, null, t0).minutes, 0);
    });

    test('flipped for an island, time passes there and nowhere else', () {
      var g = mid();
      g = DunesRules.send(g, 0, 1, t0, caravan: 0);
      g = g.copyWith(
        islands: g.islands.copyWith(
          sea: SeaState(
            lastMs: t0.millisecondsSinceEpoch,
            planted: const [5, 0, 0, 0, 0, 0],
            trips: [
              CrewTrip(
                startMs: t0.millisecondsSinceEpoch,
                minutes: 30,
                layer: 0,
              ),
              null,
              null,
              null,
            ],
          ),
          garden: g.islands.garden.copyWith(
            known: {0, 12},
            plots: [
              GardenPlot(kind: 0, startMs: t0.millisecondsSinceEpoch),
              GardenPlot.empty,
              GardenPlot.empty,
              GardenPlot.empty,
            ],
          ),
        ),
      );
      final sea = DunesRules.flip(g, IslandId.sleepsea, t0).state;
      expect(sea.islands.sea.tank, greaterThan(0));
      expect(sea.islands.sea.lastMs, t0.millisecondsSinceEpoch);
      expect(
        sea.islands.sea.trips.first!.endMs,
        g.islands.sea.trips.first!.endMs - 15 * 60000,
      );
      expect(sea.islands.garden, g.islands.garden);
      expect(of(sea).caravans, of(g).caravans);

      final garden = DunesRules.flip(g, IslandId.stargarden, t0).state;
      expect(GardenRules.ripe(garden.islands.garden, 0, t0), isTrue);
      expect(garden.islands.sea, g.islands.sea);

      final dunes = DunesRules.flip(g, IslandId.dunes, t0).state;
      expect(DunesRules.waitingLoads(of(dunes), 0, t0), greaterThan(0));
      expect(dunes.islands.sea, g.islands.sea);
    });

    test('never for a place not visited', () {
      final g = DunesRules.start(
        DuneSimulator.fresh().copyWith(
          islands: DuneSimulator.fresh().islands.copyWith(
            visited: const {IslandId.dunes},
          ),
        ),
        t0,
      );
      expect(DunesRules.flip(g, IslandId.sleepsea, t0).state, g);
    });
  });

  group('upgrades', () {
    test('each can be bought to its end, and never past it', () {
      var g = edit(
        mid(masters: 0),
        (s) => s.copyWith(levels: const {}, caravans: const [Caravan.idle]),
      );
      for (final u in DuneUpgrade.values) {
        for (var i = 0; i < 70; i++) {
          g = edit(g, (s) => s.copyWith(sand: 1e100));
          g = DunesRules.buy(g, u);
        }
        expect(of(g).level(u), Dunes.upgrades[u]!.max, reason: u.name);
      }
      expect(of(g).caravans.length, 5);
      for (final c in Dunes.crew) {
        expect(g.cards, contains(c.id));
        expect(HelperCards.of(g, c.id).level, greaterThan(0));
      }
      final poor = edit(mid(), (s) => s.copyWith(sand: 0));
      for (final u in DuneUpgrade.values) {
        expect(DunesRules.buy(poor, u), poor);
      }
    });

    test('a master needs a caravan to lead', () {
      final g = edit(fresh(), (s) => s.copyWith(sand: 1e12));
      final one = DunesRules.buy(g, DuneUpgrade.masters);
      expect(of(one).level(DuneUpgrade.masters), 1);
      expect(DunesRules.buy(one, DuneUpgrade.masters), one);
    });
  });

  group('the Sandman', () {
    test('every clue and three hours in the glass wake him', () {
      var g = edit(
        mid(),
        (s) => s.copyWith(
          opened: {...Dunes.ordinary},
          levels: {...s.levels, DuneUpgrade.hourglass: 6},
          bank: 200,
          letters: 2,
        ),
      );
      expect(DunesRules.canWake(of(g)), isFalse);
      expect(DunesRules.wake(g), g);
      g = edit(g, (s) => s.copyWith(letters: 3));
      expect(DunesRules.dunesKnown(of(g)), isTrue);
      final town = DunesRules.townBonus(g);
      final woken = DunesRules.wake(g);
      expect(of(woken).awake, isTrue);
      expect(of(woken).bank, 20);
      expect(of(woken).opened, contains(Dunes.sleepingDune));
      expect(woken.stars, g.stars + Dunes.wakeStars);
      expect(DunesRules.townBonus(woken), closeTo(town * 1.25, 1e-9));
      expect(DunesRules.wake(woken), woken);
      expect(DunesRules.wish(g), g, reason: 'asleep');
      final rich = edit(woken, (s) => s.copyWith(sand: 1e14));
      expect(of(DunesRules.wish(rich)).wishes, 1);
    });

    test('the glass can grow tall enough', () {
      expect(
        Dunes.bankAt(Dunes.upgrades[DuneUpgrade.hourglass]!.max),
        greaterThan(Dunes.wakeMinutes * 2),
      );
    });
  });

  test('goals can all be reached in order, and each pays once', () {
    var g = edit(
      fresh(stars: 24),
      (s) => s.copyWith(
        opened: {for (var i = 0; i < 30; i++) i},
        levels: {for (final u in DuneUpgrade.values) u: 2},
        caravans: List.filled(3, Caravan.idle),
        loads: 99,
        mixed: 99,
        flips: 9,
        finds: 9,
        sleepers: 5,
        contractsDone: 40,
        letters: 5,
        awake: true,
      ),
    );
    for (var i = 0; i < DuneGoals.all.length; i++) {
      expect(DuneGoals.ready(of(g)), isTrue, reason: DuneGoals.all[i].text);
      g = DuneGoals.claim(g);
      expect(of(g).goal, i + 1);
    }
    expect(DuneGoals.claim(g), g);
    expect(DuneGoals.ready(of(fresh())), isFalse);
  });

  test('the glass turned over in the town pays what the town earns', () {
    var g = mid();
    g = g
        .withLoom(0, const LoomState(level: 20, hasHelper: true))
        .withStation(StationId.well, g.well.copyWith(level: 10))
        .withStation(StationId.post, g.post.copyWith(level: 10))
        .copyWith(islands: g.islands.copyWith(dunes: of(g).copyWith(bank: 40)));
    final rate = Economy.potentialIncome(g, boosted: false);
    final r = Engine.flipGlass(g, null, at(5));
    expect(r.minutes, 40);
    expect(rate, greaterThan(0));
    expect(r.dreamlight, closeTo(rate * 40 * 60, 0.01));
    expect(r.state.dreamlight, closeTo(g.dreamlight + r.dreamlight, 1));
    expect(r.state.totalEarned, greaterThan(g.totalEarned));
    expect(of(r.state).bank, 0);
    // An empty glass does nothing.
    final again = Engine.flipGlass(r.state, null, at(5));
    expect(again.state, same(r.state));
    expect(again.minutes, 0);
  });

  group('saving', () {
    test('everything comes back the same', () {
      var g = mid();
      g = DunesRules.send(g, 0, 1, t0, caravan: 0, extra: Extra.dreams);
      g = DunesRules.send(g, 9, 2, t0);
      g = DunesRules.advance(DunesRules.dig(g, at(50)), at(90));
      g = DunesRules.spread(g, Lull.town, at(90));
      final s = of(g);
      final back = DunesState.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
      );
      expect(back, s);
    });

    test('damaged saves load safely and can be played', () {
      final good = of(mid()).toJson();
      final bad = <Object?>[null, -5, 'x', double.maxFinite, [], {}, true];
      for (final k in good.keys) {
        for (final v in bad) {
          final s = DunesState.fromJson({...good, k: v});
          var g = mid().copyWith(islands: mid().islands.copyWith(dunes: s));
          g = DunesRules.advance(g, at(100));
          g = DunesRules.sellAll(DunesRules.repeatAll(g, at(100)), at(200));
          expect(of(g).sand.isFinite, isTrue, reason: '$k $v');
        }
      }
      // A caravan on a road that isn't open keeps its load.
      final lost = DunesState.fromJson({
        ...good,
        'opened': [0, 1],
        'caravans': [
          const Caravan(
            a: 9,
            b: 10,
            startMs: 5,
            tripMs: 10,
            load: DuneLoad(sand: 50, loads: 1),
          ).toJson(),
        ],
      });
      expect(lost.caravans.first.out, isFalse);
      expect(lost.caravans.first.yard.sand, 50);
    });

    test('an old save without the Dunes starts them on arrival', () {
      final g = DuneSimulator.fresh();
      expect(of(g).startedMs, 0);
      expect(of(DunesRules.advance(g, t0)), of(DunesRules.start(g, t0)));
      expect(DunesRules.townBonus(GameState.initial(0)), 1);
      expect(DunesRules.waiting(GameState.initial(0), t0), 0);
    });
  });
}
