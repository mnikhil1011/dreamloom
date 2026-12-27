import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const _rng = FixedRandomSource(0.5);

/// Every loom with a helper, the well and Post fitted and kept.
GameState _town({int level = 10}) =>
    gameWithLooms(level: level, helpers: true).copyWith(
      lastSeenMs: ms(t0),
      lucid: const LucidState(nextMs: 1 << 50),
      nightmareTimer: 1e9,
      rareNextAt: 1e18,
      commissionNextMs: 1 << 50,
    );

GameState _withWell(GameState s, int level) =>
    s.withStation(StationId.well, s.well.copyWith(level: level));

GameState _withPost(GameState s, int level) =>
    s.withStation(StationId.post, s.post.copyWith(level: level));

void main() {
  group('bottleneck flow', () {
    test('income is the slowest station times the multipliers', () {
      final s = _town();
      final r = Pipeline.rates(s);
      expect(r.bottleneck, StationId.looms);
      expect(r.flow, closeTo(r.loomsTotal, 1e-9));
      // A starved well limits everything after it.
      final dry = _withWell(s, 1);
      final d = Pipeline.rates(dry);
      expect(d.bottleneck, StationId.well);
      expect(d.flow, closeTo(d.well, 1e-9));
      expect(
        Economy.automatedIncome(dry, boosted: false),
        closeTo(
          d.well * Economy.globalMultiplier(dry, boosted: false),
          d.well * 1e-9,
        ),
      );
      // So does a slow Post.
      final slow = _withPost(s, 1);
      expect(Pipeline.rates(slow).bottleneck, StationId.post);
    });

    test('ticking at the bottleneck pays exactly its rate', () {
      final s = _withPost(_town(), 1);
      // Let the porch fill to steady state first.
      var g = s;
      for (var i = 0; i < 200; i++) {
        g = Engine.tick(g, 1, t0.add(Duration(seconds: i)), _rng);
      }
      final before = g.dreamlight;
      final later = t0.add(const Duration(seconds: 300));
      g = Engine.tick(g, 1, later, _rng);
      final rate = Pipeline.ratesAt(g, later).income;
      expect(g.dreamlight - before, closeTo(rate, rate * 1e-6));
    });

    test('upgrading the bottleneck raises income, others do not', () {
      final s = _withWell(_town(), 1).copyWith(dreamlight: 1e30);
      final up = Engine.buyStationLevel(s, StationId.well, t0);
      expect(
        Pipeline.gain(s, up, t0),
        greaterThan(0),
        reason: 'the well was the bottleneck',
      );
      final post = Engine.buyStationLevel(s, StationId.post, t0);
      expect(Pipeline.gain(s, post, t0), closeTo(0, 1e-9));
    });

    test('no Post, no income', () {
      final s = freshGame();
      expect(Pipeline.postOpen(s), isFalse);
      expect(Economy.potentialIncome(s, boosted: false), 0);
      var g = Engine.tapLoom(s, 0, t0);
      g = Engine.tick(g, 5, t0, _rng);
      expect(g.dreamlight, 0);
      expect(g.porch, greaterThan(0));
    });

    test('hand spins never take more than the well holds', () {
      var s = gameWithOneLoom(0, level: 50);
      s = s.withStation(StationId.well, s.well.copyWith(stock: 0.5));
      s = Engine.tapLoom(s, 0, t0);
      s = Engine.tick(s, 5, t0, _rng);
      expect(s.porch, closeTo(0.5, 1e-9));
      expect(s.well.stock, 0);
      expect(identical(Engine.tapLoom(s, 0, t0), s), isTrue);
    });

    test('the porches never overflow', () {
      final s = _withPost(_town(), 1);
      var g = s;
      for (var i = 0; i < 600; i++) {
        g = Engine.tick(g, 1, t0, _rng);
      }
      expect(g.porch, lessThanOrEqualTo(Pipeline.porchCap(g) + 1e-9));
    });

    test('rates are finite at the cap', () {
      final s = gameWithLooms(level: 5000, helpers: true);
      final r = Pipeline.rates(s);
      expect(r.flow.isFinite, isTrue);
      expect(Economy.automatedIncome(s, boosted: false).isFinite, isTrue);
    });
  });

  group('offline flow', () {
    test('away time pays the same flow with only keepers', () {
      final s = _town();
      final rate = Economy.automatedIncome(s, boosted: false);
      final back = t0.add(const Duration(hours: 1));
      final r = Engine.computeOffline(s, back);
      expect(
        r.earned,
        closeTo(rate * 3600 * Balance.offlineShare, rate * 3600 * 1e-9),
      );
    });

    test('without a Postmaster nothing is delivered while away', () {
      var s = _town();
      s = s.withStation(StationId.post, s.post.copyWith(keeper: false));
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      expect(r.earned, 0);
      // But the porches fill up for the player's return.
      expect(r.porch, closeTo(Pipeline.porchCap(s), 1e-6));
    });

    test('a well without a keeper runs dry, then the town stops', () {
      var s = _town();
      s = s.withStation(StationId.well, s.well.copyWith(keeper: false));
      final stock = s.well.stock;
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      final value =
          Economy.globalMultiplier(s, boosted: false) *
          Pipeline.valueFactor(s, ms(t0));
      expect(
        r.earned,
        closeTo(stock * value * Balance.offlineShare, stock * value * 1e-6),
      );
      expect(r.wellStock, closeTo(0, 1e-9));
    });

    test('settling moves the stocks and the absence is not paid twice', () {
      var s = _town();
      s = s.withStation(StationId.post, s.post.copyWith(keeper: false));
      final back = t0.add(const Duration(minutes: 30));
      final r = Engine.computeOffline(s, back);
      final a = Engine.applyOffline(s, r, back);
      expect(a.porch, r.porch);
      expect(a.lastSeenMs, ms(back));
      expect(Engine.computeOffline(a, back).earned, 0);
    });

    test(
      'many short absences pay the same as one with a stock running out',
      () {
        var s = _withWell(_town(), 1);
        s = s.withStation(StationId.well, s.well.copyWith(keeper: false));
        var hops = s;
        for (var k = 0; k < 20; k++) {
          final back = DateTime.fromMillisecondsSinceEpoch(
            hops.lastSeenMs + 7000,
          );
          hops = Engine.applyOffline(
            hops,
            Engine.computeOffline(hops, back),
            back,
          );
        }
        final end = DateTime.fromMillisecondsSinceEpoch(ms(t0) + 140000);
        final once = Engine.applyOffline(s, Engine.computeOffline(s, end), end);
        expect(
          hops.dreamlight,
          closeTo(once.dreamlight, once.dreamlight * 1e-9 + 1e-9),
        );
      },
    );
  });

  group('keepers and skills', () {
    test(
      'a keeper skill triples its station for 3 minutes, then cools down',
      () {
        var s = _withWell(_town(), 1).copyWith(dreamlight: 0);
        final base = Pipeline.ratesAt(s, t0).income;
        s = Engine.useKeeperSkill(s, StationId.well, t0);
        expect(
          Pipeline.ratesAt(s, t0.add(const Duration(seconds: 1))).income,
          greaterThan(base * 2),
        );
        final after = t0.add(const Duration(seconds: 181));
        expect(Pipeline.ratesAt(s, after).income, closeTo(base, base * 1e-9));
        expect(
          identical(Engine.useKeeperSkill(s, StationId.well, after), s),
          isTrue,
        );
        expect(
          StationRules.canUseSkill(
            s,
            StationId.well,
            t0.add(
              Duration(
                seconds: Pipeline.skillCooldown(s, StationId.well).ceil() + 1,
              ),
            ),
          ),
          isTrue,
        );
      },
    );

    test('keepers are bought with dreamlight only, and kept through Dawn', () {
      final s = freshGame().copyWith(dreamlight: 1e9, totalEarned: 1e9);
      final hired = Engine.hireKeeper(s, StationId.well, t0);
      expect(hired.well.keeper, isTrue);
      expect(hired.dreamlight, lessThan(s.dreamlight));
      final ready = hired.copyWith(totalEarned: 1e15, dreamlight: 1e15);
      final night = Engine.dawn(ready, t0.add(const Duration(hours: 2)));
      expect(night.dawnCount, 1);
      expect(night.well.keeper, isTrue);
      expect(night.looms[0].hasHelper, isTrue);
    });

    test('a hire with no cash or not yet unlocked is refused', () {
      final s = freshGame();
      expect(identical(Engine.hireKeeper(s, StationId.well, t0), s), isTrue);
      final rich = s.copyWith(dreamlight: 50);
      expect(
        identical(Engine.hireKeeper(rich, StationId.post, t0), rich),
        isTrue,
      );
    });
  });

  group('research', () {
    test('runs in real time and its perk applies when done', () {
      var s = _town().copyWith(
        dreamlight: 1e12,
        unlocked: {...classicUnlocks, 'library'},
      );
      final before = Pipeline.wellRate(s);
      s = Engine.startResearch(s, 'res_buckets', t0);
      expect(s.research.activeId, 'res_buckets');
      expect(identical(Engine.startResearch(s, 'res_satchels', t0), s), isTrue);
      s = Engine.tick(s, 1, t0.add(const Duration(minutes: 6)), _rng);
      expect(s.research.done, contains('res_buckets'));
      expect(Pipeline.wellRate(s), closeTo(before * 1.5, before * 1e-9));
    });

    test('rushing costs stars and finishes now', () {
      var s = _town().copyWith(
        dreamlight: 1e12,
        stars: 100,
        unlocked: {...classicUnlocks, 'library'},
      );
      s = Engine.startResearch(s, 'res_buckets', t0);
      final cost = StationRules.rushCost(s, t0)!;
      s = Engine.rushResearch(s, t0);
      expect(s.stars, 100 - cost);
      expect(s.research.done, contains('res_buckets'));
    });
  });
}
