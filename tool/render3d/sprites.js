// Sprite specs for Dreamloom. Each spec is rendered by scene.html with the
// fixed 3/4 camera. Units are KayKit units (one hex tile is 2 units across).
// All sprites share PPU output pixels per unit, so they stay in scale.
//
// Palette cells (KayKit medieval texture, row*8+col):
//   1 white plaster   2 stone   5 door/terracotta   6 timber/wood
//   14 window panes   17 foliage   24 team colour (roofs, flags)
// Halloween texture: 26 lantern glass.

const PPU = 240;
const M = 'kaykit_medieval/';
const H = 'kaykit_halloween/';
const A = 'kaykit_adventurers/';

// Town styles: cell recolours per town. Roof (24) is rendered light neutral
// and exported as a separate roof mask, so the game tints it per loom.
const STYLE = {
  village: {
    medieval: { glow: [14], roof: [24], remap: { 24: 0xece6f4, 1: 0xf3e8f4, 2: 0x9a90bf, 6: 0x6e4a63, 14: 0xffd28a, 5: 0x8a5048, 17: 0x2f7470 } },
    halloween: { glow: [26], remap: { 26: 0xffd28a } },
  },
  harbour: {
    medieval: { glow: [14], roof: [24], remap: { 24: 0xece9f0, 1: 0xfbf8f1, 2: 0xe9e3d8, 6: 0x3d5e8c, 14: 0xffd28a, 5: 0x4a6c9a, 17: 0x3d8f7c } },
    halloween: { glow: [26], remap: { 26: 0xffd28a } },
  },
  isles: {
    medieval: { glow: [14], roof: [24], remap: { 24: 0xeceef4, 1: 0xf7f0e2, 2: 0xb7c1dc, 6: 0x3f7f86, 14: 0xffd28a, 5: 0x7a5aa0, 17: 0x4fa38e, 16: 0x4f8a6a } },
    halloween: { glow: [26], remap: { 26: 0xffd28a } },
  },
};

// Same styles but with a fixed (untinted) roof colour, for cottages etc.
function fixedRoof(town, roof, extra = {}) {
  const s = JSON.parse(JSON.stringify(STYLE[town]));
  s.medieval.remap[24] = roof; s.medieval.roof = [];
  Object.assign(s.medieval.remap, extra);
  return s;
}

const WHEEL = { m: M + 'building_watermill_blue', pick: 'building_watermill_wheel_blue' };
const FAN = { m: M + 'building_windmill_blue', pick: 'building_windmill_top_fan_blue' };

// Workshop ("loom") tiers, built by composing pack parts. Every tier has a
// spinning loom wheel: a water-wheel on the hut, a windmill-fan on the hall.
function workshopTier(tier) {
  switch (tier) {
    case 1: return [
      { m: M + 'building_home_A_blue', r: 0 },
      { ...WHEEL, p: [0.46, 0.34, -0.05], r: 90, s: 0.55 },
      { m: M + 'barrel', p: [-0.42, 0, 0.42], s: 1 },
      { m: M + 'sack', p: [0.2, 0, 0.62], r: 30 },
      { m: H + 'lantern_standing', p: [-0.2, 0, 0.62], s: 0.22 },
    ];
    case 2: return [
      { m: M + 'building_home_B_blue', r: 0 },
      { ...WHEEL, p: [0.52, 0.42, 0.0], r: 90, s: 0.7 },
      { m: M + 'crate_A_big', p: [-0.55, 0, 0.45], r: 20 },
      { m: M + 'barrel', p: [-0.6, 0, 0.0] },
      { m: H + 'post_lantern', p: [0.55, 0, 0.7], r: -90, s: 0.24 },
      { proc: 'banner', p: [-0.35, 0.0, 0.7], h: 1.1 },
    ];
    case 3: return [
      { m: M + 'building_watermill_blue', r: 0, p: [0.15, 0, 0] },
      { m: M + 'building_home_A_blue', p: [-0.75, 0, -0.25], r: 90, s: 0.85 },
      { m: M + 'flag_blue', p: [-0.9, 0, 0.55] },
      { m: M + 'wheelbarrow', p: [0.7, 0, 0.75], r: -30 },
      { m: H + 'post_lantern', p: [-0.2, 0, 0.85], r: -90, s: 0.24 },
      { proc: 'banner', p: [0.85, 0, 0.35], h: 1.2 },
    ];
    case 4: return [
      { m: M + 'building_windmill_blue', p: [0.35, 0, -0.75], s: 1.15 },
      { m: M + 'building_watermill_blue', p: [0.85, 0, 0.45], r: 0, s: 0.9 },
      { m: M + 'building_home_B_blue', p: [-0.75, 0, 0.1], r: 90, s: 0.95 },
      { m: M + 'flag_blue', p: [-0.2, 0, 1.05] },
      { m: M + 'flag_blue', p: [-1.35, 0, -0.6] },
      { proc: 'banner', p: [1.45, 0, 1.1], h: 1.3 },
      { m: M + 'crate_A_big', p: [0.15, 0, 0.95], r: 15 },
      { m: M + 'barrel', p: [0.0, 0, 0.6] },
    ];
  }
}

const SPRITES = [];
function add(spec) { SPRITES.push({ ppu: PPU, canvas: [1024, 1024], target: [0, 0.9, 0], ...spec }); }

for (const town of ['village', 'harbour', 'isles']) {
  for (let t = 1; t <= 4; t++) {
    const parts = workshopTier(t);
    if (town === 'isles') parts.unshift({ proc: 'floatingRock', p: [0, -0.02, 0], r: 1.6 + t * 0.15, depth: 1.6 + t * 0.2, seed: 3 + t },
      { m: M + 'hex_grass', p: [0, -0.06, 0], s: [0.85 + t * 0.1, 0.06, 0.85 + t * 0.1] });
    if (town === 'isles' && t >= 3) parts.push({ proc: 'kite', p: [0.9, 2.6, -0.4], r: 20, rz: -20, color: 0xffa8d2 });
    add({ name: `${town}_workshop_t${t}`, dir: town, group: 'workshop', parts, palette: STYLE[town], roof: true,
      target: [0, t >= 3 ? 1.1 : 0.7, 0], canvas: town === 'isles' ? [1100, 1300] : [1024, 1024] });
  }
}

// Cottages (fixed roofs per town).
const COTTAGE_ROOF = { village: 0x6c5cb8, harbour: 0xc8604c, isles: 0x4f9e98 };
for (const town of ['village', 'harbour', 'isles']) {
  add({ name: `${town}_cottage_a`, dir: town, group: 'cottage', palette: fixedRoof(town, COTTAGE_ROOF[town]),
    parts: [{ m: M + 'building_home_A_blue' }, { m: M + 'barrel', p: [-0.45, 0, 0.35] }], target: [0, 0.6, 0] });
  add({ name: `${town}_cottage_b`, dir: town, group: 'cottage', palette: fixedRoof(town, COTTAGE_ROOF[town]),
    parts: [{ m: M + 'building_home_B_blue', r: 90 }], target: [0, 0.7, 0] });
}

// Shared props (village palette; they read fine in every town).
const V = STYLE.village;
const props = [
  ['tree_pine', [{ m: M + 'tree_single_B', s: 0.95 }], fixedRoof('village', 0x6c5cb8)],
  ['tree_pine_small', [{ m: M + 'tree_single_A', s: 0.85 }], fixedRoof('village', 0x6c5cb8)],
  ['tree_blossom', [{ m: M + 'tree_single_B', s: 0.9, r: 40 }], fixedRoof('village', 0x6c5cb8, { 17: 0x9c7ed0 })],
  ['tree_grove', [{ m: M + 'trees_B_medium' }], fixedRoof('village', 0x6c5cb8)],
  ['lamp_post', [{ m: H + 'post_lantern', r: -90, s: 0.26 }], V],
  ['lamp_standing', [{ m: H + 'lantern_standing', s: 0.3 }], V],
  ['well', [{ m: M + 'building_well_blue' }, { proc: 'orb', p: [0, 0.98, 0], r: 0.08, color: 0xbfe0ff }], fixedRoof('village', 0x6c5cb8, { 8: 0x9fd8ff })],
  ['fence_wood', [{ m: M + 'fence_wood_straight' }], V],
  ['fence_wood_gate', [{ m: M + 'fence_wood_straight_gate' }], V],
  ['path_stones_a', [{ m: H + 'path_A', s: 0.45 }], fixedRoof('village', 0x6c5cb8)],
  ['path_stones_b', [{ m: H + 'path_C', s: 0.45 }], fixedRoof('village', 0x6c5cb8)],
  ['crates', [{ m: M + 'crate_A_big' }, { m: M + 'crate_B_small', p: [0.3, 0, 0.2] }, { m: M + 'sack', p: [-0.25, 0, 0.25] }], V],
  ['rock', [{ m: M + 'rock_single_C', s: 1.4 }], V],
];
for (const [name, parts, palette] of props) add({ name, dir: 'props', group: 'prop', parts, palette, target: [0, 0.5, 0], canvas: [700, 800], ...(name === 'well' ? { glowColor: [150, 200, 255] } : {}) });

// Townsperson: rigged KayKit character, sampled walk + idle frames.
// The game should tint the cloak with the loom colour if wanted (not baked).
const WALK = 8;
for (let i = 0; i < WALK; i++) {
  add({ name: `helper_walk_${i}`, dir: 'helpers', group: 'helper', parts: [{ m: A + 'Mage.glb', clip: 'Walking_A', t: i / WALK, s: 0.22, hide: ['Staff', 'Spellbook', 'Wand', 'Book'] }],
    palette: V, target: [0, 0.3, 0], canvas: [320, 360], glow: false, autoLights: false, ao: false });
}
for (let i = 0; i < 2; i++) {
  add({ name: `helper_idle_${i}`, dir: 'helpers', group: 'helper', parts: [{ m: A + 'Mage.glb', clip: 'Idle', t: i * 0.5, s: 0.22, hide: ['Staff', 'Spellbook', 'Wand', 'Book'] }],
    palette: V, target: [0, 0.3, 0], canvas: [320, 360], glow: false, autoLights: false, ao: false });
}

// Harbour extras.
add({ name: 'harbour_boat', dir: 'harbour', group: 'prop', parts: [{ proc: 'boat', r: 35, color: 0xd2504f }], palette: V, target: [0, 0.6, 0], shadowCatcher: false, canvas: [700, 800] });
add({ name: 'harbour_boat_small', dir: 'harbour', group: 'prop', parts: [{ proc: 'boat', r: -20, sail: false, color: 0x3d6fb6, s: 0.8 }], palette: V, target: [0, 0.3, 0], shadowCatcher: false, canvas: [600, 600] });
add({ name: 'harbour_lighthouse', dir: 'harbour', group: 'prop', parts: [{ proc: 'lighthouse', s: 0.8 }, { m: M + 'rock_single_A', p: [0.8, 0, 0.5], s: 1.5 }, { m: M + 'rock_single_D', p: [-0.7, 0, 0.6], s: 1.3 }],
  palette: V, target: [0, 1.6, 0], canvas: [900, 1200] });
add({ name: 'harbour_dock', dir: 'harbour', group: 'prop', parts: [{ proc: 'dock', r: -45, len: 3.2 }, { m: M + 'barrel', p: [-0.3, 0.45, -0.3] }], palette: V, target: [0, 0.4, 0], shadowCatcher: false, canvas: [1000, 900] });

// Isles extras.
add({ name: 'isles_rock_base', dir: 'isles', group: 'prop', parts: [{ proc: 'floatingRock', r: 2.0, depth: 2.4, seed: 11 }, { m: M + 'hex_grass', p: [0, -0.06, 0], s: [1.15, 0.06, 1.15] }, { m: M + 'tree_single_A', p: [0.6, 0, -0.3] }],
  palette: fixedRoof('isles', 0x4f9e98), target: [0, -0.6, 0], canvas: [1100, 1200], shadowCatcher: false });
add({ name: 'isles_cloud', dir: 'isles', group: 'prop', parts: [{ m: M + 'cloud_big' }], palette: fixedRoof('isles', 0x4f9e98, { 1: 0xd9d2f2 }), target: [0, 0.5, 0], canvas: [900, 700], shadowCatcher: false, glow: false });
add({ name: 'isles_kite', dir: 'isles', group: 'prop', parts: [{ proc: 'kite', color: 0xffa8d2 }], palette: V, target: [0, 0, 0], canvas: [400, 600], shadowCatcher: false, glow: false });

// Loomworks district (factory): a hall, three dream machines, belts.
const LW = fixedRoof('village', 0x7d5aa6, { 2: 0x8a7fa8, 1: 0xe9dcef });
add({ name: 'loomworks_hall', dir: 'loomworks', group: 'district', palette: LW, target: [0, 1.0, 0], canvas: [1300, 1200],
  parts: [
    { m: M + 'building_lumbermill_blue', p: [-0.55, 0, -0.35], s: 1.25 },
    { m: M + 'building_blacksmith_blue', p: [0.75, 0, 0.2], r: 0, s: 1.15 },
    { proc: 'chimneyStack', p: [0.15, 0, -1.05], h: 1.5, s: 0.8 },
    { proc: 'chimneyStack', p: [1.15, 0, -0.75], h: 1.0, s: 0.7 },
    { m: M + 'crate_A_big', p: [-1.2, 0, 0.75] }, { m: M + 'crate_B_small', p: [-0.95, 0, 0.95] }, { m: M + 'barrel', p: [1.55, 0, 0.9] },
    { m: H + 'lantern_standing', p: [0.2, 0, 1.05], s: 0.28 },
  ] });
for (const [kind, color] of [['polisher', 0x8e7cc3], ['bottler', 0x6f8fc9], ['ribboner', 0xc97ca6]]) {
  add({ name: `machine_${kind}`, dir: 'loomworks', group: 'machine', palette: LW, target: [0, 0.7, 0], canvas: [700, 700],
    parts: [{ proc: 'machine', kind, color }] });
}
add({ name: 'conveyor_x', dir: 'loomworks', group: 'belt', palette: LW, target: [0, 0.3, 0], canvas: [800, 600], parts: [{ proc: 'conveyor', len: 2.0, jars: 2 }] });
add({ name: 'conveyor_z', dir: 'loomworks', group: 'belt', palette: LW, target: [0, 0.3, 0], canvas: [800, 600], parts: [{ proc: 'conveyor', len: 2.0, jars: 2, r: 90 }] });
add({ name: 'conveyor_x_empty', dir: 'loomworks', group: 'belt', palette: LW, target: [0, 0.3, 0], canvas: [800, 600], glow: false, parts: [{ proc: 'conveyor', len: 2.0, jars: 0 }] });
add({ name: 'mist_sign', dir: 'props', group: 'prop', palette: V, target: [0, 0.8, 0], canvas: [500, 600], parts: [{ proc: 'questionSign' }] });

// Phase 2 (1.3) sprite set: procedural showpieces, townsfolk, Luma,
// companions, district sets and map moments.
for (const s of require('./specs13.js').SPRITES) add({ palette: V, ...s });

module.exports = { SPRITES, PPU, STYLE, fixedRoof };
