import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/sleepsea.dart';
import 'package:dreamloom/config/stargarden.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// A veteran who has done a bit of everything.
GameState _veteran() {
  final base = gameWithLooms(level: 300, helpers: true);
  return base.copyWith(
    town: 1,
    totalEarned: 1e300,
    moonstones: 1 << 50,
    dawnCount: 1 << 30,
    lastSeenMs: base.installMs + 30 * 86400000,
    skills: MoonTree.byId.keys.toSet(),
    cards: {
      for (final l in Towns.allLooms)
        l.id: const CardState(rarity: 3, level: 25),
    },
    collection: {for (final d in Collections.allDreams) d.id},
    moonRanks: const {'income': 1000},
    islands: IslandsState(
      visited: {...IslandId.values},
      sea: SeaState(
        dives: 1 << 30,
        records: 1 << 30,
        dreams: {for (final d in Sleepsea.dreams) d.id},
      ),
      garden: GardenState(
        harvests: 1 << 30,
        starLooms: 1 << 30,
        known: {for (var k = 0; k < 96; k++) k},
        placed: {
          for (final (i, c) in Stargarden.sky.indexed)
            i: (1 << c.points.length) - 1,
        },
      ),
      dunes: DunesState(
        opened: {for (var o = 0; o < Dunes.oases.length; o++) o},
        loads: 1 << 30,
        contractsDone: 1 << 30,
        finds: 1 << 30,
        wishes: 1 << 30,
      ),
    ),
    companions: CompanionsState(
      levels: {for (final c in Companions.all) c.id: Companions.maxLevel},
    ),
    stats: base.stats.copyWith(
      taps: 1 << 30,
      nightmaresChased: 1 << 30,
      upgradesBought: 1 << 30,
      bestChestStreak: 1 << 30,
      levelsBought: 1 << 30,
      helpersHired: 1 << 30,
      lucidCaught: 1 << 30,
      commissionsDone: 1 << 30,
      missionsDone: 1 << 30,
      chestsClaimed: 1 << 30,
      jarsOpened: 1 << 30,
      highTides: 1 << 30,
      shardsEarned: 1 << 30,
      eventGoals: 1 << 30,
      woven: 1e300,
      bestChestRun: 1 << 30,
      weeklyChests: 1 << 30,
      perfectSpins: 1 << 30,
      luckySpins: 1 << 30,
      researchDone: Research.all.length,
      momentsCaught: 1 << 30,
      skillsUsed: 1 << 30,
      lanternsLit: 1 << 30,
      stationLevels: 1 << 30,
      townNights: const [1 << 30, 1 << 30, 1 << 30],
      townBestOwned: const [8, 8, 8],
      townBestLevel: const [1 << 30, 1 << 30, 1 << 30],
    ),
  );
}

void main() {
  group('content achievements', () {
    test('every kind is used and described', () {
      final kinds = Balance.achievements.map((a) => a.kind).toSet();
      expect(kinds, AchievementKind.values.toSet());
      for (final a in Balance.achievements) {
        final text = Engine.achievementText(a);
        expect(text, isNotEmpty, reason: a.id);
        expect(text, isNot(contains('e+')), reason: '${a.id}: $text');
        expect(text, isNot(contains('10.0e')), reason: '${a.id}: $text');
        expect(text, isNot(contains(' -')), reason: '${a.id}: $text');
      }
    });

    test('a veteran can complete every achievement', () {
      final v = _veteran();
      final missing = [
        for (final a in Balance.achievements)
          if (!Engine.achievementComplete(v, a)) a.id,
      ];
      // Classic all-looms and own-loom ones use the Village board; the
      // veteran is in Harbour with a full board, so all are done.
      expect(missing, isEmpty);
    });

    test('a new game has completed none of the content ones', () {
      final s = freshGame();
      final classic = Balance.classicAchievements.map((a) => a.id).toSet();
      final done = [
        for (final a in Balance.achievements)
          if (!classic.contains(a.id) &&
              a.kind != AchievementKind.townsUnlocked &&
              Engine.achievementComplete(s, a))
            a.id,
      ];
      expect(done, isEmpty);
    });

    test('town achievements read the best of tonight and past nights', () {
      final a = Balance.achievements.firstWhere(
        (a) => a.kind == AchievementKind.townBestLevel && a.param == 1,
      );
      final s = gameWithLooms(level: 7).copyWith(town: 1);
      expect(Engine.achievementProgress(s, a), 7);
      final village = s.copyWith(
        town: 0,
        stats: s.stats.copyWith(townBestLevel: const [0, 42, 0]),
      );
      expect(Engine.achievementProgress(village, a), 42);
      expect(Engine.achievementProgress(village.copyWith(town: 1), a), 42);
      final harbour = s;
      final own = Balance.achievements.firstWhere(
        (a) => a.kind == AchievementKind.ownLoom && a.loomIndex == 6,
      );
      expect(Engine.achievementProgress(harbour, own), 0);
      final owned = harbour.copyWith(
        stats: harbour.stats.copyWith(townBestOwned: const [7, 0, 0]),
      );
      expect(Engine.achievementProgress(owned, own), 1);
    });

    test('claiming pays stars and shards, once', () {
      final a = Balance.achievements.firstWhere((a) => a.id == 'levels_3');
      expect(a.shards, greaterThan(0));
      final s = freshGame().copyWith(
        stats: freshGame().stats.copyWith(levelsBought: 5000),
      );
      final c = Engine.claimAchievement(s, a.id);
      expect(c.stars, s.stars + a.stars);
      expect(c.shards, a.shards);
      expect(c.stats.shardsEarned, a.shards);
      expect(identical(Engine.claimAchievement(c, a.id), c), isTrue);
      expect(identical(Engine.claimAchievement(s, 'levels_99'), s), isTrue);
    });

    test('numbers in descriptions read well', () {
      final total = Balance.achievements.firstWhere(
        (a) => a.kind == AchievementKind.totalEarned && a.target == 1e6,
        orElse: () => const AchievementDef(
          'x',
          'x',
          AchievementKind.totalEarned,
          1e6,
          stars: 5,
        ),
      );
      expect(Engine.achievementText(total), contains('1e6'));
    });
  });

  group('Dawn with content', () {
    final ready = freshGame().copyWith(
      totalEarned: Balance.moonstoneDivisor * 400,
      runEarned: 5e9,
    );

    test('shards come from the night\'s length, capped at an hour', () {
      expect(Engine.shardsForDawn(ready, t0), 0);
      final half = t0.add(const Duration(minutes: 30));
      expect(Engine.shardsForDawn(ready, half), (30 / 6 * 1.5).floor());
      final long = t0.add(const Duration(hours: 10));
      expect(Engine.shardsForDawn(ready, long), (60 / 6 * 1.5).floor());
      final harbour = ready.copyWith(town: 1);
      expect(Engine.shardsForDawn(harbour, long), 10);
      // Clock moved back: no shards, but no negatives either.
      expect(
        Engine.shardsForDawn(ready, t0.subtract(const Duration(days: 1))),
        0,
      );
      // No Dawn possible: none.
      expect(Engine.shardsForDawn(freshGame(), long), 0);
      // Default time is last seen.
      expect(
        Engine.shardsForDawn(ready.copyWith(lastSeenMs: ms(half))),
        Engine.shardsForDawn(ready, half),
      );
    });

    test('Dawn records the night and keeps content progress', () {
      final s = ready.copyWith(
        shards: 3,
        skills: {'inc_warm'},
        cards: const {'flying': CardState(level: 2)},
        collection: {'cosy_cat'},
        jarStars: 9,
        looms: gameWithLooms(level: 33).looms,
      );
      final later = t0.add(const Duration(hours: 1));
      final d = Engine.dawn(s, later);
      expect(d.shards, 3 + 15);
      expect(d.stats.shardsEarned, 15);
      expect(d.skills, {'inc_warm'});
      expect(d.cards, s.cards);
      expect(d.collection, {'cosy_cat'});
      expect(d.jarStars, 9);
      expect(d.stats.townNights, [1, 0, 0]);
      expect(d.stats.townBestLevel[0], 33);
      expect(d.stats.townBestOwned[0], 8);
      expect(d.stats.bestRunEarned, 5e9);
      expect(d.highTideCycle, s.highTideCycle); // once per tide, Dawn or not
      expect(d.lastDawnMs, ms(later));
    });

    test('the chest gives a helper card, rare on day seven', () {
      final s = gameWithLooms(level: 3)
          .copyWith(installMs: ms(t0.subtract(const Duration(days: 2))));
      final c = Engine.claimChest(s, t0);
      expect(c.stats.chestsClaimed, 1);
      expect(c.cards.values.fold<int>(0, (a, x) => a + x.level + x.copies), 1);
      final status = Engine.chestStatus(s, t0);
      expect(Engine.chestCards(status).cardRarity, Rarity.common);
      expect(identical(Engine.claimChest(c, t0), c), isTrue);
    });

    test('content achievements and stats count real actions', () {
      var s = gameWithOneLoom(0, level: 1, dreamlight: 1e12);
      s = Engine.buyLevels(s, 0, BuyMode.x10, t0);
      expect(s.stats.levelsBought, 10);
      expect(s.stats.townBestLevel[0], 11);
      s = Engine.hireHelper(s, 0, t0);
      expect(s.stats.helpersHired, 1);
    });
  });
}
