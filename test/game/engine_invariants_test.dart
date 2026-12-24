import 'dart:math' as math;

import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Random play: thousands of engine actions in random order, with random
/// time steps, clock jumps (both ways), Dawns and purchases. After every
/// action the state must stay sane and survive a save round trip.
void main() {
  void checkSane(GameState g, String step) {
    bool ok(double v) => v.isFinite && v >= 0 && v <= Balance.valueCap;
    expect(
      ok(g.dreamlight),
      isTrue,
      reason: '$step: dreamlight ${g.dreamlight}',
    );
    expect(ok(g.totalEarned), isTrue, reason: '$step: totalEarned');
    expect(ok(g.runEarned), isTrue, reason: '$step: runEarned');
    expect(g.runEarned, lessThanOrEqualTo(g.totalEarned), reason: step);
    expect(g.stars, greaterThanOrEqualTo(0), reason: '$step: stars');
    expect(g.moonstones, greaterThanOrEqualTo(0), reason: step);
    expect(g.looms.length, Balance.looms.length, reason: step);
    for (final l in g.looms) {
      expect(l.level, greaterThanOrEqualTo(0), reason: step);
      expect(l.upgrades, inInclusiveRange(0, 3), reason: step);
      expect(l.progress.isFinite && l.progress >= 0, isTrue, reason: step);
      if (l.hasHelper) expect(l.owned, isTrue, reason: '$step: helper');
    }
    expect(g.globalUpgrades, inInclusiveRange(0, 2), reason: step);
    expect(
      g.offlineCapLevel,
      inInclusiveRange(0, Balance.offlineCapUpgradeCosts.length),
      reason: step,
    );
    expect(g.freeStarAdsToday, lessThanOrEqualTo(Balance.freeStarAdsPerDay));
    expect(g.nightmareAdsToday, lessThanOrEqualTo(Balance.nightmareAdsPerDay));
    expect(g.chestStreak, inInclusiveRange(0, 7), reason: step);
    expect(g.nightmareLeft, greaterThanOrEqualTo(0), reason: step);
    expect(Economy.potentialIncome(g, boosted: true).isFinite, isTrue);
  }

  for (final seed in [1, 2, 3, 42, 1234]) {
    test('random play stays sane (seed $seed)', () {
      final r = math.Random(seed);
      final rng = DartRandomSource(seed);
      var now = t0;
      var g = GameState.initial(ms(now));
      var token = 0;
      final products = Engine.allProducts.toList()..sort();
      for (var step = 0; step < 3000; step++) {
        final loom = r.nextInt(Balance.looms.length);
        final action = r.nextInt(20);
        final String name;
        switch (action) {
          case 0 || 1 || 2:
            name = 'tick';
            now = now.add(Duration(milliseconds: 50 + r.nextInt(2000)));
            g = Engine.tick(g, 0.05 + r.nextDouble() * 2, now, rng);
          case 3:
            name = 'tap $loom';
            g = Engine.tapLoom(g, loom, now);
          case 4:
            name = 'buy $loom';
            g = Engine.buyLevels(
              g,
              loom,
              BuyMode.values[r.nextInt(BuyMode.values.length)],
              now,
            );
          case 5:
            name = 'hire $loom';
            g = Engine.hireHelper(g, loom, now);
          case 6:
            name = 'upgrade $loom';
            g = Engine.buyLoomUpgrade(g, loom, now);
          case 7:
            name = 'global/offline upgrade';
            g = Engine.buyOfflineCapUpgrade(Engine.buyGlobalUpgrade(g));
          case 8:
            name = 'away';
            // Sometimes the clock jumps back, sometimes days ahead.
            final jump = Duration(minutes: r.nextInt(3000) - 600);
            now = now.add(jump);
            final report = Engine.computeOffline(g, now);
            g = Engine.applyOffline(
              g,
              report,
              now,
              multiplier: 1 + r.nextInt(2).toDouble(),
            );
          case 9:
            name = 'dawn';
            g = Engine.dawn(g, now);
          case 10:
            name = 'nightmare';
            g = Engine.tapNightmare(g, now).state;
            for (final o in g.offers.open.toList()) {
              g = OfferRules.take(g, o, now);
            }
          case 11:
            name = 'boost/warp';
            g = Engine.buyBoostWithStars(g, now);
            g = Engine.timeWarp(g, now, hours: 1, stars: 20);
          case 12:
            name = 'chest/free stars';
            g = Engine.claimChest(Engine.grantFreeStars(g, now), now);
          case 13:
            name = 'purchase';
            final id = products[r.nextInt(products.length)];
            // Sometimes a repeated token.
            final t = r.nextInt(4) == 0 ? token : ++token;
            g = Engine.grantPurchase(g, id, 'tok-$t', now);
          case 14:
            name = 'achievements';
            for (final a in Engine.claimableAchievements(g)) {
              g = Engine.claimAchievement(g, a.id);
            }
          case 15:
            name = 'invites';
            g = Engine.applyInviteProgress(g, r.nextInt(60), now);
          case 16:
            name = 'skip tutorial';
            g = Engine.skipTutorial(g, now);
          default:
            name = 'big earnings';
            g = Engine.addEarnings(g, math.pow(10, r.nextInt(40)).toDouble());
        }
        checkSane(g, 'step $step ($name)');
        if (step % 50 == 0) {
          final back = decodeSave(encodeSave(g));
          expect(
            back.toJson(),
            g.toJson(),
            reason: 'step $step: save round trip',
          );
        }
      }
      expect(g.dawnCount, greaterThan(0), reason: 'the run reached Dawn');
    });
  }

  test('a purchase token is never granted twice, whatever the order', () {
    var g = freshGame();
    for (var i = 0; i < 3; i++) {
      for (final id in Engine.allProducts) {
        g = Engine.grantPurchase(g, id, 'same-$id', t0);
      }
    }
    final once = Engine.allProducts.fold(
      freshGame(),
      (s, id) => Engine.grantPurchase(s, id, 'same-$id', t0),
    );
    expect(g.stars, once.stars);
    expect(g.boostEndMs, once.boostEndMs);
  });
}
