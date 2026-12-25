// Dreamloom 1.8: Dream Street, round B. The Wish Fountain with its sleepy
// frog, the Lullaby Bandstand with its firefly band, and Baker Bun's Pillow
// Bakery. Procedural, written for Dreamloom. As in venues.js everything
// faces the camera: front is +Z before the 45 degree turn.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, extrude, star, crescent, lathe, lantern, deg } from './kit.js';

const SKIN = 0xffdcc0;
function stage() { const root = new T.Group(); return [root, grp(root, [0, 0, 0], [0, deg(45), 0])]; }
function eyes(g, x, y, z, r, shut) {
  for (const e of [-1, 1]) {
    if (shut) add(g, tor(r * 1.5, r * 0.42, 5, 10, Math.PI), M(P.ink), [e * x, y, z], { rot: [0, 0, Math.PI] });
    else add(g, sph(r, 10, 8), M(P.ink), [e * x, y, z]);
  }
}

// ------------------------------------------------------------ the fountain
function frog(parent, pos, awake, s = 1) {
  const g = grp(parent, pos); g.scale.setScalar(s); const c = M(0x5ccf7a), d = M(0x3fae62);
  add(g, sph(0.2, 20, 14), c, [0, 0.16, 0], { scale: [1.15, 0.85, 1] });
  add(g, sph(0.13, 16, 12), M(0xd8f7c8), [0, 0.13, 0.1], { scale: [1, 0.8, 0.8] });
  add(g, sph(0.17, 20, 14), c, [0, 0.36, 0.04], { scale: [1.2, 0.8, 1] });
  for (const e of [-1, 1]) {
    add(g, sph(0.065, 14, 10), c, [e * 0.11, 0.47, 0.07]);
    if (awake) { add(g, sph(0.05, 12, 10), M(0xffffff), [e * 0.11, 0.48, 0.105]); add(g, sph(0.027, 8, 6), M(P.ink), [e * 0.11, 0.48, 0.15]); }
    else add(g, tor(0.036, 0.01, 5, 10, Math.PI), M(P.ink), [e * 0.11, 0.47, 0.135], { rot: [0, 0, Math.PI] });
    add(g, sph(0.09, 12, 8), d, [e * 0.2, 0.08, 0.02], { scale: [0.8, 0.8, 1.3] });
    add(g, sph(0.03, 8, 6), M(0xff9ab0), [e * 0.15, 0.35, 0.17]);
  }
  add(g, tor(0.07, 0.011, 5, 14, Math.PI), M(P.ink), [0, 0.345, 0.205], { rot: [0, 0, Math.PI] });
  if (awake) for (let i = 0; i < 5; i++) add(g, cone(0.03, 0.09, 6), G(0xffd23a, 0.8), [Math.cos(i * 1.257) * 0.075, 0.54, 0.02 + Math.sin(i * 1.257) * 0.06]);
  else { add(g, cone(0.12, 0.24, 14), M(0x5a78e0), [0.02, 0.58, 0], { rot: [0, 0, -0.35] }); add(g, sph(0.04, 8, 6), M(0xffffff), [0.1, 0.68, 0]); }
}
function fountain(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage();
  const R = [0.78, 0.9, 1.0][t - 1], stone = M([0x9a93b8, 0xb8aee0, 0xd8cdf6][t - 1]), rim = M(t > 1 ? P.gold : 0xc8c0de);
  add(g, cyl(R + 0.16, R + 0.22, 0.1, 40), M(0x6a5f80), [0, 0.05, 0]);
  add(g, lathe([[R - 0.1, 0.1], [R + 0.06, 0.1], [R + 0.1, 0.34], [R - 0.04, 0.36], [R - 0.08, 0.2], [0, 0.2]], 44), stone);
  add(g, tor(R + 0.02, 0.06, 10, 48), rim, [0, 0.37, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, cyl(R - 0.05, R - 0.05, 0.02, 40), G(0x58b8ff, on ? 0.9 : 0.45), [0, 0.3, 0], { glow: on ? 0.5 : 0.2 });
  const top = 0.72 + t * 0.2;
  add(g, cyl(0.1, 0.16, top - 0.2, 18), stone, [0, 0.2 + (top - 0.2) / 2, 0]);
  add(g, lathe([[0, 0], [0.14, 0], [0.42, 0.14], [0.44, 0.19], [0.36, 0.17], [0, 0.1]], 32), stone, [0, top - 0.06, 0]);
  add(g, cyl(0.36, 0.36, 0.02, 28), G(0x7ad0ff, 0.9), [0, top + 0.08, 0], { glow: 0.4 });
  if (t > 2) { add(g, cyl(0.06, 0.09, 0.3, 14), stone, [0, top + 0.22, 0]); add(g, lathe([[0, 0], [0.08, 0], [0.24, 0.09], [0, 0.07]], 24), stone, [0, top + 0.34, 0]); }
  const hy = top + (t > 2 ? 0.62 : 0.34);
  add(g, extrude(star(0.2, 0.092), 0.09, 0.025), G(0xffd84a, on ? 1.3 : 0.5), [0, hy, 0], { glow: on ? 1 : 0.35 });
  // falling water
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4 + 0.2; for (let k = 0; k < 5; k++) { const f = k / 4; add(g, sph(0.034 - k * 0.003, 8, 6), G(0xbfeaff, 0.9), [Math.cos(a) * (0.42 + f * 0.17), top + 0.1 - f * f * (top - 0.24), Math.sin(a) * (0.42 + f * 0.17)], { glow: 0.35 }); } }
  // coins, more with every look
  for (let i = 0; i < 5 + t * 4; i++) { const a = i * 2.4, r = 0.3 + ((i * 37) % 40) / 100; add(g, cyl(0.07, 0.07, 0.022, 16), G(0xffc93a, 0.35), [Math.cos(a) * r, 0.325, Math.sin(a) * r], { rot: [0.25, i, 0.2] }); }
  if (on) for (const [x, y, z] of [[-0.55, 0.95, 0.4], [0.62, 1.05, 0.25], [0.15, 0.75, 0.75], [-0.3, 1.35, 0.2]]) add(g, extrude(star(0.085, 0.036), 0.03, 0.008), G(0xfff2a0, 1.5), [x, y, z], { glow: 1 });
  frog(g, [R * 0.62, 0.36, R * 0.62], on, 1.05 + t * 0.06);
  if (t > 1) for (const s of [-1, 1]) lantern(g, [s * (R + 0.2), 0, 0.35], 1.5);
  return root;
}

// ----------------------------------------------------------- the bandstand
function firefly(parent, pos, tool, on, s = 1) {
  const g = grp(parent, pos); g.scale.setScalar(s);
  add(g, sph(0.13, 16, 12), G(0xffe060, on ? 1.4 : 0.35), [0, 0.13, -0.02], { glow: on ? 1 : 0.25, scale: [1, 1.1, 1] });
  add(g, sph(0.11, 16, 12), M(0x4a3a78), [0, 0.31, 0]);
  eyes(g, 0.042, 0.32, 0.1, 0.017, !on);
  for (const e of [-1, 1]) {
    add(g, sph(0.13, 12, 8), M(0xd8f4ff), [e * 0.15, 0.27, -0.08], { scale: [0.8, 1, 0.12], rot: [0, 0, -e * 0.5] });
    add(g, cyl(0.007, 0.007, 0.14, 5), M(0x4a3a78), [e * 0.05, 0.45, 0], { rot: [0, 0, -e * 0.35] });
    add(g, sph(0.024, 8, 6), G(0xffe060, 1), [e * 0.075, 0.52, 0], { glow: 0.7 });
  }
  if (tool === 'horn') { add(g, cone(0.1, 0.24, 14), M(P.gold), [0.03, 0.24, 0.24], { rot: [-Math.PI / 2, 0, 0] }); }
  if (tool === 'drum') { add(g, cyl(0.16, 0.16, 0.15, 20), M(0xe0486a), [0, 0.09, 0.24]); add(g, cyl(0.165, 0.165, 0.02, 20), M(0xfff0d8), [0, 0.17, 0.24]); }
  if (tool === 'fiddle') { add(g, sph(0.09, 14, 10), M(0xb0602a), [0.1, 0.2, 0.15], { scale: [0.8, 1.2, 0.4], rot: [0, 0, 0.6] }); add(g, box(0.02, 0.26, 0.02, 0), M(P.woodDark), [0.0, 0.33, 0.17], { rot: [0, 0, 0.6] }); }
}
function note(g, x, y, z, s, c) { add(g, sph(0.06 * s, 10, 8), G(c, 1.2), [x, y, z], { glow: 1, scale: [1.2, 0.9, 1] }); add(g, box(0.02 * s, 0.2 * s, 0.02 * s, 0), G(c, 1.2), [x + 0.055 * s, y + 0.1 * s, z], { glow: 1 }); add(g, box(0.08 * s, 0.03 * s, 0.02 * s, 0), G(c, 1.2), [x + 0.09 * s, y + 0.19 * s, z], { glow: 1, rot: [0, 0, -0.4] }); }
function bandstand(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage();
  const R = [0.85, 0.98, 1.1][t - 1], H = [1.5, 1.6, 1.72][t - 1], fy = 0.26, pole = M(t > 1 ? 0xffffff : P.woodLight);
  add(g, cyl(R + 0.14, R + 0.2, 0.1, 8), M(0x6a5f80), [0, 0.05, 0]);
  add(g, cyl(R + 0.02, R + 0.08, 0.2, 8), M([0xb98a5e, 0x4c7fd8, 0x4456c4][t - 1]), [0, 0.17, 0]);
  add(g, cyl(R, R, 0.03, 8), M(P.woodLight), [0, fy + 0.01, 0]);
  add(g, box(0.5, 0.12, 0.22, 0.02), M(P.wood), [0, 0.07, R + 0.12]);
  const a0 = Math.PI / 8;
  for (let i = 0; i < 8; i++) {
    const a = a0 + i * Math.PI / 4, x = Math.cos(a) * R * 0.95, z = Math.sin(a) * R * 0.95;
    if (!(z > R * 0.6)) add(g, cyl(0.035, 0.045, H, 10), pole, [x, fy + H / 2, z]);
    // a low rail behind and beside, open to the front
    if (Math.sin(a + Math.PI / 8) < 0.6 || Math.abs(Math.cos(a + Math.PI / 8)) > 0.8) { const b = a + Math.PI / 4, x2 = Math.cos(b) * R * 0.95, z2 = Math.sin(b) * R * 0.95; add(g, box(Math.hypot(x2 - x, z2 - z), 0.035, 0.035, 0), pole, [(x + x2) / 2, fy + 0.24, (z + z2) / 2], { rot: [0, -Math.atan2(z2 - z, x2 - x), 0] }); }
  }
  // roof: eight stripes of a parasol
  const ry = fy + H, rh = 0.42 + t * 0.07, c1 = opt.roofColor ?? 0x3f7de0;
  for (let i = 0; i < 8; i++) { const seg = new T.ConeGeometry(R + 0.02, rh, 4, 1, false, a0 + i * Math.PI / 4, Math.PI / 4); add(g, seg, M(i % 2 ? 0xfff0e0 : c1), [0, ry + rh / 2, 0], i % 2 ? {} : { roof: true }); }
  add(g, tor(R - 0.02, 0.035, 8, 40), M(P.gold), [0, ry + 0.01, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 16; i++) { const a = i * Math.PI / 8; add(g, sph(0.045, 8, 6), G([0xffe08a, 0xff9ac8, 0x9adcff][i % 3], on ? 1.6 : 0.4), [Math.cos(a) * R, ry - 0.05, Math.sin(a) * R], { glow: on ? 1 : 0.2 }); }
  add(g, extrude(crescent(0.17, 0.8, 0.5), 0.06, 0.02), G(0xffe070, 1), [0, ry + rh + 0.13, 0], { glow: 1 });
  // the band: one more player with every look
  firefly(g, [0, fy + 0.03, 0.62], 'fiddle', on, 1.5);
  firefly(g, [-0.5, fy + 0.03, 0.34], 'horn', on, 1.35); if (t > 1) firefly(g, [0.5, fy + 0.03, 0.34], 'drum', on, 1.35);
  if (t > 2) { firefly(g, [0, fy + 0.3, 0.0], 'horn', on, 1.2); for (const s of [-1, 1]) lantern(g, [s * (R + 0.3), 0, 0.5], 1.6); }
  if (on) { note(g, -0.95, 1.25, 0.5, 1.5, 0xffe070); note(g, 0.95, 1.0, 0.6, 1.3, 0xff9ac8); note(g, 1.05, 1.65, 0.2, 1.1, 0x9adcff); note(g, -0.75, 0.75, 0.9, 1.1, 0xb8f0a0); }
  return root;
}

// -------------------------------------------------------------- the bakery
function bun(g, x, y, z, s = 1, face = false) {
  add(g, sph(0.12 * s, 18, 12), M(0xffc880), [x, y + 0.055 * s, z], { scale: [1.2, 0.75, 1] });
  add(g, sph(0.105 * s, 16, 10), M(0xffffff), [x, y + 0.1 * s, z], { scale: [1.05, 0.5, 0.9] });
  if (face) { for (const e of [-1, 1]) add(g, tor(0.022 * s, 0.006 * s, 5, 8, Math.PI), M(P.ink), [x + e * 0.045 * s, y + 0.065 * s, z + 0.118 * s], { rot: [0, 0, Math.PI] }); }
}
function baker(parent, pos, s = 1) {
  const g = grp(parent, pos); g.scale.setScalar(s);
  add(g, sph(0.22, 20, 14), M(0xffffff), [0, 0.2, 0], { scale: [1, 1.05, 0.9] });
  add(g, sph(0.16, 20, 14), M(SKIN), [0, 0.5, 0]); eyes(g, 0.055, 0.52, 0.145, 0.02);
  add(g, sph(0.035, 8, 6), M(0xff9a80), [0, 0.48, 0.16]); add(g, sph(0.075, 12, 8), M(0x8a5030), [0, 0.44, 0.13], { scale: [1.5, 0.45, 0.5] });
  add(g, cyl(0.12, 0.12, 0.1, 16), M(0xffffff), [0, 0.65, 0]); for (const [x, z] of [[-0.08, 0], [0.08, 0], [0, 0.07], [0, -0.06]]) add(g, sph(0.1, 12, 10), M(0xffffff), [x, 0.75, z]);
  for (const e of [-1, 1]) add(g, sph(0.055, 10, 8), M(SKIN), [e * 0.23, 0.26, 0.09]);
}
function bakery(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage();
  const W = [1.5, 1.7, 1.95][t - 1], H = [1.3, 1.4, 1.5][t - 1], wall = M([0xf0c9a0, 0xffd9b8, 0xffe4cc][t - 1]), frame = M(P.wood);
  add(g, box(W + 0.3, 0.1, 1.35, 0.03), M(0x6a5f80), [0, 0.05, 0.1]);
  // the shop: back and sides, open at the counter
  add(g, box(W, H, 0.12, 0.03), wall, [0, 0.1 + H / 2, -0.45]);
  add(g, box(W - 0.1, H - 0.1, 0.03, 0), M(0xc98850), [0, 0.1 + H / 2, -0.38]);
  for (const s of [-1, 1]) { add(g, box(0.14, H, 0.95, 0.03), wall, [s * W / 2, 0.1 + H / 2, 0]); add(g, box(0.09, H, 0.09, 0.02), frame, [s * W / 2, 0.1 + H / 2, 0.47]); }
  // the oven
  add(g, sph(0.34, 22, 14), M(0xc06048), [W * 0.24, 0.62, -0.1], { scale: [1, 1.05, 0.8] });
  add(g, sph(0.19, 18, 12), G(0xffa030, on ? 2 : 1.1), [W * 0.24, 0.64, 0.12], { glow: on ? 1 : 0.6, scale: [1, 0.85, 0.5] });
  baker(g, [-W * 0.2, 0.32, 0.22], 1.3);
  // counter with a cloth
  add(g, box(W + 0.02, 0.36, 0.26, 0.03), M(0x8a5a3a), [0, 0.28, 0.45]); add(g, box(W + 0.08, 0.05, 0.36, 0.02), M(P.woodLight), [0, 0.48, 0.46]);
  for (let i = 0; i < 6; i++) add(g, sph(0.09, 12, 8), M(i % 2 ? 0xffffff : 0xff9ab8), [-W * 0.4 + i * W * 0.16, 0.42, 0.6], { scale: [1.15, 0.7, 0.25] });
  // the tray: full when ready
  add(g, box(0.8, 0.035, 0.3, 0.01), M(0xb8b4d0), [0.15, 0.525, 0.48]);
  if (on) for (let i = 0; i < 6; i++) bun(g, -0.1 + (i % 3) * 0.25, 0.54 + (i > 2 ? 0.12 : 0), i > 2 ? 0.42 : 0.52, 1.15, i < 3);
  else bun(g, 0.15, 0.54, 0.5, 1.0, true);
  // a pillow-soft roof with an awning
  const ry = 0.1 + H, c = opt.roofColor ?? 0xe05a8a;
  add(g, box(W + 0.42, 0.34 + t * 0.05, 1.2, 0.16), M(c), [0, ry + 0.15, -0.05], { roof: true });
  for (const x of [-1, 0, 1]) add(g, sph(0.05, 10, 8), M(P.gold), [x * W * 0.32, ry + 0.34 + t * 0.03, 0.2]);
  for (let i = 0; i < 7; i++) add(g, box((W + 0.3) / 7, 0.03, 0.26, 0.01), M(i % 2 ? 0xffffff : 0xff7fa8), [-(W + 0.3) * 3 / 7 + i * (W + 0.3) / 7, ry - 0.02, 0.6], { rot: [0.5, 0, 0] });
  // the sign: one big bun
  bun(g, 0, ry + 0.42 + t * 0.05, 0.36, 2.3 + t * 0.25, true);
  // chimney and steam
  add(g, cyl(0.12, 0.14, 0.5, 14), M(0xc06048), [W * 0.34, ry + 0.52, -0.3]); add(g, cyl(0.16, 0.16, 0.07, 14), M(0x8a4030), [W * 0.34, ry + 0.78, -0.3]);
  for (let i = 0; i < (on ? 4 : 2); i++) add(g, sph(0.1 + i * 0.03, 12, 10), M(0xf4f0ff), [W * 0.34 + i * 0.08, ry + 0.94 + i * 0.18, -0.3]);
  if (t > 1) { add(g, cyl(0.09, 0.07, 0.14, 12), M(0x9a5030), [-W * 0.62, 0.17, 0.62]); for (let i = 0; i < 4; i++) add(g, sph(0.06, 10, 8), M([0xff9ab8, 0xffe08a, 0xc8a0ff, 0x9adcff][i]), [-W * 0.62 + Math.cos(i * 1.6) * 0.07, 0.3, 0.62 + Math.sin(i * 1.6) * 0.07]); }
  if (t > 2) { add(g, box(W * 0.6, 0.42, 0.8, 0.08), wall, [-W * 0.12, ry + 0.46, -0.2]); add(g, box(W * 0.68, 0.26, 0.95, 0.12), M(c), [-W * 0.12, ry + 0.78, -0.2], { roof: true }); for (const x of [-0.25, 0.1]) add(g, box(0.17, 0.2, 0.03, 0.02), G(0xffd98a, 1.4), [-W * 0.12 + x + 0.07, ry + 0.48, 0.21], { glow: 0.9 }); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.2), 0, 0.72], 1.5);
  return root;
}

// ---------------------------------------------------- the moon clock tower
function clock(opt) {
  const t = opt.tier ?? 1, [root, g] = stage();
  const W = 0.82, H = [1.15, 1.7, 2.25][t - 1], wall = M([0xb8aee0, 0xa99be8, 0x9a88ee][t - 1]), gold = M(P.gold), c = opt.roofColor ?? 0x4a56d8;
  add(g, cyl(0.86, 0.94, 0.12, 8), M(0x6a5f80), [0, 0.06, 0]); add(g, box(W + 0.24, 0.16, W + 0.24, 0.05), M(0xd8cdf6), [0, 0.2, 0]);
  add(g, box(W, H, W, 0.06), wall, [0, 0.24 + H / 2, 0]);
  for (const x of [-1, 1]) for (const z of [-1, 1]) add(g, box(0.12, H, 0.12, 0.03), M(0xf0e8ff), [x * W / 2, 0.24 + H / 2, z * W / 2]);
  add(g, box(0.28, 0.42, 0.06, 0.08), M(P.woodDark), [0, 0.44, W / 2 + 0.02]); add(g, sph(0.025, 8, 6), gold, [0.08, 0.44, W / 2 + 0.07]);
  // a window for every floor
  for (let i = 1; i < t; i++) { const y = 0.42 + i * 0.55; add(g, box(W + 0.12, 0.06, W + 0.12, 0.02), gold, [0, y - 0.1, 0]); for (const x of [-0.18, 0.18]) add(g, box(0.17, 0.26, 0.04, 0.06), G(0xffd98a, 1.4), [x, y + 0.15, W / 2 + 0.01], { glow: 0.9 }); }
  // the clock: a round moon with a sleepy face
  const y = 0.24 + H + 0.42;
  add(g, box(W + 0.26, 0.98, W + 0.2, 0.1), wall, [0, y, 0]); add(g, box(W + 0.36, 0.08, W + 0.3, 0.03), gold, [0, y - 0.5, 0]);
  const f = grp(g, [0, y, W / 2 + 0.12]);
  add(f, cyl(0.46, 0.46, 0.08, 40), gold, [0, 0, 0], { rot: [Math.PI / 2, 0, 0] }); add(f, cyl(0.4, 0.4, 0.1, 40), G(0xfff0b8, 1.1), [0, 0, 0.01], { rot: [Math.PI / 2, 0, 0], glow: 0.8 });
  for (let i = 0; i < 12; i++) add(f, sph(i % 3 ? 0.018 : 0.032, 8, 6), M(0x5a4aa0), [Math.cos(i * Math.PI / 6) * 0.33, Math.sin(i * Math.PI / 6) * 0.33, 0.07]);
  add(f, box(0.035, 0.24, 0.03, 0.01), M(0x3a2c78), [0.05, 0.1, 0.09], { rot: [0, 0, -0.45] }); add(f, box(0.03, 0.29, 0.03, 0.01), M(0x3a2c78), [-0.09, 0.09, 0.09], { rot: [0, 0, 0.8] }); add(f, sph(0.04, 10, 8), gold, [0, 0, 0.1]);
  eyes(f, 0.13, -0.09, 0.08, 0.024, true); add(f, tor(0.05, 0.011, 5, 12, Math.PI), M(P.ink), [0, -0.17, 0.08], { rot: [0, 0, Math.PI] });
  for (const e of [-1, 1]) add(f, sph(0.045, 10, 8), M(0xffa8b8), [e * 0.2, -0.15, 0.06], { scale: [1, 0.7, 0.3] });
  // the roof, a night cap
  const ry = y + 0.5, roof = cone((W + 0.5) * 0.72, 0.85, 4); roof.rotateY(Math.PI / 4);
  add(g, roof, M(c), [0, ry + 0.4, 0], { roof: true }); add(g, sph(0.1, 14, 10), M(0xffffff), [0, ry + 0.84, 0]);
  add(g, extrude(crescent(0.17, 0.8, 0.5), 0.06, 0.02), G(0xffe070, 1), [0, ry + 1.06, 0], { glow: 1 });
  if (t > 2) for (const s of [-1, 1]) { add(g, box(0.34, 0.9, 0.4, 0.05), wall, [s * 0.62, 0.65, 0.05]); add(g, cone(0.3, 0.4, 4), M(c), [s * 0.62, 1.28, 0.05], { roof: true, rot: [0, Math.PI / 4, 0] }); add(g, box(0.14, 0.2, 0.03, 0.04), G(0xffd98a, 1.4), [s * 0.62, 0.78, 0.26], { glow: 0.9 }); }
  for (const s of [-1, 1]) lantern(g, [s * 0.85, 0, 0.6], 1.6);
  return root;
}

// Little pictures for cards and bubbles.
function streetIcon(opt) {
  const [root, g] = stage(), k = opt.k;
  if (k === 'bun') bun(g, 0, 0.2, 0, 3.4, true);
  if (k === 'wish') { add(g, cyl(0.38, 0.38, 0.1, 32), G(0xffc93a, 0.3), [0, 0.42, 0], { rot: [Math.PI / 2, 0, 0] }); add(g, tor(0.35, 0.035, 8, 36), M(P.gold), [0, 0.42, 0.05]); add(g, extrude(star(0.22, 0.1), 0.06, 0.015), G(0xfff0a0, 1), [0, 0.42, 0.04], { glow: 0.6 }); }
  if (k === 'lullaby') { note(g, -0.18, 0.2, 0, 2.6, 0xffe070); note(g, 0.2, 0.42, 0, 2.0, 0xff9ac8); }
  if (k === 'clock') { add(g, cyl(0.4, 0.4, 0.1, 40), M(P.gold), [0, 0.42, 0], { rot: [Math.PI / 2, 0, 0] }); add(g, cyl(0.34, 0.34, 0.12, 40), G(0xfff0b8, 0.8), [0, 0.42, 0.01], { rot: [Math.PI / 2, 0, 0], glow: 0.5 }); add(g, box(0.045, 0.22, 0.03, 0.01), M(0x3a2c78), [0, 0.51, 0.1]); add(g, box(0.045, 0.17, 0.03, 0.01), M(0x3a2c78), [0.07, 0.42, 0.1], { rot: [0, 0, Math.PI / 2] }); }
  // A little star that got away: sleepy face, two wings, flapping.
  if (k === 'drop' || k === 'gold') {
    const gold = k === 'gold', up = opt.f ? 0.55 : 0.1, c = gold ? 0xffc021 : 0x7fe3ff;
    for (const s of [-1, 1]) {
      add(g, sph(0.2, 16, 12), M(0xffffff), [s * 0.36, 0.48 + up * 0.18, -0.08], { rot: [0, 0, s * up], scale: [1.15, 0.6, 0.3] });
      add(g, sph(0.13, 14, 10), M(gold ? 0xffedb0 : 0xd8f4ff), [s * 0.33, 0.34 + up * 0.12, -0.07], { rot: [0, 0, s * (up - 0.4)], scale: [1.1, 0.6, 0.3] });
    }
    add(g, extrude(star(0.34, 0.2), 0.16, 0.05), G(c, gold ? 0.5 : 0.35), [0, 0.42, 0], { glow: gold ? 0.5 : 0.25 });
    eyes(g, 0.09, 0.43, 0.15, 0.032, false);
    add(g, tor(0.04, 0.011, 5, 12, Math.PI), M(P.ink), [0, 0.37, 0.15], { rot: [0, 0, Math.PI] });
    for (const e of [-1, 1]) add(g, sph(0.035, 10, 8), M(0xff9ab8), [e * 0.15, 0.375, 0.13], { scale: [1, 0.7, 0.3] });
  }
  if (k === 'frog') frog(g, [0, 0.02, 0], true, 1.45);
  return root;
}
// A plot on Dream Street: planks, bricks and a sign with a star.
function streetPlot() {
  const [root, g] = stage();
  add(g, box(1.9, 0.06, 1.2, 0.02), M(0x6a5f80), [0, 0.03, 0]);
  for (const x of [-0.92, 0.92]) for (const z of [-0.55, 0.55]) { add(g, cyl(0.035, 0.035, 0.45, 8), M(P.woodLight), [x, 0.22, z]); add(g, sph(0.05, 8, 6), G(0xffe08a, 1), [x, 0.47, z], { glow: 0.8 }); }
  for (let i = 0; i < 4; i++) add(g, box(0.8, 0.06, 0.14, 0.01), M(i % 2 ? P.wood : P.woodLight), [-0.4, 0.1 + i * 0.065, -0.15], { rot: [0, (i % 2) * 0.12, 0] });
  for (let i = 0; i < 6; i++) add(g, box(0.17, 0.1, 0.12, 0.01), M(0xb0604a), [0.42 + (i % 3) * 0.19, 0.11 + Math.floor(i / 3) * 0.11, -0.12]);
  add(g, cyl(0.04, 0.05, 0.95, 8), M(P.woodDark), [0.1, 0.48, 0.3]); add(g, box(0.78, 0.5, 0.07, 0.03), M(P.woodLight), [0.1, 0.9, 0.34]);
  add(g, extrude(star(0.17, 0.078), 0.05, 0.015), G(0xffd84a, 0.9), [0.1, 0.9, 0.39], { glow: 0.8 });
  return root;
}
export const STREET = { fountain, bandstand, bakery, clock, streetIcon, streetPlot };
