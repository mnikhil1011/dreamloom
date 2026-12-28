import 'dart:math' as math;

import '../../config/balance.dart';
import '../../config/islands.dart';
import '../model/game_state.dart';
import 'helper_cards.dart';
import 'moon_tree.dart';
import 'perks.dart';
import 'stargarden.dart';
import 'town_rules.dart';
import '../../core/i18n.dart';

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
        return (s.stats.upgradesBought + s.stats.stationLevels).toDouble();
      case AchievementKind.townLevel:
        return s.growth.level.toDouble();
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
      case AchievementKind.islandsSeen:
        return s.islands.visited.length.toDouble();
      case AchievementKind.seaDives:
        return s.islands.sea.dives.toDouble();
      case AchievementKind.deepRecords:
        return s.islands.sea.records.toDouble();
      case AchievementKind.sunkenDreams:
        return s.islands.sea.dreams.length.toDouble();
      case AchievementKind.starHarvests:
        return s.islands.garden.harvests.toDouble();
      case AchievementKind.starKinds:
        return s.islands.garden.known.length.toDouble();
      case AchievementKind.constellations:
        return GardenRules.finishedCount(s.islands.garden).toDouble();
      case AchievementKind.starLooms:
        return s.islands.garden.starLooms.toDouble();
      case AchievementKind.oases:
        return s.islands.dunes.opened.length.toDouble();
      case AchievementKind.caravanLoads:
        return s.islands.dunes.loads.toDouble();
      case AchievementKind.contracts:
        return s.islands.dunes.contractsDone.toDouble();
      case AchievementKind.stormFinds:
        return s.islands.dunes.finds.toDouble();
      case AchievementKind.wishes:
        return s.islands.dunes.wishes.toDouble();
    }
  }

  /// The island an achievement belongs to, or null for the town's.
  static IslandId? island(AchievementKind k) => switch (k) {
    AchievementKind.islandsSeen ||
    AchievementKind.seaDives ||
    AchievementKind.deepRecords ||
    AchievementKind.sunkenDreams => IslandId.sleepsea,
    AchievementKind.starHarvests ||
    AchievementKind.starKinds ||
    AchievementKind.constellations ||
    AchievementKind.starLooms => IslandId.stargarden,
    AchievementKind.oases ||
    AchievementKind.caravanLoads ||
    AchievementKind.contracts ||
    AchievementKind.stormFinds ||
    AchievementKind.wishes => IslandId.dunes,
    _ => null,
  };

  /// Whether [a] is listed: an island's only once the player was there.
  static bool shows(GameState s, AchievementDef a) {
    final id = island(a.kind);
    return id == null || s.islands.visited.contains(id);
  }

  static int shownCount(GameState s) =>
      Balance.achievements.where((a) => shows(s, a)).length;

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
      AchievementKind.ownLoom => tr('Unlock {0}', [
        Balance.looms[a.loomIndex].name,
      ]),
      AchievementKind.anyLoomLevel => tr('Get any loom to level {0}', [n]),
      AchievementKind.allLoomsLevel => tr('Get every loom to level {0}', [n]),
      AchievementKind.helpers =>
        a.target == 1 ? 'Hire a helper' : tr('Have {0} helpers at once', [n]),
      AchievementKind.upgradesBought => tr('Upgrade buildings {0} times', [n]),
      AchievementKind.townLevel => tr('Reach Town Level {0}', [n]),
      AchievementKind.totalEarned => tr('Earn {0} dreamlight in total', [n]),
      AchievementKind.taps => tr('Spin looms by hand {0} times', [n]),
      AchievementKind.nightmares => tr('Chase off {0} nightmares', [n]),
      AchievementKind.chestStreak => tr(
        'Claim the daily chest {0} days in a row',
        [n],
      ),
      AchievementKind.totalLevels => tr('Buy {0} loom levels in total', [n]),
      AchievementKind.helpersHired => tr('Hire {0} helpers in total', [n]),
      AchievementKind.townsUnlocked => tr('Open {0} towns', [n]),
      AchievementKind.townLoomsOwned => tr('Own {0} looms in {1}', [n, town]),
      AchievementKind.townBestLevel => tr('Get a loom in {0} to level {1}', [
        town,
        n,
      ]),
      AchievementKind.townNights => tr('Open {0} daily chests in {1}', [
        n,
        town,
      ]),
      AchievementKind.moonstones => tr('Own {0} moonstones', [n]),
      AchievementKind.shardsEarned => tr('Earn {0} dream shards', [n]),
      AchievementKind.skillNodes => tr('Grow {0} Moon Tree branches', [n]),
      AchievementKind.missionsDone => tr('Complete {0} daily missions', [n]),
      AchievementKind.commissionsDone => tr('Finish {0} dream requests', [n]),
      AchievementKind.cardLevels => tr(
        'Reach {0} helper card levels in total',
        [n],
      ),
      AchievementKind.helpersOfRarity => tr('Have {0} {1} helpers', [
        n,
        _rarities[a.param.clamp(0, 3)],
      ]),
      AchievementKind.rareDreams => tr('Find {0} rare dreams', [n]),
      AchievementKind.setsComplete => tr('Complete {0} rare dream sets', [n]),
      AchievementKind.lucidCaught => tr('Catch {0} lucid moments', [n]),
      AchievementKind.jarsOpened => tr('Open the dream jar {0} times', [n]),
      AchievementKind.highTides => tr('Catch {0} high tides', [n]),
      AchievementKind.eventGoals => tr('Reach {0} event goals', [n]),
      AchievementKind.chestsClaimed => tr('Open the daily chest on {0} days', [
        n,
      ]),
      AchievementKind.woven => tr('Spin {0} dreams in total', [n]),
      AchievementKind.chestRun => tr('Open {0} chests of the seven-day round', [
        n,
      ]),
      AchievementKind.weeklyChests =>
        a.target == 1
            ? 'Open a whole weekly chest'
            : tr('Open {0} whole weekly chests', [n]),
      AchievementKind.moonRanks =>
        a.target == 1 ? 'Buy a Moonlit rank' : tr('Buy {0} Moonlit ranks', [n]),
      AchievementKind.perfectSpins => tr(
        'Catch a loom right on time, {0} times',
        [n],
      ),
      AchievementKind.luckySpins => tr('Get {0} lucky spins', [n]),
      AchievementKind.researchDone => tr(
        'Finish {0} Library research projects',
        [n],
      ),
      AchievementKind.momentsCaught => tr('Catch {0} things on the map', [n]),
      AchievementKind.skillsUsed => tr(
        'Speed a helper all the way up {0} times',
        [n],
      ),
      AchievementKind.lanternsLit => tr('Light {0} lanterns', [n]),
      AchievementKind.stationLevels => tr('Buy {0} Well and Post levels', [n]),
      AchievementKind.companionLevels => tr(
        'Reach {0} companion levels in total',
        [n],
      ),
      AchievementKind.islandsSeen =>
        a.target == 1
            ? 'Set foot on an island'
            : tr('Set foot on {0} islands', [n]),
      AchievementKind.seaDives => tr('Dive {0} times', [n]),
      AchievementKind.deepRecords =>
        a.target == 1 ? 'Set a Deep Record' : tr('Set {0} Deep Records', [n]),
      AchievementKind.sunkenDreams => tr('Find {0} sunken dreams', [n]),
      AchievementKind.starHarvests => tr('Harvest {0} stars', [n]),
      AchievementKind.starKinds => tr('Know {0} kinds of stars', [n]),
      AchievementKind.constellations =>
        a.target == 1
            ? 'Finish a constellation'
            : tr('Finish {0} constellations', [n]),
      AchievementKind.starLooms => tr('Raise star looms to level {0}', [n]),
      AchievementKind.oases => tr('Open {0} oases', [n]),
      AchievementKind.caravanLoads => tr('Sell {0} caravan loads', [n]),
      AchievementKind.contracts => tr('Finish {0} market contracts', [n]),
      AchievementKind.stormFinds => tr('Dig up {0} finds after storms', [n]),
      AchievementKind.wishes =>
        a.target == 1
            ? 'Make a wish with the Sandman'
            : tr('Make {0} wishes with the Sandman', [n]),
    };
  }
}
