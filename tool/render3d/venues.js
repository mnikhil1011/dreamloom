// Dreamloom 1.8: places people visit. Procedural, written for Dreamloom.
// Everything faces the camera (turned 45 degrees), so what is going on
// inside is seen from the map. Front is +Z before the turn.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, extrude, star, crescent, lathe, lantern, deg } from './kit.js';

const RED = 0xf03a5e, REDD = 0xd02a4c;

// A curtain of soft folds, w wide, hanging from y to 0.
function curtain(g, x, y, z, w, h, n = 5) {
  for (let i = 0; i < n; i++) add(g, cyl(w / n * 0.62, w / n * 0.7, h, 10), M(i % 2 ? RED : REDD), [x - w / 2 + (i + 0.5) * w / n, y + h / 2, z]);
  add(g, box(w, 0.04, 0.12, 0.02), M(P.gold), [x, y + 0.05, z + 0.02]);
}
function puppet(parent, pos, color, hat, s = 1) {
  const p = grp(parent, pos); p.scale.setScalar(s);
  add(p, cone(0.13, 0.3, 14), M(color), [0, 0.15, 0]);
  add(p, sph(0.11, 16, 12), M(0xffdcc0), [0, 0.37, 0]);
  for (const k of [-1, 1]) { add(p, sph(0.018, 8, 6), M(P.ink), [k * 0.04, 0.385, 0.1]); add(p, sph(0.04, 10, 8), M(color), [k * 0.15, 0.24, 0.03]); }
  add(p, sph(0.02, 8, 6), M(0xff7f9a), [0, 0.355, 0.11]);
  if (hat === 'crown') for (let i = 0; i < 5; i++) add(p, cone(0.025, 0.08, 6), G(0xffd23a, 0.8), [Math.cos(i * 1.257) * 0.07, 0.5, Math.sin(i * 1.257) * 0.07]);
  else add(p, cone(0.09, 0.18, 12), M(hat), [0, 0.53, 0]);
  for (const k of [-1, 1]) add(p, cyl(0.006, 0.006, 0.6, 4), M(0xf4e6c8), [k * 0.12, 0.6, 0]);
}
// The three shows, on a stage about 1.3 wide with its floor at y = 0.
function show(g, k, s) {
  if (k === 0) {
    puppet(g, [-0.3, 0, 0.05], 0x4a8cf0, 0xf0c030, 1.15 * s); puppet(g, [0.3, 0, 0.05], 0xf070b0, 'crown', 1.15 * s);
    add(g, extrude(star(0.14, 0.065), 0.04, 0.01), G(0xffe070, 1), [0, 0.66 * s, -0.12], { glow: 1 });
  } else if (k === 1) {
    const m = M(0x4a3490);
    add(g, sph(0.34 * s, 22, 16), m, [0, 0.36 * s, 0]);
    for (const e of [-1, 1]) { add(g, cone(0.09, 0.24, 10), m, [e * 0.2 * s, 0.68 * s, 0], { rot: [0, 0, -e * 0.35] }); add(g, sph(0.075, 12, 8), G(0xfff2a0, 1.5), [e * 0.12 * s, 0.42 * s, 0.29 * s], { glow: 1 }); add(g, sph(0.09, 12, 8), m, [e * 0.36 * s, 0.24 * s, 0.1]); }
    add(g, tor(0.1 * s, 0.022, 6, 14, Math.PI), M(0xffffff), [0, 0.32 * s, 0.32 * s], { rot: [0, 0, Math.PI] });
    puppet(g, [-0.5 * s, 0, 0.12], 0x40c0a0, 0x208070, 0.8 * s);
  } else {
    add(g, lathe([[0, 0], [0.34, 0], [0.26, 0.2], [0.1, 0.46], [0, 0.5]], 22), M(0xb04ad8), [0, 0, 0], { scale: s });
    const h = grp(g, [0, 0.62 * s, 0]); h.scale.setScalar(s);
    add(h, sph(0.15, 18, 14), M(0xffdcc0)); add(h, sph(0.165, 18, 14), M(0xf0b428), [0, 0.03, -0.04]);
    add(h, sph(0.045, 10, 8), M(0x902040), [0, -0.06, 0.13]);
    for (const e of [-1, 1]) { add(h, sph(0.018, 8, 6), M(P.ink), [e * 0.055, 0.02, 0.14]); add(g, sph(0.07, 10, 8), M(0xffdcc0), [e * 0.38 * s, 0.42 * s, 0.1]); }
    for (const [x, y] of [[-0.5, 0.72], [0.5, 0.8], [0.34, 1.0]]) { add(g, sph(0.05, 10, 8), G(0xffe070, 1.2), [x * s, y * s, 0.05], { glow: 1 }); add(g, box(0.018, 0.17, 0.018, 0), G(0xffe070, 1.2), [x * s + 0.045, y * s + 0.09, 0.05], { glow: 1 }); }
  }
}
function theater(opt) {
  const tier = opt.tier ?? 1, k = opt.show ?? -1; const root = new T.Group(), g = grp(root, [0, 0, 0], [0, deg(45), 0]);
  const W = [1.7, 1.95, 2.2][tier - 1], H = [1.05, 1.2, 1.35][tier - 1], fy = 0.24;
  const wood = M(P.wood), dark = M(P.woodDark), gold = M(P.gold);
  const wall = M([0xb98a5e, 0x7a62c8, 0x5a48b8][tier - 1]);
  // the floor and steps
  add(g, box(W + 0.3, fy, 1.15, 0.04), dark, [0, fy / 2, 0.05]);
  add(g, box(W + 0.34, 0.05, 1.2, 0.02), M(P.woodLight), [0, fy, 0.05]);
  add(g, box(0.6, 0.12, 0.22, 0.02), wood, [0, 0.06, 0.74]);
  // back wall, a night sky seen through the arch
  add(g, box(W, H + 0.1, 0.1, 0.02), M(0x241c5c), [0, fy + H / 2, -0.42]);
  for (let i = 0; i < 9; i++) add(g, sph(0.018, 6, 5), G(0xffffff, 1.4), [-W * 0.36 + i * W * 0.09, fy + H * (0.45 + ((i * 37) % 50) / 100), -0.36], { glow: 0.8 });
  // sides and the arch
  for (const s of [-1, 1]) {
    add(g, box(0.28, H + 0.12, 0.95, 0.04), wall, [s * (W / 2), fy + H / 2, 0]);
    add(g, cyl(0.07, 0.08, H, 14), gold, [s * (W / 2 - 0.02), fy + H / 2, 0.5]);
    add(g, sph(0.1, 12, 10), gold, [s * (W / 2 - 0.02), fy + H + 0.04, 0.5]);
  }
  add(g, box(W + 0.34, 0.3, 1.0, 0.05), wall, [0, fy + H + 0.17, 0]);
  add(g, box(W + 0.4, 0.06, 1.06, 0.02), gold, [0, fy + H + 0.03, 0]);
  // scalloped valance
  for (let i = 0; i < 6; i++) add(g, sph(W / 11, 14, 10), M(i % 2 ? RED : REDD), [-W * 0.38 + i * W * 0.152, fy + H - 0.02, 0.42], { scale: [1, 0.8, 0.45] });
  // the roof: a striped tent peak with a moon
  const ry = fy + H + 0.32, rh = 0.5 + tier * 0.1;
  const peak = cone((W + 0.3) * 0.68, rh, 4); peak.rotateY(Math.PI / 4); peak.scale(1, 1, 0.5);
  add(g, peak, M(opt.roofColor ?? 0x5a48d0), [0, ry + rh / 2 - 0.02, -0.08], { roof: true });
  add(g, extrude(crescent(0.2, 0.8, 0.5), 0.07, 0.02), G(0xffe070, 1), [0, ry + rh + 0.12, 0], { glow: 1 });
  // the sign: two masks
  for (const s of [-1, 1]) {
    const m = grp(g, [s * 0.2, fy + H + 0.19, 0.53], [0, 0, -s * 0.12]);
    add(m, sph(0.15, 18, 12), M(s < 0 ? 0xffffff : 0xffd860), [0, 0, 0], { scale: [0.85, 1, 0.35] });
    for (const e of [-1, 1]) add(m, sph(0.024, 8, 6), M(P.ink), [e * 0.05, 0.03, 0.05]);
    add(m, tor(0.05, 0.013, 5, 12, Math.PI), M(P.ink), [0, s < 0 ? -0.03 : -0.08, 0.052], { rot: [0, 0, s < 0 ? Math.PI : 0] });
  }
  // the show, or curtains shut
  if (k < 0) curtain(g, 0, fy + 0.02, 0.36, W * 0.86, H - 0.05, 9);
  else {
    for (const s of [-1, 1]) curtain(g, s * W * 0.37, fy + 0.02, 0.36, W * 0.14, H - 0.05, 2);
    show(grp(g, [0, fy + 0.03, 0.08]), k, [1.0, 1.12, 1.24][tier - 1]);
  }
  // footlights, and more light with every tier
  for (let i = 0; i < 5; i++) add(g, sph(0.05, 10, 8), G(0xffe08a, k < 0 ? 0.5 : 1.6), [-W * 0.36 + i * W * 0.18, fy + 0.05, 0.6], { glow: k < 0 ? 0.3 : 1 });
  if (tier >= 2) for (let i = 0; i < 9; i++) add(g, sph(0.035, 8, 6), G([0xffe08a, 0xff9ac8, 0x9adcff][i % 3], 1.4), [-W / 2 + i * W / 8, fy + H + 0.34, 0.5], { glow: 1 });
  if (tier >= 3) for (const s of [-1, 1]) { add(g, cyl(0.2, 0.24, H + 0.55, 14), wall, [s * (W / 2 + 0.24), (H + 0.8) / 2, 0.12]); add(g, cone(0.3, 0.45, 14), M(RED), [s * (W / 2 + 0.24), H + 1.0, 0.12], { roof: true }); add(g, sph(0.06, 10, 8), gold, [s * (W / 2 + 0.24), H + 1.25, 0.12]); }
  for (const s of [-1, 1]) lantern(g, [s * (W / 2 + 0.12), 0.0, 0.72], 1.5);
  return root;
}
function showIcon(opt) { const o = new T.Group(), g = grp(o, [0, 0, 0], [0, deg(45), 0]); show(g, opt.k, 1); return o; }
// A plot waiting for its building: planks, bricks and a sign with a mask.
function venuePlot() {
  const o = new T.Group(), g = grp(o, [0, 0, 0], [0, deg(45), 0]);
  add(g, box(1.9, 0.06, 1.2, 0.02), M(0x6a5f80), [0, 0.03, 0]);
  for (const x of [-0.92, 0.92]) for (const z of [-0.55, 0.55]) { add(g, cyl(0.035, 0.035, 0.45, 8), M(P.woodLight), [x, 0.22, z]); add(g, sph(0.05, 8, 6), G(0xffe08a, 1), [x, 0.47, z], { glow: 0.8 }); }
  for (let i = 0; i < 4; i++) add(g, box(0.8, 0.06, 0.14, 0.01), M(i % 2 ? P.wood : P.woodLight), [-0.4, 0.1 + i * 0.065, -0.15], { rot: [0, (i % 2) * 0.12, 0] });
  for (let i = 0; i < 6; i++) add(g, box(0.17, 0.1, 0.12, 0.01), M(0xb0604a), [0.42 + (i % 3) * 0.19, 0.11 + Math.floor(i / 3) * 0.11, -0.12]);
  add(g, cyl(0.04, 0.05, 0.95, 8), M(P.woodDark), [0.1, 0.48, 0.3]);
  add(g, box(0.78, 0.5, 0.07, 0.03), M(P.woodLight), [0.1, 0.9, 0.34]);
  add(g, sph(0.17, 18, 12), M(0xffffff), [0.1, 0.9, 0.38], { scale: [0.85, 1, 0.3] });
  for (const e of [-1, 1]) add(g, sph(0.027, 8, 6), M(P.ink), [0.1 + e * 0.055, 0.93, 0.43]);
  add(g, tor(0.06, 0.014, 5, 12, Math.PI), M(P.ink), [0.1, 0.88, 0.43], { rot: [0, 0, Math.PI] });
  return o;
}
export const VENUES = { theater, showIcon, venuePlot };
