import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Town Level, builders, build times and gem skips (1.9).
void main() {
  GameState at(double town, {double light = 1e60, int gems = 0}) {
    final s = freshGame();
    return s.copyWith(
      dreamlight: light,
      stars: gems,
      growth: s.growth.copyWith(town: town, built: Builders.quickBuilds),
      unlocked: {...s.unlocked, 'loom_helper', 'post'},
    );
  }

  final theater = Roster.byId['venue_theater']!;
  final museum = Roster.byId['venue_museum']!;
  DateTime after(num seconds) =>
      t0.add(Duration(milliseconds: (seconds * 1000).round()));

  test('a Town Level that comes with a hired helper counts its shards', () {
    final g = at(6.999).withLoom(0, const LoomState(level: 5));
    final after = Engine.hireHelper(g, 0, t0);
    expect(after.looms[0].hasHelper, isTrue);
    expect(after.growth.level, 7);
    final got = after.shards - g.shards;
    expect(got, greaterThan(0));
    expect(after.stats.shardsEarned - g.stats.shardsEarned, got);
    expect(after.stats.helpersHired, g.stats.helpersHired + 1);
  });

  group('the tables', () {
    test('lines between points, flat past the ends', () {
      const p = <Point>[(0, 1), (10, 11), (20, 1000)];
      expect(lerpPoints(p, -5), 1);
      expect(lerpPoints(p, 5), 6);
      expect(lerpPoints(p, 99), 1000);
      expect(
        lerpPoints(const [(0, 1), (2, 100)], 1, log: true),
        closeTo(10, 1e-9),
      );
    });

    test('income and prices rise with every Town Level', () {
      for (var l = 2; l <= TownLevels.max; l++) {
        expect(
          TownLevels.incomeAt(l),
          greaterThan(TownLevels.incomeAt(l - 1)),
          reason: 'level $l',
        );
        expect(TownLevels.price(l), greaterThan(TownLevels.price(l - 1)));
        expect(TownLevels.step(l), greaterThan(0));
      }
    });

    test('ids are unique, and every building is something the game knows', () {
      expect(Roster.all.map((b) => b.id).toSet().length, Roster.all.length);
      for (final b in Roster.all) {
        final g = GrowthRules.raise(freshGame(), b.id);
        expect(GrowthRules.isBuilt(g, b.id), isTrue, reason: b.id);
      }
    });
  });

  group('Town Level', () {
    test('spending fills it, by what the money is worth in time', () {
      final s = at(5, light: 1e9);
      final income = Economy.potentialIncome(s, boosted: false);
      final paid = GrowthRules.pay(s, income * TownLevels.step(5) / 2);
      expect(paid.growth.town, closeTo(5.5, 1e-6));
      expect(paid.dreamlight, lessThan(s.dreamlight));
      // However dear, one purchase is one level at most.
      expect(GrowthRules.pay(s, 1e9).growth.town, closeTo(6, 1e-6));
    });

    test('a level brings shards and gems, and level 20 a third builder', () {
      final s = at(18.9);
      final up = GrowthRules.addLevels(s, 0.2);
      expect(up.growth.level, 19);
      expect(up.stars, 0);
      expect(up.shards, GrowthRules.levelShards(s, 19));
      expect(up.growth.builders, 2);
      final two = GrowthRules.addLevels(s, 2);
      expect(two.growth.level, 20);
      expect(two.stars, TownLevels.gemsAt(20));
      expect(TownLevels.gemsAt(20), greaterThan(0));
      expect(two.growth.builders, 3);
      // Who bought the third earlier keeps what they have.
      final had = s.copyWith(growth: s.growth.copyWith(builders: 4));
      expect(GrowthRules.addLevels(had, 2).growth.builders, 4);
    });

    test('ends at the last level, and nonsense changes nothing', () {
      final top = GrowthRules.addLevels(at(59.5), 7);
      expect(top.growth.town, TownLevels.max);
      expect(GrowthRules.fraction(top), 1);
      expect(identical(GrowthRules.addLevels(top, 1), top), isTrue);
      final s = at(3);
      expect(identical(GrowthRules.addLevels(s, double.nan), s), isTrue);
      expect(identical(GrowthRules.addLevels(s, -1), s), isTrue);
    });
  });

  group('a new building', () {
    test('needs its Town Level, the money and a free builder', () {
      expect(GrowthRules.canBuild(at(theater.level - 0.1), theater), isFalse);
      final s = at(theater.level * 1.0);
      expect(GrowthRules.stage(s, theater), BuildingStage.open);
      expect(GrowthRules.canBuild(s, theater), isTrue);
      final poor = s.copyWith(
        dreamlight: GrowthRules.buildCost(s, theater) - 1,
      );
      expect(identical(GrowthRules.build(poor, theater, t0), poor), isTrue);
      final busy = s.copyWith(growth: s.growth.copyWith(builders: 0));
      expect(GrowthRules.canBuild(busy, theater), isFalse);
    });

    test('is paid', () {
      final s = at(theater.level * 1.0, light: 1e12);
      expect(
        GrowthRules.build(s, theater, t0).dreamlight,
        1e12 - GrowthRules.buildCost(s, theater),
      );
    });

    test('takes its time, then stands and says so once', () {
      final s = at(theater.level * 1.0);
      final going = GrowthRules.build(s, theater, t0);
      expect(GrowthRules.stage(going, theater), BuildingStage.building);
      expect(GrowthRules.freeBuilders(going), 1);
      expect(identical(GrowthRules.build(going, theater, t0), going), isTrue);
      final secs = theater.seconds;
      expect(
        GrowthRules.isBuilt(
          GrowthRules.tick(going, after(secs - 1)),
          theater.id,
        ),
        isFalse,
      );
      final done = GrowthRules.tick(going, after(secs + 1));
      expect(GrowthRules.isBuilt(done, theater.id), isTrue);
      expect(done.growth.jobs, isEmpty);
      expect(done.growth.fresh, [theater.id]);
      expect(GrowthRules.seen(done, theater.id).growth.fresh, isEmpty);
    });

    test('goes on while the game is closed', () {
      final going = GrowthRules.build(at(40), museum, t0);
      final back = after(museum.seconds + 5);
      final g = Engine.applyOffline(
        going,
        Engine.computeOffline(going, back),
        back,
      );
      expect(
        GrowthRules.isBuilt(Engine.tick(g, 0.1, back, _rng), museum.id),
        isTrue,
      );
    });

    test('the first three take five seconds', () {
      final s = at(40);
      final first = s.copyWith(growth: s.growth.copyWith(built: 0));
      expect(GrowthRules.buildSeconds(first, museum), Builders.quickSeconds);
      expect(GrowthRules.buildSeconds(s, museum), greaterThan(1000));
    });

    test('a clock set back never makes a build longer', () {
      var g = GrowthRules.build(at(40), museum, t0);
      final back = t0.subtract(const Duration(days: 30));
      g = GrowthRules.tick(g, back);
      final job = GrowthRules.jobAt(g, museum.id)!;
      expect(
        GrowthRules.left(job, back).inSeconds,
        lessThanOrEqualTo(museum.seconds.ceil()),
      );
    });
  });

  group('sooner:', () {
    final going = GrowthRules.build(at(40, gems: 2000), museum, t0);
    final id = museum.id;

    test('gems finish it, free for the last moments', () {
      final gems = GrowthRules.skipGems(going, id, t0)!;
      expect(gems, Builders.skipGems(museum.seconds));
      final done = GrowthRules.skip(going, id, t0);
      expect(GrowthRules.isBuilt(done, id), isTrue);
      // The building itself brings a gem or, with a level, some.
      expect(done.stars, greaterThanOrEqualTo(2000 - gems));
      expect(GrowthRules.skipGems(going, id, after(museum.seconds - 9)), 0);
      final poor = going.copyWith(stars: gems - 1);
      expect(identical(GrowthRules.skip(poor, id, t0), poor), isTrue);
    });

    test('longer always costs more gems, but less for each hour', () {
      var last = 0;
      for (var m = 1; m < 24 * 60; m += 7) {
        final g = Builders.skipGems(m * 60);
        expect(g, greaterThanOrEqualTo(last));
        last = g;
      }
      expect(
        Builders.skipGems(8 * 3600),
        lessThan(8 * Builders.skipGems(3600)),
      );
    });

    test('ads: half an hour each, four for a build, twelve a day', () {
      var g = GrowthRules.cut(going, id, t0);
      final job = GrowthRules.jobAt(going, id)!;
      expect(
        GrowthRules.jobAt(g, id)!.endMs,
        job.endMs - Builders.adSeconds * 1000,
      );
      for (var i = 1; i < Builders.adsPerBuild; i++) {
        g = GrowthRules.cut(g, id, t0);
      }
      expect(
        GrowthRules.jobAt(g, id) == null || !GrowthRules.canCut(g, id, t0),
        isTrue,
      );
      final spent = going.copyWith(
        growth: going.growth.copyWith(
          adDay: g.growth.adDay,
          adsToday: Builders.adsPerDay,
        ),
      );
      expect(GrowthRules.canCut(spent, id, t0), isFalse);
    });

    test('Moon tea: ten times as fast for an hour', () {
      final tea = GrowthRules.brewTea(going, t0);
      expect(tea.stars, going.stars - Builders.teaGems);
      final left = GrowthRules.left(GrowthRules.jobAt(tea, id)!, t0);
      final want = museum.seconds <= 36000
          ? museum.seconds / 10
          : 3600 + museum.seconds - 36000;
      expect(left.inSeconds, closeTo(want, 2));
      expect(GrowthRules.canBrewTea(tea, t0), isFalse);
      // Also for what is begun while it lasts.
      final late = GrowthRules.build(
        GrowthRules.brewTea(at(40, gems: 2000), t0),
        theater,
        after(10),
      );
      final j = GrowthRules.jobAt(late, theater.id)!;
      expect(j.endMs - j.startMs, closeTo(theater.seconds * 100, 5));
    });
  });

  group('builders', () {
    test('two at first, five at most, for gems', () {
      var s = at(1, gems: 5000);
      final paid = <int>[];
      while (GrowthRules.builderGems(s) != null) {
        final before = s.stars;
        s = GrowthRules.hireBuilder(s);
        paid.add(before - s.stars);
      }
      expect(paid, [250, 600, 1200]);
      expect(s.growth.builders, Builders.most);
      expect(identical(GrowthRules.hireBuilder(s), s), isTrue);
    });

    test('the starting gems are a taste, not a builder (1.9.1)', () {
      expect(Balance.startGems, inInclusiveRange(5, Builders.gems[3]! ~/ 10));
    });
  });

  group('a new look', () {
    test('is there at once early, later a builder needs time', () {
      GameState nine(double town) =>
          at(town).withLoom(0, const LoomState(level: 9, hasHelper: true));
      final quick = Engine.buyLevels(nine(3), 0, BuyMode.x1, t0);
      expect(quick.looms[0].level, 10);
      expect(quick.growth.jobs, isEmpty);
      final slow = Engine.buyLevels(nine(20), 0, BuyMode.x1, t0);
      expect(slow.looms[0].level, 9);
      final job = slow.growth.jobs.single;
      expect((job.id, job.kind), (Roster.loomId(0), BuildKind.look));
      final done = GrowthRules.tick(
        slow,
        after(GrowthRules.lookSeconds(slow) + 1),
      );
      expect(done.looms[0].level, 10);
      expect(done.growth.looks, slow.growth.looks + 1);
    });

    test('buying many stops right before it', () {
      final s = at(20).withLoom(0, const LoomState(level: 3, hasHelper: true));
      final many = Engine.buyLevels(s, 0, BuyMode.max, t0);
      expect(many.looms[0].level, 9);
      expect(many.growth.jobs, isEmpty);
    });

    test('without a free builder it waits and costs nothing', () {
      final s = at(20)
          .withLoom(0, const LoomState(level: 9, hasHelper: true))
          .copyWith(growth: at(20).growth.copyWith(builders: 0));
      final same = Engine.buyLevels(s, 0, BuyMode.x1, t0);
      expect(same.dreamlight, s.dreamlight);
      expect(same.looms[0].level, 9);
    });
  });

  test('buildings that make no light add three percent a level', () {
    var s = at(30);
    s = GrowthRules.raise(s, 'venue_theater');
    final base = Economy.supportMultiplier(s);
    final up = s.copyWith(
      venues: s.venues.withVenue(
        'theater',
        s.venues.venue('theater').copyWith(level: 11),
      ),
    );
    expect(
      Economy.supportMultiplier(up) - base,
      closeTo(10 * Stations.supportIncome, 1e-9),
    );
    expect(Stations.supportIncome, 0.03);
  });

  test('a damaged save of it reads as something playable', () {
    final g = GrowthState.fromJson({
      'town': double.nan,
      'builders': 99,
      'jobs': [
        {'id': 'nope', 'endMs': 'x'},
        7,
      ],
      'fresh': 'x',
    });
    expect(g.level, inInclusiveRange(1, TownLevels.max));
    expect(g.builders, inInclusiveRange(Builders.start, Builders.most));
  });
}

const _rng = FixedRandomSource(0.5);
