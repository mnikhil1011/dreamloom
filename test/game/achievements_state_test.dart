import 'dart:convert';

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  group('achievements', () {
    test('a new game can claim only "First thread"', () {
      final claimable = Engine.claimableAchievements(freshGame());
      expect(claimable.map((a) => a.id), ['own_flying']);
    });

    test('claiming grants stars once', () {
      var s = freshGame();
      s = Engine.claimAchievement(s, 'own_flying');
      expect(s.stars, 5);
      expect(identical(Engine.claimAchievement(s, 'own_flying'), s), isTrue);
      expect(Engine.claimableAchievements(s), isEmpty);
    });

    test('incomplete or unknown achievements cannot be claimed', () {
      final s = freshGame();
      expect(identical(Engine.claimAchievement(s, 'dawn_1'), s), isTrue);
      expect(identical(Engine.claimAchievement(s, 'nope'), s), isTrue);
    });

    test('every kind measures the right thing', () {
      final s = gameWithLooms(level: 120, helpers: true).copyWith(
        dawnCount: 5,
        totalEarned: 2e12,
        stats: const Stats(
          taps: 150,
          nightmaresChased: 12,
          upgradesBought: 11,
          bestChestStreak: 7,
        ),
      );
      final ids = Engine.claimableAchievements(s).map((a) => a.id).toSet();
      expect(
        ids,
        containsAll([
          'own_time',
          'any_100',
          'all_25',
          'all_100',
          'helper_1',
          'helper_8',
          'upgrade_10',
          'dawn_5',
          'earn_1t',
          'tap_100',
          'nightmare_10',
          'chest_7',
        ]),
      );
      expect(
        ids.intersection({
          'any_200',
          'upgrade_24',
          'dawn_10',
          'earn_1aa',
          'tap_1000',
          'nightmare_100',
        }),
        isEmpty,
      );
    });

    // Design change (content depth): the list grew past 100, so this
    // checks the 30 classic ones; test/game/content_achievements_test.dart
    // covers the tiered ones.
    test('all 30 classic ones can be completed', () {
      final s = gameWithLooms(level: 400, helpers: true).copyWith(
        dawnCount: 10,
        totalEarned: 1e15,
        stats: const Stats(
          taps: 1000,
          nightmaresChased: 100,
          upgradesBought: 24,
          bestChestStreak: 7,
        ),
      );
      final classic = Balance.classicAchievements.map((a) => a.id).toSet();
      expect(
        Engine.claimableAchievements(s)
            .where((a) => classic.contains(a.id))
            .length,
        Balance.classicAchievements.length,
      );
    });
  });

  group('GameState JSON', () {
    GameState busy() {
      var s = gameWithLooms(level: 42, helpers: true, upgrades: 2);
      s = s.withLoom(3, s.looms[3].copyWith(progress: 1.25, running: true));
      return s.copyWith(
        dreamlight: 123456.789,
        totalEarned: 9.87e20,
        runEarned: 4.2e9,
        moonstones: 33,
        stars: 410,
        dawnCount: 4,
        globalUpgrades: 1,
        offlineCapLevel: 3,
        boostEndMs: ms(t0) + 9999,
        lastSeenMs: ms(t0),
        chestLastDay: localDayIndex(t0),
        chestStreak: 3,
        starterPackDeadlineMs: ms(t0) + 5,
        removeAds: true,
        goldenLoom: true,
        starterPackBought: true,
        grantedTokens: {'a', 'b'},
        claimedAchievements: {'own_flying', 'dawn_1'},
        hintsSeen: {'dawn'},
        nightmareTimer: 77.5,
        nightmareLeft: 3,
        nightmareCount: 14,
        adDay: 19000,
        freeStarAdsToday: 2,
        nightmareAdsToday: 1,
        stats: const Stats(
          taps: 5,
          nightmaresChased: 6,
          upgradesBought: 7,
          bestChestStreak: 3,
        ),
        invite: const InviteState(
          myCode: 'DREAM-AAAA',
          appliedCode: 'DREAM-BBBB',
          friendsQualified: 4,
          friendsRewarded: 3,
          inviteeGiftClaimed: true,
          codeConfirmed: true,
          firstDawnReported: true,
        ),
        settings: const Settings(
          sound: false,
          music: false,
          haptics: false,
          scientific: true,
        ),
      );
    }

    test('round trip through JSON text loses nothing', () {
      final s = busy();
      final text = jsonEncode(s.toJson());
      final back = GameState.fromJson(jsonDecode(text) as Map<String, Object?>);
      expect(jsonEncode(back.toJson()), text);
      expect(back.looms, s.looms);
      expect(back.stats, s.stats);
      expect(back.invite, s.invite);
      expect(back.settings, s.settings);
      expect(back.grantedTokens, s.grantedTokens);
    });

    test('missing fields fall back to safe defaults', () {
      final s = GameState.fromJson(const {});
      expect(s.looms.length, Balance.looms.length);
      expect(s.dreamlight, 0);
      expect(s.chestLastDay, -1);
      expect(s.settings.sound, isTrue);
      expect(s.starterPackDeadlineMs, isNull);
    });

    test('wrong types are ignored rather than crashing', () {
      final s = GameState.fromJson(const {
        'dreamlight': 'lots',
        'looms': [
          {'level': 'x'},
          7,
          null,
        ],
        'stats': 'nope',
        'grantedTokens': [1, 'ok'],
      });
      expect(s.dreamlight, 0);
      expect(s.looms.first.level, 0);
      expect(s.grantedTokens, {'ok'});
    });

    test('extra looms are trimmed and missing ones added', () {
      final tooMany = GameState.fromJson({
        'looms': [
          for (var i = 0; i < 12; i++) {'level': i},
        ],
      });
      expect(tooMany.looms.length, Balance.looms.length);
      final tooFew = GameState.fromJson({
        'looms': [
          {'level': 3},
        ],
      });
      expect(tooFew.looms.length, Balance.looms.length);
      expect(tooFew.looms[0].level, 3);
    });

    test('ints stored as doubles still load', () {
      final s = GameState.fromJson(const {'stars': 12.0, 'moonstones': 3.0});
      expect(s.stars, 12);
      expect(s.moonstones, 3);
    });

    test('withLoom replaces one loom only', () {
      final s = freshGame();
      final t = s.withLoom(2, const LoomState(level: 9));
      expect(t.looms[2].level, 9);
      expect(t.looms[0], s.looms[0]);
      expect(s.looms[2].level, 0, reason: 'original untouched');
    });
  });
}
