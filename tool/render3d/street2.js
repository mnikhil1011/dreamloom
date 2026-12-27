// Dreamloom 1.8: Dream Street, round C. The Keepers' Tea House, the
// Nightmare Menagerie, the Sleepy Inn, Captain Reel's Star-fishing Pier, Old
// Thimble the Dream Mender, the Keepsake Museum and the Nightmare
// Fairground. Procedural, written for Dreamloom. As in street.js everything
// faces the camera: front is +Z before the 45 degree turn.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, extrude, star, crescent, lathe, lantern, deg } from './kit.js';

const SKIN = 0xffdcc0, INK = P.ink, WARM = 0xffd98a;
const stage = () => { const root = new T.Group(); return [root, grp(root, [0, 0, 0], [0, deg(45), 0])]; };
const smile = (g, x, y, z, r) => add(g, tor(r, r * 0.24, 5, 12, Math.PI), M(INK), [x, y, z], { rot: [0, 0, Math.PI] });
function eyes(g, x, y, z, r, shut) {
  for (const e of [-1, 1]) {
    if (shut) add(g, tor(r * 1.5, r * 0.42, 5, 10, Math.PI), M(INK), [e * x, y, z], { rot: [0, 0, Math.PI] });
    else add(g, sph(r, 10, 8), M(INK), [e * x, y, z]);
  }
}
const win = (g, x, y, z, w = 0.2, h = 0.28, lit = true) => { add(g, box(w + 0.07, h + 0.07, 0.04, 0.03), M(P.woodLight), [x, y, z]); add(g, box(w, h, 0.05, 0.03), G(lit ? WARM : 0x3a4a90, lit ? 1.4 : 0.2), [x, y, z + 0.01], { glow: lit ? 0.9 : 0.1 }); };
const door = (g, x, y, z, c = P.woodDark) => { add(g, box(0.36, 0.56, 0.07, 0.1), M(P.woodLight), [x, y + 0.27, z]); add(g, box(0.28, 0.5, 0.09, 0.09), M(c), [x, y + 0.25, z + 0.01]); add(g, sph(0.025, 8, 6), M(P.gold), [x + 0.09, y + 0.24, z + 0.07]); };
const base = (g, w, d, z = 0) => add(g, box(w, 0.1, d, 0.03), M(0x6a5f80), [0, 0.05, z]);
const bulbs = (g, w, y, z, on, n = 8) => { for (let i = 0; i < n; i++) add(g, sph(0.045, 8, 6), G([0xffe08a, 0xff9ac8, 0x9adcff][i % 3], on ? 1.6 : 0.4), [-w / 2 + (i * w) / (n - 1), y - Math.sin((i / (n - 1)) * Math.PI) * 0.08, z], { glow: on ? 1 : 0.2 }); };
function person(parent, pos, coat, hat, s = 1, shut = false) {
  const g = grp(parent, pos); g.scale.setScalar(s);
  add(g, sph(0.2, 20, 14), M(coat), [0, 0.2, 0], { scale: [1, 1.1, 0.9] }); add(g, sph(0.15, 20, 14), M(SKIN), [0, 0.49, 0]);
  eyes(g, 0.052, 0.51, 0.135, 0.019, shut); smile(g, 0, 0.45, 0.14, 0.035);
  for (const e of [-1, 1]) add(g, sph(0.05, 10, 8), M(SKIN), [e * 0.2, 0.24, 0.1]);
  if (hat) { add(g, cone(0.15, 0.28, 14), M(hat), [0, 0.72, -0.01], { rot: [0, 0, -0.18] }); add(g, tor(0.14, 0.035, 8, 20), M(0xffffff), [0, 0.6, 0], { rot: [Math.PI / 2, 0, 0] }); add(g, sph(0.045, 10, 8), M(0xffffff), [0.05, 0.87, 0]); }
  return g;
}
// A silly little nightmare: a round fuzzy blob with horns and one tooth.
function mare(parent, pos, c, s = 1, happy = false) {
  const g = grp(parent, pos); g.scale.setScalar(s); const m = M(c);
  add(g, sph(0.2, 20, 14), m, [0, 0.19, 0], { scale: [1.1, 1, 1] });
  for (const e of [-1, 1]) { add(g, cone(0.045, 0.13, 10), M(0xfff0c8), [e * 0.11, 0.4, 0], { rot: [0, 0, -e * 0.35] }); add(g, sph(0.05, 10, 8), m, [e * 0.12, 0.03, 0.08], { scale: [1, 0.7, 1.3] }); add(g, sph(0.052, 12, 8), M(0xffffff), [e * 0.075, 0.23, 0.17]); if (!happy) add(g, sph(0.026, 8, 6), M(INK), [e * 0.07, 0.23, 0.215]); else add(g, tor(0.03, 0.009, 5, 8, Math.PI), M(INK), [e * 0.075, 0.225, 0.222]); add(g, sph(0.035, 8, 6), M(0xff9ab8), [e * 0.15, 0.16, 0.16]); }
  if (happy) add(g, sph(0.055, 12, 8), M(0x7a2048), [0, 0.12, 0.185], { scale: [1.1, 0.8, 0.5] }); else smile(g, 0, 0.14, 0.2, 0.04);
  add(g, cone(0.02, 0.05, 6), M(0xffffff), [0.03, 0.125, 0.215], { rot: [Math.PI, 0, 0] });
}
function cup(g, x, y, z, s = 1, c = 0xffffff) { add(g, lathe([[0, 0], [0.05 * s, 0], [0.08 * s, 0.07 * s], [0.085 * s, 0.11 * s], [0.07 * s, 0.1 * s], [0, 0.08 * s]], 20), M(c), [x, y, z]); add(g, tor(0.035 * s, 0.011 * s, 6, 12), M(c), [x + 0.1 * s, y + 0.06 * s, z]); add(g, cyl(0.07 * s, 0.07 * s, 0.01, 16), M(0xb06a30), [x, y + 0.092 * s, z]); }
function pot(g, x, y, z, s, c) { const o = grp(g, [x, y, z]); o.scale.setScalar(s); add(o, sph(0.3, 24, 16), M(c), [0, 0.27, 0], { scale: [1.1, 0.9, 1] }); add(o, cyl(0.17, 0.2, 0.05, 24), M(P.gold), [0, 0.53, 0]); add(o, sph(0.15, 18, 12), M(c), [0, 0.55, 0], { scale: [1, 0.5, 1] }); add(o, sph(0.05, 10, 8), M(P.gold), [0, 0.67, 0]); add(o, tor(0.16, 0.035, 8, 20), M(P.gold), [-0.36, 0.3, 0]); add(o, cyl(0.035, 0.07, 0.36, 12), M(c), [0.4, 0.36, 0], { rot: [0, 0, -0.8] }); for (const [a, b] of [[-0.1, 0.32], [0.12, 0.2], [0.02, 0.12]]) add(o, extrude(star(0.05, 0.022), 0.02, 0.005), G(0xffe08a, 0.7), [a, b, 0.29], { glow: 0.5 }); }

// ------------------------------------------------------------ the tea house
function teahouse(opt) {
  const t = opt.tier ?? 1, [root, g] = stage(), W = [1.5, 1.7, 1.9][t - 1], H = [0.95, 1.05, 1.1][t - 1], c = opt.roofColor ?? 0x3fa890, wall = M([0xe8d8b8, 0xf6e8cc, 0xfff2dc][t - 1]);
  base(g, W + 0.5, 1.9, 0.3); add(g, box(W, H, 0.9, 0.05), wall, [0, 0.1 + H / 2, -0.3]);
  for (const s of [-1, 1]) for (const z of [-0.72, 0.13]) add(g, box(0.1, H, 0.1, 0.02), M(P.wood), [s * W / 2, 0.1 + H / 2, z]);
  door(g, -W * 0.28, 0.1, 0.16, 0xc0584a); win(g, W * 0.1, 0.62, 0.15, 0.24, 0.3); win(g, W * 0.34, 0.62, 0.15, 0.24, 0.3);
  // two soft curling roofs
  const roof = (y, w, d, z) => { const r = cone(w * 0.72, 0.5, 4); r.rotateY(Math.PI / 4); r.scale(1, 1, d / w); add(g, r, M(c), [0, y + 0.24, z], { roof: true }); for (const s of [-1, 1]) add(g, sph(0.065, 10, 8), M(P.gold), [s * w * 0.51, y + 0.06, z + d * 0.5]); };
  let ry = 0.1 + H; roof(ry, W + 0.36, 1.25, -0.28); ry += 0.36;
  if (t > 1) { add(g, box(W * 0.5, 0.45, 0.5, 0.04), wall, [0, ry + 0.12, -0.3]); win(g, 0, ry + 0.13, -0.04, 0.3, 0.2); roof(ry + 0.33, W * 0.72, 0.85, -0.3); ry += 0.66; }
  pot(g, 0, ry + 0.1, -0.28, 0.85 + t * 0.12, 0xff9ab8);
  for (let i = 0; i < 3; i++) add(g, sph(0.06 + i * 0.025, 12, 10), M(0xf4f0ff), [0.52 + i * 0.07, ry + 0.62 + i * 0.15, -0.28]);
  // helpers on their break
  for (const s of t > 2 ? [-1, 1] : [1]) { const x = s * W * 0.27; add(g, cyl(0.22, 0.22, 0.04, 24), M(P.woodLight), [x, 0.42, 0.72]); add(g, cyl(0.035, 0.05, 0.34, 10), M(P.wood), [x, 0.25, 0.72]); cup(g, x - 0.08, 0.44, 0.76, 1, 0xffffff); cup(g, x + 0.08, 0.44, 0.7, 1, 0x9adcff); person(g, [x + 0.36, 0.12, 0.66], 0x4c7fd8, 0x2f55b8, 0.95, true); if (t > 1) person(g, [x - 0.36, 0.12, 0.66], 0xe0587a, 0xb8385a, 0.95); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.18), 0, 1.0], 1.5);
  return root;
}

// ------------------------------------------------------------ the menagerie
function menagerie(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage(), W = [1.7, 1.95, 2.2][t - 1], c = opt.roofColor ?? 0x7a48c8;
  base(g, W + 0.3, 1.7, 0.1);
  const dome = (x, z, r, col, s) => { add(g, cyl(r + 0.05, r + 0.08, 0.2, 28), M(P.woodDark), [x, 0.2, z]); add(g, tor(r + 0.03, 0.03, 8, 32), M(P.gold), [x, 0.31, z], { rot: [Math.PI / 2, 0, 0] }); mare(g, [x, on ? 0.38 : 0.31, z], col, s, on); for (const q of [0, 1, 2]) add(g, tor(r, 0.014, 6, 40, Math.PI), M(P.gold), [x, 0.34, z], { rot: [0, 0.35 + (q * Math.PI) / 3, 0], scale: [1, 1.35, 1] }); add(g, sph(0.05, 10, 8), M(P.gold), [x, 0.38 + r * 1.35, z]); };
  // the gate house behind
  add(g, box(W, 1.0, 0.4, 0.05), M(0xb8a8e8), [0, 0.6, -0.55]); for (const s of [-1, 1]) { add(g, cyl(0.18, 0.2, 1.4, 16), M(0xd0c4f4), [s * W / 2, 0.8, -0.5]); add(g, cone(0.29, 0.46, 16), M(c), [s * W / 2, 1.72, -0.5], { roof: true }); add(g, sph(0.05, 10, 8), M(P.gold), [s * W / 2, 1.97, -0.5]); }
  add(g, box(W * 0.78, 0.34, 0.09, 0.08), M(0x4a2f88), [0, 1.36, -0.32]); mare(g, [0, 1.44, -0.36], 0x9a6af0, 1.25 + t * 0.12, true); for (const s of [-1, 1]) add(g, extrude(star(0.09, 0.04), 0.03, 0.01), G(0xffe08a, 1), [s * W * 0.27, 1.36, -0.26], { glow: 0.8 });
  bulbs(g, W - 0.2, 1.16, -0.3, on, 9);
  dome(-W * 0.26, 0.35, 0.36, 0x5cc8b8, 1.15); dome(W * 0.26, 0.35, 0.36, 0xff8a6a, 1.15);
  if (t > 1) dome(0, 0.05, 0.33, 0x6a8af0, 1.05); if (t > 2) { dome(-W * 0.5, -0.05, 0.28, 0xf0c050, 0.85); dome(W * 0.5, -0.05, 0.28, 0xe070c0, 0.85); }
  if (on) for (const [x, y] of [[-0.75, 1.1], [0.72, 1.15], [0.05, 1.05]]) { add(g, sph(0.05, 10, 8), G(0xfff0a0, 1.4), [x, y, 0.55], { glow: 1 }); add(g, sph(0.03, 10, 8), G(0xff9ac8, 1.4), [x + 0.13, y + 0.12, 0.55], { glow: 1 }); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.05), 0, 0.85], 1.5);
  return root;
}

// ------------------------------------------------------------------ the inn
function inn(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage(), W = [1.25, 1.4, 1.6][t - 1], F = t + 1, fh = 0.62, H = F * fh, c = opt.roofColor ?? 0x3f62c8;
  base(g, W + 0.5, 1.5, 0.15); add(g, box(W, H, 0.95, 0.05), M([0xe0b890, 0xf0cca4, 0xffdcb8][t - 1]), [0, 0.1 + H / 2, -0.15]);
  for (let f = 0; f <= F; f++) add(g, box(W + 0.08, 0.07, 1.02, 0.02), M(P.wood), [0, 0.12 + f * fh, -0.15]);
  for (const s of [-1, 0, 1]) if (s || t > 2) add(g, box(0.07, H, 0.05, 0.01), M(P.wood), [s * (W / 2 - 0.02), 0.1 + H / 2, 0.34]);
  door(g, 0, 0.12, 0.34, 0x4a6ad0); add(g, box(0.62, 0.05, 0.34, 0.02), M(c), [0, 0.76, 0.48], { rot: [0.25, 0, 0], roof: true });
  let k = 0; for (let f = 0; f < F; f++) for (const s of f ? [-1, 0, 1] : [-1, 1]) win(g, s * W * 0.32, 0.45 + f * fh, 0.33, 0.21, 0.27, on || k++ % 3 === 0);
  // a big sleepy roof with a dormer that snores
  const ry = 0.1 + H, r = cone((W + 0.42) * 0.72, 0.85, 4); r.rotateY(Math.PI / 4); r.scale(1, 1, 0.85); add(g, r, M(c), [0, ry + 0.44, -0.15], { roof: true });
  add(g, sph(0.24, 20, 14), G(0xfff0b8, 0.9), [0, ry + 0.36, 0.33], { glow: 0.6, scale: [1, 1, 0.5] }); eyes(g, 0.085, ry + 0.38, 0.45, 0.025, true); smile(g, 0, ry + 0.29, 0.45, 0.035);
  add(g, cone(0.13, 0.26, 14), M(0xff7f9c), [0.02, ry + 0.66, 0.31], { rot: [0, 0, -0.35] }); add(g, sph(0.045, 8, 6), M(0xffffff), [0.09, ry + 0.79, 0.31]);
  const z = (x, y, s) => { for (const [dx, dy, w, a] of [[0, 0.09, 0.16, 0], [0, 0, 0.2, 0.9], [0, -0.09, 0.16, 0]]) add(g, box(w * s, 0.04 * s, 0.03, 0), G(0xc8e0ff, 1.1), [x + dx, y + dy * s, 0.4], { glow: 0.8, rot: [0, 0, a] }); };
  z(0.52, ry + 0.75, 0.9); z(0.72, ry + 1.02, 1.25);
  // suitcases, and gifts in the morning
  const bag = (x, y, col, s) => { add(g, box(0.3 * s, 0.22 * s, 0.14 * s, 0.03), M(col), [x, y + 0.11 * s, 0.72]); add(g, tor(0.05 * s, 0.013, 6, 12, Math.PI), M(P.woodDark), [x, y + 0.22 * s, 0.72]); for (const e of [-1, 1]) add(g, box(0.03, 0.225 * s, 0.145 * s, 0), M(P.gold), [x + e * 0.08 * s, y + 0.11 * s, 0.722]); };
  bag(-W * 0.42, 0.1, 0xc0584a, 1.1); if (t > 1) bag(-W * 0.44, 0.35, 0x4c9a7a, 0.85);
  if (on) for (const [x, col, s] of [[W * 0.3, 0xff7fa8, 1], [W * 0.5, 0x7ad0ff, 0.8], [W * 0.38, 0xffd84a, 0.65]]) { const y = s < 0.7 ? 0.37 : 0.1; add(g, box(0.26 * s, 0.26 * s, 0.24 * s, 0.03), M(col), [x, y + 0.13 * s, 0.7]); add(g, box(0.05, 0.27 * s, 0.25 * s, 0), M(0xffffff), [x, y + 0.13 * s, 0.7]); add(g, sph(0.05 * s, 8, 6), M(0xffffff), [x, y + 0.29 * s, 0.7], { scale: [1.8, 0.8, 1] }); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.2), 0, 0.85], 1.6);
  return root;
}

// ----------------------------------------------------------------- the pier
function pier(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage(), L = [1.5, 1.75, 2.0][t - 1], c = opt.roofColor ?? 0x2f8fc0;
  // dark water with stars in it
  add(g, cyl(1.25, 1.32, 0.05, 48), M(0x8a80b0), [0, 0.02, 0.1]); add(g, cyl(1.18, 1.18, 0.05, 48), G(0x2a4aa8, 0.35), [0, 0.035, 0.1], { glow: 0.15 });
  for (let i = 0; i < 9; i++) { const a = i * 2.4, r = 0.4 + ((i * 29) % 70) / 100; add(g, sph(0.028, 8, 6), G(0xdff0ff, 1.2), [Math.cos(a) * r, 0.075, 0.1 + Math.sin(a) * r], { glow: 0.9, scale: [1, 0.3, 1] }); }
  for (const r of [0.13, 0.22]) add(g, tor(r, 0.012, 6, 28), G(0xaad8ff, 0.9), [0.72, 0.075, 0.6], { rot: [Math.PI / 2, 0, 0], glow: 0.5 });
  // planks
  for (let i = 0; i < 8; i++) add(g, box(L / 8 - 0.015, 0.06, 0.7, 0.01), M(i % 2 ? P.wood : P.woodLight), [-0.85 + (i + 0.5) * L / 8 - 0.15, 0.3, 0.05]);
  for (const x of [-0.9, -0.9 + L * 0.5, -1 + L]) for (const z of [-0.28, 0.38]) { add(g, cyl(0.05, 0.06, 0.44, 10), M(P.woodDark), [x, 0.2, z]); add(g, sph(0.06, 10, 8), M(P.woodLight), [x, 0.43, z]); }
  // the hut
  const h = 0.62 + t * 0.12; add(g, box(0.72, h, 0.6, 0.04), M([0x9ac0d0, 0xb0d8e8, 0xc8ecf8][t - 1]), [-0.72, 0.33 + h / 2, -0.32]); win(g, -0.72, 0.33 + h * 0.58, 0.0, 0.24, 0.24);
  const r = cone(0.66, 0.5, 4); r.rotateY(Math.PI / 4); add(g, r, M(c), [-0.72, 0.33 + h + 0.24, -0.32], { roof: true }); add(g, extrude(star(0.17 + t * 0.02, 0.08), 0.06, 0.02), G(0xffd84a, 1), [-0.72, 0.33 + h + 0.6, -0.32], { glow: 0.9 });
  // Captain Reel: a round walrus with a cap
  const w = grp(g, [0.12, 0.33, 0.1], [0, 0.5, 0]); w.scale.setScalar(1.35); add(w, sph(0.22, 22, 16), M(0x7a88b8), [0, 0.2, 0], { scale: [1.1, 1, 1] }); add(w, sph(0.17, 20, 14), M(0x8c9aca), [0, 0.45, 0.02]); eyes(w, 0.062, 0.49, 0.165, 0.021, !on);
  for (const e of [-1, 1]) { add(w, sph(0.07, 12, 8), M(0xc8d0ec), [e * 0.05, 0.4, 0.16]); add(w, cone(0.02, 0.11, 8), M(0xffffff), [e * 0.045, 0.32, 0.19], { rot: [Math.PI, 0, 0] }); add(w, sph(0.07, 10, 8), M(0x6a78a8), [e * 0.23, 0.24, 0.08], { scale: [0.8, 1.3, 0.7] }); }
  add(w, sph(0.03, 8, 6), M(INK), [0, 0.44, 0.21]); add(w, cyl(0.15, 0.15, 0.07, 20), M(0xffffff), [0, 0.6, 0]); add(w, cyl(0.17, 0.14, 0.05, 20), M(0x2a4aa8), [0, 0.65, 0]); add(w, box(0.2, 0.02, 0.1, 0.02), M(INK), [0, 0.57, 0.15]);
  // the rod and what hangs on it
  add(g, cyl(0.012, 0.022, 1.0, 8), M(P.woodLight), [0.52, 0.95, 0.4], { rot: [0.25, 0, -0.75] });
  const hx = 0.86, hz = 0.55, ty = 1.3, by = on ? 0.78 : 0.1; add(g, cyl(0.007, 0.007, ty - by, 5), M(0xffffff), [hx, (ty + by) / 2, hz]);
  if (on) { add(g, extrude(star(0.24, 0.12), 0.1, 0.03), G(0xffd84a, 1.1), [hx, 0.6, hz], { glow: 1 }); eyes(g, 0, 0, 0, 0.001); const f = grp(g, [hx, 0.6, hz]); eyes(f, 0.06, 0.02, 0.085, 0.02); smile(f, 0, -0.02, 0.085, 0.028); }
  else { add(g, sph(0.065, 14, 10), M(0xff5a5a), [hx - 0.02, 0.12, hz]); add(g, sph(0.05, 12, 8), M(0xffffff), [hx - 0.02, 0.16, hz]); }
  if (t > 1) { add(g, cyl(0.15, 0.12, 0.2, 18), M(P.woodLight), [-0.28, 0.43, 0.26]); for (let i = 0; i < 3; i++) add(g, extrude(star(0.09, 0.04), 0.03, 0.01), G(0xffe08a, 1), [-0.33 + i * 0.06, 0.57 + (i % 2) * 0.04, 0.26], { glow: 0.8, rot: [0, 0, i] }); }
  if (t > 2) { add(g, cyl(0.03, 0.03, 1.5, 8), M(P.woodLight), [-1.02, 1.05, 0.38]); for (let i = 0; i < 5; i++) add(g, cone(0.06, 0.13, 3), M([0xff7fa8, 0xffe08a, 0x7ad0ff][i % 3]), [-0.9 + i * 0.13, 1.72 - i * 0.05, 0.38], { rot: [Math.PI, 0, 0] }); }
  lantern(g, [-1 + L, 0.33, -0.28], 1.4); lantern(g, [-1.1, 0, 0.7], 1.5);
  return root;
}

// --------------------------------------------------------------- the mender
function mender(opt) {
  const t = opt.tier ?? 1, on = !!opt.on, [root, g] = stage(), W = [1.35, 1.5, 1.7][t - 1], H = [1.25, 1.35, 1.45][t - 1], c = opt.roofColor ?? 0xd8784a;
  base(g, W + 0.5, 1.6, 0.2); const wall = M([0xc8b8e0, 0xd8ccf0, 0xe8e0ff][t - 1]);
  add(g, box(W, H, 0.12, 0.03), wall, [0, 0.1 + H / 2, -0.5]); for (const s of [-1, 1]) add(g, box(0.12, H, 0.95, 0.03), wall, [s * W / 2, 0.1 + H / 2, -0.05]);
  add(g, box(W - 0.1, H - 0.1, 0.03, 0), M(0x7a5a9a), [0, 0.1 + H / 2, -0.42]);
  // shelves of thread
  for (let j = 0; j < 2; j++) { add(g, box(W * 0.8, 0.03, 0.16, 0), M(P.woodLight), [0, 0.62 + j * 0.27, -0.34]); for (let i = 0; i < 6; i++) add(g, cyl(0.045, 0.045, 0.13, 12), M([0xff7fa8, 0xffd84a, 0x7ad0ff, 0x86e8c3, 0xc3a9ff, 0xffb98a][(i + j * 2) % 6]), [-W * 0.33 + i * W * 0.13, 0.7 + j * 0.27, -0.32]); }
  // Old Thimble: a thimble with a kind face, spectacles and a moustache
  const o = grp(g, [-W * 0.02, 0.36, 0.14]); o.scale.setScalar(1.25); add(o, cyl(0.17, 0.23, 0.42, 26), M(0xc8d0e8), [0, 0.3, 0]); add(o, sph(0.17, 22, 14), M(0xd8e0f4), [0, 0.5, 0], { scale: [1, 0.55, 1] }); add(o, tor(0.225, 0.03, 8, 28), M(P.gold), [0, 0.11, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 10; i++) add(o, sph(0.016, 6, 5), M(0x98a4c8), [Math.sin(i * 0.63 + 1.4) * 0.18, 0.46 - (i % 2) * 0.0, Math.cos(i * 0.63 + 1.4) * 0.18]);
  eyes(o, 0.07, 0.37, 0.19, 0.02); for (const e of [-1, 1]) add(o, tor(0.05, 0.009, 6, 18), M(P.gold), [e * 0.07, 0.37, 0.205]); add(o, sph(0.06, 12, 8), M(0xffffff), [0, 0.27, 0.2], { scale: [1.9, 0.6, 0.6] });
  // the table, a dream being stitched
  add(g, box(W * 0.95, 0.05, 0.42, 0.02), M(P.woodLight), [0, 0.42, 0.5]); for (const s of [-1, 1]) add(g, box(0.07, 0.34, 0.3, 0.01), M(P.wood), [s * W * 0.42, 0.25, 0.5]);
  for (const [x, y, r] of [[-0.12, 0, 0.13], [0.02, 0.05, 0.16], [0.17, 0, 0.12]]) add(g, sph(r, 16, 12), G(0xd8a8ff, 0.4), [-W * 0.29 + x * 0.85, 0.52 + y, 0.54], { glow: 0.35 }); for (let i = 0; i < 4; i++) add(g, box(0.02, 0.07, 0.01, 0), M(0xffffff), [-W * 0.29 - 0.07 + i * 0.05, 0.59, 0.69]);
  // the basket: full of shards when ready
  const bx = W * 0.31; add(g, cyl(0.2, 0.15, 0.2, 20), M(0xc08a50), [bx, 0.55, 0.52]); add(g, tor(0.2, 0.025, 8, 24), M(P.woodLight), [bx, 0.65, 0.52], { rot: [Math.PI / 2, 0, 0] });
  if (on) for (const [x, h, a] of [[-0.09, 0.3, 0.25], [0.02, 0.42, 0], [0.1, 0.28, -0.3]]) { add(g, cyl(0.055, 0.065, h, 6), G(0x9ae8ff, 0.9), [bx + x, 0.7 + h * 0.3, 0.52], { rot: [0, 0, a], glow: 0.8 }); add(g, cone(0.055, 0.1, 6), G(0xd8f8ff, 1), [bx + x - Math.sin(a) * h * 0.65, 0.7 + h * 0.3 + Math.cos(a) * (h / 2 + 0.045), 0.52], { rot: [0, 0, a], glow: 0.8 }); }
  // a patchwork roof with a needle through it
  const ry = 0.1 + H, cs = [c, 0xffc06a, 0xff8aa8, 0x7ab8e8]; for (let i = 0; i < 4; i++) for (let j = 0; j < 2; j++) add(g, box((W + 0.4) / 4 + 0.01, 0.14, 0.68, 0.04), M(cs[(i + j * 2) % 4]), [-(W + 0.4) * 3 / 8 + i * (W + 0.4) / 4, ry + 0.22 - (j ? 0.12 : 0), j ? 0.3 : -0.32], { rot: [j ? 0.38 : -0.2, 0, 0], roof: i + j * 2 === 0 });
  const n = grp(g, [W * 0.1, ry + 0.75, 0.05], [0, 0, -0.5]); add(n, cyl(0.035, 0.008, 1.25 + t * 0.1, 12), M(0xe8eeff), [0, 0, 0]); add(n, tor(0.055, 0.02, 8, 16), M(0xe8eeff), [0, 0.68 + t * 0.05, 0]); add(n, tor(0.16, 0.016, 6, 24, 4.4), G(0xff9ac8, 0.6), [0.12, 0.62, 0], { glow: 0.4 });
  if (t > 1) bulbs(g, W, ry + 0.02, 0.62, true, 7); if (t > 2) for (const s of [-1, 1]) { add(g, cyl(0.16, 0.16, 0.06, 20), M(P.woodLight), [s * (W / 2 + 0.22), 0.13, 0.35]); add(g, cyl(0.11, 0.11, 0.3, 20), M(s < 0 ? 0xff7fa8 : 0x7ad0ff), [s * (W / 2 + 0.22), 0.3, 0.35]); add(g, cyl(0.16, 0.16, 0.06, 20), M(P.woodLight), [s * (W / 2 + 0.22), 0.47, 0.35]); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.2), 0, 0.9], 1.5);
  return root;
}

// --------------------------------------------------------------- the museum
function museum(opt) {
  const t = opt.tier ?? 1, [root, g] = stage(), W = [1.6, 1.85, 2.1][t - 1], H = [0.95, 1.1, 1.2][t - 1], stone = M([0xc8c0dc, 0xdcd4f0, 0xf0eaff][t - 1]), c = opt.roofColor ?? 0x4a58c0;
  for (let i = 0; i < 3; i++) add(g, box(W + 0.55 - i * 0.12, 0.09, 1.65 - i * 0.18, 0.02), M(i % 2 ? 0xb0a8cc : 0x9a92b8), [0, 0.045 + i * 0.09, 0.12 - i * 0.03]);
  const y0 = 0.27; add(g, box(W, H, 0.8, 0.03), M(0x8a7cc0), [0, y0 + H / 2, -0.25]);
  // glowing keepsakes between the columns
  const n = t + 2; for (let i = 0; i <= n; i++) { const x = -W / 2 + 0.1 + (i * (W - 0.2)) / n; add(g, cyl(0.07, 0.085, H, 16), stone, [x, y0 + H / 2, 0.4]); add(g, box(0.2, 0.07, 0.2, 0.02), stone, [x, y0 + H - 0.03, 0.4]); add(g, box(0.2, 0.07, 0.2, 0.02), stone, [x, y0 + 0.035, 0.4]); }
  for (let i = 0; i < n; i++) { const x = -W / 2 + 0.1 + ((i + 0.5) * (W - 0.2)) / n; add(g, box((W - 0.2) / n - 0.13, H - 0.22, 0.03, 0.05), G(0x5a78e8, 0.5), [x, y0 + H / 2, 0.16], { glow: 0.35 }); add(g, cyl(0.1, 0.12, 0.3, 14), stone, [x, y0 + 0.15, 0.26]); const kx = [x, y0 + 0.5, 0.28]; if (i % 4 === 0) add(g, extrude(crescent(0.15, 0.8, 0.5), 0.05, 0.015), G(0xffe070, 1.2), kx, { glow: 1 }); if (i % 4 === 1) add(g, sph(0.13, 18, 12), G(0xff9ac8, 0.9), kx, { glow: 0.9 }); if (i % 4 === 2) add(g, extrude(star(0.16, 0.075), 0.05, 0.015), G(0x9aeaff, 1.1), kx, { glow: 1 }); if (i % 4 === 3) add(g, new T.OctahedronGeometry(0.14), G(0xb0ffb8, 0.9), kx, { glow: 0.9 }); }
  // the gable with a sleeping eye... of an owl
  add(g, box(W + 0.18, 0.14, 1.1, 0.03), stone, [0, y0 + H + 0.05, 0.02]); const gy = y0 + H + 0.12, sh = new T.Shape(); sh.moveTo(-(W + 0.2) / 2, 0); sh.lineTo((W + 0.2) / 2, 0); sh.lineTo(0, 0.55 + t * 0.04); sh.closePath();
  add(g, extrude(sh, 1.0, 0.02), M(c), [0, gy, -0.02], { roof: true }); const s2 = new T.Shape(), k = 0.8; s2.moveTo(-(W * k) / 2, 0); s2.lineTo((W * k) / 2, 0); s2.lineTo(0, 0.44); s2.closePath(); add(g, extrude(s2, 0.03, 0.01), stone, [0, gy + 0.04, 0.54]);
  const o = grp(g, [0, gy + 0.03, 0.62]); add(o, sph(0.15, 18, 14), M(0xc89a6a), [0, 0.15, 0], { scale: [1, 1.05, 0.6] }); for (const e of [-1, 1]) { add(o, sph(0.06, 14, 10), M(0xffffff), [e * 0.06, 0.19, 0.07]); add(o, sph(0.028, 8, 6), M(INK), [e * 0.055, 0.19, 0.125]); add(o, cone(0.035, 0.08, 6), M(0xa87848), [e * 0.09, 0.32, 0], { rot: [0, 0, -e * 0.3] }); } add(o, cone(0.022, 0.05, 6), M(0xffb03a), [0, 0.14, 0.12], { rot: [Math.PI, 0, 0] });
  if (t > 1) { add(g, cyl(0.42, 0.46, 0.25, 28), stone, [0, gy + 0.62, -0.25]); add(g, sph(0.42, 28, 14), M(P.gold), [0, gy + 0.74, -0.25], { scale: [1, 0.85, 1] }); add(g, extrude(star(0.13, 0.06), 0.04, 0.01), G(0xffe070, 1), [0, gy + 1.23, -0.25], { glow: 1 }); }
  if (t > 2) for (const s of [-1, 1]) { add(g, box(0.3, 0.6, 0.3, 0.03), stone, [s * (W / 2 + 0.2), 0.3, 0.75]); add(g, extrude(s < 0 ? star(0.17, 0.08) : crescent(0.17, 0.8, 0.5), 0.07, 0.02), M(P.gold), [s * (W / 2 + 0.2), 0.8, 0.75]); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.1), 0, 1.0], 1.5);
  return root;
}

// ----------------------------------------------------------- the fairground
function fairground(opt) {
  const t = opt.tier ?? 1, k = opt.show ?? -1, [root, g] = stage(), W = [2.0, 2.2, 2.4][t - 1], c = opt.roofColor ?? 0xe0487a, cols = [0x5cc8b8, 0xff8a6a, 0x6a8af0, 0xf0c050, 0xe070c0, 0x9a6af0];
  add(g, cyl(W / 2 + 0.25, W / 2 + 0.3, 0.09, 40), M(0x6a5f80), [0, 0.045, 0]);
  // the wheel behind: always there, bright when it turns
  const R = 0.82 + t * 0.12, wy = R + 0.4, wz = -0.5, lit = k === 1, wm = M(lit ? 0xffd860 : 0xa898e0);
  for (const s of [-1, 1]) add(g, cyl(0.04, 0.05, wy + 0.1, 10), M(0xf0e8ff), [s * 0.3, wy / 2, wz], { rot: [0, 0, s * 0.33] });
  for (const z of [-0.1, 0.1]) add(g, tor(R, 0.035, 8, 56), wm, [0, wy, wz + z]); const N = 8, turn = lit ? 0.2 : 0;
  for (let i = 0; i < N; i++) { const a = (i * Math.PI * 2) / N + turn, x = Math.cos(a) * R, y = Math.sin(a) * R; add(g, box(R, 0.03, 0.03, 0), wm, [x / 2, wy + y / 2, wz], { rot: [0, 0, a] }); add(g, sph(0.045, 8, 6), G([0xffe08a, 0xff9ac8, 0x9adcff][i % 3], lit ? 2 : 0.6), [x, wy + y, wz + 0.14], { glow: lit ? 1 : 0.3 }); const p = grp(g, [x, wy + y - 0.17, wz + 0.02]); add(p, sph(0.13, 16, 10), M(cols[i % 6]), [0, 0, 0], { scale: [1, 0.75, 0.9] }); if (lit) mare(p, [0, 0.0, 0.02], cols[(i + 2) % 6], 0.42, true); }
  add(g, extrude(star(0.2, 0.09), 0.08, 0.02), G(0xffe070, lit ? 1.4 : 0.6), [0, wy, wz + 0.14], { glow: lit ? 1 : 0.4 });
  // the carousel in front
  const on0 = k === 0, r0 = 0.56; const ca = grp(g, [-W * 0.2, 0.09, 0.42]); add(ca, cyl(r0, r0 + 0.04, 0.12, 28), M(0x5a48b8), [0, 0.06, 0]); add(ca, cyl(0.07, 0.07, 0.75, 14), M(P.gold), [0, 0.48, 0]);
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + (on0 ? 0.35 : 0), x = Math.cos(a) * 0.4, z = Math.sin(a) * 0.4, up = on0 ? (i % 2) * 0.12 : 0.02; add(ca, cyl(0.014, 0.014, 0.74, 6), M(P.gold), [x, 0.48, z]); mare(ca, [x, 0.16 + up, z], cols[i], 0.62, on0); }
  for (let i = 0; i < 8; i++) { const seg = new T.ConeGeometry(r0 + 0.1, 0.36, 3, 1, false, i * Math.PI / 4, Math.PI / 4); add(ca, seg, M(i % 2 ? 0xfff0e0 : c), [0, 1.02, 0], i % 2 ? {} : { roof: true }); } for (let i = 0; i < 12; i++) add(ca, sph(0.035, 8, 6), G(0xffe08a, on0 ? 2 : 0.5), [Math.cos(i * 0.524) * (r0 + 0.08), 0.84, Math.sin(i * 0.524) * (r0 + 0.08)], { glow: on0 ? 1 : 0.2 }); add(ca, sph(0.06, 10, 8), M(P.gold), [0, 1.23, 0]);
  // the coaster on the right: a hill of rails
  const on2 = k === 2, curve = new T.CatmullRomCurve3([[0.35, 0.15, 0.75], [0.62, 0.3, 0.55], [0.9, 0.95, 0.15], [1.08, 0.5, -0.2], [0.75, 0.75, -0.35], [0.4, 0.2, 0.1]].map((p) => new T.Vector3(p[0] * (W / 2.1), p[1] * (0.9 + t * 0.12), p[2])), true);
  for (const d of [-0.05, 0.05]) { const pts = curve.getPoints(60).map((p) => new T.Vector3(p.x + d, p.y, p.z + d * 0.6)); add(g, new T.TubeGeometry(new T.CatmullRomCurve3(pts, true), 90, 0.022, 6, true), M(on2 ? 0xffd860 : 0xff7f9c), [0, 0.12, 0]); }
  for (let i = 0; i < 9; i++) { const p = curve.getPoint(i / 9); if (p.y > 0.3) add(g, cyl(0.02, 0.025, p.y + 0.1, 6), M(0xf0e8ff), [p.x, (p.y + 0.1) / 2, p.z]); }
  for (let i = 0; i < 3; i++) { const p = curve.getPoint((on2 ? 0.27 : 0.02) + i * 0.055); const q = grp(g, [p.x, p.y + 0.17, p.z]); add(q, box(0.2, 0.12, 0.17, 0.04), M(cols[i + 1]), [0, 0, 0]); mare(q, [0, 0.0, 0.02], cols[i + 3], 0.46, on2); }
  // the gate sign
  if (t > 1) bulbs(g, W, 0.42, W * 0.36, k >= 0, 13); if (t > 2) for (const s of [-1, 1]) { add(g, cyl(0.03, 0.03, 1.9, 8), M(0xffffff), [s * (W / 2 + 0.05), 0.95, 0.1]); add(g, cone(0.14, 0.36, 3), M(s < 0 ? 0x7ad0ff : 0xffe08a), [s * (W / 2 + 0.05) + 0.16, 1.78, 0.1], { rot: [0, 0, -Math.PI / 2] }); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.02), 0, 0.85], 1.5);
  return root;
}

// Little pictures for cards and bubbles.
function streetIcon2(opt) {
  const [root, g] = stage(), k = opt.k;
  if (k === 'tea') { cup(g, -0.04, 0.12, 0, 4.4, 0xff9ab8); for (let i = 0; i < 3; i++) add(g, sph(0.05 + i * 0.02, 12, 10), M(0xf4f0ff), [-0.12 + i * 0.09, 0.68 + i * 0.1, 0]); }
  if (k === 'giggle') mare(g, [0, 0.02, 0], 0x9a6af0, 1.9, true);
  if (k === 'gift') { add(g, box(0.56, 0.46, 0.46, 0.05), M(0xff7fa8), [0, 0.3, 0]); add(g, box(0.62, 0.13, 0.52, 0.04), M(0xff9ac0), [0, 0.55, 0]); add(g, box(0.12, 0.6, 0.54, 0.01), M(0xffe08a), [0, 0.33, 0]); for (const s of [-1, 1]) add(g, tor(0.1, 0.035, 8, 20), M(0xffe08a), [s * 0.11, 0.7, 0], { rot: [0, 0, s * 0.4], scale: [1.2, 0.8, 1] }); }
  if (k === 'shard') for (const [x, h, a, y] of [[-0.2, 0.36, 0.3, 0.22], [0.0, 0.58, 0, 0.32], [0.21, 0.32, -0.3, 0.2]]) { add(g, cyl(0.1, 0.12, h, 6), G(0x9ae8ff, 0.6), [x, y, 0], { rot: [0, 0, a], glow: 0.5 }); add(g, cone(0.1, 0.17, 6), G(0xd8f8ff, 0.7), [x - Math.sin(a) * (h / 2 + 0.08), y + Math.cos(a) * (h / 2 + 0.08), 0], { rot: [0, 0, a], glow: 0.5 }); }
  if (k === 'keepsake') { add(g, cyl(0.3, 0.34, 0.12, 28), M(P.gold), [0, 0.1, 0]); add(g, extrude(crescent(0.22, 0.8, 0.5), 0.08, 0.02), G(0xffe070, 1), [0, 0.45, 0], { glow: 0.8 }); for (const q of [0, 1, 2]) add(g, tor(0.36, 0.014, 6, 40, Math.PI), M(P.gold), [0, 0.16, 0], { rot: [0, 0.35 + (q * Math.PI) / 3, 0], scale: [1, 1.7, 1] }); }
  if (k === 'carousel') { mare(g, [0, 0.12, 0], 0xff8a6a, 1.5, true); add(g, cyl(0.03, 0.03, 0.95, 10), M(P.gold), [0, 0.5, -0.12]); }
  if (k === 'wheel') { add(g, tor(0.38, 0.045, 8, 40), M(0xffd860), [0, 0.45, 0]); for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; add(g, box(0.38, 0.03, 0.03, 0), M(0xffd860), [Math.cos(a) * 0.19, 0.45 + Math.sin(a) * 0.19, 0], { rot: [0, 0, a] }); add(g, sph(0.095, 14, 10), M([0x5cc8b8, 0xff8a6a, 0x6a8af0][i % 3]), [Math.cos(a) * 0.38, 0.45 + Math.sin(a) * 0.38, 0.05]); } }
  if (k === 'coaster') { add(g, box(0.62, 0.3, 0.42, 0.1), M(0xff5a7a), [0, 0.26, 0]); mare(g, [0, 0.3, 0.03], 0x6a8af0, 1.15, true); for (const s of [-1, 1]) add(g, cyl(0.09, 0.09, 0.05, 18), M(P.gold), [s * 0.2, 0.11, 0.22], { rot: [Math.PI / 2, 0, 0] }); }
  return root;
}
export const STREET2 = { teahouse, menagerie, inn, pier, mender, museum, fairground, streetIcon2 };
