// Mock-up layouts. Each layout = a backdrop (ground rendered in 3D at the
// screen's own pixels-per-unit, with warm light pools baked in) plus a list
// of sprites placed at world positions, y-sorted and composited in 2D by
// mock.html, exactly as the game would draw them.
const { STYLE, fixedRoof } = require('./sprites.js');

const M = 'kaykit_medieval/';
const SQ3 = Math.sqrt(3);
const hex = (q, r) => [2 * q + r, 0, SQ3 * r];
const dist = (a, b) => Math.hypot(a[0] - b[0], a[2] - b[2]);

const LOOM = { flying: '#8fc9ff', sweet: '#ffa8d2', ocean: '#7fe3d4', friends: '#ffc59e', adventure: '#a8e6a1', music: '#d3b5ff', space: '#a99bff', time: '#ffd27a' };

// Ground palettes: grass (16) recoloured to a moonlit blue-green, paving
// (also hex_grass, recoloured) to lavender cobble, water (9) to night sea.
function groundPalette(town) {
  const grass = { village: 0x2e5a55, harbour: 0x33604f, isles: 0x3a6a58, loomworks: 0x2e5551 }[town];
  return {
    grass: { medieval: { remap: { 16: grass, 9: 0x1d3a72, 18: 0x5a5480 } } },
    pave: { medieval: { remap: { 16: town === 'harbour' ? 0x8c8a9e : 0x6a6192 } } },
  };
}

// Build hex ground parts within radius R of centre c. `kind(q,r,p)` returns
// 'grass' | 'pave' | null. Sides of the island are hidden below
// the screen; the back rim gets a tree line.
function hexGround(R, kind, ts = 0.5) {
  const parts = [];
  const N = Math.ceil(R / (1.7 * ts)) + 2;
  let sd = 5; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
  for (let r = -N; r <= N; r++) for (let q = -N - 2 * N; q <= N + 2 * N; q++) {
    const p0 = hex(q, r); const p = [p0[0] * ts, 0, p0[2] * ts]; if (Math.hypot(p[0], p[2]) > R) continue;
    const k = kind(q, r, p); if (!k) continue;
    const j = rnd();
    // tiny height jitter keeps the hex grid from looking like floor tiles
    const y = k === 'grass' ? (j - 0.5) * 0.05 * ts : 0;
    parts.push({ m: M + 'hex_grass', p: [p[0], y, p[2]], s: ts, pal: k, j });
  }
  return parts;
}

// Is p within w of the segment a-b (used for paved paths)?
function nearSeg(p, a, b, w) {
  const dx = b[0] - a[0], dz = b[2] - a[2]; const L2 = dx * dx + dz * dz;
  const t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[2] - a[2]) * dz) / L2));
  return Math.hypot(p[0] - a[0] - t * dx, p[2] - a[2] - t * dz) < w;
}
const meadow = (R, color, extra = {}) => ({ proc: 'groundDisc', R, color, alt: 0x3d6e5e, dark: 0x203f45, ...extra });

function treeLine(R, count, seed = 1, minY = -Infinity) {
  // Trees along the back half of the rim (camera looks from +x+z).
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const out = [];
  for (let i = 0; i < count; i++) {
    const a = Math.PI * 1.0 + (i / count) * Math.PI * 0.75 + rnd() * 0.12 - Math.PI * 0.125; // back arc around (-1,-1)
    const rr = R - 0.8 - rnd() * 1.6;
    const p = [Math.cos(a) * rr, 0, Math.sin(a) * rr];
    if (p[0] + p[2] > minY) continue;
    out.push({ m: M + (rnd() < 0.6 ? 'tree_single_B' : 'trees_B_medium'), p, r: rnd() * 360, s: 0.8 + rnd() * 0.5 });
  }
  return out;
}

// ---------------------------------------------------------------- village
function village() {
  const R = 8.5;
  const plaza = [0, 0, 0];
  const items = [
    { s: 'moon_well', p: plaza, scale: 1.0 },
    { s: 'loom_workshop_4', p: hex(-1, -1), tint: LOOM.flying, label: 'Flying dreams' },
    { s: 'loom_workshop_3', p: hex(2, -2), tint: LOOM.sweet },
    { s: 'loom_workshop_2', p: hex(-2, 1), tint: LOOM.ocean },
    { s: 'loom_workshop_1', p: hex(2, 0), tint: LOOM.friends },
    { s: 'loom_workshop_2', p: hex(-1, 2), tint: LOOM.music },
    { s: 'village_cottage_a', p: [3.2, 0, 2.6] },
    { s: 'dream_post', p: hex(0, -2.6), scale: 0.9 },
    { s: 'tree_pine', p: [-4.6, 0, -0.2] }, { s: 'tree_blossom', p: [1.0, 0, -3.0] }, { s: 'tree_pine_small', p: [4.3, 0, -1.6] },
    { s: 'tree_blossom', p: [-3.2, 0, 4.5] }, { s: 'tree_pine', p: [5.2, 0, 2.6] }, { s: 'tree_pine_small', p: [-5.6, 0, 2.2] },
    { s: 'lamp_post_friendly', p: [1.3, 0, 1.0] }, { s: 'lamp_post_double', p: [-1.4, 0, -1.2] }, { s: 'lamp_post_banner_pink', p: [1.6, 0, -1.4] }, { s: 'lamp_post_friendly', p: [-1.6, 0, 1.3] },
    { s: 'tree_grove', p: [-5.4, 0, -3.6] }, { s: 'tree_pine', p: [-2.4, 0, -5.4] }, { s: 'tree_blossom', p: [3.8, 0, -4.6] },
    { s: 'crates', p: [-2.6, 0, -0.1] }, { s: 'luma_perch', p: [2.6, 0, 1.2] },
    { s: 'villager_blue_walk_1', p: [0.9, 0, 0.6] }, { s: 'villager_pink_walk_4', p: [-0.6, 0, 1.1] }, { s: 'wellkeeper_l10_idle', p: [0.55, 0, -0.95] },
    { s: 'postmaster_l5_walk_2', p: [-0.3, 0, -2.0] }, { s: 'villager_mint_walk_3', p: [-2.1, 0, 2.6] }, { s: 'usher_l25_walk_0', p: [2.9, 0, -0.9] }, { s: 'villager_lavender_idle', p: [1.9, 0, 1.9] },
    { s: 'luma_idle_2', p: [1.2, 1.4, 1.9] }, { s: 'snorebat_idle_1', p: [-0.9, 1.0, 0.9] },
  ];
  const pg = groundPalette('village');
  const shops = items.filter(i => /workshop|cottage/.test(i.s)).map(i => i.p);
  const ground = [meadow(R + 0.6, 0x2e5a55)].concat(hexGround(R, (q, r, p) => (dist(p, plaza) < 2.2 || shops.some(sp => nearSeg(p, plaza, sp, 0.45)) ? 'pave' : null)));
  const lights = [[1.3, 1.1, 1.0], [-1.4, 1.1, -1.2], [1.6, 1.1, -1.4], [-1.6, 1.1, 1.3]].map(p => ({ p, color: 0xffb060, i: 5, d: 3.2 }))
    .concat([{ p: [0, 0.6, 0], color: 0x9fd0ff, i: 4, d: 3 }]);
  return { ppu: 150, view: [1080, 1560], top: 0, centre: [-1.6, 0, -1.6], R, ground, pg, decor: treeLine(R, 26, 3), lights, items, sky: 0.22, town: 'village' };
}

// ---------------------------------------------------------------- harbour
function harbour() {
  const R = 8.5;
  const isWater = p => p[0] - p[2] > 2.6 || p[0] + p[2] > 7.5;
  const items = [
    { s: 'harbour_workshop_t4', p: hex(-1, -1), tint: '#8fc9ff' },
    { s: 'harbour_workshop_t3', p: hex(-2, 1), tint: '#7fe3d4' },
    { s: 'harbour_workshop_t2', p: [-2.2, 0, -3.9], tint: '#ffa8d2' },
    { s: 'harbour_workshop_t1', p: hex(0, 1), tint: '#ffc59e' },
    { s: 'harbour_cottage_a', p: hex(-1, 2.2) }, { s: 'harbour_cottage_b', p: hex(-3, 0.2) },
    { s: 'harbour_lighthouse', p: [-0.4, 0, -4.4], scale: 0.75, beam: 3.1 * 0.8 * 0.75 },
    { s: 'harbour_dock', p: [3.7, 0, 0.1] },
    { s: 'harbour_boat', p: [2.6, 0, -2.2], water: true, scale: 1.3 }, { s: 'harbour_boat', p: [4.6, 0, 0.8], water: true, scale: 1.1 }, { s: 'harbour_boat_small', p: [5.2, 0, -1.6], water: true, scale: 1.3 },
    { s: 'lamp_post', p: [1.4, 0, -0.2] }, { s: 'lamp_post', p: [-0.4, 0, 3.4] },
    { s: 'tree_pine', p: [-4.8, 0, -1.4] }, { s: 'tree_pine_small', p: [-3.0, 0, 3.8] },
    { s: 'crates', p: [1.9, 0, 1.4] },
    { s: 'villager_blue_walk_2', p: [0.6, 0, 2.3] }, { s: 'postmaster_l1_walk_4', p: [-1.6, 0, 0.6] }, { s: 'villager_mint_idle', p: [2.2, 0, 0.3] },
  ];
  const pg = groundPalette('harbour');
  const shops = items.filter(i => /workshop|cottage/.test(i.s)).map(i => i.p);
  const ground = [{ proc: 'waterPlane', p: [0, -0.14, 0], R: R + 8 }, meadow(R + 0.6, 0x33604f, { cutLines: [[1, -1, 2.6], [1, 1, 7.5]] })]
    .concat(hexGround(R + 1, (q, r, p) => (isWater(p) ? null : (Math.hypot(p[0], p[2]) < 2.2 || p[0] - p[2] > 1.9 || p[0] + p[2] > 6.8 || shops.some(sp => nearSeg(p, [0, 0, 0], sp, 0.45)) ? 'pave' : null))));
  const lights = [[1.4, 1.1, -0.2], [-0.4, 1.1, 3.4], [3.6, 1.0, 1.9]].map(p => ({ p, color: 0xffb060, i: 5, d: 3.2 }));
  return { ppu: 150, view: [1080, 1560], top: 0, centre: [-1.0, 0, -1.8], R, ground, pg, decor: treeLine(R, 18, 5), lights, items, town: 'harbour' };
}

// -------------------------------------------------------------- loomworks
function loomworks() {
  const R = 8.5;
  const yard = [0, 0, 0];
  const items = [
    { s: 'loomworks_hall', p: [-2.3, 0, -1.5], scale: 1.0 },
    // Line 1 runs along +X through the polisher; line 2 along +Z through the bottler; ribboner joins them.
    { s: 'conveyor_x', p: [-2.1, 0, 1.0] }, { s: 'machine_polisher', p: [-0.4, 0, 1.0] }, { s: 'conveyor_x', p: [1.3, 0, 1.0] },
    { s: 'conveyor_z', p: [0.5, 0, -1.9] }, { s: 'machine_bottler', p: [0.5, 0, -0.3], },
    { s: 'machine_ribboner', p: [2.9, 0, 1.0] }, { s: 'conveyor_z', p: [2.9, 0, 2.7] },
    { s: 'crates', p: [-3.5, 0, 1.9] }, { s: 'lamp_post', p: [-1.3, 0, 2.3] }, { s: 'lamp_post', p: [1.7, 0, -1.4] },
    { s: 'foreman_l1_idle', p: [-0.4, 0, 1.9] }, { s: 'foreman_l5_walk_2', p: [-1.1, 0, 0.0] }, { s: 'villager_pink_walk_5', p: [1.9, 0, 1.9] },
    { s: 'tree_pine', p: [-5.1, 0, 1.3] }, { s: 'tree_pine_small', p: [-4.5, 0, 3.7] },
    // Locked neighbour (Sleepwalk Boulevard) under mist, lower right.
    { s: 'village_workshop_t3', p: [6.5, 0, 2.5], silhouette: true }, { s: 'village_cottage_b', p: [7.4, 0, 4.0], silhouette: true },
    { s: 'lamp_post', p: [5.5, 0, 3.5], silhouette: true }, { s: 'tree_pine', p: [6.8, 0, 1.4], silhouette: true }, { s: 'mist_sign', p: [5.0, 0, 3.6], scale: 1.2, overMist: true },
    { s: 'tree_grove', p: [-2.0, 0, -6.4] }, { s: 'tree_pine', p: [-0.6, 0, -5.4] }, { s: 'tree_blossom', p: [-3.2, 0, -5.6] },
  ];
  const pg = groundPalette('loomworks');
  const ground = [meadow(R + 0.6, 0x2e5551)].concat(hexGround(R, (q, r, p) => (Math.abs(p[0] - 0.1) < 3.4 && Math.abs(p[2] - 0.5) < 3.0 ? 'pave' : null)));
  const lights = [[-1.3, 1.1, 2.3], [1.7, 1.1, -1.4]].map(p => ({ p, color: 0xffb060, i: 5, d: 3.2 }))
    .concat([{ p: [-0.4, 1.0, 1.7], color: 0xffa050, i: 3, d: 2.4 }, { p: [1.2, 1.0, -0.3], color: 0xb090ff, i: 3, d: 2.4 }, { p: [2.9, 1.0, 1.7], color: 0xff90c0, i: 3, d: 2.4 }]);
  const mist = [{ p: [6.6, 0, 3.0], rx: 400, ry: 280 }];
  const labels = [{ p: [6.9, 0, 3.4], t: 'Sleepwalk Boulevard', sub: 'Soft footsteps in the mist…' }];
  return { ppu: 150, view: [1080, 1560], top: 0, centre: [-0.4, 0, -1.9], R, ground, pg, decor: treeLine(R, 22, 9), lights, items, mist, labels, town: 'loomworks',
    sheet: 'loomworks' };
}

// -------------------------------------------------------------------- map
function map() {
  // Whole world, zoomed out (~4x3 phone screens at half resolution).
  const R = 15;
  const V = village();
  const offset = (p, o) => [p[0] + o[0], 0, p[2] + o[2]];
  const items = V.items.filter(i => !/^(villager|wellkeeper|postmaster|usher|luma|glimmerling)/.test(i.s)).map(i => ({ ...i }));
  // Districts (centres) in world units. Camera: +x+z is toward the viewer.
  const D = {
    loomworks: [7, 0, -4], boulevard: [-4, 0, -8], market: [-8, 0, 3], hill: [2.5, 0, -10.5], edge: [9, 0, 3.5], gate: [3, 0, 8.5],
  };
  const sil = (s, c, d, extra = {}) => ({ s, p: offset(d, c), silhouette: true, ...extra });
  items.push(
    sil('loomworks_hall', D.loomworks, [-1, 0, -1]), sil('machine_polisher', D.loomworks, [1.5, 0, 1]), sil('conveyor_x', D.loomworks, [-0.5, 0, 1.8]),
    sil('village_workshop_t3', D.boulevard, [0, 0, 0]), sil('village_cottage_b', D.boulevard, [2.5, 0, 1]), sil('lamp_post', D.boulevard, [-1.5, 0, 2]),
    sil('village_workshop_t2', D.market, [0, 0, -1]), sil('crates', D.market, [1.5, 0, 1]), sil('crates', D.market, [-1.5, 0, 1.5]),
    sil('harbour_lighthouse', D.hill, [0, 0, 0], { scale: 0.9 }),
    sil('village_workshop_t4', D.edge, [0, 0, 0]), sil('tree_pine', D.edge, [2, 0, 2]),
    sil('village_workshop_t1', D.gate, [0, 0, 0]),
  );
  const labels = [
    { p: D.loomworks, t: 'Loomworks', sub: 'You hear machines humming…' },
    { p: D.boulevard, t: 'Sleepwalk Boulevard', sub: 'Soft footsteps in the mist…' },
    { p: D.market, t: 'Market Square', sub: 'Someone is haggling…' },
    { p: D.hill, t: 'Stargazing Hill', sub: 'A telescope glints…' },
    { p: D.edge, t: 'Nightmare Edge', sub: 'Something stirs…' },
    { p: D.gate, t: 'Moon Gate', sub: 'Runes, faintly glowing…' },
  ];
  for (const l of labels) items.push({ s: 'mist_sign', p: offset(l.p, [1.0, 0, 1.6]), overMist: true, scale: 1.2 });
  const mist = labels.map(l => ({ p: l.p, rx: 300, ry: 200 }));
  const pg = groundPalette('village');
  const ground = [meadow(R + 0.6, 0x2e5a55, { seg: 110 })].concat(hexGround(R, (q, r, p) => {
    if (dist(p, [0, 0, 0]) < 2.3) return 'pave';
    // roads from the square to each district
    for (const d of Object.values(D)) {
      const L = Math.hypot(d[0], d[2]); const t = (p[0] * d[0] + p[2] * d[2]) / (L * L);
      if (t > 0 && t < 0.8) { const px = d[0] * t, pz = d[2] * t; if (Math.hypot(p[0] - px, p[2] - pz) < 0.5) return 'pave'; }
    }
    return null;
  }, 0.5));
  // Woods between districts.
  let sd = 21; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
  const woods = [];
  for (let i = 0; i < 140 && woods.length < 70; i++) {
    const a = rnd() * Math.PI * 2, rr = 3.5 + rnd() * (R - 4.5); const p = [Math.cos(a) * rr, 0, Math.sin(a) * rr];
    if (Object.values(D).some(d => dist(p, d) < 3.2) || dist(p, [0, 0, 0]) < 4.8) continue;
    if (Object.values(D).some(d => nearSeg(p, [0, 0, 0], d, 1.0))) continue;
    woods.push({ m: M + (rnd() < 0.6 ? 'tree_single_B' : 'trees_B_medium'), p, r: rnd() * 360, s: 0.8 + rnd() * 0.4 });
  }
  const lights = V.lights.slice();
  return { ppu: 95, view: [2880, 1920], top: 0, centre: [-1.2, 0, -1.2], R, ground, pg, decor: treeLine(R, 40, 11).concat(woods), lights, items, mist, labels, town: 'map', ss: 1 };
}

module.exports = { village, harbour, loomworks, map, LOOM };
