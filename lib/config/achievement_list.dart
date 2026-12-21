/// Tiered achievements, generated from short tables so there are many
/// goals without hand-writing each one. Ids are saved in the game, so a
/// tier's id must never change; add new tiers at the end of a table.
library;

import 'balance.dart';
import 'moon_tree.dart';

const List<String> _roman = [
  'I',
  'II',
  'III',
  'IV',
  'V',
  'VI',
  'VII',
  'VIII',
  'IX',
  'X',
];

/// Stars for the n-th tier (0-based) of a ladder.
int _stars(int tier) => const [5, 10, 15, 20, 25, 30, 40, 50, 60, 75][tier];

/// Shards from the third tier on.
int _shards(int tier) => tier < 2 ? 0 : tier * 3;

List<AchievementDef> _ladder(
  String id,
  String title,
  AchievementKind kind,
  List<double> targets, {
  int param = 0,
}) => [
  for (var i = 0; i < targets.length; i++)
    AchievementDef(
      '${id}_${i + 1}',
      '$title ${_roman[i]}',
      kind,
      targets[i],
      stars: _stars(i),
      shards: _shards(i),
      param: param,
    ),
];

/// About 115 achievements on top of the 30 classic ones.
List<AchievementDef> tieredAchievements() => [
  ..._ladder('levels', 'Busy hands', AchievementKind.totalLevels, [
    100,
    500,
    1000,
    2500,
    5000,
    10000,
    25000,
    50000,
    100000,
  ]),
  ..._ladder('hired', 'Good company', AchievementKind.helpersHired, [
    10,
    50,
    100,
    250,
    500,
    1000,
  ]),
  ..._ladder('towns', 'Wanderer', AchievementKind.townsUnlocked, [2, 3]),
  ..._ladder(
    'harbour_looms',
    'Harbour builder',
    AchievementKind.townLoomsOwned,
    [1, 4, 8],
    param: 1,
  ),
  ..._ladder('isles_looms', 'Isle builder', AchievementKind.townLoomsOwned, [
    1,
    4,
    8,
  ], param: 2),
  ..._ladder('harbour_level', 'Harbour master', AchievementKind.townBestLevel, [
    50,
    200,
    400,
  ], param: 1),
  ..._ladder('isles_level', 'Cloud shepherd', AchievementKind.townBestLevel, [
    50,
    200,
    400,
  ], param: 2),
  ..._ladder('village_nights', 'Village regular', AchievementKind.townNights, [
    10,
    50,
    100,
  ]),
  ..._ladder('harbour_nights', 'Harbour regular', AchievementKind.townNights, [
    1,
    10,
    50,
  ], param: 1),
  ..._ladder('isles_nights', 'Isle regular', AchievementKind.townNights, [
    1,
    10,
    50,
  ], param: 2),
  ..._ladder('dawns', 'Morning person', AchievementKind.dawns, [
    25,
    50,
    100,
    250,
    500,
  ]),
  ..._ladder('moonstones', 'Moonstone hoard', AchievementKind.moonstones, [
    100,
    1000,
    1e4,
    1e5,
    1e6,
  ]),
  ..._ladder('shards', 'Shard gatherer', AchievementKind.shardsEarned, [
    50,
    250,
    1000,
    2500,
  ]),
  ..._ladder('skills', 'Moon gardener', AchievementKind.skillNodes, [
    1,
    5,
    10,
    20,
    30,
    MoonTree.nodes.length.toDouble(),
  ]),
  ..._ladder('missions', 'Errand runner', AchievementKind.missionsDone, [
    1,
    10,
    50,
    150,
    400,
  ]),
  ..._ladder('commissions', 'Dream tailor', AchievementKind.commissionsDone, [
    1,
    10,
    50,
    150,
    400,
  ]),
  ..._ladder('cards', 'Card sharp', AchievementKind.cardLevels, [
    5,
    25,
    75,
    150,
    300,
  ]),
  ..._ladder('epic_helpers', 'Epic crew', AchievementKind.helpersOfRarity, [
    1,
    8,
  ], param: 2),
  ..._ladder(
    'legend_helpers',
    'Legendary crew',
    AchievementKind.helpersOfRarity,
    [1, 8],
    param: 3,
  ),
  ..._ladder('rare', 'Dream collector', AchievementKind.rareDreams, [
    1,
    6,
    12,
    24,
    36,
  ]),
  ..._ladder('sets', 'Set keeper', AchievementKind.setsComplete, [1, 3, 6]),
  ..._ladder('lucid', 'Wide awake', AchievementKind.lucidCaught, [
    1,
    25,
    100,
    500,
  ]),
  ..._ladder('jars', 'Jar opener', AchievementKind.jarsOpened, [1, 5, 20]),
  ..._ladder('tides', 'Tide catcher', AchievementKind.highTides, [1, 25, 100]),
  ..._ladder('event', 'Festival friend', AchievementKind.eventGoals, [1, 7]),
  ..._ladder('taps_big', 'Spinning legend', AchievementKind.taps, [
    1e4,
    5e4,
    2.5e5,
  ]),
  ..._ladder('nightmares_big', 'Dream guard', AchievementKind.nightmares, [
    500,
    2000,
  ]),
  ..._ladder('earned_big', 'Dream tycoon', AchievementKind.totalEarned, [
    1e18,
    1e24,
    1e30,
    1e45,
    1e60,
  ]),
  ..._ladder('chests', 'Treasure habit', AchievementKind.chestsClaimed, [
    30,
    100,
    365,
  ]),
  ..._ladder(
    'upgrades_big',
    'Master tinkerer',
    AchievementKind.upgradesBought,
    [50, 100, 250],
  ),
  ..._ladder('level_big', 'Grand weaver', AchievementKind.anyLoomLevel, [
    600,
    1000,
  ]),
];
