import 'crew.dart';
import 'sprite_manifest.dart';

/// The places on the 1.3 map. Each loads its own sprites on demand.
enum WorldDistrict {
  lanternSquare,
  loomworks,
  boulevard,
  market,
  hill,
  edge,
  gate,
  harbour,
  isles,
}

/// The keeper and worker roles (docs/art3d/README.md, section 8).
enum KeeperRole {
  wellkeeper,
  postmaster,
  foreman,
  usher,
  stallkeeper,
  astronomer,
  warden,
}

/// Outfit levels that have their own sprites: a hat at 5, a tool at 10 and
/// a glowing trim at 25.
const keeperOutfitLevels = [1, 5, 10, 25];

/// The outfit sprite level for a keeper at [level].
int keeperOutfit(int level) =>
    keeperOutfitLevels.lastWhere((l) => level >= l, orElse: () => 1);

const villagerPalettes = ['blue', 'pink', 'mint', 'lavender'];

const companionIds = [
  'puddlemoth',
  'snorebat',
  'glimmerling',
  'boohum',
  'sheetling',
  'lanternshade',
  'halodrift',
  'starwing',
  'dawnfeather',
];

/// 1.2 sprites that the 1.3 set replaced. They stay in the manifest for
/// the renderer's old mock-ups but are never packed or drawn.
const supersededSprites = {
  'lamp_post',
  'well',
  'loomworks_hall',
  'machine_polisher',
  'machine_bottler',
  'machine_ribboner',
  'conveyor_x',
  'conveyor_z',
  'conveyor_x_empty',
};

List<String> _frames(String base, int n) => [
  for (var i = 0; i < n; i++) '${base}_$i',
];

/// The sprites of one animation, in order.
abstract final class SpriteAnims {
  /// 6-frame waddle, about 10 fps.
  static List<String> villagerWalk(String palette) =>
      _frames('villager_${palette}_walk', 6);
  static String villagerIdle(String palette) => 'villager_${palette}_idle';

  static List<String> keeperWalk(KeeperRole role, int level) =>
      _frames('${role.name}_l${keeperOutfit(level)}_walk', 6);
  static String keeperIdle(KeeperRole role, int level) =>
      '${role.name}_l${keeperOutfit(level)}_idle';

  /// Luma's 8-frame hover loop, about 10 fps.
  static final lumaHover = _frames('luma_idle', 8);

  /// A companion's 6-frame float, about 6 fps.
  static List<String> companionFloat(String id) => _frames('${id}_idle', 6);

  static List<String> mistling(String kind) => _frames('mistling_$kind', 4);
  static final nightmare = _frames('moment_nightmare', 4);
  static final jamSparkle = _frames('moment_jam_sparkle', 3);
}

/// Shown everywhere: Luma, townsfolk, the shared props and the mist.
final List<String> commonSprites = [
  ...Goods.all,
  ...SpriteAnims.lumaHover,
  'luma_talk',
  'luma_point',
  'luma_happy',
  for (final p in villagerPalettes) ...[
    ...SpriteAnims.villagerWalk(p),
    SpriteAnims.villagerIdle(p),
  ],
  'tree_pine',
  'tree_pine_small',
  'tree_blossom',
  'tree_grove',
  'rock',
  'crates',
  'path_stones_a',
  'path_stones_b',
  'fence_wood',
  'fence_wood_gate',
  'lamp_standing',
  'mist_sign',
  'fx_mist_tile',
  'fx_mist_puff',
  'lamp_post_friendly',
  'lamp_post_double',
  'lamp_post_banner_pink',
  'lamp_post_banner_blue',
  'bunting',
  'moment_falling_star',
  for (var i = 0; i < 4; i++) 'moment_lost_sleepwalker_$i',
];

List<String> _keeper(KeeperRole r, [int level = 1]) => [
  ...SpriteAnims.keeperWalk(r, level),
  SpriteAnims.keeperIdle(r, level),
];

/// The sprites each district needs, beyond [commonSprites]. Keepers are
/// listed at outfit level 1; ask the bank for higher levels as they come.
final Map<WorldDistrict, List<String>> districtSprites = {
  WorldDistrict.lanternSquare: [
    'ground_meadow',
    'moon_well',
    'moon_well_basic',
    for (var t = 1; t <= 4; t++) 'loom_workshop_$t',
    'dream_post',
    'luma_perch',
    'village_cottage_a',
    ..._keeper(KeeperRole.wellkeeper),
    ..._keeper(KeeperRole.postmaster),
    ...SpriteAnims.companionFloat('snorebat'),
  ],
  WorldDistrict.loomworks: [
    'ground_loomworks',
    for (var t = 1; t <= 3; t++) ...[
      'loomworks_hall_$t',
      'machine_polisher_$t',
      'machine_bottler_$t',
      'machine_ribboner_$t',
      'conveyor_x_$t',
    ],
    ...SpriteAnims.jamSparkle,
    ..._keeper(KeeperRole.foreman),
  ],
  WorldDistrict.boulevard: [
    'ground_boulevard',
    'parade_float_moon',
    'parade_float_sheep',
    'parade_float_star',
    ..._keeper(KeeperRole.usher),
  ],
  WorldDistrict.market: [
    'ground_market',
    for (var t = 1; t <= 3; t++) 'market_stall_$t',
    'market_awning',
    'request_board',
    'moment_merchant_cart',
    ..._keeper(KeeperRole.stallkeeper),
  ],
  WorldDistrict.hill: [
    'ground_hill',
    'observatory_closed',
    'observatory_open',
    'telescope',
    ..._keeper(KeeperRole.astronomer),
  ],
  WorldDistrict.edge: [
    'ground_edge',
    for (var t = 1; t <= 3; t++) ...['watchtower_$t', 'nightmare_lab_$t'],
    'companion_nook',
    'ward_wall',
    for (final k in ['wisp', 'puff', 'kitten']) ...SpriteAnims.mistling(k),
    ...SpriteAnims.nightmare,
    ..._keeper(KeeperRole.warden),
  ],
  WorldDistrict.gate: [for (var p = 0; p <= 3; p++) 'moon_gate_$p'],
  WorldDistrict.harbour: [
    for (var t = 1; t <= 4; t++) 'harbour_workshop_t$t',
    'harbour_cottage_a',
    'harbour_cottage_b',
    'harbour_boat',
    'harbour_boat_small',
    'harbour_lighthouse',
    'harbour_dock',
  ],
  WorldDistrict.isles: [
    for (var t = 1; t <= 4; t++) 'isles_workshop_t$t',
    'isles_cottage_a',
    'isles_cottage_b',
    'isles_rock_base',
    'isles_cloud',
    'isles_kite',
  ],
};

/// Every sprite name the UI code refers to, for the manifest test.
Set<String> get allReferencedSprites => {
  ...commonSprites,
  for (final l in districtSprites.values) ...l,
  for (final r in KeeperRole.values)
    for (final lv in keeperOutfitLevels) ..._keeper(r, lv),
  for (final c in companionIds) ...[
    ...SpriteAnims.companionFloat(c),
    '${c}_portrait',
  ],
  'luma_portrait',
  'luma_portrait_happy',
  for (final s in storyFrames) s,
  ...islandSprites,
  ...venueSprites,
  ...landmarkSprites,
  ...lateSprites,
};

/// The late town's buildings (1.9), from tool/blender/late.py: every look
/// lit, and resting too where something has to be taken.
List<String> get lateSprites => [
  for (final (id, rests) in const [
    ('lofts', false),
    ('couriers', true),
    ('dairy', true),
    ('train', true),
    ('pillows', false),
    ('apartments', false),
    ('orchard', true),
    ('balloons', true),
    ('studio', true),
    ('nightstage', true),
    ('comets', true),
    ('maze', true),
    ('moonmill', false),
    ('towers', false),
    ('airship', true),
    ('palace', false),
    ('aurora', false),
    ('archive', false),
    ('forge', true),
    ('bridge', false),
  ])
    for (var t = 1; t <= 3; t++) ...[
      '${id}_${t}_on',
      if (rests) '${id}_${t}_idle',
    ],
];

/// The landmarks (1.9), from tool/blender/landmarks.py.
List<String> get landmarkSprites => [
  for (final id in const [
    'hall_1',
    'hall_2',
    'hall_3',
    'spring',
    'tower',
    'spire',
    'carnival',
    'great',
  ])
    for (var t = 1; t <= 3; t++) 'landmark_${id}_$t',
];

/// The places people visit (1.8), and what is on.
const venueSprites = [
  'theater_1_closed',
  'theater_1_show0',
  'theater_1_show1',
  'theater_1_show2',
  'theater_2_closed',
  'theater_2_show0',
  'theater_2_show1',
  'theater_2_show2',
  'theater_3_closed',
  'theater_3_show0',
  'theater_3_show1',
  'theater_3_show2',
  'show_puppet',
  'show_nightmare',
  'show_opera',
  'fountain_1_idle',
  'fountain_1_on',
  'fountain_2_idle',
  'fountain_2_on',
  'fountain_3_idle',
  'fountain_3_on',
  'bakery_1_idle',
  'bakery_1_on',
  'bakery_2_idle',
  'bakery_2_on',
  'bakery_3_idle',
  'bakery_3_on',
  'bandstand_1_on',
  'bandstand_2_on',
  'bandstand_3_on',
  'clock_1_on',
  'clock_2_on',
  'clock_3_on',
  'street_plot',
  'street_clock',
  'drop_star_0',
  'drop_star_1',
  'gold_star_0',
  'gold_star_1',
  'street_bun',
  'street_wish',
  'street_lullaby',
  'street_frog',
  'menagerie_1_idle',
  'menagerie_1_on',
  'menagerie_2_idle',
  'menagerie_2_on',
  'menagerie_3_idle',
  'menagerie_3_on',
  'inn_1_idle',
  'inn_1_on',
  'inn_2_idle',
  'inn_2_on',
  'inn_3_idle',
  'inn_3_on',
  'pier_1_idle',
  'pier_1_on',
  'pier_2_idle',
  'pier_2_on',
  'pier_3_idle',
  'pier_3_on',
  'mender_1_idle',
  'mender_1_on',
  'mender_2_idle',
  'mender_2_on',
  'mender_3_idle',
  'mender_3_on',
  'teahouse_1_on',
  'teahouse_2_on',
  'teahouse_3_on',
  'museum_1_on',
  'museum_2_on',
  'museum_3_on',
  'fairground_1_closed',
  'fairground_1_show0',
  'fairground_1_show1',
  'fairground_1_show2',
  'fairground_2_closed',
  'fairground_2_show0',
  'fairground_2_show1',
  'fairground_2_show2',
  'fairground_3_closed',
  'fairground_3_show0',
  'fairground_3_show1',
  'fairground_3_show2',
  'street_tea',
  'street_giggle',
  'street_gift',
  'street_shard',
  'street_keepsake',
  'street_carousel',
  'street_wheel',
  'street_coaster',
  // 1.9: the new buildings, from tool/blender/town.py.
  'well2_sky_1_idle',
  'well2_sky_1_on',
  'well2_sky_2_idle',
  'well2_sky_2_on',
  'well2_sky_3_idle',
  'well2_sky_3_on',
  'well2_water_1_on',
  'well2_water_2_on',
  'well2_water_3_on',
  'well2_mist_1_idle',
  'well2_mist_1_on',
  'well2_mist_2_idle',
  'well2_mist_2_on',
  'well2_mist_3_idle',
  'well2_mist_3_on',
  'post2_cards_1_idle',
  'post2_cards_1_on',
  'post2_cards_2_idle',
  'post2_cards_2_on',
  'post2_cards_3_idle',
  'post2_cards_3_on',
  'post2_letters_1_idle',
  'post2_letters_1_on',
  'post2_letters_2_idle',
  'post2_letters_2_on',
  'post2_letters_3_idle',
  'post2_letters_3_on',
  'post2_voice_1_on',
  'post2_voice_2_on',
  'post2_voice_3_on',
  'dyes_dusk_1_idle',
  'dyes_dusk_1_on',
  'dyes_dusk_2_idle',
  'dyes_dusk_2_on',
  'dyes_dusk_3_idle',
  'dyes_dusk_3_on',
  'dyes_dawn_1_on',
  'dyes_dawn_2_on',
  'dyes_dawn_3_on',
  'hammocks_1_on',
  'hammocks_2_on',
  'hammocks_3_on',
  'houses_1_on',
  'houses_2_on',
  'houses_3_on',
  'grove_1_idle',
  'grove_1_on',
  'grove_2_idle',
  'grove_2_on',
  'grove_3_idle',
  'grove_3_on',
  'net_1_idle',
  'net_1_on',
  'net_2_idle',
  'net_2_on',
  'net_3_idle',
  'net_3_on',
  'planes_1_idle',
  'planes_1_on',
  'planes_2_idle',
  'planes_2_on',
  'planes_3_idle',
  'planes_3_on',
  'lodge_1_on',
  'lodge_2_on',
  'lodge_3_on',
  'mill_1_on',
  'mill_2_on',
  'mill_3_on',
];

/// The islands' set (1.6): the bay in the town, the journeys and the
/// world map.
const islandSprites = [
  'cove_wreck',
  'cove_pier',
  'opening_lantern',
  'dream_boat',
  'dream_boat_wreck',
  'drift_station',
  'nautilus_bell_1',
  'nautilus_bell_2',
  'nautilus_bell_3',
  'mossback',
  'mossback_nod',
  'bottle_note',
  'flying_fish',
  'map_town',
  'map_sleepsea',
  'map_stargarden',
  'map_dunes',
];

/// The four intro story frames, in order.
const storyFrames = [
  'story_1_dim_town',
  'story_2_luma_wakes',
  'story_3_looms_glow',
  'story_4_dawn',
];

/// The packs [names] fall into (skipping superseded or unknown sprites).
Set<String> packsFor(SpriteManifest m, Iterable<String> names) => {
  for (final n in names)
    if (m[n] != null && !supersededSprites.contains(n)) m[n]!.pack,
};
