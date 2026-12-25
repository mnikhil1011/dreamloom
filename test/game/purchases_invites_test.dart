import 'package:dreamloom/config/night_pass.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  group('purchases', () {
    test('remove_ads and golden_loom set their flags', () {
      var s = freshGame();
      s = Engine.grantPurchase(s, 'remove_ads', 'tok1', t0);
      s = Engine.grantPurchase(s, 'golden_loom', 'tok2', t0);
      expect(s.removeAds, isTrue);
      expect(s.goldenLoom, isTrue);
      expect(s.grantedTokens, {'tok1', 'tok2'});
    });

    test('golden_loom doubles income', () {
      final s = gameWithOneLoom(0, level: 10);
      final g = Engine.grantPurchase(s, 'golden_loom', 't', t0);
      expect(
        Economy.loomRate(g, 0, boosted: false),
        Economy.loomRate(s, 0, boosted: false) * 2,
      );
    });

    test('starter pack gives 150 stars and a 12-hour boost', () {
      final s = Engine.grantPurchase(freshGame(), 'starter_pack', 't', t0);
      expect(s.stars, 150);
      expect(s.starterPackBought, isTrue);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 12));
    });

    test('star packs add their stars', () {
      for (final e in Balance.starPacks.entries) {
        final s = Engine.grantPurchase(freshGame(), e.key, 'tok-${e.key}', t0);
        expect(s.stars, e.value);
      }
    });

    test('a repeated token never grants twice', () {
      var s = freshGame();
      s = Engine.grantPurchase(s, 'stars_300', 'same', t0);
      final again = Engine.grantPurchase(s, 'stars_300', 'same', t0);
      expect(identical(again, s), isTrue);
      expect(s.stars, 300);
    });

    test('a second starter pack token gives nothing more', () {
      var s = Engine.grantPurchase(freshGame(), 'starter_pack', 'a', t0);
      final again = Engine.grantPurchase(s, 'starter_pack', 'b', t0);
      expect(again.stars, 150);
    });

    test('unknown products and empty tokens are ignored', () {
      final s = freshGame();
      expect(identical(Engine.grantPurchase(s, 'nope', 't', t0), s), isTrue);
      expect(identical(Engine.grantPurchase(s, 'stars_80', '', t0), s), isTrue);
    });

    test('restore re-grants owned one-time products only', () {
      final s = Engine.restoreOwned(freshGame(), [
        'remove_ads',
        'golden_loom',
        'starter_pack',
        'stars_80',
      ]);
      expect(s.removeAds, isTrue);
      expect(s.goldenLoom, isTrue);
      expect(s.starterPackBought, isTrue);
      expect(s.stars, 0);
      final again = Engine.restoreOwned(s, ['remove_ads']);
      expect(identical(again, s), isTrue);
    });

    test('product id lists', () {
      // The launch adds stars_20, the Night Pass and three island packs.
      expect(Engine.allProducts.length, 15);
      expect(Engine.allProducts, containsAll(NightPass.products));
      expect(Engine.oneTimeProducts, {
        'remove_ads',
        'starter_pack',
        'golden_loom',
        'pack_sleepsea',
        'pack_stargarden',
        'pack_dunes',
      });
    });
  });

  group('invite rewards (inviter)', () {
    test('100 stars per friend plus ladder bonuses', () {
      var s = freshGame();
      s = Engine.applyInviteProgress(s, 1, t0);
      expect(s.stars, 100);
      expect(Engine.hasGoldenNightcaps(s), isTrue);
      s = Engine.applyInviteProgress(s, 3, t0);
      expect(s.stars, 300);
      expect(Economy.inviteMultiplier(s.invite.friendsRewarded), 1.25);
      s = Engine.applyInviteProgress(s, 5, t0);
      expect(s.stars, 500 + 500);
      expect(Engine.boostRemaining(s, t0), const Duration(hours: 24));
      s = Engine.applyInviteProgress(s, 10, t0);
      expect(Engine.hasAurora(s), isTrue);
      expect(s.stars, 1000 + 500);
      s = Engine.applyInviteProgress(s, 25, t0);
      expect(Engine.isAmbassador(s), isTrue);
      expect(s.stars, 1500 + 1500 + 2000);
      expect(Engine.inviteTier(s)!.friends, 25);
    });

    test('after 25 friends each gives 50 stars, up to 50 friends', () {
      var s = Engine.applyInviteProgress(freshGame(), 25, t0);
      final at25 = s.stars;
      s = Engine.applyInviteProgress(s, 26, t0);
      expect(s.stars - at25, 50);
      s = Engine.applyInviteProgress(s, 80, t0);
      expect(s.stars - at25, 50 * 25);
      expect(s.invite.friendsRewarded, 50);
    });

    test('progress is applied once; repeats and drops grant nothing', () {
      var s = Engine.applyInviteProgress(freshGame(), 3, t0);
      final stars = s.stars;
      s = Engine.applyInviteProgress(s, 3, t0);
      expect(s.stars, stars);
      s = Engine.applyInviteProgress(s, 1, t0);
      expect(s.stars, stars);
      expect(s.invite.friendsRewarded, 3);
    });

    test('the +25% and +50% income is kept through Dawn', () {
      var s = Engine.applyInviteProgress(freshGame(), 10, t0);
      s = s.copyWith(totalEarned: Balance.moonstoneDivisor * 100);
      final after = Engine.dawn(s, t0);
      expect(after.invite.friendsRewarded, 10);
      expect(
        Economy.globalMultiplier(after, boosted: false),
        closeTo((1 + 10 * Balance.moonstoneBonus) * 1.25 * 1.5, 1e-9),
      );
    });

    test('inviterStarsForFriend', () {
      expect(Engine.inviterStarsForFriend(1), 100);
      expect(Engine.inviterStarsForFriend(25), 100);
      expect(Engine.inviterStarsForFriend(26), 50);
      expect(Engine.inviterStarsForFriend(50), 50);
      expect(Engine.inviterStarsForFriend(51), 0);
    });

    test('no tier before the first friend', () {
      expect(Engine.inviteTier(freshGame()), isNull);
      expect(Engine.hasGoldenNightcaps(freshGame()), isFalse);
    });
  });

  group('invite rewards (new player)', () {
    GameState invited() => freshGame().copyWith(
      invite: const InviteState(appliedCode: 'DREAM-7K2Q', codeConfirmed: true),
    );

    test('gift waits for the first Dawn', () {
      final s = invited();
      expect(identical(Engine.grantInviteeGift(s, t0), s), isTrue);
    });

    test('100 stars and a 12-hour boost once, after first Dawn', () {
      final s = invited().copyWith(dawnCount: 1);
      final after = Engine.grantInviteeGift(s, t0);
      expect(after.stars, 100);
      expect(Engine.boostRemaining(after, t0), const Duration(hours: 12));
      expect(after.invite.inviteeGiftClaimed, isTrue);
      expect(identical(Engine.grantInviteeGift(after, t0), after), isTrue);
    });

    test('an unconfirmed code gets no gift yet', () {
      final s = freshGame().copyWith(
        dawnCount: 1,
        invite: const InviteState(appliedCode: 'DREAM-7K2Q'),
      );
      expect(identical(Engine.grantInviteeGift(s, t0), s), isTrue);
    });

    test('players without a code get no gift', () {
      final s = freshGame().copyWith(dawnCount: 3);
      expect(identical(Engine.grantInviteeGift(s, t0), s), isTrue);
    });

    test('a code can be typed only in the first 7 days, once', () {
      final s = freshGame();
      expect(Engine.canEnterInviteCode(s, t0), isTrue);
      expect(
        Engine.canEnterInviteCode(
          s,
          t0.add(const Duration(days: 6, hours: 23)),
        ),
        isTrue,
      );
      expect(
        Engine.canEnterInviteCode(s, t0.add(const Duration(days: 7))),
        isFalse,
      );
      expect(Engine.canEnterInviteCode(invited(), t0), isFalse);
    });
  });

  group('tutorial', () {
    test('advances through the five steps in order', () {
      var s = GameState.initial(ms(t0)).copyWith(dreamlight: 1e9);
      expect(s.tutorialStep, 0);
      s = Engine.tapWell(s, t0);
      expect(s.tutorialStep, 1, reason: 'drew moonlight');
      // The bucket fills, then the loom can spin it.
      s = Engine.tick(s, 3, t0, const FixedRandomSource(0.5));
      s = Engine.tapLoom(s, 0, t0);
      expect(s.tutorialStep, 2, reason: 'spun a loom');
      s = Engine.tick(s, 10, t0, const FixedRandomSource(0.5));
      s = s.copyWith(porch: 5, unlocked: {...s.unlocked, 'post'});
      s = UnlockRules.update(s);
      s = Engine.tapPost(s, t0);
      expect(s.tutorialStep, 3, reason: 'sent a delivery');
      s = Engine.buyStationLevel(s, StationId.well, t0);
      expect(s.tutorialStep, 4, reason: 'bought an upgrade');
      expect(s.starterPackDeadlineMs, isNull);
      s = Engine.hireHelper(s, 0, t0);
      expect(s.tutorialStep, GameState.tutorialDone);
      // The offer waits for the second day (1.8).
      expect(s.starterPackDeadlineMs, isNull);
      final next = t0.add(const Duration(days: 1));
      s = Engine.tick(s, 0.1, next, const FixedRandomSource(0.5));
      expect(s.starterPackDeadlineMs, ms(next) + 72 * 3600000);
    });

    test('steps done early are skipped over', () {
      var s = GameState.initial(ms(t0)).copyWith(dreamlight: 1e9);
      s = Engine.buyLevels(s, 0, BuyMode.x10, t0); // an upgrade already
      expect(s.tutorialStep, 0, reason: 'step 0 still needs a tap');
      s = Engine.tapWell(s, t0);
      expect(s.tutorialStep, 1);
      s = Engine.tick(s, 3, t0, const FixedRandomSource(0.5));
      s = Engine.hireHelper(s, 0, t0); // spins on its own: step 1 done
      expect(s.tutorialStep, 2, reason: 'the Post is still to come');
    });

    test('skip finishes it; the starter pack comes on the second day', () {
      final s = Engine.skipTutorial(GameState.initial(ms(t0)), t0);
      expect(s.tutorialStep, GameState.tutorialDone);
      expect(s.starterPackDeadlineMs, isNull);
      expect(identical(Engine.skipTutorial(s, t0), s), isTrue);
    });

    test('hints are remembered once', () {
      final s = Engine.markHint(freshGame(), 'dawn');
      expect(s.hintsSeen, {'dawn'});
      expect(identical(Engine.markHint(s, 'dawn'), s), isTrue);
    });
  });
}
