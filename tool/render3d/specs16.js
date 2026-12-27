// 1.6 sprite set: the islands (islands.js). Kept in its own list so
// `render.js sprites` can render it alone: node render.js sprites @16
const s = (name, proc, o = {}, spec = {}) => ({ name, dir: 'islands', group: 'islands', parts: [{ proc, ...o }], target: [0, 0.8, 0], canvas: [900, 1000], shadowCatcher: false, ...spec });
const small = { canvas: [600, 600], target: [0, 0.4, 0], ppu: 200 };
const small16 = { canvas: [600, 600], target: [0, 0.8, 0], ppu: 200 };
const SPRITES = [
  s('cove_wreck', 'cove', {}, { ppu: 200, canvas: [1000, 900] }), s('cove_pier', 'cove', { pier: true }, { ppu: 200, target: [0, 1.0, 0], canvas: [1000, 1100] }),
  s('dream_boat', 'dreamBoat', { r: 20 }, { target: [0, 1.2, 0], canvas: [900, 1200] }),
  s('dream_boat_wreck', 'dreamBoat', { r: 20, wreck: true }),
  s('drift_station', 'driftStation', {}, { target: [0, 1.5, 0], canvas: [1200, 1500] }),
  s('nautilus_bell_1', 'nautilusBell', { level: 1 }), s('nautilus_bell_2', 'nautilusBell', { level: 2 }), s('nautilus_bell_3', 'nautilusBell', { level: 3 }),
  s('mossback', 'mossback', { r: 45 }), s('mossback_nod', 'mossback', { r: 45, nod: true }),
  s('bottle_note', 'bottleNote', { r: 30 }, { canvas: [600, 600], target: [0, 0.3, 0] }),
  s('flying_fish', 'flyingFish', { r: 30 }, { canvas: [600, 600], target: [0, 0.3, 0] }),
  s('map_town', 'islandTown', {}, { ppu: 100 }), s('map_sleepsea', 'islandSleepsea', {}, { ppu: 100 }),
  s('map_stargarden', 'islandStargarden', {}, { ppu: 100 }), s('map_dunes', 'islandDunes', {}, { ppu: 100 }),
  // The Sleepsea (sea.js).
  ...[0, 1, 2, 3, 4, 5].map((g) => s(`pearl_${g}`, 'pearl', { g }, small)),
  s('reef_empty', 'coral', { stage: 0 }, { ppu: 150 }),
  ...[0, 1, 2, 3, 4, 5].flatMap((g) => [1, 2, 3].map((k) => s(`coral_${g}_${k}`, 'coral', { g, stage: k }, { ppu: 150 }))),
  s('sea_kelp', 'kelp', {}, { ppu: 150, target: [0, 1, 0] }), s('sea_whale', 'whale', { r: 20 }, { ppu: 170, canvas: [1100, 900] }),
  s('sea_inkmare', 'inkmare'), s('sea_jelly', 'jelly'), s('sea_school', 'lanternFish', { r: 30 }), s('sea_chest', 'chest'), s('sea_chest_open', 'chest', { open: true }),
  ...[0, 1, 2].map((k) => s(`sea_shell_${k}`, 'shell', { k }, small)), s('sea_bubble', 'bubble', {}, small), s('sea_current', 'current'),
  s('bubblefin', 'bubblefin'), s('lampjelly', 'jelly', { color: 0xffd98a, lamp: true }), s('tidewing', 'tidewing'),
  ...[0, 1, 2, 3].map((k) => s(`diver_${k}`, 'diver', { k }, { ppu: 170 })),
  s('sea_bedroom', 'bedroom', {}, { ppu: 150, canvas: [900, 800] }), s('sea_vent', 'vent', {}, { ppu: 150 }), s('sea_sleeper', 'sleeper', {}, { ppu: 200, canvas: [1200, 1000] }),
  s('sea_page', 'page', {}, small), s('sea_dream', 'dreamOrb', {}, small), s('sea_glow', 'mote', {}, small),
  // The Stargarden (garden.js).
  ...Array.from({ length: 96 }, (_, k) => s(`star_${k}`, 'gstar', { k }, { canvas: [480, 480], target: [0, 0.5, 0], ppu: 170 })),
  ...[0, 1, 2, 3].map((k) => s(`bed_${k}`, 'bed', { stage: k }, { ppu: 170 })),
  ...[0, 1, 2, 3].map((k) => s(`greenhouse_${k}`, 'greenhouse', { level: k }, { ppu: 170 })),
  s('pollinator', 'pollinator', {}, { ppu: 180 }), s('ondo', 'ondo', { r: 20 }, { ppu: 170, target: [0, 1, 0], canvas: [1100, 1100] }), s('star_barn', 'barn', {}, { ppu: 170 }), s('rain_cloud', 'rainCloud', {}, { ppu: 170 }),
  s('star_moth', 'moth', {}, small), s('mothling', 'moth', {}), s('puffin_cloud', 'puffkin'), s('twinkit', 'twinkit'),
  ...[0, 1, 2, 3].map((k) => s(`gardener_${k}`, 'gardener', { k }, { ppu: 170 })),
  s('star_seed', 'starSeed', {}, small), s('star_fruit', 'starFruit', {}, small), s('falling_star', 'falling', { r: 10 }, small),
  // The Hourglass Dunes (dunes.js).
  ...[0, 1, 2, 3, 4, 5].map((k) => s(`oasis_${k}`, 'oasis', { k }, { ppu: 170 })),
  ...[0, 1, 2, 3, 4, 5].map((k) => s(`good_${k}`, 'duneGood', { k }, small)),
  ...[0, 1, 2, 3, 4].map((k) => s(`great_glass_${k}`, 'greatGlass', { lvl: k }, { ppu: 180, target: [0, 1.1, 0], canvas: [900, 1200] })),
  s('dune_market', 'duneMarket', {}, { ppu: 170, canvas: [1000, 900] }), s('dune_caravan', 'caravan', {}, { ppu: 170 }),
  ...[0, 1, 2, 3, 4, 5].map((k) => s(`duner_${k}`, 'duner', { k }, { ppu: 170 })),
  s('grain', 'grain', {}, { ppu: 200 }), s('sandman_asleep', 'sandman', {}, { ppu: 170, canvas: [1100, 900] }), s('sandman_awake', 'sandman', { awake: true }, { ppu: 170, target: [0, 1.2, 0], canvas: [1100, 1200] }),
  s('sand_train', 'sandTrain', {}, { ppu: 170, canvas: [1200, 1100] }),
  s('humpkin', 'humpkin'), s('fennip', 'fennip'), s('tumblet', 'tumblet'),
  s('sandstorm', 'sandstorm', {}, { ppu: 150, canvas: [900, 900] }), s('dune_find', 'duneFind', {}, small), s('dream_crate', 'dreamCrate', {}, small),
  s('opening_lantern', 'openingLantern', {}, { ppu: 200, target: [0, 1.4, 0], canvas: [900, 1100] }),
  // The menus (menu.js).
  ...['upgrade', 'dawn', 'shop', 'chest', 'missions', 'trophy', 'rare', 'cards', 'tree', 'friends', 'settings', 'games', 'boost', 'warp', 'film', 'noads', 'gift', 'loom', 'rank', 'news', 'pass', 'next', 'letter', 'book', 'face', 'cap', 'brim', 'build'].map((k) => s(`menu_${k}`, 'menu', { k }, small16)),
  ...[0, 1, 2, 3, 4, 5].map((n) => s(`menu_gems_${n}`, 'menu', { k: 'gems', n }, small16)),
];
module.exports = { SPRITES };
