// Sprite specs for Dreamloom 1.3: showpieces, townsfolk, Luma, companions,
// district sets and map moments. All procedural (see buildings.js and
// creatures.js) and rendered with the same camera and PPU as phase 1, so
// everything shares one scale. sprites.js appends these to SPRITES.

const PPU = 240;
const S = [];
const add = (s) => {
  // Widen canvases so long moon shadows (they fall up-right) are never clipped.
  const o = { ppu: PPU, grad: 1, ...s };
  if (o.canvas && !/portrait|ground/.test(o.group || '') && o.shadowCatcher !== false) o.canvas = [Math.round(o.canvas[0] * 1.6), Math.round(o.canvas[1] * 1.25)];
  S.push(o);
};
const B = (dir, group) => (name, part, target, canvas, extra = {}) => add({ name, dir, group, parts: Array.isArray(part) ? part : [part], target, canvas, ...extra });

// Townsfolk scale: a person is about 0.55 units tall next to a 1.4-unit cottage.
const PS = 0.72;
const CHAR = { target: [0, 0.3, 0], canvas: [260, 320], glow: true, autoLights: false, ao: false, halo: 0 };

// ---------------------------------------------------------- showpieces
const sp = B('showpieces', 'showpiece');
sp('moon_well', { proc: 'moonWell', level: 2 }, [0, 0.9, 0], [900, 1000], { glowColor: [160, 210, 255] });
sp('moon_well_basic', { proc: 'moonWell', level: 1 }, [0, 0.9, 0], [900, 1000], { glowColor: [160, 210, 255] });
for (let t = 1; t <= 4; t++) sp(`loom_workshop_${t}`, { proc: 'loomWorkshop', tier: t, s: 0.8 }, [0, 0.5 + t * 0.28, 0], [820, 600 + t * 180], { roof: true });
sp('dream_post', { proc: 'dreamPost', s: 0.85 }, [0, 1.1, 0], [860, 1080]);
// 1.4 upgrade looks (tiers.js): five per building at levels 1/10/25/50/100,
// each ~10% bigger around the same ground origin, so the game swaps them in
// place. The turning part is its own layer (`_crank`, `_wheel`): same anchor
// convention, plus `pivot` in the manifest, the hub pixel to rotate about.
const SPIN = { shadowCatcher: false, ao: false, autoLights: false, pivotName: 'pivot' };
for (let t = 1; t <= 5; t++) {
  const mw = [[0, 0.6 + t * 0.2, 0], [700 + t * 90, 700 + t * 150]];
  sp(`moon_well_t${t}`, { proc: 'moonWellT', tier: t }, ...mw, { glowColor: [160, 210, 255] });
  sp(`moon_well_t${t}_crank`, { proc: 'moonWellT', tier: t, layer: 'wheel' }, ...mw, { glowColor: [160, 210, 255], ...SPIN });
  const lw = [[0, 0.5 + t * 0.25, 0], [760 + t * 110, 640 + t * 170]];
  sp(`loom_workshop_t${t}`, { proc: 'loomWorkshopT', tier: t, s: 0.8 }, ...lw, { roof: true });
  sp(`loom_workshop_t${t}_wheel`, { proc: 'loomWorkshopT', tier: t, s: 0.8, layer: 'wheel' }, ...lw, SPIN);
  sp(`dream_post_t${t}`, { proc: 'dreamPostT', tier: t, s: 0.85 }, [0, 0.6 + t * 0.3, 0], [760 + t * 150, 700 + t * 200]);
}
// Small props for the levels between looks, and the tier-up scaffold.
for (const kind of ['flag', 'lamp', 'flowerbox', 'weathervane', 'bunting', 'bench']) sp(`prop_${kind}`, { proc: 'tierProp', kind }, [0, 0.45, 0], [420, 460], { group: 'prop' });
sp('prop_scaffold', { proc: 'tierProp', kind: 'scaffold' }, [0, 0.75, 0], [760, 760], { group: 'prop' });
for (let p = 0; p <= 3; p++) sp(`moon_gate_${p}`, { proc: 'moonGate', power: p }, [0, 1.1, 0], [1100, 1000], { glowColor: [160, 220, 255] });

// ------------------------------------------------------------ townsfolk
const PALS = ['blue', 'pink', 'mint', 'lavender'];
const WALK = 6;
for (const pal of PALS) {
  for (let i = 0; i < WALK; i++) add({ name: `villager_${pal}_walk_${i}`, dir: 'folk', group: 'villager', parts: [{ proc: 'person', palette: pal, t: i / WALK, s: PS }], ...CHAR });
  add({ name: `villager_${pal}_idle`, dir: 'folk', group: 'villager', parts: [{ proc: 'person', palette: pal, pose: 'idle', t: 0.25, s: PS }], ...CHAR });
}
const ROLES = ['wellkeeper', 'postmaster', 'foreman', 'usher', 'stallkeeper', 'astronomer', 'warden'];
const LV = [1, 5, 10, 25];
for (const role of ROLES) for (const lvl of LV) {
  for (let i = 0; i < WALK; i++) add({ name: `${role}_l${lvl}_walk_${i}`, dir: 'keepers', group: 'keeper', parts: [{ proc: 'person', role, lvl, t: i / WALK, s: PS }], ...CHAR, canvas: [300, 360] });
  add({ name: `${role}_l${lvl}_idle`, dir: 'keepers', group: 'keeper', parts: [{ proc: 'person', role, lvl, pose: 'idle', t: 0.25, s: PS }], ...CHAR, canvas: [300, 360] });
}
// Helper-card portraits: front view, larger, one per role at levels 1 and 25.
const PORTRAIT = { cam: { elev: 12, azim: 18 }, ppu: 520, autoLights: false, ao: false, shadowCatcher: false };
for (const role of ROLES) for (const lvl of [1, 25]) add({ name: `portrait_${role}_l${lvl}`, dir: 'portraits', group: 'portrait', parts: [{ proc: 'person', role, lvl, pose: 'idle', t: 0.25 }], target: [0, 0.42, 0], canvas: [460, 520], ...PORTRAIT, ppu: 560 });
for (const pal of PALS) add({ name: `portrait_villager_${pal}`, dir: 'portraits', group: 'portrait', parts: [{ proc: 'person', palette: pal, pose: 'idle', t: 0.25 }], target: [0, 0.42, 0], canvas: [460, 520], ...PORTRAIT, ppu: 560 });

// ----------------------------------------------------------------- Luma
const LUMA = { dir: 'luma', group: 'luma', target: [0, 0.6, 0], canvas: [340, 340], autoLights: false, ao: false, shadowCatcher: false, glowColor: [255, 200, 120], halo: 0 };
for (let i = 0; i < 8; i++) add({ name: `luma_idle_${i}`, parts: [{ proc: 'luma', t: i / 8, s: 0.8, r: 45 }], ...LUMA });
for (const pose of ['talk', 'point', 'happy']) add({ name: `luma_${pose}`, parts: [{ proc: 'luma', pose, t: 0.2, s: 0.8, r: 45 }], ...LUMA });
add({ name: 'luma_portrait', ...LUMA, parts: [{ proc: 'luma', pose: 'talk', t: 0.2, r: 15 }], cam: { elev: 10, azim: 15 }, ppu: 1100, target: [0, 0.62, 0], canvas: [1000, 1000] });
add({ name: 'luma_portrait_happy', ...LUMA, parts: [{ proc: 'luma', pose: 'happy', t: 0.2, r: 15 }], cam: { elev: 10, azim: 15 }, ppu: 1100, target: [0, 0.62, 0], canvas: [1000, 1000] });

// ------------------------------------------------------------ companions
const COMP = ['puddlemoth', 'snorebat', 'glimmerling', 'boohum', 'sheetling', 'lanternshade', 'halodrift', 'starwing', 'dawnfeather'];
const CF = 6;
for (const kind of COMP) {
  for (let i = 0; i < CF; i++) add({ name: `${kind}_idle_${i}`, dir: 'companions', group: 'companion', parts: [{ proc: 'companion', kind, t: i / CF, s: 0.8, r: 40 }], target: [0, 0.4, 0], canvas: [300, 320], autoLights: false, ao: false, shadowCatcher: kind === 'puddlemoth', halo: 0 });
  add({ name: `${kind}_portrait`, dir: 'companions', group: 'companion_portrait', parts: [{ proc: 'companion', kind, t: 0.25, r: 18 }], target: [0, 0.45, 0], canvas: [620, 620], cam: { elev: 12, azim: 18 }, ppu: 900, autoLights: false, ao: false, shadowCatcher: false, halo: 0 });
}

// --------------------------------------------------------- district sets
const lw = B('loomworks', 'district');
for (let t = 1; t <= 3; t++) lw(`loomworks_hall_${t}`, { proc: 'loomHall', tier: t }, [0, 1.0, 0], [1100 + t * 200, 1100 + t * 60]);
for (const kind of ['polisher', 'bottler', 'ribboner']) for (let t = 1; t <= 3; t++) lw(`machine_${kind}_${t}`, { proc: 'machineT', kind, tier: t }, [0, 0.7, 0], [640, 640], { group: 'machine' });
for (let t = 1; t <= 3; t++) lw(`conveyor_x_${t}`, { proc: 'conveyor', len: 2.0, jars: t, jar: [0xd8c4ff, 0xffc8e8, 0xfff0a8][t - 1] }, [0, 0.3, 0], [760, 560], { group: 'belt' });

const bv = B('boulevard', 'district');
bv('lamp_post_friendly', { proc: 'lampPost' }, [0, 0.8, 0], [360, 560]);
bv('lamp_post_double', { proc: 'lampPost', kind: 'double' }, [0, 0.8, 0], [420, 560]);
bv('lamp_post_banner_pink', { proc: 'lampPost', banner: 0xffa8d2 }, [0, 0.8, 0], [380, 560]);
bv('lamp_post_banner_blue', { proc: 'lampPost', banner: 0x8fc9ff }, [0, 0.8, 0], [380, 560]);
bv('bunting', { proc: 'bunting' }, [0, 0.75, 0], [700, 560]);
for (const kind of ['moon', 'sheep', 'star']) bv(`parade_float_${kind}`, { proc: 'paradeFloat', kind }, [0, 0.8, 0], [640, 640]);

const mk = B('market', 'district');
const STALLC = [0xffa8d2, 0x8fc9ff, 0xffd27a];
for (let t = 1; t <= 3; t++) mk(`market_stall_${t}`, { proc: 'stall', tier: t, color: STALLC[t - 1], goods: ['jars', 'fruit', 'cloth'][t - 1] }, [0, 0.7, 0], [600 + t * 60, 600]);
mk('market_awning', { proc: 'awning', color: 0xa8e6a1 }, [0, 0.6, 0], [480, 460]);
mk('request_board', { proc: 'requestBoard' }, [0, 0.8, 0], [480, 520]);

const hl = B('hill', 'district');
hl('observatory_closed', { proc: 'observatory' }, [0, 1.0, 0], [700, 760]);
hl('observatory_open', { proc: 'observatory', open: true }, [0, 1.2, 0], [760, 900], { glowColor: [170, 210, 255] });
hl('telescope', { proc: 'telescope' }, [0, 0.5, 0], [360, 400]);
hl('luma_perch', { proc: 'lumaPerch' }, [0, 0.9, 0], [460, 620]);

const ed = B('edge', 'district');
const WARDG = { glowColor: [150, 240, 220] };
for (let t = 1; t <= 3; t++) ed(`watchtower_${t}`, { proc: 'watchtower', tier: t }, [0, 1.0 + t * 0.2, 0], [640, 760 + t * 120], WARDG);
for (let t = 1; t <= 3; t++) ed(`nightmare_lab_${t}`, { proc: 'nightmareLab', tier: t }, [0, 0.9, 0], [800, 900], WARDG);
ed('companion_nook', { proc: 'companionNook' }, [0, 0.5, 0], [640, 520]);
ed('ward_wall', { proc: 'wardWall' }, [0, 0.4, 0], [700, 460], WARDG);
const MIST = { autoLights: false, ao: false, shadowCatcher: false, halo: 0 };
for (const kind of ['wisp', 'puff', 'kitten']) for (let i = 0; i < 4; i++) ed(`mistling_${kind}_${i}`, { proc: 'mistling', kind, t: i / 4, s: 1.3, r: 45 }, [0, 0.3, 0], [260, 260], { ...MIST, group: 'mistling' });

// ---------------------------------------------------- district grounds
// A meadow backdrop per district (rendered at a lower PPU; the game scales
// it up, it is soft ground). Patches and paths are facet colours.
const GROUND = {
  meadow: { color: 0x2e5a55, alt: 0x3f7466, patches: [{ p: [-1.2, 0.8], r: 0.9, color: 0x3f7a62 }, { p: [1.4, -1.0], r: 0.8, color: 0x3f6a7a }], paths: [[[-3, 0.4], [3, -0.4], 0.28, 0x6a5f80]], flowers: [[-1.2, 0.8], [1.4, -1.0], [0.3, 1.8], [-0.8, -1.9]] },
  loomworks: { color: 0x3a4f5a, alt: 0x48606a, patches: [{ p: [0, 0], r: 2.0, color: 0x4f4a6e, k: 1 }], paths: [[[-3, 1.2], [3, 1.2], 0.18, 0x5f5880], [[-3, -1.2], [3, -1.2], 0.18, 0x5f5880]], flowers: [[2.3, 1.6], [-2.2, -1.8]] },
  boulevard: { color: 0x2e5a55, alt: 0x3f7466, patches: [{ p: [-1.6, -1.6], r: 0.8, color: 0x3f7a62 }], paths: [[[-3.2, 3.2], [3.2, -3.2], 0.55, 0x5f5884], [[-3.2, 3.2], [3.2, -3.2], 0.35, 0x6d6692]], flowers: [[-1.6, -1.6], [1.6, 1.6], [-0.4, 2.4], [2.4, -0.4]] },
  market: { color: 0x2e5a55, alt: 0x3f7466, patches: [{ p: [0, 0], r: 1.9, color: 0x5f5884, k: 1 }, { p: [0, 0], r: 1.1, color: 0x6d6692, k: 0.6 }], paths: [[[0, 0], [3, 0], 0.3, 0x5f5884], [[0, 0], [0, 3], 0.3, 0x5f5884]], flowers: [[-2.3, 1.5], [1.9, -2.0], [2.4, 1.8]] },
  hill: { color: 0x34655c, alt: 0x4a7f6a, patches: [{ p: [0.6, -0.6], r: 1.6, color: 0x467a64 }, { p: [-1.6, 1.2], r: 0.7, color: 0x3f5a76 }], paths: [[[-3, 2], [-0.5, 0.3], 0.2, 0x6a5f80], [[-0.5, 0.3], [0.6, -0.6], 0.2, 0x6a5f80]], flowers: [[1.6, 1.2], [-1.6, 1.2], [1.2, -2.2]] },
  edge: { color: 0x243f4a, alt: 0x2f4a5a, dark: 0x1c2c3a, patches: [{ p: [1.0, 1.0], r: 1.4, color: 0x3a3560 }, { p: [-1.5, -0.8], r: 1.0, color: 0x2f5a5a }], paths: [[[-3, -2], [2.5, 1.5], 0.22, 0x3f3a62]], flowers: [[-1.5, -0.8], [1.8, -1.6]], flowerColors: [0x9ff0e0, 0xbfe4ff, 0xd8c4ff] },
};
for (const [k, g] of Object.entries(GROUND)) {
  const parts = [{ proc: 'groundDisc', R: 3.2, seg: 52, color: g.color, alt: g.alt, dark: g.dark, patches: g.patches, paths: g.paths, seed: 7 }]
    .concat(g.flowers.map((f, i) => ({ proc: 'flowerPatch', p: [f[0], 0.02, f[1]], R: 0.55, n: 24, seed: 11 + i, colors: g.flowerColors })));
  add({ name: `ground_${k}`, dir: 'ground', group: 'ground', parts, target: [0, 0, 0], canvas: [1100, 760], ppu: 160, grad: 0, autoLights: false, ao: false, shadowCatcher: false, glow: false, ss: 1.5 });
}

// ----------------------------------------------------------- map moments
const mm = B('moments', 'moment');
mm('moment_falling_star', { proc: 'fallingStar' }, [0, 0.75, 0], [380, 360], { glowColor: [255, 230, 160], shadowCatcher: false });
for (let i = 0; i < 4; i++) mm(`moment_lost_sleepwalker_${i}`, { proc: 'person', palette: PALS[i], pose: 'lost', s: PS, r: 30 }, [0, 0.35, 0], [280, 360], CHAR);
for (let i = 0; i < 3; i++) mm(`moment_jam_sparkle_${i}`, { proc: 'jamSparkle', t: i / 3 }, [0, 0.6, 0], [300, 300], { shadowCatcher: false });
mm('moment_merchant_cart', { proc: 'merchantCart' }, [0, 0.5, 0], [560, 460]);
for (let i = 0; i < 4; i++) mm(`moment_nightmare_${i}`, { proc: 'mistling', kind: 'nightmare', t: i / 4, s: 1.2, r: 45 }, [0, 0.35, 0], [300, 300], { ...MIST, glowColor: [255, 210, 120] });

module.exports = { SPRITES: S, COMP, ROLES, PALS };
