/// Tiered achievements, generated from short tables so there are many
/// goals without hand-writing each one. Ids are saved in the game, so a
/// tier's id must never change; add new tiers at the end of a table.
library;

import 'balance.dart';
import 'moon_tree.dart';

const List<String> _roman = [
  'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', //
  'XI', 'XII', 'XIII', 'XIV', 'XV', 'XVI', 'XVII', 'XVIII',
];

/// Stars for the n-th tier (0-based) of a ladder.
int _stars(int tier) => tier >= 15
    ? 50
    : const [5, 5, 10, 10, 15, 15, 20, 20, 25, 25, 30, 30, 40, 40, 50][tier];

/// Shards from the third tier on.
int _shards(int tier) => tier < 2 ? 0 : tier * 2;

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

/// About 290 achievements on top of the 30 classic ones.
List<AchievementDef> tieredAchievements() => [
  ..._ladder('levels', 'Busy hands', AchievementKind.totalLevels, [
    100, 500, 1000, 2500, 5000, 10000, 20000, 35000, 50000, 75000, //
    100000, 150000, 250000, 350000, 500000,
  ]),
  ..._ladder('hired', 'Good company', AchievementKind.helpersHired, [
    10,
    50,
    100,
    200,
    300,
    400,
    500,
    650,
    800,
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
    75,
    100,
    125,
    150,
    200,
    250,
    350,
    500,
  ]),
  ..._ladder('moonstones', 'Moonstone hoard', AchievementKind.moonstones, [
    100,
    1e3,
    1e4,
    1e5,
    1e6,
    1e7,
    1e8,
    1e9,
    1e10,
    1e11,
    1e12,
    1e13,
    1e14,
    1e15,
  ]),
  ..._ladder('shards', 'Shard gatherer', AchievementKind.shardsEarned, [
    50,
    150,
    300,
    500,
    750,
    1000,
    1500,
    2000,
    2500,
    3000,
    4000,
    5000,
    6500,
    8000,
    10000,
  ]),
  ..._ladder('skills', 'Moon gardener', AchievementKind.skillNodes, [
    1,
    3,
    5,
    8,
    10,
    13,
    16,
    20,
    25,
    30,
    MoonTree.nodes.length.toDouble(),
  ]),
  ..._ladder('missions', 'Errand runner', AchievementKind.missionsDone, [
    1,
    5,
    10,
    20,
    30,
    45,
    60,
    80,
    100,
    150,
    200,
    300,
    400,
    500,
    600,
  ]),
  ..._ladder('commissions', 'Dream tailor', AchievementKind.commissionsDone, [
    1,
    5,
    10,
    20,
    35,
    50,
    75,
    100,
    150,
    200,
    250,
    300,
    400,
    500,
    650,
  ]),
  // Requests start by themselves (1.9), so more get done: steps between.
  ..._ladder('requests', 'Open door', AchievementKind.commissionsDone, [
    130,
    175,
    230,
    270,
  ]),
  ..._ladder('cards', 'Card sharp', AchievementKind.cardLevels, [
    5,
    10,
    25,
    40,
    60,
    80,
    100,
    125,
    150,
    200,
    250,
    300,
    400,
    500,
    600,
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
    3,
    6,
    9,
    12,
    15,
    18,
    21,
    24,
    27,
    30,
    33,
    36,
    42,
    48,
    54,
  ]),
  ..._ladder('sets', 'Set keeper', AchievementKind.setsComplete, [1, 3, 6, 9]),
  ..._ladder('lucid', 'Wide awake', AchievementKind.lucidCaught, [
    1,
    10,
    25,
    50,
    75,
    100,
    150,
    200,
    300,
    500,
  ]),
  ..._ladder('jars', 'Jar opener', AchievementKind.jarsOpened, [
    1,
    5,
    20,
    40,
    80,
  ]),
  ..._ladder('tides', 'Tide catcher', AchievementKind.highTides, [
    1,
    25,
    100,
    200,
    400,
  ]),
  ..._ladder('event', 'Festival friend', AchievementKind.eventGoals, [
    1,
    7,
    15,
    25,
    40,
    55,
    70,
  ]),
  ..._ladder('taps_big', 'Spinning legend', AchievementKind.taps, [
    2500,
    5000,
    1e4,
    2e4,
    3.5e4,
    5e4,
    1e5,
    2.5e5,
  ]),
  ..._ladder('nightmares_big', 'Dream guard', AchievementKind.nightmares, [
    250,
    500,
    1000,
    2000,
  ]),
  ..._ladder('earned_big', 'Dream tycoon', AchievementKind.totalEarned, [
    1e18, 1e20, 1e22, 1e24, 1e26, 1e28, 1e30, 1e33, 1e36, 1e40, 1e45, 1e50, //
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
  // --------------------------------------------- 1.5: days 20 to 90
  ..._ladder('woven', 'Dream river', AchievementKind.woven, [
    1e9,
    1e12,
    1e15,
    1e18,
    1e21,
    1e24,
  ]),
  ..._ladder('chest_run', 'Never missed', AchievementKind.chestRun, [
    14,
    30,
    60,
    90,
  ]),
  ..._ladder('weekly', 'Whole week', AchievementKind.weeklyChests, [
    1,
    2,
    4,
    8,
    12,
  ]),
  ..._ladder('moon_ranks', 'Moonlit', AchievementKind.moonRanks, [
    1,
    5,
    10,
    20,
    35,
    50,
  ]),
  ..._ladder('perfect', 'Right on time', AchievementKind.perfectSpins, [
    10,
    100,
    500,
  ]),
  ..._ladder('lucky', 'Lucky thread', AchievementKind.luckySpins, [
    3,
    25,
    100,
    250,
  ]),
  ..._ladder('research_big', 'Bookworm', AchievementKind.researchDone, [
    5,
    9,
    13,
  ]),
  ..._ladder('moments', 'Quick hands', AchievementKind.momentsCaught, [
    25,
    100,
    250,
    500,
    1000,
  ]),
  ..._ladder('skills_used', 'Good timing', AchievementKind.skillsUsed, [
    50,
    250,
    750,
    1500,
  ]),
  ..._ladder('lanterns', 'Lamplighter', AchievementKind.lanternsLit, [
    25,
    100,
    300,
    800,
  ]),
  ..._ladder('station_levels', 'Town planner', AchievementKind.stationLevels, [
    250,
    1000,
    2500,
    5000,
  ]),
  ..._ladder('companions', 'Dear friends', AchievementKind.companionLevels, [
    5,
    15,
    25,
    35,
    45,
  ]),
  // 1.6: the islands, with steps up to half a year in.
  ..._ladder('islands', 'Far traveller', AchievementKind.islandsSeen, [
    1, 2, 3, //
  ]),
  ..._ladder('dives', 'Deep breath', AchievementKind.seaDives, [
    10, 50, 150, 300, 600, 1000, //
  ]),
  ..._ladder('records', 'Deeper still', AchievementKind.deepRecords, [
    1, 5, 10, 20, 30, 45, //
  ]),
  ..._ladder('sunken', 'Lost and found', AchievementKind.sunkenDreams, [
    5, 12, 18, //
  ]),
  ..._ladder('harvests', 'Star farmer', AchievementKind.starHarvests, [
    100, 1000, 5000, 15000, 40000, 80000, //
  ]),
  ..._ladder('star_kinds', 'Star keeper', AchievementKind.starKinds, [
    12, 24, 48, 72, 96, //
  ]),
  ..._ladder('sky', 'Sky painter', AchievementKind.constellations, [
    1, 6, 12, 18, 24, //
  ]),
  ..._ladder('star_looms', 'Threads of light', AchievementKind.starLooms, [
    5, 15, 30, 45, 60, //
  ]),
  ..._ladder('oases', 'Map maker', AchievementKind.oases, [
    8, 14, 20, 25, 30, //
  ]),
  ..._ladder('loads', 'Merchant of the sands', AchievementKind.caravanLoads, [
    50, 500, 2500, 10000, 25000, 50000, 90000, //
  ]),
  ..._ladder('contracts', 'A deal is a deal', AchievementKind.contracts, [
    10, 50, 150, 350, 600, 1000, //
  ]),
  ..._ladder('storms', 'After the storm', AchievementKind.stormFinds, [
    5, 50, 150, 350, 600, //
  ]),
  ..._ladder('wishes', 'Three wishes', AchievementKind.wishes, [
    1, 3, 6, 10, 15, //
  ]),
];
