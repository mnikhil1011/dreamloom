import 'dart:math' as math;

import '../../config/balance.dart';
import '../model/game_state.dart';
import 'helper_cards.dart';
import 'moon_tree.dart';
import 'perks.dart';
import 'town_rules.dart';

/// Measures achievement progress and describes each one.
abstract final class AchievementRules {
  static double progress(GameState s, AchievementDef a) {
    switch (a.kind) {
      case AchievementKind.ownLoom:
        // Village looms: owned now, or ever (a later town's night).
        return s.town == 0 && s.looms[a.loomIndex].owned ||
                s.stats.townBestOwned[0] > a.loomIndex
            ? 1
            : 0;
      case AchievementKind.anyLoomLevel:
        return math
            .max(
              s.looms.map((l) => l.level).reduce(math.max),
              s.stats.townBestLevel.reduce(math.max),
            )
            .toDouble();
      case AchievementKind.allLoomsLevel:
        return s.looms.map((l) => l.level).reduce(math.min).toDouble();
      case AchievementKind.helpers:
        return s.looms.where((l) => l.hasHelper).length.toDouble();
      case AchievementKind.upgradesBought:
        return s.stats.upgradesBought.toDouble();
      case AchievementKind.dawns:
        return s.dawnCount.toDouble();
      case AchievementKind.totalEarned:
        return s.totalEarned;
      case AchievementKind.taps:
        return s.stats.taps.toDouble();
      case AchievementKind.nightmares:
        return s.stats.nightmaresChased.toDouble();
      case AchievementKind.chestStreak:
        return s.stats.bestChestStreak.toDouble();
      case AchievementKind.totalLevels:
        return s.stats.levelsBought.toDouble();
      case AchievementKind.helpersHired:
        return s.stats.helpersHired.toDouble();
      case AchievementKind.townsUnlocked:
        return TownRules.unlocked(s).length.toDouble();
      case AchievementKind.townLoomsOwned:
        return _town(s, a, s.stats.townBestOwned, owned: true);
      case AchievementKind.townBestLevel:
        return _town(s, a, s.stats.townBestLevel, owned: false);
      case AchievementKind.townNights:
        return s.stats.townNights[a.param.clamp(0, 2)].toDouble();
      case AchievementKind.moonstones:
        return s.moonstones.toDouble();
      case AchievementKind.shardsEarned:
        return s.stats.shardsEarned.toDouble();
      case AchievementKind.skillNodes:
        return s.skills.length.toDouble();
      case AchievementKind.missionsDone:
        return s.stats.missionsDone.toDouble();
      case AchievementKind.commissionsDone:
        return s.stats.commissionsDone.toDouble();
      case AchievementKind.cardLevels:
        return HelperCards.totalLevels(s).toDouble();
      case AchievementKind.helpersOfRarity:
        return HelperCards.helpersOfRarity(s, a.param).toDouble();
      case AchievementKind.rareDreams:
        return s.collection.length.toDouble();
      case AchievementKind.setsComplete:
        return Perks.completedSets(s).length.toDouble();
      case AchievementKind.lucidCaught:
        return s.stats.lucidCaught.toDouble();
      case AchievementKind.jarsOpened:
        return s.stats.jarsOpened.toDouble();
      case AchievementKind.highTides:
        return s.stats.highTides.toDouble();
      case AchievementKind.eventGoals:
        return s.stats.eventGoals.toDouble();
      case AchievementKind.chestsClaimed:
        return s.stats.chestsClaimed.toDouble();
      case AchievementKind.woven:
        return s.stats.woven;
      case AchievementKind.chestRun:
        return s.stats.bestChestRun.toDouble();
      case AchievementKind.weeklyChests:
        return s.stats.weeklyChests.toDouble();
      case AchievementKind.moonRanks:
        return SkillRules.totalRanks(s).toDouble();
      case AchievementKind.perfectSpins:
        return s.stats.perfectSpins.toDouble();
      case AchievementKind.luckySpins:
        return s.stats.luckySpins.toDouble();
      case AchievementKind.researchDone:
        return s.stats.researchDone.toDouble();
      case AchievementKind.momentsCaught:
        return s.stats.momentsCaught.toDouble();
      case AchievementKind.skillsUsed:
        return s.stats.skillsUsed.toDouble();
      case AchievementKind.lanternsLit:
        return s.stats.lanternsLit.toDouble();
      case AchievementKind.stationLevels:
        return s.stats.stationLevels.toDouble();
      case AchievementKind.companionLevels:
        return s.companions.levels.values
            .fold<int>(0, (a, b) => a + b)
            .toDouble();
    }
  }

  /// Best value recorded for the achievement's town, including tonight.
  static double _town(
    GameState s,
    AchievementDef a,
    List<int> best, {
    required bool owned,
  }) {
    final t = a.param.clamp(0, 2);
    var v = best[t];
    if (s.town == t) {
      final now = owned
          ? s.looms.where((l) => l.owned).length
          : s.looms.map((l) => l.level).reduce(math.max);
      v = math.max(v, now);
    }
    return v.toDouble();
  }

  static String _n(double v) {
    if (v < 1e6) return v.round().toString();
    final exp = (math.log(v) / math.ln10 + 1e-9).floor();
    final mant = v / math.pow(10.0, exp);
    return mant == 1 ? '1e$exp' : '${mant.toStringAsFixed(1)}e$exp';
  }

  static const _towns = ['the Village', 'Harbour City', 'the Floating Isles'];
  static const _rarities = ['common', 'rare', 'epic', 'legendary'];

  /// A one-line goal for any achievement.
  static String describe(AchievementDef a) {
    final n = _n(a.target);
    final town = _towns[a.param.clamp(0, 2)];
    return switch (a.kind) {
      AchievementKind.ownLoom => 'Unlock ${Balance.looms[a.loomIndex].name}',
      AchievementKind.anyLoomLevel => 'Get any loom to level $n',
      AchievementKind.allLoomsLevel => 'Get every loom to level $n',
      AchievementKind.helpers =>
        a.target == 1 ? 'Hire a helper' : 'Have $n helpers at once',
      AchievementKind.upgradesBought => 'Buy $n loom upgrades',
      AchievementKind.dawns =>
        a.target == 1 ? 'Reach your first Dawn' : 'Reach $n Dawns',
      AchievementKind.totalEarned => 'Earn $n dreamlight in total',
      AchievementKind.taps => 'Spin looms by hand $n times',
      AchievementKind.nightmares => 'Chase off $n nightmares',
      AchievementKind.chestStreak => 'Claim the daily chest $n days in a row',
      AchievementKind.totalLevels => 'Buy $n loom levels in total',
      AchievementKind.helpersHired => 'Hire $n helpers in total',
      AchievementKind.townsUnlocked => 'Open $n towns',
      AchievementKind.townLoomsOwned => 'Own $n looms in $town',
      AchievementKind.townBestLevel => 'Get a loom in $town to level $n',
      AchievementKind.townNights => 'Greet $n Dawns in $town',
      AchievementKind.moonstones => 'Own $n moonstones',
      AchievementKind.shardsEarned => 'Earn $n dream shards',
      AchievementKind.skillNodes => 'Grow $n Moon Tree branches',
      AchievementKind.missionsDone => 'Complete $n daily missions',
      AchievementKind.commissionsDone => 'Finish $n dream commissions',
      AchievementKind.cardLevels => 'Reach $n helper card levels in total',
      AchievementKind.helpersOfRarity =>
        'Have $n ${_rarities[a.param.clamp(0, 3)]} helpers',
      AchievementKind.rareDreams => 'Find $n rare dreams',
      AchievementKind.setsComplete => 'Complete $n rare dream sets',
      AchievementKind.lucidCaught => 'Catch $n lucid moments',
      AchievementKind.jarsOpened => 'Open the dream jar $n times',
      AchievementKind.highTides => 'Catch $n high tides',
      AchievementKind.eventGoals => 'Reach $n event goals',
      AchievementKind.chestsClaimed => 'Open the daily chest on $n days',
      AchievementKind.woven => 'Spin $n dreams in total',
      AchievementKind.chestRun =>
        'Keep the daily chest going for $n days in a row',
      AchievementKind.weeklyChests =>
        a.target == 1
            ? 'Open a whole weekly chest'
            : 'Open $n whole weekly chests',
      AchievementKind.moonRanks =>
        a.target == 1 ? 'Buy a Moonlit rank' : 'Buy $n Moonlit ranks',
      AchievementKind.perfectSpins => 'Tap $n perfect spins',
      AchievementKind.luckySpins => 'Get $n lucky spins',
      AchievementKind.researchDone => 'Finish $n Library research projects',
      AchievementKind.momentsCaught => 'Catch $n things on the map',
      AchievementKind.skillsUsed => 'Use keeper skills $n times',
      AchievementKind.lanternsLit => 'Light $n lanterns',
      AchievementKind.stationLevels => 'Buy $n Well and Post levels',
      AchievementKind.companionLevels => 'Reach $n companion levels in total',
    };
  }
}
