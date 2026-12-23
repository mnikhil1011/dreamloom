// Upgrade looks for the three first buildings (1.4): the Moon Well, the
// loom workshop and the Dream Post, five tiers each, at levels 1, 10, 25,
// 50 and 100 (see the 1.4 plan, "Art and animation per building tier").
//
//   Moon Well:  wooden well, rope and one bucket -> stone well, brass crank,
//     lantern on a post -> two buckets on a pulley, a small roof, light in
//     the water -> fountain basin, carved moon statue, light rising like
//     steam -> crystal well floating off the ground, ring of orbiting light
//   Loom workshop: wooden cottage, small hand wheel -> second storey, bigger
//     wheel, flower boxes -> brick walls, water wheel, awnings -> tall
//     workshop, chimney of dream smoke, two wheels -> glass and moonsilver
//     hall, a giant glowing wheel, ribbons of thread in the air
//   Dream Post: wooden kiosk with one mail slot -> post office with a clock
//     and a flag -> sorting tower with a pneumatic tube -> balloon dock,
//     balloons lifting off -> Grand Post, lit clock tower, paper birds
//
// Each tier is scaled about 10% over the last (SC) around the same ground
// origin, so the game swaps sprites in place. The turning part (the loom
// wheel, the well crank) is built into a group named 'pivot' that faces the
// camera square-on: with opt.layer === 'wheel' only that group is kept, and
// without it the group is left out, so code can rotate the layer in 2D.
// Loom workshops are neutral: roof, awnings, smoke and ribbons sit in the
// roof mask and take the dream colour at runtime. All procedural.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, ico, extrude, shape, tube, star, crescent, rng, deg, house, window_, lantern, flowers } from './kit.js';

const TAU = Math.PI * 2;
const SC = [0.82, 0.9, 1.0, 1.1, 1.21];
const SILVER = 0xdfe4f6, MOON = 0xbfe4ff;
const NEUTRAL = P.roof; // the light grey that the roof mask tints

const trimMat = (t) => (t >= 5 ? M(P.gold, { rough: 0.35 }) : t >= 4 ? M(SILVER, { rough: 0.35 }) : null);
const frameCol = (t) => (t >= 5 ? P.gold : t >= 4 ? SILVER : P.iron);

function scaled(t) { const root = new T.Group(); const g = grp(root); g.scale.setScalar(SC[t - 1]); return { root, g }; }
// A group whose local XY plane faces the camera (30 deg up, 45 deg round).
function facing(parent, pos) {
  const p = grp(parent, pos); p.rotation.set(deg(-30), deg(45), 0, 'YXZ'); p.name = 'pivot'; return p;
}
// Keep only the pivot group (layer 'wheel') or drop it (base sprite).
function split(root, opt) {
  const pv = root.getObjectByName('pivot'); if (!pv) return root;
  if (opt.layer !== 'wheel') { pv.parent.remove(pv); return root; }
  const keep = new Set(); for (let o = pv; o; o = o.parent) keep.add(o);
  const prune = (o) => { for (const c of [...o.children]) { if (!keep.has(c)) o.remove(c); else if (c !== pv) prune(c); } };
  prune(root); return root;
}
function rimRect(parent, w, d, y, mat, k = 0.05) {
  for (const s of [-1, 1]) {
    add(parent, box(w + k, k, k, 0.01), mat, [0, y, s * d / 2]);
    add(parent, box(k, k, d + k, 0.01), mat, [s * w / 2, y, 0]);
  }
}
// A spoked wheel in the XY plane (faces +Z): rim, spokes, hub, optional
// paddles, glow beads and a crank handle.
function wheel(parent, R, o = {}) {
  const rimM = o.rim ?? M(P.wood), spM = o.spoke ?? M(P.woodLight), n = o.spokes ?? 8;
  add(parent, tor(R, o.thick ?? R * 0.09, 8, 36), rimM, [0, 0, 0]);
  if (o.inner) add(parent, tor(R * 0.6, R * 0.05, 6, 28), spM, [0, 0, 0]);
  for (let i = 0; i < n / 2; i++) add(parent, box(R * 0.08, R * 2, R * 0.08, 0.008), spM, [0, 0, 0], { rot: [0, 0, i * TAU / n] });
  if (o.paddles) for (let i = 0; i < o.paddles; i++) { const a = i * TAU / o.paddles; add(parent, box(R * 0.3, R * 0.1, R * 0.4, 0.01), o.paddleM ?? M(P.wood), [Math.cos(a) * R, Math.sin(a) * R, 0], { rot: [0, 0, a] }); }
  add(parent, cyl(R * 0.16, R * 0.16, R * 0.22, 14), o.hub ?? M(P.brass), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  if (o.beads) for (let i = 0; i < o.beads; i++) { const a = i * TAU / o.beads + 0.3; add(parent, sph(R * 0.07, 8, 6), G(o.beadColor ?? 0xfff2e0, 1.4), [Math.cos(a) * R * (o.beadR ?? 0.6), Math.sin(a) * R * (o.beadR ?? 0.6), R * 0.05], { glow: true }); }
  if (o.glowRim) add(parent, tor(R * 1.04, R * 0.035, 6, 48), G(o.glowRim, 1.8), [0, 0, R * 0.04], { glow: true });
  if (o.handle) {
    add(parent, box(R * 0.1, R * 0.9, R * 0.08, 0.008), o.hub ?? M(P.iron), [R * 0.45, 0, R * 0.1], { rot: [0, 0, Math.PI / 2] });
    add(parent, cyl(R * 0.09, R * 0.09, R * 0.5, 10), M(P.woodLight), [R * 0.9, 0, R * 0.3], { rot: [Math.PI / 2, 0, 0] });
  }
}
function banner(parent, pos, h, color, o = {}) {
  const [x, y, z] = pos; const fw = o.fw ?? 0.24, fl = o.fl ?? 0.4;
  add(parent, cyl(0.022, 0.028, h, 8), o.pole ?? M(P.woodDark), [x, y + h / 2, z]);
  add(parent, sph(0.042, 10, 8), o.finial ?? M(P.gold), [x, y + h + 0.03, z]);
  if (o.flag) { // a flag flying sideways from the top of the pole
    add(parent, extrude(shape([[0, 0], [fl, -0.02], [fl - 0.06, -fw / 2], [fl, -fw + 0.02], [0, -fw]]), 0.012, 0.004), M(color), [x, y + h - 0.02, z], { roof: !!o.roof });
    return;
  }
  add(parent, box(fw + 0.06, 0.025, 0.025, 0.006), o.pole ?? M(P.woodDark), [x + fw / 2, y + h - 0.06, z]);
  add(parent, extrude(shape([[-fw / 2, 0], [fw / 2, 0], [fw / 2, -fl], [0, -fl + 0.09], [-fw / 2, -fl]]), 0.012, 0.004), M(color), [x + fw / 2, y + h - 0.075, z], { roof: !!o.roof });
  if (o.trim) add(parent, box(fw + 0.02, 0.035, 0.03, 0.006), o.trim, [x + fw / 2, y + h - 0.085, z + 0.005]);
}
function crystals(parent, pos, s, color = MOON, n = 4, seed = 1) {
  const g = grp(parent, pos); g.scale.setScalar(s); const r = rng(seed);
  add(g, ico(0.09, 0), G(color, 1.6), [0, 0.2, 0], { scale: [0.6, 2.2, 0.6], glow: true });
  for (let i = 0; i < n - 1; i++) {
    const a = i / (n - 1) * TAU + r() * 0.5;
    add(g, ico(0.06, 0), G(color, 1.4), [Math.cos(a) * 0.08, 0.12, Math.sin(a) * 0.08], { scale: [0.6, 1.9, 0.6], rot: [Math.sin(a) * 0.45, 0, -Math.cos(a) * 0.45], glow: true });
  }
  return g;
}
function motes(parent, c, R, n, y0, y1, color = 0xe8f4ff, seed = 5, size = 1) {
  const r = rng(seed);
  for (let i = 0; i < n; i++) {
    const a = i / n * TAU + r() * 0.5, d = R * (0.75 + r() * 0.35), y = y0 + r() * (y1 - y0);
    add(parent, sph((0.03 + r() * 0.025) * size, 10, 8), G(color, 2.2), [c[0] + Math.cos(a) * d, y, c[2] + Math.sin(a) * d], { glow: true });
  }
}
function moonCrystal(parent, pos, s = 1) {
  const g = grp(parent, pos); g.scale.setScalar(s); const gold = M(P.gold, { rough: 0.35 });
  add(g, cyl(0.07, 0.1, 0.08, 10), gold, [0, 0.04, 0]);
  add(g, tor(0.085, 0.018, 6, 16), gold, [0, 0.1, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, ico(0.12, 0), G(MOON, 2.0), [0, 0.38, 0], { scale: [0.62, 2.6, 0.62], glow: true });
  for (const sx of [-1, 1]) add(g, ico(0.06, 0), G(MOON, 1.7), [sx * 0.08, 0.2, 0], { scale: [0.6, 1.8, 0.6], rot: [0, 0, -sx * 0.4], glow: true });
  add(g, extrude(star(0.08, 0.035), 0.03, 0.008), G(0xfff2c0, 1.8), [0, 0.8, 0], { glow: true });
  return g;
}
function bucket(parent, pos, s = 1, hoop = M(P.iron)) {
  const b = grp(parent, pos); b.scale.setScalar(s);
  add(b, cyl(0.1, 0.08, 0.14, 14), M(P.woodLight), [0, 0, 0]);
  for (const y of [-0.04, 0.04]) add(b, tor(0.095, 0.01, 4, 16), hoop, [0, y, 0], { rot: [Math.PI / 2, 0, 0] });
  add(b, cyl(0.088, 0.088, 0.01, 14), G(0xcfeaff, 1.8), [0, 0.065, 0], { glow: true });
  add(b, tor(0.1, 0.008, 4, 14, Math.PI), hoop, [0, 0.07, 0]);
  return b;
}
const rope = (parent, x, y0, y1, z = 0) => add(parent, cyl(0.008, 0.008, Math.abs(y1 - y0), 6), M(0xd8c098), [x, (y0 + y1) / 2, z]);

// ------------------------------------------------------------- Moon Well
export function moonWellT(opt) {
  const t = opt.tier ?? 1; const { root, g } = scaled(t);
  const wood = M(P.wood), woodD = M(P.woodDark), woodL = M(P.woodLight), stone = M(P.stone), stoneL = M(P.stoneLight);
  const tr = trimMat(t), brass = M(P.brass);
  // ground: trodden earth, a stone apron, flagstones, a round dais, an
  // octagonal crystal dais
  let base;
  if (t === 1) { add(g, cyl(0.62, 0.66, 0.05, 20), M(0x6a7f6a), [0, 0.025, 0]); base = 0.05; }
  else if (t <= 3) {
    const R = t === 2 ? 0.76 : 0.88;
    add(g, cyl(R, R + 0.05, 0.08, 24), stoneL, [0, 0.04, 0]);
    if (t === 3) for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; add(g, box(0.26, 0.03, 0.18, 0.02), M(i % 2 ? P.stone : 0xb0a6d0), [Math.cos(a) * 0.72, 0.09, Math.sin(a) * 0.72], { rot: [0, -a, 0] }); }
    base = 0.08;
  } else {
    const oct = t >= 5;
    add(g, cyl(1.02, 1.06, 0.07, oct ? 8 : 32), M(P.stoneDark), [0, 0.035, 0], { rot: [0, Math.PI / 8, 0] });
    add(g, cyl(0.9, 0.92, 0.08, oct ? 8 : 32), stoneL, [0, 0.11, 0], { rot: [0, Math.PI / 8, 0] });
    add(g, tor(0.91, 0.022, 4, oct ? 8 : 48), tr, [0, 0.15, 0], { rot: [Math.PI / 2, 0, Math.PI / 8] });
    base = 0.15;
  }
  // t4: the fountain basin, a wide low ring of water round the well
  if (t === 4) {
    for (let i = 0; i < 24; i++) { const a = i / 24 * TAU; add(g, box(0.25, 0.16, 0.1, 0.02), stoneL, [Math.cos(a) * 0.8, base + 0.08, Math.sin(a) * 0.8], { rot: [0, -a + Math.PI / 2, 0] }); }
    add(g, tor(0.8, 0.035, 6, 48), tr, [0, base + 0.17, 0], { rot: [Math.PI / 2, 0, 0] });
    add(g, cyl(0.76, 0.76, 0.03, 40), G(0x5f9ae8, 0.9), [0, base + 0.11, 0], { glow: 0.45 });
    for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4; add(g, tube([[Math.cos(a) * 0.47, base + 0.36, Math.sin(a) * 0.47], [Math.cos(a) * 0.6, base + 0.38, Math.sin(a) * 0.6], [Math.cos(a) * 0.68, base + 0.14, Math.sin(a) * 0.68]], 0.018, 10), G(0xbfe0ff, 1.4), { glow: true }); }
  }
  // the basin: wooden staves, stone, carved stone, floating crystal
  const R = t === 1 ? 0.36 : 0.44, bh = t === 1 ? 0.28 : 0.3;
  const lift = t >= 5 ? 0.2 : 0; // t5 floats
  const bs = grp(g, [0, lift, 0]);
  for (let i = 0, n = t === 1 ? 12 : t >= 5 ? 10 : 14; i < n; i++) {
    const a = i / n * TAU, w = TAU * R / n * 0.96;
    const m = t === 1 ? (i % 2 ? wood : woodL) : t >= 5 ? G(i % 2 ? 0xbfe4ff : 0xd8ecff, 0.7) : t >= 4 ? stoneL : stone;
    add(bs, box(w, bh, t >= 5 ? 0.1 : 0.13, 0.025), m, [Math.cos(a) * R, base + bh / 2, Math.sin(a) * R], { rot: [0, -a + Math.PI / 2, 0], glow: t >= 5 ? 0.35 : 0 });
  }
  if (t === 1) for (const y of [0.3, 0.75]) add(bs, tor(R + 0.07, 0.014, 4, 24), M(P.iron), [0, base + bh * y, 0], { rot: [Math.PI / 2, 0, 0] });
  else add(bs, tor(R + 0.01, 0.06, 8, 28), t >= 5 ? M(SILVER, { rough: 0.35 }) : stoneL, [0, base + bh + 0.02, 0], { rot: [Math.PI / 2, 0, 0] });
  if (tr) add(bs, tor(R + 0.02, 0.025, 6, 28), tr, [0, base + bh + 0.07, 0], { rot: [Math.PI / 2, 0, 0] });
  if (t >= 5) {
    add(bs, cyl(R + 0.06, R * 0.5, 0.18, 10), G(0xa8d4ff, 0.8), [0, base - 0.08, 0], { glow: 0.4 });
    add(bs, ico(0.1, 0), G(MOON, 1.8), [0, base - 0.24, 0], { scale: [0.8, 1.6, 0.8], glow: true });
    add(g, cyl(0.5, 0.5, 0.01, 32), G(0x9fd0ff, 0.6), [0, base + 0.005, 0], { glow: 0.4 }); // light pooled beneath
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.5; crystals(g, [Math.cos(a) * 0.62, base, Math.sin(a) * 0.62], 0.75, MOON, 4, 30 + i); }
  }
  const py = lift + base + bh - 0.02;
  // the water: a faint shine, then (t3+) a real glow
  const wi = [0.35, 0.5, 1.0, 1.15, 1.35][t - 1];
  add(g, cyl(R - 0.04, R - 0.04, 0.04, 28), G(0x4f8fe0, wi), [0, py, 0], { glow: wi * 0.5 });
  add(g, cyl(R * 0.55, R * 0.55, 0.045, 24), G(0x9fd0ff, wi * 1.1), [0, py + 0.005, 0], { glow: wi * 0.6 });
  if (t >= 3) for (let i = 0; i < 3; i++) add(g, tor(0.1 + i * 0.08, 0.006, 4, 24), G(0xcfe8ff, 0.9), [0, py + 0.03, 0], { rot: [Math.PI / 2, 0, 0], glow: true });

  // posts and crossbar (the silhouette every tier keeps)
  const postH = [0.95, 1.02, 1.12, 1.22, 1.32][t - 1], px = R + 0.13;
  const postM = t === 1 ? woodD : t <= 3 ? woodL : t === 4 ? stoneL : M(SILVER, { rough: 0.35 });
  for (const s of [-1, 1]) {
    const pw = t === 1 ? 0.09 : t >= 4 ? 0.15 : 0.12;
    add(g, box(pw, postH, pw, 0.02), postM, [s * px, base + postH / 2, 0]);
    if (t >= 2) add(g, box(0.2, 0.1, 0.2, 0.03), stone, [s * px, base + 0.05, 0]);
    if (tr) { add(g, box(0.2, 0.07, 0.2, 0.02), tr, [s * px, base + postH, 0]); add(g, box(0.18, 0.04, 0.18, 0.01), tr, [s * px, base + postH * 0.45, 0]); }
  }
  const bar = base + postH - 0.05;
  add(g, box(2 * px + 0.16, 0.08, 0.1, 0.02), t === 1 ? wood : woodL, [0, bar, 0]);
  // the winch axle (the crank turns it), then rope and buckets
  const ax = bar - 0.18;
  add(g, cyl(0.035, 0.035, 2 * px, 10), woodD, [0, ax, 0], { rot: [0, 0, Math.PI / 2] });
  add(g, cyl(0.08, 0.08, 0.26, 14), wood, [0, ax, 0], { rot: [0, 0, Math.PI / 2] });
  for (let i = 0; i < 4; i++) add(g, tor(0.082, 0.011, 4, 14), M(0xd8c098), [-0.09 + i * 0.06, ax, 0], { rot: [0, Math.PI / 2, 0] });
  const hoop = tr ?? (t >= 2 ? brass : M(P.iron));
  if (t <= 2) { rope(g, 0.05, ax, lift + base + bh + 0.24); bucket(g, [0.05, lift + base + bh + 0.18, 0], 1, hoop); }
  else { // two buckets on a pulley under the roof
    add(g, tor(0.1, 0.022, 6, 20), M(P.woodDark), [0, bar - 0.05, 0.14], { rot: [0, 0, 0] });
    add(g, cyl(0.03, 0.03, 0.05, 8), hoop, [0, bar - 0.05, 0.14], { rot: [Math.PI / 2, 0, 0] });
    rope(g, -0.1, bar - 0.05, lift + base + bh + 0.4, 0.14); rope(g, 0.1, bar - 0.05, lift + base + bh + 0.14, 0.14);
    bucket(g, [-0.1, lift + base + bh + 0.34, 0.14], 0.95, hoop); bucket(g, [0.1, lift + base + bh + 0.08, 0.14], 0.95, hoop);
  }
  // the crank (separate layer): on the right post, facing the camera
  const ck = facing(g, [px + 0.12, ax, 0.02]);
  if (t === 1) wheel(ck, 0.13, { spokes: 2, rim: woodD, spoke: wood, hub: M(P.iron), handle: true, thick: 0.001 });
  else wheel(ck, [0, 0.16, 0.18, 0.2, 0.22][t - 1], { spokes: 6, rim: tr ?? brass, spoke: t >= 4 ? (tr ?? brass) : woodL, hub: tr ?? brass, handle: true, beads: t >= 4 ? 6 : 0, beadColor: MOON, beadR: 0.78 });
  add(g, cyl(0.03, 0.03, 0.14, 8), M(P.iron), [px + 0.06, ax, 0], { rot: [0, 0, Math.PI / 2] }); // the crank's axle stub

  // a small roof (t3+), lavender tiles, trimmed at t4 and t5
  if (t >= 3) {
    const roofM = M(0x6c5cb8), rw = 2 * px + 0.34, ry = bar + 0.18;
    for (const s of [-1, 1]) add(g, box(rw, 0.05, 0.4, 0.02), roofM, [0, ry, s * 0.15], { rot: [s * 0.75, 0, 0] });
    add(g, box(rw + 0.04, 0.06, 0.07, 0.02), tr ?? woodD, [0, ry + 0.13, 0]);
    if (tr) for (const s of [-1, 1]) add(g, box(rw + 0.02, 0.03, 0.035, 0.008), tr, [0, ry - 0.11, s * 0.29]);
  }
  // t4: the carved moon statue on the ridge; t5: it turns to glowing gold
  // with the moon crystal behind it
  if (t >= 4) {
    const sy = bar + 0.36;
    add(g, box(0.22, 0.1, 0.16, 0.03), stoneL, [0, sy, 0]);
    add(g, box(0.16, 0.16, 0.12, 0.02), stone, [0, sy + 0.12, 0]);
    const mo = grp(g, [0, sy + 0.52, 0], [0, 0, deg(-25)]);
    add(mo, extrude(crescent(0.36, 0.82, 0.5), 0.1, 0.025), t >= 5 ? M(P.gold, { em: 0xffc060, ei: 0.55 }) : M(0xe4ddf4), [0, 0, 0], { glow: t >= 5 ? 0.5 : 0 });
    add(mo, sph(0.035, 10, 8), t >= 5 ? G(0xfff6d8, 1.6) : M(P.stoneDark), [-0.12, 0.06, 0.06], { glow: t >= 5 ? 1 : 0 }); // the moon's carved eye
    if (t >= 5) moonCrystal(g, [0, sy + 0.2, -0.14], 1.25);
  }
  // t4: light rising like steam from the water
  if (t === 4) { const r = rng(41); for (let i = 0; i < 14; i++) { const k = i / 14, a = k * 5.5; add(g, sph(0.06 - k * 0.03, 10, 8), G(0xd8ecff, 1.8 - k * 0.6), [Math.cos(a) * (0.08 + k * 0.18), py + 0.1 + k * 1.1, Math.sin(a) * (0.08 + k * 0.12) + (r() - 0.5) * 0.06], { glow: 1 - k * 0.5, scale: [1, 1.5, 1] }); } }
  // t5: a ring of orbiting light round the floating well
  if (t >= 5) {
    const ring = grp(g, [0, base + 0.55, 0], [deg(12), 0, deg(-8)]);
    add(ring, tor(0.98, 0.02, 6, 80), G(MOON, 1.8), [0, 0, 0], { rot: [Math.PI / 2, 0, 0], glow: true });
    for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; add(ring, sph(0.055, 12, 8), G(0xf0f8ff, 2.4), [Math.cos(a) * 0.98, 0, Math.sin(a) * 0.98], { glow: true }); }
    motes(g, [0, 0, 0], 0.8, 10, 0.6, 2.3, 0xe8f4ff, 9);
  }
  // lanterns on posts: one (t2, t3), two (t4), four (t5)
  const lamps = t === 1 ? [] : t <= 3 ? [[0.62, 0.42]] : t === 4 ? [[0.66, 0.6], [-0.66, 0.6]] : [[0.66, 0.6], [-0.66, 0.6], [0.7, -0.5], [-0.7, -0.5]];
  for (const [x, z] of lamps) { add(g, cyl(0.018, 0.024, 0.5, 8), M(t >= 4 ? frameCol(t) : P.woodDark), [x, base + 0.25, z]); lantern(g, [x, base + 0.5, z], 1.15, MOON, frameCol(t)); }
  // flowers and a pail by the well
  const fl = grp(g, [-0.5, base, -0.42]); flowers(fl, 3 + t * 2, 0.18, 5);
  if (t >= 2) { const fr = grp(g, [0.48, base, -0.45]); flowers(fr, 3 + t * 2, 0.18, 6); }
  if (t <= 2) bucket(g, [-0.5, base + 0.07, 0.38], 0.85, hoop);
  return split(root, opt);
}

// ---------------------------------------------------------- loom workshop
function loomFrame(parent, pos, s, color) {
  const g = grp(parent, pos); g.scale.setScalar(s);
  const w = M(P.woodLight), wd = M(P.wood);
  for (const sx of [-1, 1]) add(g, box(0.05, 0.6, 0.05, 0.01), w, [sx * 0.28, 0.3, 0]);
  add(g, box(0.62, 0.05, 0.06, 0.01), w, [0, 0.58, 0]); add(g, box(0.62, 0.05, 0.06, 0.01), w, [0, 0.08, 0]);
  add(g, box(0.5, 0.3, 0.01, 0), G(color, 1.1), [0, 0.3, -0.01], { glow: 0.85 });
  for (let i = 0; i < 9; i++) add(g, box(0.006, 0.48, 0.006, 0), M(0xfff6e8), [-0.24 + i * 0.06, 0.33, 0.012]);
  add(g, box(0.56, 0.035, 0.04, 0.01), wd, [0, 0.46, 0.03]);
  return g;
}
function bigWindow(parent, pos, w, h, timber, glowColor) {
  const g = grp(parent, pos);
  const s = new T.Shape(); s.moveTo(-w / 2, 0); s.lineTo(w / 2, 0); s.lineTo(w / 2, h - w / 2); s.absarc(0, h - w / 2, w / 2, 0, Math.PI, false); s.lineTo(-w / 2, 0);
  add(g, extrude(s, 0.01, 0), G(glowColor, 0.7), [0, 0, 0.0], { glow: 0.9 });
  const fr = new T.Shape(); fr.moveTo(-w / 2 - 0.05, -0.05); fr.lineTo(w / 2 + 0.05, -0.05); fr.lineTo(w / 2 + 0.05, h - w / 2); fr.absarc(0, h - w / 2, w / 2 + 0.05, 0, Math.PI, false); fr.lineTo(-w / 2 - 0.05, -0.05);
  fr.holes.push(new T.Path(s.getPoints()));
  add(g, extrude(fr, 0.06, 0.01), timber, [0, 0, 0.03]);
  add(g, box(w + 0.16, 0.05, 0.12, 0.015), timber, [0, -0.06, 0.04]);
  return g;
}
// Brick courses drawn over a wall face (front +Z and right +X faces).
function bricks(parent, w, d, h, y, col) {
  const m = M(col);
  for (let k = 1; k * 0.09 < h - 0.02; k++) {
    add(parent, box(w + 0.006, 0.012, 0.006, 0), m, [0, y + k * 0.09, d / 2 + 0.003]);
    add(parent, box(0.006, 0.012, d + 0.006, 0), m, [w / 2 + 0.003, y + k * 0.09, 0]);
    for (let j = 0; j < 6; j++) { const off = (k % 2 ? 0.5 : 0) + j; if (off / 6 < 1) add(parent, box(0.012, 0.09, 0.006, 0), m, [-w / 2 + off * w / 6, y + k * 0.09 - 0.045, d / 2 + 0.003]); }
  }
}
function awning(parent, pos, w, depth, t) {
  // A striped awning sloping out from a wall; in the roof mask (tinted).
  const g = grp(parent, pos); const n = 6;
  for (let i = 0; i < n; i++) add(g, box(w / n, 0.025, depth, 0.006), M(i % 2 ? NEUTRAL : 0xc9c0dc), [-w / 2 + (i + 0.5) * w / n, 0, depth / 2], { rot: [0.45, 0, 0], roof: true });
  for (let i = 0; i < n; i++) add(g, extrude(shape([[-w / n / 2, 0], [w / n / 2, 0], [0, -0.07]]), 0.01, 0), M(i % 2 ? NEUTRAL : 0xc9c0dc), [-w / 2 + (i + 0.5) * w / n, -depth * 0.43, depth * 0.9], { roof: true });
  for (const s of [-1, 1]) add(g, cyl(0.008, 0.008, 0.3, 4), t >= 4 ? M(SILVER) : M(P.iron), [s * w / 2, -0.08, depth * 0.55], { rot: [0.9, 0, 0] });
}
export function loomWorkshopT(opt) {
  const t = opt.tier ?? 1; const { root, g } = scaled(t);
  const cloth = opt.cloth ?? 0xfff0e0; // neutral warm white: the tint comes at runtime
  const tr = trimMat(t), roofM = M(NEUTRAL), st = M(P.stone);
  const tim = M(t === 1 ? P.woodDark : P.timber);
  const BRICK = 0xb894a6, MORTAR = 0x8f7090;
  const wallFor = (s) => M(t === 1 ? P.woodLight : t >= 3 && t <= 4 ? BRICK : t === 2 && s === 0 ? P.plaster : t === 2 ? 0xe6daf0 : 0xeef0fb);
  const W = [1.1, 1.18, 1.32, 1.38, 1.55][t - 1], D = [0.88, 0.94, 1.02, 1.06, 1.15][t - 1];
  const storeys = [1, 2, 2, 3, 2][t - 1];
  // base: a plank deck (t1), stone (t2+), with steps at t5
  let y;
  if (t === 1) {
    add(g, box(W + 0.14, 0.08, D + 0.14, 0.02), M(P.woodDark), [0, 0.04, 0]);
    for (let i = 0; i < 6; i++) add(g, box(W + 0.12, 0.012, (D + 0.14) / 6 - 0.02, 0.004), M(P.wood), [0, 0.086, -(D + 0.14) / 2 + (i + 0.5) * (D + 0.14) / 6]);
    y = 0.09;
  } else {
    const h = t >= 4 ? 0.2 : 0.16;
    add(g, box(W + 0.16, h, D + 0.16, 0.03), M(t >= 4 ? P.stoneLight : P.stone), [0, h / 2, 0]);
    if (t >= 4) add(g, box(W + 0.28, 0.07, D + 0.28, 0.02), M(P.stoneDark), [0, 0.035, 0]);
    if (tr) rimRect(g, W + 0.16, D + 0.16, h - 0.02, tr, 0.04);
    if (t >= 5) for (let i = 0; i < 2; i++) add(g, box(0.7 - i * 0.14, h / 2, 0.14, 0.02), M(P.stoneLight), [-W * 0.1, h / 4 + i * h / 2, (D + 0.16) / 2 + 0.12 - i * 0.07]);
    y = h;
  }
  let w = W, d = D;
  if (t <= 4) {
    for (let s = 0; s < storeys; s++) {
      w = W - s * 0.08; d = D - s * 0.06; const h = s === 0 ? (t === 1 ? 0.7 : 0.78) : 0.6;
      add(g, box(w, h, d, 0.02), wallFor(s), [0, y + h / 2, 0]);
      if (t === 1) for (let i = 1; i < 6; i++) add(g, box(0.012, h * 0.96, 0.012, 0), tim, [-w / 2 + i * w / 6, y + h / 2, d / 2 + 0.006]);
      if (t >= 3) bricks(g, w, d, h, y, MORTAR);
      for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, box(0.08, h, 0.08, 0.015), t >= 3 ? M(P.stoneLight) : tim, [sx * w / 2, y + h / 2, sz * d / 2]);
      add(g, box(w + 0.1, 0.07, d + 0.1, 0.02), t >= 3 ? M(P.stoneLight) : tim, [0, y + h, 0]);
      if (tr) rimRect(g, w + 0.12, d + 0.12, y + h, tr, 0.04);
      if (s === 0) {
        const bw = t === 1 ? 0.44 : 0.56;
        bigWindow(g, [w * 0.1, y + 0.08, d / 2 + 0.005], bw, bw, tr ?? tim, 0xffe2b0);
        loomFrame(g, [w * 0.1, y + 0.1, d / 2 + 0.03], bw * 1.3, cloth);
        const ds = new T.Shape(); ds.moveTo(-0.11, 0); ds.lineTo(0.11, 0); ds.lineTo(0.11, 0.25); ds.absarc(0, 0.25, 0.11, 0, Math.PI, false); ds.lineTo(-0.11, 0);
        add(g, extrude(ds, 0.04, 0.008), M(t === 1 ? P.wood : 0x8a5048), [-w * 0.36, y, d / 2 + 0.01]);
        add(g, sph(0.016, 8, 6), M(P.gold), [-w * 0.36 + 0.07, y + 0.16, d / 2 + 0.05]);
        if (t >= 3) awning(g, [w * 0.1, y + 0.08 + bw + 0.1, d / 2 + 0.04], bw + 0.3, 0.28, t);
        if (t >= 3) awning(g, [-w * 0.36, y + 0.46, d / 2 + 0.04], 0.34, 0.2, t);
      } else {
        for (const wx of [-w * 0.25, w * 0.25]) window_(g, [wx, y + h * 0.5, d / 2 + 0.012], 0.17, 0.23, tr ?? tim);
        window_(g, [w / 2 + 0.012, y + h * 0.5, -d * 0.15], 0.17, 0.23, tr ?? tim, Math.PI / 2);
        // flower boxes under the upper windows (t2+)
        for (const wx of [-w * 0.25, w * 0.25]) { add(g, box(0.26, 0.07, 0.09, 0.015), M(P.wood), [wx, y + h * 0.5 - 0.17, d / 2 + 0.05]); const fb = grp(g, [wx, y + h * 0.5 - 0.14, d / 2 + 0.05]); flowers(fb, 6, 0.09, 11 + s + Math.round(wx * 10)); }
      }
      y += h + 0.07;
    }
    // gable roof, in the roof mask
    const rh = 0.5 + t * 0.04, ov = 0.12;
    const slope = Math.atan2(rh, d / 2 + ov), len = Math.hypot(rh, d / 2 + ov);
    for (const s of [-1, 1]) {
      const pl = add(g, box(w + 2 * ov, 0.08, len + 0.05, 0.02), roofM, [0, y + rh / 2, s * (d / 2 + ov) / 2], { rot: [s * slope, 0, 0], roof: true });
      for (let i = 1; i < 5; i++) add(pl, box(w + 2 * ov + 0.01, 0.025, 0.03, 0.006), roofM, [0, 0.045, -len / 2 + i * len / 5], { roof: true });
      if (tr) add(pl, box(w + 2 * ov + 0.03, 0.035, 0.04, 0.008), tr, [0, 0.03, len / 2 + 0.01]);
    }
    add(g, extrude(shape([[-(d / 2), 0], [d / 2, 0], [0, rh - 0.05]]), w - 0.02, 0), M(t === 1 ? P.woodLight : P.plaster), [0, y, 0], { rot: [0, Math.PI / 2, 0] });
    window_(g, [w / 2 + 0.01, y + 0.17, 0], 0.13, 0.17, tr ?? tim, Math.PI / 2);
    add(g, box(w + 2 * ov + 0.05, 0.07, 0.09, 0.02), tr ?? tim, [0, y + rh + 0.02, 0]);
    add(g, cyl(0.05, 0.05, 0.12, 10), M(P.woodLight), [w / 2 + 0.05, y + rh + 0.12, 0]);
    add(g, cyl(0.055, 0.055, 0.07, 10), G(cloth, 1.1), [w / 2 + 0.05, y + rh + 0.12, 0], { glow: 0.7 });
    // chimney: a tin pipe (t1-t2), stone (t3), a tall brick stack with dream smoke (t4)
    if (t <= 2) add(g, cyl(0.045, 0.045, 0.45, 10), M(P.ironLight), [-w * 0.3, y + rh * 0.6, -d * 0.2]);
    else {
      const ch = t >= 4 ? 1.0 : 0.5;
      add(g, box(0.2, ch, 0.2, 0.02), t >= 4 ? M(BRICK) : st, [-w * 0.3, y + rh * 0.5 + ch / 2 - 0.1, -d * 0.2]);
      add(g, box(0.26, 0.07, 0.26, 0.015), tr ?? M(P.stoneDark), [-w * 0.3, y + rh * 0.5 + ch - 0.07, -d * 0.2]);
      if (t >= 4) { // dream smoke puffs (roof mask: they take the dream colour)
        const r = rng(9); let sy = y + rh * 0.5 + ch;
        for (let i = 0; i < 6; i++) { const k = i / 5; add(g, sph(0.09 + k * 0.07, 14, 10), M(NEUTRAL, { em: 0xffffff, ei: 0.25 }), [-w * 0.3 + k * 0.35 + (r() - 0.5) * 0.06, sy, -d * 0.2 - k * 0.1], { roof: true, glow: 0.25 }); sy += 0.13 + k * 0.05; }
      }
    }
    // t4: a second wheel, a gear in the front gable
    if (t >= 4) {
      const gw = grp(g, [w * 0.18, y + 0.3, d / 2 + 0.04]);
      add(gw, tor(0.16, 0.025, 6, 24), tr, [0, 0, 0]);
      for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; add(gw, box(0.05, 0.05, 0.04, 0.008), tr, [Math.cos(a) * 0.19, Math.sin(a) * 0.19, 0], { rot: [0, 0, a] }); }
      for (let i = 0; i < 3; i++) add(gw, box(0.02, 0.3, 0.02, 0), M(P.woodLight), [0, 0, 0], { rot: [0, 0, i * Math.PI / 3] });
      add(gw, cyl(0.04, 0.04, 0.05, 10), G(cloth, 1.2), [0, 0, 0.01], { rot: [Math.PI / 2, 0, 0], glow: true });
      add(g, box(0.5, 0.5, 0.02, 0.01), M(P.plaster), [w * 0.18, y + 0.3, d / 2 - 0.0]);
    }
    y += rh;
  } else {
    // t5: a glass and moonsilver hall: silver frame, glowing glass panes,
    // a barrel-vault glass roof (roof mask) and a moon-crystal lantern
    const sil = M(SILVER, { rough: 0.3 }), h = 1.55;
    add(g, box(w, 0.25, d, 0.02), M(P.stoneLight), [0, y + 0.125, 0]);
    const y0 = y + 0.25;
    const pane = G(0xb8ccf4, 0.3);
    const cols = 5;
    for (let i = 0; i < cols; i++) {
      const x = -w / 2 + (i + 0.5) * w / cols;
      if (i !== 1) add(g, box(w / cols - 0.04, h - 0.04, 0.02, 0.005), pane, [x, y0 + h / 2, d / 2], { glow: 0.3 });
      add(g, box(0.035, h, 0.04, 0.008), sil, [x - w / cols / 2, y0 + h / 2, d / 2 + 0.01]);
      add(g, box(w / cols, 0.03, 0.04, 0.008), sil, [x, y0 + h * 0.55, d / 2 + 0.012]);
    }
    for (let i = 0; i < 4; i++) {
      const z = -d / 2 + (i + 0.5) * d / 4;
      add(g, box(0.02, h - 0.04, d / 4 - 0.04, 0.005), pane, [w / 2, y0 + h / 2, z], { glow: 0.3 });
      add(g, box(0.04, h, 0.035, 0.008), sil, [w / 2 + 0.01, y0 + h / 2, z - d / 8]);
    }
    add(g, box(w - 0.06, h - 0.02, d - 0.06, 0.02), M(0xc8c4e8), [0, y0 + h / 2, -0.03]); // the hall inside (seen through the glass)
    for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, box(0.09, h, 0.09, 0.015), sil, [sx * w / 2, y0 + h / 2, sz * d / 2]);
    rimRect(g, w + 0.06, d + 0.06, y0 + h, sil, 0.07); rimRect(g, w + 0.08, d + 0.08, y0 + h + 0.05, tr, 0.035);
    // the loom inside, behind the open front bay
    const bayX = -w / 2 + 1.5 * w / cols;
    add(g, box(w / cols - 0.04, h - 0.04, 0.01, 0), G(0xffe2b0, 0.6), [bayX, y0 + h / 2, d / 2 - 0.05], { glow: 0.7 });
    loomFrame(g, [bayX, y0 + 0.1, d / 2 + 0.03], 0.5, cloth);
    const ds = new T.Shape(); ds.moveTo(-0.12, 0); ds.lineTo(0.12, 0); ds.lineTo(0.12, 0.28); ds.absarc(0, 0.28, 0.12, 0, Math.PI, false); ds.lineTo(-0.12, 0);
    add(g, extrude(ds, 0.04, 0.008), M(0x8a5048), [-w * 0.1, y0, d / 2 + 0.03]);
    add(g, tor(0.16, 0.025, 6, 16, Math.PI), tr, [-w * 0.1, y0 + 0.28, d / 2 + 0.05]);
    // barrel vault along X
    const vy = y0 + h + 0.06, vr = d / 2 + 0.05, n = 10;
    for (let i = 0; i < n; i++) {
      const a = (i + 0.5) / n * Math.PI;
      add(g, box(w + 0.1, 0.03, vr * Math.PI / n + 0.01, 0.006), M(NEUTRAL, { em: 0xffffff, ei: 0.12 }), [0, vy + Math.sin(a) * vr, Math.cos(a) * vr], { rot: [-(a - Math.PI / 2), 0, 0], roof: true, glow: 0.1 });
    }
    for (let k = 0; k < 6; k++) add(g, tor(vr + 0.02, 0.02, 6, 24, Math.PI), sil, [-w / 2 - 0.04 + k * (w + 0.08) / 5, vy, 0], { rot: [0, Math.PI / 2, 0] });
    add(g, extrude(shape(Array.from({ length: 13 }, (_, i) => [Math.cos(i / 12 * Math.PI) * vr, Math.sin(i / 12 * Math.PI) * vr])), 0.02, 0), G(0xdbe8ff, 0.6), [w / 2 + 0.04, vy, 0], { rot: [0, Math.PI / 2, 0], glow: 0.5 });
    add(g, cyl(0.07, 0.1, 0.35, 8), sil, [0, vy + vr + 0.15, 0]);
    moonCrystal(g, [0, vy + vr + 0.3, 0], 1.35);
    for (const sx of [-1, 1]) crystals(g, [sx * (w / 2 + 0.02), vy + 0.02, -vr + 0.06], 0.6, MOON, 3, 50 + sx);
    // ribbons of thread in the air, from the wheel over the vault (tinted)
    const ribbons = [[[w / 2 + 0.25, 0.95, d * 0.15], [w * 0.3, vy + vr + 0.45, 0.4], [-w * 0.2, vy + vr + 0.7, 0.1], [-w / 2 - 0.3, vy + 0.4, -0.2]],
      [[w / 2 + 0.25, 1.05, d * 0.15], [w * 0.1, vy + vr + 0.25, 0.7], [-w * 0.35, vy + vr + 0.35, 0.55], [-w / 2 - 0.2, y0 + 0.5, 0.6]],
      [[w / 2 + 0.25, 1.0, d * 0.15], [w * 0.45, vy + vr + 0.8, -0.2], [0, vy + vr + 1.0, -0.4]]];
    ribbons.forEach((pts, i) => add(g, tube(pts, 0.034 - i * 0.006, 40), M(NEUTRAL, { em: 0xffffff, ei: 0.35 }), [0, 0, 0], { roof: true, glow: 0.4 }));
    motes(g, [0, 0, 0], 1.05, 14, 0.5, vy + vr + 1.0, 0xfff0d0, 13);
    for (const sx of [-1, 1]) { const x = sx > 0 ? W / 2 + 0.25 : -W / 2 + 0.05, z = D / 2 + 0.36; add(g, cyl(0.02, 0.025, 0.55, 8), M(P.gold), [x, 0.27, z]); lantern(g, [x, 0.55, z], 1.2, P.glass, P.gold); }
    y = vy + vr;
  }
  // the turning wheel (separate layer): hand wheel, bigger wheel, water
  // wheel, water wheel (t4), giant glowing wheel (t5); front-right, facing
  // the camera, with its bracket in the base sprite
  const WR = [0.2, 0.27, 0.4, 0.44, 0.6][t - 1];
  const baseY = t === 1 ? 0.09 : t >= 4 ? 0.2 : 0.16;
  const hub = [W / 2 + 0.14 + (t >= 3 ? 0.08 : 0), baseY + WR + (t >= 3 ? 0.02 : 0.08), D * 0.12];
  add(g, box(0.06, hub[1] - baseY + 0.04, 0.06, 0.01), t >= 5 ? M(SILVER) : M(P.woodDark), [hub[0] - 0.05, (hub[1] + baseY) / 2, hub[2] - 0.12]);
  add(g, cyl(0.035, 0.035, 0.22, 8), t >= 4 ? tr : M(P.iron), [hub[0] - 0.08, hub[1], hub[2] - 0.05], { rot: [0, 0, Math.PI / 2] });
  if (t === 3 || t === 4) { // the mill race: a stone trough under the water wheel, glowing water
    add(g, box(0.34, 0.12, WR * 2.2, 0.03), M(P.stone), [hub[0] + 0.02, baseY + 0.02, hub[2] - 0.05]);
    add(g, box(0.26, 0.02, WR * 2.1, 0.01), G(0x7fb8f0, 1.0), [hub[0] + 0.02, baseY + 0.085, hub[2] - 0.05], { glow: 0.5 });
    add(g, box(0.12, 0.08, WR * 1.3, 0.02), M(P.wood), [hub[0], hub[1] + WR + 0.12, hub[2] - WR * 0.3], { rot: [0.25, 0, 0] });
    add(g, box(0.08, 0.02, WR * 1.2, 0.01), G(0x9fd0ff, 1.1), [hub[0], hub[1] + WR + 0.16, hub[2] - WR * 0.3], { rot: [0.25, 0, 0], glow: 0.6 });
  }
  const wg = facing(g, hub);
  if (t <= 2) wheel(wg, WR, { spokes: 6, rim: M(P.wood), spoke: M(P.woodLight), hub: M(P.brass), handle: t === 1, beads: 3, beadColor: cloth, inner: t === 2 });
  else if (t <= 4) wheel(wg, WR, { spokes: 8, rim: M(P.wood), spoke: M(P.woodLight), hub: tr ?? M(P.brass), paddles: 12, inner: true, beads: 4, beadColor: cloth, beadR: 0.6 });
  else wheel(wg, WR, { spokes: 12, rim: M(SILVER, { rough: 0.3 }), spoke: M(SILVER, { rough: 0.3 }), hub: M(P.gold), inner: true, beads: 12, beadColor: 0xfff0e0, beadR: 0.82, glowRim: 0xfff0e0 });
  if (tr && t === 4) add(wg, tor(WR + 0.03, 0.015, 6, 32), tr, [0, 0, 0.03]);
  // props by tier
  if (t <= 2) add(g, box(0.18, 0.18, 0.18, 0.03), M(P.woodLight), [-W / 2 - 0.12, (t === 1 ? 0.09 : 0.16) + 0.09, D / 2 - 0.05], { rot: [0, 0.4, 0] });
  if (t >= 2 && t <= 4) lantern(g, [-W / 2 - 0.1, t >= 4 ? 0.2 : 0.16, D / 2 + 0.14], 1.3, P.glass, frameCol(t));
  if (t >= 3 && t <= 4) { // cloth bolts drying (neutral, roof mask)
    const cx = -W / 2 - 0.36;
    for (const s of [-1, 1]) add(g, cyl(0.025, 0.03, 0.8, 6), M(P.woodDark), [cx, 0.4, D / 2 - 0.1 + s * 0.3]);
    add(g, cyl(0.008, 0.008, 0.62, 4), M(0xfff6e8), [cx, 0.76, D / 2 - 0.1], { rot: [Math.PI / 2, 0, 0] });
    for (let i = 0; i < 3; i++) add(g, box(0.02, 0.28, 0.15, 0.005), M(i === 1 ? 0xc9c0dc : NEUTRAL), [cx, 0.6, D / 2 - 0.3 + i * 0.2], { roof: true });
  }
  return split(root, opt);
}

// ------------------------------------------------------------- Dream Post
function clockFace(parent, pos, r, ry, frame, lit) {
  const c = grp(parent, pos, [0, ry, 0]);
  add(c, cyl(r, r, 0.02, 24), lit ? G(0xfff2d0, 1.2) : M(0xfffaf0), [0, 0, 0], { rot: [Math.PI / 2, 0, 0], glow: lit ? 0.8 : 0 });
  add(c, tor(r + 0.005, r * 0.14, 6, 24), frame, [0, 0, 0.01]);
  add(c, box(r * 0.1, r * 0.65, 0.01, 0), M(P.ink), [0, r * 0.28, 0.016]); add(c, box(r * 0.5, r * 0.1, 0.01, 0), M(P.ink), [r * 0.22, 0, 0.016]);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; add(c, box(r * 0.08, r * 0.18, 0.01, 0), M(P.ink), [Math.sin(a) * r * 0.78, Math.cos(a) * r * 0.78, 0.016], { rot: [0, 0, -a] }); }
}
function balloon(parent, pos, s, col, stripe, tr) {
  const bal = grp(parent, pos); bal.scale.setScalar(s);
  add(bal, sph(0.36, 24, 18), M(col), [0, 0, 0], { scale: [1, 1.15, 1] });
  for (let i = 0; i < 8; i++) add(bal, sph(0.362, 24, 18, i * TAU / 8, TAU / 16), M(stripe), [0, 0, 0], { scale: [1, 1.15, 1] });
  if (tr) add(bal, tor(0.36, 0.02, 6, 32), tr, [0, -0.05, 0], { rot: [Math.PI / 2, 0, 0] });
  add(bal, cone(0.12, 0.12, 12), M(col), [0, -0.44, 0], { rot: [Math.PI, 0, 0] });
  for (let i = 0; i < 4; i++) { const a = i * TAU / 4 + 0.4; add(bal, cyl(0.004, 0.004, 0.3, 4), M(0xd8c098), [Math.cos(a) * 0.08, -0.6, Math.sin(a) * 0.08]); }
  add(bal, cyl(0.1, 0.08, 0.1, 10), M(P.woodLight), [0, -0.78, 0]);
  add(bal, box(0.1, 0.06, 0.07, 0.01), G(0xfffaf0, 0.5), [0, -0.71, 0], { glow: 0.4 });
  return bal;
}
function paperBird(parent, pos, s, ry) {
  const b = grp(parent, pos, [0, ry, 0]); b.scale.setScalar(s);
  const m = M(0xfffaf0, { em: 0xfff6e0, ei: 0.3 });
  add(b, extrude(shape([[0, 0], [0.2, 0.0], [0.05, 0.03]]), 0.005, 0), m, [-0.08, 0, 0], { glow: 0.3 });
  for (const sz of [-1, 1]) add(b, extrude(shape([[0, 0], [0.12, 0], [0.02, 0.14]]), 0.005, 0), m, [-0.04, 0.01, sz * 0.04], { rot: [sz * -1.1, 0, 0], glow: 0.3 });
}
function tower(parent, x, z, tw, h, wall, tim, tr, o = {}) {
  add(parent, box(tw, h, tw, 0.03), M(wall), [x, h / 2, z]);
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(parent, box(0.06, h, 0.06, 0.01), tim, [x + sx * tw / 2, h / 2, z + sz * tw / 2]);
  for (let k = 1; k * 0.55 < h - 0.4; k++) {
    add(parent, box(tw + 0.05, 0.05, tw + 0.05, 0.01), tr ?? tim, [x, k * 0.55, z]);
    window_(parent, [x, k * 0.55 - 0.25, z + tw / 2 + 0.012], 0.12, 0.17, tr ?? tim);
    window_(parent, [x + tw / 2 + 0.012, k * 0.55 - 0.25, z], 0.12, 0.17, tr ?? tim, Math.PI / 2);
  }
  if (o.cap !== false) { add(parent, box(tw + 0.1, 0.06, tw + 0.1, 0.015), tr ?? tim, [x, h + 0.03, z]); add(parent, cone(tw * 0.8, o.capH ?? 0.5, 4), M(0x5a78c8), [x, h + 0.06 + (o.capH ?? 0.5) / 2, z], { rot: [0, Math.PI / 4, 0] }); }
}
export function dreamPostT(opt) {
  const t = opt.tier ?? 1; const { root, g } = scaled(t);
  const navy = 0x3c4a8c, red = 0xd2606a, BLUE = 0x5a78c8;
  const tr = trimMat(t), brass = M(P.brass), navyM = M(navy);
  let top, w, d, eaves;
  if (t === 1) { // a wooden kiosk with one mail slot
    w = 0.78; d = 0.66;
    ({ top } = house(g, { w, d, h: 0.62, rh: 0.36, wall: P.woodLight, timber: P.woodDark, stone: P.woodDark, windows: [], sideWindows: [0], chimney: false, doorX: -0.2, doorColor: P.wood, roof: 0x8a6a58 }));
    eaves = 0.76;
    add(g, box(0.26, 0.14, 0.04, 0.02), M(P.woodDark), [0.16, 0.5, d / 2 + 0.02]);
    add(g, box(0.18, 0.03, 0.02, 0.005), M(P.ink), [0.16, 0.5, d / 2 + 0.045]);
    add(g, box(0.2, 0.012, 0.012, 0.003), brass, [0.16, 0.522, d / 2 + 0.05]);
    add(g, box(0.07, 0.05, 0.01, 0.003), M(0xfffaf0), [0.16, 0.555, d / 2 + 0.045], { rot: [0, 0, 0.15] });
    // a hand-painted envelope on a board
    add(g, box(0.36, 0.14, 0.03, 0.01), M(P.woodDark), [0, eaves - 0.1, d / 2 + 0.04]);
    add(g, box(0.15, 0.09, 0.01, 0.005), M(0xfffaf0), [0, eaves - 0.1, d / 2 + 0.06]);
  } else if (t === 2) { // a post office with a clock and a flag
    w = 1.05; d = 0.86;
    ({ top } = house(g, { w, d, h: 0.85, rh: 0.46, wall: 0xe8ecff, timber: navy, stone: P.stone, windows: [0.26], sideWindows: [-0.15, 0.2], chimney: false, doorX: -0.26, doorColor: red, roof: BLUE }));
    eaves = 0.99;
  } else { // two storeys from t3, a little wider each tier
    w = [1.2, 1.28, 1.4][t - 3]; d = [0.95, 1.0, 1.08][t - 3];
    const b0 = t >= 4 ? 0.06 : 0;
    if (t >= 4) add(g, box(w + 0.32, 0.06, d + 0.32, 0.02), M(P.stoneDark), [0, 0.03, 0]);
    // ground storey
    add(g, box(w + 0.08, 0.14, d + 0.08, 0.03), M(t >= 4 ? P.stoneLight : P.stone), [0, b0 + 0.07, 0]);
    const h0 = 0.8, y0 = b0 + 0.14;
    add(g, box(w, h0, d, 0.02), M(0xe8ecff), [0, y0 + h0 / 2, 0]);
    for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, box(0.07, h0, 0.07, 0.015), tr ?? navyM, [sx * w / 2, y0 + h0 / 2, sz * d / 2]);
    add(g, box(w + 0.08, 0.07, d + 0.08, 0.015), tr ?? navyM, [0, y0 + h0, 0]);
    for (const wx of [w * 0.28]) window_(g, [wx, y0 + h0 * 0.5, d / 2 + 0.015], t >= 4 ? 0.22 : 0.18, t >= 4 ? 0.3 : 0.24, tr ?? navyM);
    for (const wz of [-d * 0.2, d * 0.22]) window_(g, [w / 2 + 0.015, y0 + h0 * 0.5, wz], 0.18, 0.24, tr ?? navyM, Math.PI / 2);
    const ds = new T.Shape(); ds.moveTo(-0.13, 0); ds.lineTo(0.13, 0); ds.lineTo(0.13, 0.28); ds.absarc(0, 0.28, 0.13, 0, Math.PI, false); ds.lineTo(-0.13, 0);
    add(g, extrude(ds, 0.04, 0.008), M(red), [-w * 0.22, y0, d / 2 + 0.01]);
    if (tr) add(g, tor(0.16, 0.022, 6, 16, Math.PI), tr, [-w * 0.22, y0 + 0.28, d / 2 + 0.04]);
    const y1 = y0 + h0 + 0.035;
    ({ top } = house(g, { y: y1 - 0.1, w: w - 0.12, d: d - 0.08, h: 0.6, rh: 0.46 + (t - 3) * 0.04, wall: 0xdfe4ff, timber: navy, stone: navy, windows: [-(w - 0.12) * 0.22, (w - 0.12) * 0.22], sideWindows: [-0.15, 0.2], chimney: false, door: false, roof: BLUE }));
    if (tr) rimRect(g, w - 0.04, d, y1 - 0.1 + 0.14 + 0.6 + 0.03, tr, 0.04);
    eaves = y1;
  }
  // the envelope sign (t2+)
  if (t >= 2) {
    const sg = grp(g, [t === 2 ? 0.05 : w * 0.05, eaves - 0.08, d / 2 + 0.03]); sg.scale.setScalar(t >= 3 ? 1.15 : 1);
    add(sg, box(0.5, 0.2, 0.04, 0.02), navyM, [0, 0, 0]);
    if (tr) add(sg, box(0.54, 0.24, 0.02, 0.02), tr, [0, 0, -0.02]);
    add(sg, box(0.22, 0.13, 0.02, 0.01), M(0xfffaf0), [0, 0, 0.03]);
    add(sg, box(0.16, 0.015, 0.01, 0), M(red), [0, 0.02, 0.045], { rot: [0, 0, 0.5] }); add(sg, box(0.16, 0.015, 0.01, 0), M(red), [0, 0.02, 0.045], { rot: [0, 0, -0.5] });
  }
  // the clock (t2-t3): on the +X gable; the tower carries it from t5
  if (t >= 2 && t <= 4) clockFace(g, [w / 2 - (t === 2 ? 0 : 0.06) + 0.012, top - 0.24, 0], 0.11 + (t - 2) * 0.015, Math.PI / 2, tr ?? brass, t >= 4);
  // the flag on the ridge (t2+)
  if (t >= 2 && t <= 3) banner(g, [-(w / 2) + 0.15, top - 0.02, 0], 0.55, red, { flag: true, fl: 0.3, fw: 0.18, finial: brass });
  // a red pillar box out front (t2+)
  if (t >= 2) {
    const mx = w / 2 - 0.05, mz = d / 2 + 0.24;
    add(g, box(0.2, 0.3, 0.17, 0.04), M(red), [mx, 0.15, mz]);
    add(g, cyl(0.1, 0.1, 0.17, 14), M(red), [mx, 0.3, mz], { rot: [Math.PI / 2, 0, 0] });
    add(g, box(0.13, 0.02, 0.02, 0.005), M(P.ink), [mx, 0.24, mz + 0.09]);
    if (tr) add(g, tor(0.102, 0.014, 6, 16, Math.PI), tr, [mx, 0.3, mz + 0.085]);
  }
  // t3+: the sorting tower at the back-left, with a pneumatic tube running
  // off to the right (towards the houses) carrying glowing capsules
  let towerTop = 0;
  const tx = -w / 2 + 0.1, tz = -d / 2 + 0.05, tw = t >= 5 ? 0.6 : 0.5;
  if (t >= 3) {
    const th = t === 3 ? top + 0.35 : t === 4 ? top + 0.2 : top + 0.75;
    tower(g, tx, tz, tw, th, t >= 5 ? 0xdfe4ff : 0xe8ecff, navyM, tr, { cap: t !== 4, capH: t >= 5 ? 0.9 : 0.55 });
    towerTop = th;
    // the tube: leaves the tower high up, arcs over the roof and away to the right
    const ty = th - 0.3, tubeM = tr ?? brass;
    const pts = [[tx + tw / 2, ty, tz + 0.1], [0, ty + 0.15, -d * 0.2], [w / 2 + 0.3, ty - 0.1, 0.1], [w / 2 + 0.75, 0.9, 0.7], [w / 2 + 0.85, 0.3, 0.95]];
    add(g, tube(pts, 0.05, 48), G(0xcfe0ff, 0.25), [0, 0, 0], { glow: 0.15 });
    const cv = new T.CatmullRomCurve3(pts.map(q => new T.Vector3(...q)));
    for (let k = 0; k <= 8; k++) { const q = cv.getPointAt(k / 8), tg = cv.getTangentAt(k / 8); const r = add(g, tor(0.056, 0.014, 6, 14), tubeM, [q.x, q.y, q.z]); r.quaternion.setFromUnitVectors(new T.Vector3(0, 0, 1), tg); }
    for (const k of [0.3, 0.62]) { const q = cv.getPointAt(k), tg = cv.getTangentAt(k); const c = add(g, cap(0.035, 0.06, 4, 10), G(0xffd27a, 1.6), [q.x, q.y, q.z], { glow: true }); c.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), tg); }
    add(g, box(0.16, 0.3, 0.16, 0.02), tubeM, [w / 2 + 0.85, 0.15, 0.95]); // the tube's post at the street end
  }
  // t4: the balloon dock on the tower: a deck, a mast and balloons lifting off
  if (t >= 4) {
    const dy = towerTop, dk = tw + 0.4;
    if (t === 4) {
      add(g, box(dk, 0.06, dk, 0.015), M(P.woodLight), [tx, dy + 0.03, tz]);
      for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, cyl(0.015, 0.015, 0.2, 6), tr, [tx + sx * dk / 2, dy + 0.13, tz + sz * dk / 2]);
      rimRect(g, dk, dk, dy + 0.22, tr, 0.025);
      add(g, cyl(0.03, 0.04, 0.9, 8), navyM, [tx, dy + 0.45, tz]);
      add(g, sph(0.05, 10, 8), G(0xffd27a, 1.5), [tx, dy + 0.93, tz], { glow: true });
    }
    // one moored at the dock, two lifting off with deliveries
    const bx = tx, by = t === 4 ? dy + 1.05 : top + 0.5;
    if (t === 4) balloon(g, [bx + 0.35, by, tz + 0.1], 0.85, 0xffb8d8, 0xfff0f6, tr);
    balloon(g, [bx + (t === 4 ? -0.15 : 1.6), by + (t === 4 ? 0.85 : 0.9), tz - 0.1], 0.62, 0x8fc9ff, 0xe8f4ff, tr);
    balloon(g, [bx + (t === 4 ? 0.85 : 2.0), by + (t === 4 ? 0.55 : 0.45), tz + 0.4], 0.5, 0xffd27a, 0xfff6d8, tr);
  }
  // t5: the Grand Post's lit clock tower, a spire with the moon crystal,
  // paper birds circling and an aura of light at the door
  if (t >= 5) {
    for (const [dx, dz, ry] of [[0, tw / 2 + 0.012, 0], [tw / 2 + 0.012, 0, Math.PI / 2]]) clockFace(g, [tx + dx, towerTop - 0.28, tz + dz], 0.2, ry, tr, true);
    moonCrystal(g, [tx, towerTop + 0.06 + 0.85, tz], 1.0);
    const r = rng(23);
    for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + 0.3; const R = 0.75 + r() * 0.25; paperBird(g, [tx + Math.cos(a) * R, towerTop - 0.2 + r() * 0.9, tz + Math.sin(a) * R], 1.1, -a + Math.PI / 2); }
    banner(g, [w / 2 + 0.35, 0, -d / 2 + 0.05], eaves + 0.6, 0x8fc9ff, { trim: tr, finial: tr });
    banner(g, [-w / 2 - 0.35, 0, d / 2 - 0.1], eaves + 0.4, 0xffa8d2, { trim: tr, finial: tr });
    for (const sx of [-1, 1]) { const x = sx * (w / 2 + 0.24), z = d / 2 + 0.36; add(g, cyl(0.02, 0.025, 0.55, 8), M(P.gold), [x, 0.275, z]); lantern(g, [x, 0.55, z], 1.2, P.glass, P.gold); }
    motes(g, [tx, 0, tz], 0.6, 8, towerTop, towerTop + 1.2, 0xfff0d0, 17);
  }
  // parcels and a lantern
  add(g, box(0.2, 0.14, 0.18, 0.02), M(P.woodLight), [-w / 2 - 0.12, 0.07, d / 2 - 0.05], { rot: [0, 0.3, 0] });
  if (t >= 2) add(g, box(0.15, 0.11, 0.14, 0.02), M(0xe8c878), [-w / 2 - 0.12, 0.195, d / 2 - 0.05], { rot: [0, -0.2, 0] });
  if (t >= 3) add(g, box(0.18, 0.12, 0.16, 0.02), M(0xc9b4f0), [-w / 2 - 0.1, 0.06, d / 2 + 0.2], { rot: [0, 0.6, 0] });
  if (t >= 2 && t <= 4) lantern(g, [w / 2 - 0.32, t >= 4 ? 0.2 : 0.14, d / 2 + 0.2], 1.25, P.glass, frameCol(t));
  if (t === 1) lantern(g, [w / 2 + 0.1, 0.0, d / 2 + 0.12], 1.0);
  return root;
}

// ------------------------------------------- small props between tiers
// A new thing every 5 levels: placed round a building's base by the game.
export function tierProp(opt) {
  const g = new T.Group(); const k = opt.kind;
  const wood = M(P.wood), woodD = M(P.woodDark), woodL = M(P.woodLight);
  if (k === 'flag') { banner(g, [0, 0, 0], 1.0, 0x8fc9ff, { flag: true, fl: 0.42, fw: 0.26, finial: M(P.gold) }); add(g, cyl(0.07, 0.09, 0.06, 10), M(P.stone), [0, 0.03, 0]); }
  if (k === 'lamp') { add(g, cyl(0.08, 0.1, 0.08, 10), M(P.stone), [0, 0.04, 0]); add(g, cyl(0.025, 0.03, 0.75, 8), M(P.iron), [0, 0.45, 0]); add(g, box(0.2, 0.025, 0.025, 0.006), M(P.iron), [0.08, 0.8, 0]); lantern(g, [0.17, 0.6, 0], 1.3); add(g, cyl(0.006, 0.006, 0.08, 4), M(P.iron), [0.17, 0.77, 0]); }
  if (k === 'flowerbox') { add(g, box(0.5, 0.16, 0.22, 0.03), wood, [0, 0.08, 0]); for (const s of [-1, 1]) add(g, box(0.52, 0.03, 0.03, 0.006), woodD, [0, 0.12, s * 0.11]); add(g, box(0.46, 0.02, 0.18, 0.005), M(0x5a4a40), [0, 0.165, 0]); const f = grp(g, [0, 0.16, 0]); flowers(f, 14, 0.2, 7); }
  if (k === 'weathervane') {
    add(g, cyl(0.08, 0.1, 0.08, 10), M(P.stone), [0, 0.04, 0]); add(g, cyl(0.018, 0.022, 1.0, 8), M(P.iron), [0, 0.55, 0]);
    for (const a of [0, Math.PI / 2]) add(g, box(0.36, 0.015, 0.015, 0), M(P.iron), [0, 0.78, 0], { rot: [0, a, 0] });
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; add(g, sph(0.025, 8, 6), M(P.gold), [Math.cos(a) * 0.18, 0.78, Math.sin(a) * 0.18]); }
    const v = grp(g, [0, 0.95, 0], [0, deg(30), 0]);
    add(v, box(0.5, 0.02, 0.02, 0), M(P.gold), [0, 0, 0]);
    add(v, cone(0.05, 0.1, 4), M(P.gold), [0.28, 0, 0], { rot: [0, 0, -Math.PI / 2] });
    add(v, extrude(crescent(0.11), 0.02, 0.004), M(P.gold), [-0.2, 0.06, 0]);
    add(g, sph(0.035, 10, 8), M(P.gold), [0, 1.06, 0]);
  }
  if (k === 'bunting') {
    for (const s of [-1, 1]) { add(g, cyl(0.025, 0.03, 0.9, 8), woodD, [s * 0.5, 0.45, 0]); add(g, sph(0.035, 8, 6), M(P.gold), [s * 0.5, 0.92, 0]); }
    const pts = Array.from({ length: 11 }, (_, i) => { const u = i / 10; return [-0.5 + u, 0.85 - Math.sin(u * Math.PI) * 0.16, 0]; });
    add(g, tube(pts, 0.006, 20), M(0xfff6e8));
    const C = [0xffa8d2, 0x8fc9ff, 0xffd27a, 0xa8e6a1, 0xd3b5ff];
    for (let i = 1; i < 10; i++) { const [x, y] = pts[i]; add(g, extrude(shape([[-0.04, 0], [0.04, 0], [0, -0.1]]), 0.008, 0), M(C[i % 5]), [x, y - 0.005, 0]); }
  }
  if (k === 'bench') {
    for (const s of [-1, 1]) { add(g, box(0.05, 0.2, 0.2, 0.01), M(P.iron), [s * 0.28, 0.1, 0]); add(g, box(0.05, 0.25, 0.04, 0.01), M(P.iron), [s * 0.28, 0.32, -0.09]); }
    for (let i = 0; i < 3; i++) add(g, box(0.68, 0.03, 0.06, 0.008), i % 2 ? woodL : wood, [0, 0.21, -0.07 + i * 0.07]);
    for (let i = 0; i < 2; i++) add(g, box(0.68, 0.06, 0.025, 0.008), wood, [0, 0.3 + i * 0.1, -0.1]);
  }
  if (k === 'scaffold') {
    // tier-up show: poles, ledgers, braces and planks round a 1.4-unit plot
    const W = 1.3, D = 1.05, H = 1.5, pole = woodD, plank = woodL;
    for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 1], [0, -1]]) add(g, cyl(0.03, 0.03, H, 6), pole, [sx * W / 2, H / 2, sz * D / 2]);
    for (const y of [0.5, 1.0, 1.45]) { for (const s of [-1, 1]) { add(g, cyl(0.02, 0.02, W, 6), pole, [0, y, s * D / 2], { rot: [0, 0, Math.PI / 2] }); add(g, cyl(0.02, 0.02, D, 6), pole, [s * W / 2, y, 0], { rot: [Math.PI / 2, 0, 0] }); } }
    for (const y of [0.52, 1.02]) for (let i = 0; i < 3; i++) add(g, box(W + 0.1, 0.03, 0.07, 0.006), plank, [0, y, D / 2 + 0.03 - i * 0.08]);
    for (const y of [0.52, 1.02]) for (let i = 0; i < 3; i++) add(g, box(0.07, 0.03, D + 0.1, 0.006), plank, [W / 2 + 0.03 - i * 0.08, y, 0]);
    for (const s of [-1, 1]) { add(g, cyl(0.014, 0.014, Math.hypot(W / 2, 0.5), 5), pole, [s * W / 4, 0.25, D / 2 + 0.02], { rot: [0, 0, s * Math.atan2(W / 2, 0.5)] }); add(g, cyl(0.014, 0.014, Math.hypot(D, 0.5), 5), pole, [W / 2 + 0.02, 0.75, 0], { rot: [s * Math.atan2(D, 0.5), 0, 0] }); }
    // a dust sheet hanging on the front, and a bucket on a rope
    add(g, box(0.5, 0.42, 0.012, 0.004), M(0xe8e0f0), [-W * 0.22, 1.22, D / 2 + 0.035]);
    add(g, cyl(0.006, 0.006, 0.4, 4), M(0xd8c098), [W * 0.3, 1.25, D / 2 + 0.05]);
    bucket(g, [W * 0.3, 1.0, D / 2 + 0.05], 0.8);
    add(g, box(0.2, 0.12, 0.16, 0.02), woodL, [-W / 2 - 0.15, 0.06, D / 2 - 0.1], { rot: [0, 0.4, 0] });
  }
  return g;
}

export const TIERS = { moonWellT, loomWorkshopT, dreamPostT, tierProp };
