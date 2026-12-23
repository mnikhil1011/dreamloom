// Dreamloom 1.6, the Sleepsea: pearls, six corals in three sizes, the crew,
// companions and everyone met on a dive. All procedural, written for
// Dreamloom. Front faces +Z.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, lathe, extrude, shape, tube, star, crescent, rng, deg, lantern } from './kit.js';

const TAU = Math.PI * 2;
const PEARLS = [0xf6f0ea, 0xff7fae, 0x2fcfc0, 0xffa62e, 0x9560ff, 0xffe98a];
const SAND = 0xd9c6a2;

function eyes(p, x, y, z, r = 0.04, shut = false) {
  for (const s of [-1, 1]) {
    if (shut) add(p, tor(r * 1.15, r * 0.26, 4, 14, Math.PI), M(P.ink), [s * x, y, z], { rot: [0, 0, Math.PI] });
    else { add(p, sph(r, 14, 10), M(P.ink), [s * x, y, z]); add(p, sph(r * 0.36, 8, 6), G(0xffffff, 1), [s * x + r * 0.3, y + r * 0.4, z + r * 0.8]); }
  }
}
const blush = (p, x, y, z, r = 0.04) => { for (const s of [-1, 1]) add(p, sph(r, 10, 8), M(P.blush), [s * x, y, z], { scale: [1.1, 0.65, 0.4] }); };
const smile = (p, y, z, r = 0.05) => add(p, tor(r, r * 0.2, 4, 14, Math.PI), M(P.ink), [0, y, z], { rot: [0, 0, Math.PI] });

// A pearl in its open shell.
function pearl(opt) {
  const g = new T.Group(); const c = PEARLS[opt.g]; const f = grp(g, [0, 0.12, 0], [0, deg(45), 0]);
  const fan = (rot, y, m) => { const h = grp(f, [0, y, -0.12], [rot, 0, 0]); for (let i = -3; i <= 3; i++) add(h, sph(0.1, 12, 8), m, [Math.sin(i * 0.3) * 0.2, 0.0, Math.cos(i * 0.3) * 0.25], { scale: [0.75, 0.35, 1.7], rot: [0, i * 0.3, 0] }); };
  fan(0.1, 0, M(0xffd9e6)); fan(-1.15, 0.06, M(0xf2a9c8));
  add(f, sph(0.17, 28, 20), M(c, { em: c, ei: 0.12, rough: 0.2 }), [0, 0.17, 0.13], { glow: 0.55 });
  add(f, sph(0.05, 12, 8), M(0xffffff, { em: 0xffffff, ei: 3 }), [-0.06, 0.25, 0.26], { scale: [1.2, 0.8, 0.4] });
  if (opt.g === 5) add(f, extrude(crescent(0.07), 0.02, 0.005), G(0xf2a93a, 0.6), [0, 0.16, 0.3]);
  return g;
}

// A plot of the reef: a sand mound with a coral of kind g, stage 0 to 3.
function coral(opt) {
  const g = new T.Group(); const { g: kind, stage: s } = opt; const r = rng(3 + (kind ?? 0));
  if (!s) { // room for a coral: a raked ring of sand with a few pebbles
    add(g, tor(0.36, 0.05, 10, 40), M(SAND), [0, 0.01, 0], { rot: [Math.PI / 2, 0, 0], scale: [1, 1, 0.7] });
    for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + r() * 0.3; add(g, sph(0.05 + r() * 0.035, 10, 8), M([0x9a90bf, 0xc4bce0, 0xffd9c4][i % 3]), [Math.cos(a) * 0.36, 0.05, Math.sin(a) * 0.36], { scale: [1, 0.7, 1] }); }
    return g;
  }
  // A few stones at its foot, so it stands on any ground.
  for (let i = 0; i < 6; i++) { const a = r() * TAU; add(g, sph(0.06 + r() * 0.06, 10, 8), M([0x9a90bf, 0xc4bce0, 0xe8cdbb][i % 3]), [Math.cos(a) * 0.24 * s ** 0.5, 0.03, Math.sin(a) * 0.24 * s ** 0.5], { scale: [1, 0.7, 1] }); }
  const k = [0, 0.55, 0.8, 1.05][s]; const c = grp(g, [0, 0.02, 0]); c.scale.setScalar(k);
  const col = [0xffe2cf, 0xff8fb4, 0x4fd6c4, 0xffb04a, 0xa67cff, 0xffe27a][kind]; const lit = G(col, 0.55), tip = G(PEARLS[kind], 1.3);
  if (kind === 0) { // finger coral
    for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, d = i === 0 ? 0 : 0.2; const h = 0.35 + r() * 0.35; add(c, cap(0.065, h, 6, 12), lit, [Math.cos(a) * d, h / 2, Math.sin(a) * d], { rot: [Math.sin(a) * 0.35, 0, -Math.cos(a) * 0.35], glow: 0.25 }); add(c, sph(0.05, 10, 8), tip, [Math.cos(a) * (d + h * 0.24), h + 0.05, Math.sin(a) * (d + h * 0.24)], { glow: true }); }
  } else if (kind === 1) { // roses
    for (const [x, z, q] of [[0, 0, 1], [0.26, 0.12, 0.7], [-0.24, 0.16, 0.62], [0.04, -0.28, 0.65]]) { const f = grp(c, [x, 0.12 + 0.22 * q, z]); f.scale.setScalar(q); add(f, cyl(0.05, 0.09, 0.44, 10), M(0xd9688f), [0, -0.16, 0]); for (let l = 0; l < 3; l++) for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + l * 0.5; const d = 0.2 - l * 0.065; add(f, sph(0.13, 12, 8), l === 2 ? tip : lit, [Math.cos(a) * d, 0.1 + l * 0.07, Math.sin(a) * d], { scale: [0.9, 0.7, 0.35], rot: [0, -a + Math.PI / 2, 0], glow: l === 2 ? 0.8 : 0.25 }); } }
  } else if (kind === 2) { // sea fans
    for (const [x, z, q, ry] of [[0, 0, 1, 0.75], [0.24, 0.2, 0.62, 1.1], [-0.26, 0.12, 0.7, 0.4]]) { const f = grp(c, [x, 0, z], [0, ry, 0]); f.scale.setScalar(q); for (let i = -4; i <= 4; i++) { const a = i * 0.24; add(f, tube([[0, 0, 0], [Math.sin(a) * 0.3, 0.38, 0], [Math.sin(a) * 0.52, 0.3 + Math.cos(a) * 0.5, 0]], 0.022, 12), lit, [0, 0, 0], { glow: 0.25 }); add(f, sph(0.04, 10, 8), tip, [Math.sin(a) * 0.52, 0.32 + Math.cos(a) * 0.5, 0], { glow: true }); } for (const q2 of [0.35, 0.55]) add(f, tor(q2, 0.014, 5, 24, Math.PI * 0.6), lit, [0, 0.14, 0], { rot: [0, 0, Math.PI * 0.2] }); }
  } else if (kind === 3) { // lantern cups
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, d = i ? 0.24 : 0; const h = i ? 0.28 + r() * 0.2 : 0.62; const x = Math.cos(a) * d, z = Math.sin(a) * d; add(c, cyl(0.05, 0.08, h, 10), M(0xc9743a), [x, h / 2, z]); add(c, lathe([[0.03, 0], [0.12, 0.05], [0.16, 0.18], [0.13, 0.2], [0.09, 0.1], [0, 0.08]], 18), lit, [x, h, z], { glow: 0.25 }); add(c, sph(0.075, 14, 10), tip, [x, h + 0.14, z], { glow: true }); }
  } else if (kind === 4) { // spirals
    for (const [x, z, q] of [[0, 0, 1], [0.27, 0.1, 0.62], [-0.22, 0.2, 0.7]]) { const pts = []; for (let i = 0; i <= 40; i++) { const t = i / 40, a = t * TAU * 2.2; pts.push([x + Math.cos(a) * 0.16 * q * (1 - t * 0.75), t * 0.85 * q, z + Math.sin(a) * 0.16 * q * (1 - t * 0.75)]); } add(c, tube(pts, 0.05 * q, 60), lit, [0, 0, 0], { glow: 0.25 }); add(c, sph(0.08 * q, 14, 10), tip, [x, 0.92 * q, z], { glow: true }); }
  } else { // star coral
    add(c, cyl(0.08, 0.13, 0.4, 12), M(0xd9b45a), [0, 0.2, 0]);
    for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; const x = i ? Math.cos(a) * 0.3 : 0, z = i ? Math.sin(a) * 0.3 : 0, y = i ? 0.44 + r() * 0.18 : 0.88; add(c, tube([[0, 0.3, 0], [x * 0.6, 0.36, z * 0.6], [x, y, z]], 0.028, 10), M(0xd9b45a)); add(c, extrude(star(0.15, 0.075), 0.05, 0.02), tip, [x, y + 0.08, z], { rot: [0, deg(45), i * 0.2], glow: true }); }
  }
  return g;
}

function kelp(opt) {
  const g = new T.Group(); const r = rng(opt.seed ?? 4);
  for (let i = 0; i < 5; i++) { const x = (r() - 0.5) * 0.5, z = (r() - 0.5) * 0.3, h = 1 + r() * 0.9, w = 0.1 * (i % 2 ? 1 : -1); const m = M([0x2f8f72, 0x3fa884, 0x257a6a][i % 3]); add(g, tube([[x, 0, z], [x + w, h * 0.3, z], [x - w, h * 0.65, z], [x + w * 0.6, h, z]], 0.035, 20), m); for (let j = 1; j < 6; j++) { const s = j % 2 ? 1 : -1; add(g, sph(0.12, 10, 6), m, [x + s * 0.1, h * j / 6, z], { scale: [1.2, 0.35, 0.3], rot: [0, 0, s * 0.6] }); } }
  add(g, sph(0.4, 18, 8), M(SAND), [0, 0, 0], { scale: [1, 0.15, 0.8] });
  return g;
}

// ------------------------------------------------------------ met on dives
function whale(opt) {
  const g = new T.Group(); const b = grp(g, [0, 0.6, 0], [0, 0, 0.06]); const skin = M(opt.color ?? 0x5a78c8), belly = M(0xdfe8ff);
  add(b, sph(0.62, 34, 24), skin, [0, 0, 0], { scale: [1.65, 0.82, 0.9] }); add(b, sph(0.56, 30, 20), belly, [0.14, -0.13, 0.03], { scale: [1.5, 0.7, 0.88] });
  for (let i = 0; i < 4; i++) add(b, tor(0.4 - i * 0.02, 0.012, 4, 26, Math.PI * 0.55), M(0xb9c8f4), [0.35 - i * 0.12, -0.17, 0.12], { rot: [0.9, 0, Math.PI * 1.2] });
  const t = grp(b, [-0.95, 0.14, 0], [0, 0, 0.5]); add(t, sph(0.2, 16, 10), skin, [0, 0, 0], { scale: [1.8, 0.75, 0.6] }); for (const s of [-1, 1]) add(t, sph(0.2, 14, 8), skin, [-0.36, 0.05, s * 0.18], { scale: [0.75, 0.22, 1.25], rot: [0, s * 0.5, 0] });
  for (const s of [-1, 1]) add(b, sph(0.22, 14, 8), skin, [0.22, -0.3, s * 0.5], { scale: [1.3, 0.25, 0.7], rot: [s * 0.5, s * 0.5, -0.4] });
  add(b, tor(0.08, 0.017, 5, 18, Math.PI), M(P.ink), [0.62, 0.02, 0.44], { rot: [0, 0.6, Math.PI] }); add(b, sph(0.07, 10, 8), M(P.blush), [0.66, -0.13, 0.42], { scale: [1.1, 0.6, 0.4], rot: [0, 0.6, 0] });
  add(b, tube([[0.98, -0.12, 0.12], [0.84, -0.18, 0.36], [0.66, -0.2, 0.46]], 0.014, 12), M(P.ink));
  // a nightcap, and stars on the back
  const c = grp(b, [0.6, 0.4, 0], [0, 0, -0.35]); add(c, cyl(0.26, 0.3, 0.09, 22), M(0xfff3dc)); add(c, cone(0.25, 0.5, 20), M(0xe86f9c), [0, 0.26, 0]); add(c, sph(0.075, 12, 8), M(0xffffff), [0, 0.53, 0]);
  for (const [x, y, z] of [[-0.1, 0.43, 0.25], [-0.42, 0.34, 0.3], [0.2, 0.4, 0.34], [-0.62, 0.22, 0.28]]) add(b, sph(0.03, 8, 6), G(0xfff0b8, 1.8), [x, y, z], { glow: true });
  return g;
}
function inkmare() {
  const g = new T.Group(); const b = grp(g, [0, 0.62, 0]); const ink = M(0x3a2f6e, { rough: 0.5 }), dark = M(0x2c2358);
  add(b, sph(0.4, 28, 20), ink, [0, 0.08, 0], { scale: [1, 1.12, 0.95] });
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; const x = Math.cos(a), z = Math.sin(a); add(b, tube([[x * 0.22, -0.22, z * 0.22], [x * 0.34, -0.45, z * 0.34], [x * 0.46, -0.52, z * 0.46], [x * 0.5, -0.4, z * 0.5]], 0.07, 16), i % 2 ? ink : dark); }
  const f = grp(b, [0, 0, 0], [0, deg(45), 0]); for (const s of [-1, 1]) { add(f, sph(0.115, 18, 12), M(0xffffff), [s * 0.15, 0.1, 0.32], { scale: [1, 1.1, 0.5] }); add(f, sph(0.055, 12, 8), M(P.ink), [s * 0.13, 0.06, 0.38]); add(f, sph(0.02, 6, 5), G(0xffffff, 1), [s * 0.13 + 0.02, 0.085, 0.425]); add(f, cap(0.018, 0.09, 4, 8), dark, [s * 0.16, 0.27, 0.33], { rot: [0, 0, Math.PI / 2 + s * 0.45] }); }
  blush(f, 0.25, -0.02, 0.3, 0.045); smile(f, -0.09, 0.375, 0.035);
  for (const [x, y, z, r] of [[-0.55, 0.3, 0.1, 0.13], [0.55, 0.42, -0.1, 0.1], [-0.42, 0.62, -0.1, 0.09], [0.42, -0.05, 0.4, 0.07]]) add(b, sph(r, 14, 10), M(0x4a3d86), [x, y, z]);
  return g;
}
function jelly(opt) {
  const g = new T.Group(); const c = opt.color ?? 0xffb8e6; const b = grp(g, [0, 0.62, 0]);
  add(b, sph(0.36, 28, 16, 0, TAU, 0, Math.PI / 2), M(c, { em: c, ei: 0.55, rough: 0.25 }), [0, 0, 0], { scale: [1, 0.95, 1], glow: 0.6 });
  for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; add(b, sph(0.075, 10, 8), M(c, { em: c, ei: 0.35 }), [Math.cos(a) * 0.32, 0, Math.sin(a) * 0.32], { glow: 0.4 }); }
  for (let i = 0; i < 7; i++) { const a = i / 7 * TAU, w = i % 2 ? 0.06 : -0.06; const x = Math.cos(a) * 0.2, z = Math.sin(a) * 0.2; add(b, tube([[x, 0, z], [x + w, -0.2, z], [x - w, -0.38, z], [x + w * 0.5, -0.56, z]], 0.024, 16), M(0xfff0fa, { em: c, ei: 0.5 }), [0, 0, 0], { glow: 0.5 }); }
  const f = grp(b, [0, 0, 0], [0, deg(45), 0]);
  if (opt.lamp) { add(f, tube([[0, 0.33, 0], [0, 0.52, 0.02], [0.1, 0.6, 0.1]], 0.018, 10), M(P.brass)); lantern(f, [0.1, 0.42, 0.12], 1.5, 0xffe08a); }
  eyes(f, 0.12, 0.12, 0.315, 0.036, opt.shut); blush(f, 0.2, 0.05, 0.28, 0.035); smile(f, 0.07, 0.335, 0.03);
  return g;
}
function lanternFish() {
  const g = new T.Group();
  [[0, 0.55, 0.3, 1.25, 0xffb86a], [-0.55, 0.85, 0, 0.85, 0x8fc9ff], [0.45, 1.0, -0.2, 0.8, 0xffa8d2], [-0.4, 0.25, 0.2, 0.75, 0xa8e6a1]].forEach(([x, y, z, k, c]) => {
    const f = grp(g, [x, y, z]); f.scale.setScalar(k); add(f, sph(0.2, 20, 14), M(c), [0, 0, 0], { scale: [1.25, 0.95, 0.75] }); add(f, extrude(shape([[0, 0], [-0.2, 0.17], [-0.13, 0], [-0.2, -0.17]]), 0.03, 0.01), M(c), [-0.21, 0, 0]); add(f, sph(0.13, 14, 8), M(0xfff3dc), [0.05, -0.06, 0], { scale: [1.2, 0.8, 0.95] });
    add(f, sph(0.036, 10, 8), M(P.ink), [0.13, 0.05, 0.12]); add(f, tube([[0.08, 0.17, 0], [0.2, 0.34, 0.03], [0.32, 0.27, 0.05]], 0.012, 10), M(P.ink)); add(f, sph(0.055, 12, 8), G(0xfff0a8, 2), [0.33, 0.24, 0.05], { glow: true }); });
  return g;
}
function chest(opt) {
  const g = new T.Group(); const f = grp(g, [0, 0, 0], [0, deg(38), 0]); const w = M(0x9a6a8a), bd = M(P.gold);
  add(f, box(0.95, 0.42, 0.62, 0.05), w, [0, 0.25, 0]); for (const x of [-0.34, 0.34]) add(f, box(0.09, 0.45, 0.66, 0.02), bd, [x, 0.25, 0]);
  const l = grp(f, [0, 0.46, -0.3], [opt.open ? -1.15 : 0, 0, 0]); const lid = add(l, cyl(0.31, 0.31, 0.95, 26, false), w, [0, 0, 0.3], { rot: [0, 0, Math.PI / 2], scale: [0.72, 1, 1] }); lid.userData.k = 1; for (const x of [-0.34, 0.34]) add(l, cyl(0.325, 0.325, 0.09, 26), bd, [x, 0, 0.3], { rot: [0, 0, Math.PI / 2], scale: [0.72, 1, 1] });
  if (opt.open) { add(f, box(0.84, 0.05, 0.52, 0.02), G(0xffe27a, 1.6), [0, 0.46, 0], { glow: true }); add(f, sph(0.13, 14, 10), M(0xc89466), [-0.2, 0.55, 0.05]); add(f, sph(0.09, 12, 8), M(0xc89466), [-0.2, 0.72, 0.08]); for (const s of [-1, 1]) add(f, sph(0.035, 8, 6), M(0xc89466), [-0.2 + s * 0.07, 0.8, 0.07]); add(f, extrude(star(0.13, 0.065), 0.04, 0.015), G(0xffb8dc, 1), [0.18, 0.6, 0.08], { glow: 0.7 }); }
  else { add(f, extrude(crescent(0.1), 0.05, 0.015), bd, [0, 0.42, 0.34]); add(f, cyl(0.028, 0.028, 0.02, 10), M(P.ink), [0.02, 0.42, 0.37], { rot: [Math.PI / 2, 0, 0] }); }
  add(g, sph(0.7, 24, 10), M(SAND), [0, 0, 0], { scale: [1, 0.12, 0.8] });
  return g;
}
function shell(opt) {
  const g = new T.Group(); const f = grp(g, [0, 0.12, 0], [-0.25, deg(45), 0]); const c = [0xffb8d8, 0xffe08a, 0x9fd8ff][opt.k ?? 0];
  for (let i = -4; i <= 4; i++) { const a = i * 0.27; add(f, sph(0.12, 12, 10), M(i % 2 ? c : 0xfff3ea), [Math.sin(a) * 0.25, 0.06 + Math.cos(a) * 0.3, 0], { scale: [0.6, 1.9, 0.6], rot: [0, 0, -a] }); }
  add(f, box(0.3, 0.12, 0.12, 0.04), M(c), [0, 0.02, 0]);
  return g;
}
function bubble() {
  const g = new T.Group(); const b = grp(g, [0, 0.5, 0], [0, deg(45), 0]);
  add(b, tor(0.42, 0.035, 10, 48), M(0xd8f6ff, { em: 0x9fe8ff, ei: 0.8 }), [0, 0, 0], { glow: 0.7 }); add(b, sph(0.41, 28, 20), M(0x8fd8f0, { em: 0x6fc8ea, ei: 0.45, rough: 0.1 }), [0, 0, -0.03], { scale: [1, 1, 0.5], glow: 0.25 });
  add(b, sph(0.1, 14, 10), M(0xffffff, { em: 0xffffff, ei: 3 }), [-0.17, 0.2, 0.2], { scale: [1.3, 0.8, 0.3], rot: [0, 0, 0.6] }); add(b, sph(0.12, 14, 10), M(0xc8f4ff, { em: 0x9fe8ff, ei: 0.6 }), [0.45, 0.36, 0.05]); add(b, sph(0.075, 12, 8), M(0xc8f4ff, { em: 0x9fe8ff, ei: 0.6 }), [-0.46, -0.3, 0.1]);
  return g;
}
function current() {
  const g = new T.Group(); const f = grp(g, [0, 0.75, 0], [0, deg(45), 0]);
  for (let k = 0; k < 3; k++) { const pts = []; for (let i = 0; i <= 40; i++) { const t = i / 40, a = t * TAU * 2 + k * TAU / 3; const r = 0.42 * (1 - t * 0.8); pts.push([Math.cos(a) * r, 0.6 - t * 1.25, Math.sin(a) * r * 0.6]); } add(f, tube(pts, 0.05, 70), M([0x9fe8ff, 0x5fc0ea, 0xd8f6ff][k], { em: 0x6fd0ff, ei: 0.5 }), [0, 0, 0], { glow: 0.4 }); }
  return g;
}

// -------------------------------------------------------------- companions
function bubblefin() {
  const g = new T.Group(); const b = grp(g, [0, 0.5, 0], [0, deg(30), 0]); const c = M(0xffa86a);
  add(b, sph(0.36, 28, 20), c, [0, 0, 0], { scale: [1.05, 0.98, 1] }); add(b, sph(0.28, 22, 16), M(0xfff3dc), [0, -0.09, 0.12], { scale: [1, 0.9, 0.95] });
  add(b, extrude(shape([[-0.2, 0], [0.16, 0], [0.02, 0.26], [-0.16, 0.18]]), 0.05, 0.02), M(0xff8f8f), [0, 0.32, 0], { rot: [0, Math.PI / 2, 0] });
  for (const s of [-1, 1]) add(b, sph(0.17, 14, 8), M(0xff8f8f), [s * 0.4, -0.04, 0], { scale: [0.8, 0.9, 0.25], rot: [0, s * 0.5, s * 0.6] }); add(b, sph(0.2, 14, 8), M(0xff8f8f), [0, 0.04, -0.42], { scale: [0.25, 1.2, 0.8] });
  eyes(b, 0.13, 0.06, 0.33, 0.055); blush(b, 0.22, -0.04, 0.29, 0.045); add(b, tor(0.045, 0.02, 6, 16), M(0xe86f7c), [0, -0.08, 0.375]);
  add(b, sph(0.13, 18, 12), M(0xc8f4ff, { em: 0x9fe8ff, ei: 0.6 }), [0.42, 0.02, 0.4], { glow: 0.5 }); add(b, sph(0.07, 12, 8), M(0xc8f4ff, { em: 0x9fe8ff, ei: 0.6 }), [0.46, 0.3, 0.3], { glow: 0.5 });
  return g;
}
function tidewing() {
  const g = new T.Group(); const b = grp(g, [0, 0.55, 0], [0.42, deg(45), 0]); const c = M(0x4a5fc0), c2 = M(0xe6ecff);
  const wing = new T.Shape(); wing.moveTo(0, 0.42); wing.quadraticCurveTo(0.55, 0.32, 0.98, -0.12); wing.quadraticCurveTo(0.45, -0.05, 0.16, -0.42); wing.lineTo(-0.16, -0.42); wing.quadraticCurveTo(-0.45, -0.05, -0.98, -0.12); wing.quadraticCurveTo(-0.55, 0.32, 0, 0.42);
  add(b, extrude(wing, 0.1, 0.05), c); add(b, sph(0.32, 24, 16), c, [0, 0.02, 0.05], { scale: [1, 1.25, 0.55] }); add(b, sph(0.25, 20, 14), c2, [0, 0.02, 0.13], { scale: [1, 1.15, 0.45] });
  for (const s of [-1, 1]) { add(b, cap(0.05, 0.14, 6, 10), c, [s * 0.15, 0.46, 0.05], { rot: [0, 0, -s * 0.3] }); for (let i = 0; i < 4; i++) add(b, sph(0.028, 8, 6), G(0x9ff0ff, 2), [s * (0.42 + i * 0.13), 0.1 - i * 0.06, 0.12], { glow: true }); }
  add(b, tube([[0, -0.4, 0], [0.05, -0.65, -0.03], [-0.04, -0.9, 0]], 0.025, 14), c); add(b, extrude(star(0.09, 0.045), 0.03, 0.01), G(0xffe27a, 1.4), [-0.04, -0.92, 0], { glow: true });
  eyes(b, 0.11, 0.17, 0.25, 0.045); blush(b, 0.18, 0.08, 0.235, 0.036); smile(b, 0.08, 0.27, 0.04);
  return g;
}

// ------------------------------------------------- crew, places, treasures
function diver(opt) {
  const g = new T.Group(); const c = [0xff8f6a, 0x7fd0a8, 0xf2c35a, 0xb08cff][opt.k]; const suit = M(0x5a6fae), br = M(P.brass);
  const b = grp(g, [0, 0, 0], [0, deg(45), 0]);
  for (const s of [-1, 1]) { add(b, cap(0.09, 0.14, 6, 12), suit, [s * 0.12, 0.17, 0]); add(b, box(0.17, 0.09, 0.32, 0.04), M(0x3f4a86), [s * 0.13, 0.05, 0.05]); add(b, cap(0.07, 0.2, 6, 12), suit, [s * 0.31, 0.48, 0.03], { rot: [0, 0, s * 0.45] }); add(b, sph(0.085, 12, 8), M(0xffd9c4), [s * 0.4, 0.36, 0.05]); }
  add(b, sph(0.27, 24, 16), suit, [0, 0.45, 0], { scale: [1, 1.05, 0.85] }); add(b, box(0.24, 0.3, 0.14, 0.05), br, [0, 0.5, -0.27]);
  add(b, tor(0.2, 0.065, 8, 26), M(c), [0, 0.68, 0], { rot: [Math.PI / 2, 0, 0] }); add(b, box(0.11, 0.26, 0.05, 0.02), M(c), [0.12, 0.55, 0.23], { rot: [0.1, 0, 0.12] });
  add(b, sph(0.31, 28, 20), br, [0, 0.95, 0]); add(b, sph(0.23, 24, 16), M(0xffe2cf), [0, 0.95, 0.14]); add(b, tor(0.225, 0.04, 8, 30), M(0xb8923a), [0, 0.95, 0.23]);
  eyes(b, 0.085, 0.97, 0.345, 0.03); blush(b, 0.14, 0.91, 0.315, 0.032); smile(b, 0.9, 0.365, 0.03);
  if (opt.k % 2) add(b, sph(0.12, 14, 8), M([0, 0x6b4434, 0, 0x2a2140][opt.k]), [0, 1.1, 0.25], { scale: [1.4, 0.5, 0.5] });
  add(b, cyl(0.06, 0.06, 0.1, 12), br, [0, 1.28, 0]); add(b, sph(0.06, 10, 8), M(c), [0, 1.35, 0]);
  return g;
}
function bedroom() {
  const g = new T.Group(); add(g, sph(1.1, 30, 12), M(SAND), [0, 0, 0], { scale: [1.1, 0.12, 0.9] });
  const b = grp(g, [0, 0.12, 0], [0.04, 0.5, 0.09]); const w = M(0x8a6a9a);
  add(b, box(0.95, 0.2, 1.35, 0.05), w, [0, 0.18, 0]); add(b, box(1.0, 0.75, 0.1, 0.05), w, [0, 0.42, -0.68]); add(b, box(1.0, 0.42, 0.1, 0.05), w, [0, 0.26, 0.68]);
  add(b, box(0.86, 0.16, 1.24, 0.07), M(0xfff3ea), [0, 0.33, 0]); add(b, box(0.92, 0.13, 0.82, 0.06), M(0x7f9fe6), [0, 0.41, 0.24]); for (const [x, z] of [[-0.25, 0.1], [0.2, 0.3], [-0.1, 0.5]]) add(b, extrude(star(0.09, 0.045), 0.03, 0.01), M(0xffe27a), [x, 0.485, z], { rot: [-Math.PI / 2, 0, 0.3] });
  add(b, box(0.6, 0.15, 0.3, 0.07), M(0xffffff), [0, 0.45, -0.42]);
  const t = grp(b, [0.02, 0.5, -0.2]); add(t, sph(0.15, 16, 12), M(0xc89466), [0, 0.12, 0]); add(t, sph(0.12, 16, 12), M(0xc89466), [0, 0.33, 0.02]); for (const s of [-1, 1]) add(t, sph(0.045, 10, 8), M(0xc89466), [s * 0.09, 0.42, 0]); eyes(t, 0.045, 0.35, 0.13, 0.016); add(t, sph(0.05, 10, 8), M(0xe6c39a), [0, 0.3, 0.11]);
  const l = grp(g, [0.92, 0.1, -0.35]); add(l, cyl(0.03, 0.12, 0.5, 12), M(P.brass), [0, 0.25, 0]); add(l, cyl(0.12, 0.24, 0.26, 18), G(0xffe2a0, 1.3), [0, 0.6, 0], { glow: 0.8 });
  for (let i = 0; i < 4; i++) add(g, cap(0.04, 0.16, 4, 8), G(0xff8fa8, 0.6), [-0.85 + i * 0.08, 0.16, 0.45 - i * 0.05], { rot: [0, 0, (i - 1.5) * 0.4], glow: 0.3 });
  return g;
}
function vent() {
  const g = new T.Group(); const r = rng(6);
  for (const [x, z, h, k] of [[0, 0, 0.95, 1], [0.42, 0.18, 0.6, 0.75], [-0.38, 0.22, 0.45, 0.7]]) { add(g, lathe([[0.32 * k, 0], [0.22 * k, h * 0.4], [0.15 * k, h], [0.09 * k, h], [0.08 * k, h - 0.1], [0, h - 0.1]], 14), M(0x5a4a7a, { flat: true }), [x, 0, z]); add(g, cyl(0.09 * k, 0.09 * k, 0.03, 14), G(0xff9a5a, 2), [x, h - 0.05, z], { glow: true }); for (let i = 0; i < 4; i++) add(g, sph((0.07 + i * 0.03) * k, 12, 8), M(0xffd0b8, { em: 0xff9a7a, ei: 0.4 }), [x + (r() - 0.5) * 0.12, h + 0.12 + i * 0.17 * k, z], { glow: 0.35 }); }
  add(g, sph(0.7, 22, 10), M(0x4a3f70), [0, 0, 0], { scale: [1, 0.15, 0.8] });
  return g;
}
function sleeper() {
  // The giant: a sleeping face half sunk in the sand, coral in the hair.
  const g = new T.Group(); const skin = M(0x7f8fd8), hair = M(0x4a5ab4); const h = grp(g, [0, 0.42, 0], [-0.38, deg(45), 0]); h.rotation.order = 'YXZ';
  add(h, sph(0.95, 38, 26), skin, [0, 0.18, 0], { scale: [1.18, 0.86, 0.85] });
  for (let i = 0; i < 15; i++) { const a = -0.2 + i / 14 * (Math.PI + 0.4); add(h, sph(0.28, 16, 12), hair, [Math.cos(a) * 1.1, 0.22 + Math.sin(a) * 0.82, -0.12], { scale: [1.1, 1, 1] }); }
  for (const s of [-1, 1]) { add(h, tor(0.17, 0.028, 6, 22, Math.PI), M(0x3a3f86), [s * 0.4, 0.28, 0.76], { rot: [0, s * 0.42, Math.PI] }); for (let k = -1; k <= 1; k++) add(h, cap(0.014, 0.07, 4, 6), M(0x3a3f86), [s * 0.4 + k * 0.1, 0.1 + Math.abs(k) * 0.03, 0.79], { rot: [0, 0, k * 0.5] }); add(h, sph(0.15, 14, 10), M(0xe8a0d0), [s * 0.66, 0.02, 0.62], { scale: [1, 0.6, 0.35] }); }
  add(h, sph(0.12, 16, 12), skin, [0, 0.12, 0.84], { scale: [1, 0.8, 0.8] }); add(h, tor(0.13, 0.022, 5, 18, Math.PI), M(0x3a3f86), [0, -0.1, 0.79], { rot: [0, 0, Math.PI] });
  const hc = grp(h, [0, 0.72, 0.55]); const hs = new T.Shape(); hs.moveTo(0, -0.14); hs.bezierCurveTo(-0.26, 0.04, -0.14, 0.24, 0, 0.1); hs.bezierCurveTo(0.14, 0.24, 0.26, 0.04, 0, -0.14); add(hc, extrude(hs, 0.07, 0.03), G(0xff9ac8, 1.8), [0, 0, 0.1], { glow: true });
  const cc = [0xff8fa8, 0xffb86a, 0xc79bff, 0x7fe3c4]; for (let i = 0; i < 9; i++) { const a = 0.35 + i / 8 * 2.45; for (let k = 0; k < 3; k++) add(h, cap(0.04, 0.2, 4, 8), G(cc[i % 4], 0.7), [Math.cos(a) * 1.28 + (k - 1) * 0.07, 0.25 + Math.sin(a) * 1.02, 0], { rot: [0, 0, a - Math.PI / 2 + (k - 1) * 0.4], glow: 0.4 }); }
  add(g, sph(1.35, 34, 12), M(SAND), [0, 0, 0], { scale: [1.1, 0.13, 1] });
  return g;
}
function page() {
  const g = new T.Group(); const f = grp(g, [0, 0.36, 0], [-0.1, deg(45), 0.14]);
  add(f, extrude(shape([[-0.24, -0.3], [-0.1, -0.33], [0.02, -0.29], [0.24, -0.32], [0.24, 0.3], [-0.24, 0.3]]), 0.025, 0.008), M(0xfff3dc)); for (let i = 0; i < 4; i++) add(f, box(0.34 - (i === 3 ? 0.14 : 0), 0.022, 0.012, 0), M(0xa88fc0), [i === 3 ? -0.07 : 0, 0.06 - i * 0.085, 0.022]); add(f, extrude(crescent(0.07), 0.015, 0.004), M(0xf2a93a), [0, 0.2, 0.022]);
  return g;
}
function dreamOrb() {
  const g = new T.Group(); const f = grp(g, [0, 0.42, 0], [0, deg(45), 0]);
  for (const [x, y, r] of [[-0.2, 0, 0.2], [0.04, 0.12, 0.25], [0.25, 0, 0.18], [0.02, -0.08, 0.22]]) add(f, sph(r, 20, 14), M(0xd8c4ff, { em: 0xb08cff, ei: 0.5 }), [x, y, 0], { glow: 0.5 });
  add(f, extrude(star(0.16, 0.08), 0.05, 0.02), G(0xffe27a, 1.8), [0.02, 0.05, 0.27], { glow: true }); add(f, sph(0.05, 10, 8), M(0xd8c4ff, { em: 0xb08cff, ei: 0.5 }), [-0.24, -0.28, 0.05], { glow: 0.5 });
  return g;
}
function mote() {
  const g = new T.Group(); const f = grp(g, [0, 0.35, 0], [0, deg(45), 0]);
  add(f, lathe([[0, -0.26], [0.17, -0.12], [0.2, 0.02], [0.12, 0.18], [0, 0.36]], 24), M(0x5ff0e0, { em: 0x3fe0d0, ei: 0.9, rough: 0.2 }), [0, 0, 0], { glow: 0.9 }); add(f, sph(0.06, 12, 8), M(0xffffff, { em: 0xffffff, ei: 3 }), [-0.06, 0.03, 0.16], { scale: [0.8, 1.4, 0.4], glow: true });
  return g;
}

export const SEA = { pearl, coral, kelp, whale, inkmare, jelly, lanternFish, chest, shell, bubble, current, bubblefin, tidewing, diver, bedroom, vent, sleeper, page, dreamOrb, mote };
