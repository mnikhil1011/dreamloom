// Dreamloom 1.6, the Stargarden: 96 kinds of star in 8 families, the beds
// they grow in, greenhouses, the Pollinator, Ondo the sky-whale and the
// garden's helpers. All procedural, written for Dreamloom. Front faces +Z.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, lathe, extrude, shape, tube, star, crescent, rng, deg, lantern } from './kit.js';

const TAU = Math.PI * 2;
const HAPPY = Math.PI;
// Each family's colours, quick kinds first; a kind sits between them.
const FAM = [
  [0x4fc8ec, 0x3f6cf0], [0xffa04a, 0xf0503c], [0xffa8d4, 0xe05a9c], [0xd2e4ff, 0x7f9cf2],
  [0xffdc6a, 0xf2a02a], [0xc4a4ff, 0x7a5ae0], [0x3fdcb4, 0x128a9e], [0xff8fb0, 0x9a4ee0],
];
const mix = (a, b, t) => new T.Color(a).lerp(new T.Color(b), t).getHex();

function face(p, z, k = 1, shut = false, y = 0) {
  const ink = M(P.ink);
  for (const s of [-1, 1]) {
    if (shut) add(p, tor(0.04 * k, 0.011 * k, 5, 14, HAPPY), ink, [s * 0.1 * k, y + 0.03 * k, z], { rot: [0, 0, HAPPY] });
    else { add(p, sph(0.036 * k, 12, 10), ink, [s * 0.1 * k, y + 0.03 * k, z], { scale: [1, 1.15, 0.5] }); add(p, sph(0.012 * k, 6, 5), M(0xffffff, { em: 0xffffff, ei: 2 }), [s * 0.1 * k + 0.012 * k, y + 0.048 * k, z + 0.018 * k]); }
    add(p, sph(0.032 * k, 10, 6), M(0xff8f9c), [s * 0.17 * k, y - 0.035 * k, z - 0.005], { scale: [1.2, 0.7, 0.3] });
  }
  add(p, tor(0.03 * k, 0.009 * k, 5, 12, HAPPY), ink, [0, y - 0.02 * k, z + 0.004], { rot: [0, 0, HAPPY] });
}

// One star of the Starbook, 0 to 95.
function gstar(opt) {
  const g = new T.Group(); const f = Math.floor(opt.k / 12), i = opt.k % 12; const t = i / 11;
  const [a, b] = FAM[f]; const c = mix(a, b, t), c2 = mix(a, 0xffffff, 0.55);
  const body = M(c, { em: c, ei: 0.3 + 0.2 * t, rough: 0.35 }), pale = M(c2, { em: c2, ei: 0.35 });
  const s = grp(g, [0, 0.5, 0], [0, deg(45), 0]); const q = 0.9 + 0.1 * t;
  const puffy = (ro, ri, n, m, z = 0, rot = 0) => add(s, extrude(star(ro, ri, n), 0.1, 0.06), m, [0, 0, z], { rot: [0, 0, rot], glow: 0.35 });
  let fz = 0.2, fk = 1, shut = i % 4 === 3;
  if (f === 0) { // dew: round and plump
    puffy(0.34 * q, 0.25 * q, 5, body); add(s, sph(0.25 * q, 24, 18), body, [0, 0, 0.03], { scale: [1, 1, 0.7], glow: 0.3 }); fz = 0.215;
    for (let k = 0; k <= i % 4; k++) { const an = 0.9 + k * 1.35; add(s, lathe([[0, -0.07], [0.055, -0.02], [0.05, 0.03], [0, 0.1]], 14), pale, [Math.cos(an) * 0.42, Math.sin(an) * 0.4, 0.05], { glow: 0.5 }); }
    add(s, sph(0.05, 10, 8), M(0xffffff, { em: 0xffffff, ei: 3 }), [-0.12, 0.16, 0.18], { scale: [1.3, 0.8, 0.4] });
  } else if (f === 1) { // ember: a sun with flames
    const n = 7 + (i % 3); for (let k = 0; k < n; k++) { const an = k / n * TAU + Math.PI / 2; add(s, cone(0.095, 0.2 + (k % 2) * 0.09 + t * 0.05, 14), k % 2 ? body : M(0xffd25a, { em: 0xffa52a, ei: 0.6 }), [Math.cos(an) * 0.3, Math.sin(an) * 0.3, 0], { rot: [0, 0, an - Math.PI / 2], glow: 0.5 }); }
    add(s, sph(0.26, 26, 20), body, [0, 0, 0.02], { scale: [1, 1, 0.75], glow: 0.4 }); fz = 0.225;
  } else if (f === 2) { // petal: a flower of rays
    const n = 5 + (i % 4); for (let l = 0; l < (i > 5 ? 2 : 1); l++) for (let k = 0; k < n; k++) { const an = (k + l * 0.5) / n * TAU + Math.PI / 2; add(s, sph(0.15, 18, 12), l ? pale : body, [Math.cos(an) * (0.29 - l * 0.09), Math.sin(an) * (0.29 - l * 0.09), l * 0.05], { scale: [1.35, 0.72, 0.42], rot: [0, 0, an], glow: 0.3 }); }
    add(s, sph(0.17, 22, 16), M(0xffe08a, { em: 0xffc04a, ei: 0.35 }), [0, 0, 0.07], { scale: [1, 1, 0.7], glow: 0.35 }); fz = 0.195; fk = 0.85;
  } else if (f === 3) { // frost: six arms, never alike
    for (let k = 0; k < 6; k++) { const an = k / 6 * TAU + Math.PI / 6; const L = 0.42; add(s, cap(0.032, L, 5, 10), body, [Math.cos(an) * L / 2, Math.sin(an) * L / 2, 0], { rot: [0, 0, an - Math.PI / 2], glow: 0.35 }); const at = [0.2, 0.26, 0.33][i % 3]; for (const v of [-1, 1]) add(s, cap(0.02, 0.1 + 0.03 * (i % 4), 4, 8), pale, [Math.cos(an) * (at + 0.05) + Math.cos(an + v * 0.9) * 0.04, Math.sin(an) * (at + 0.05) + Math.sin(an + v * 0.9) * 0.04, 0.01], { rot: [0, 0, an + v * 0.8 - Math.PI / 2], glow: 0.35 }); add(s, i % 2 ? sph(0.05, 12, 8) : extrude(star(0.06, 0.035, 4), 0.03, 0.01), pale, [Math.cos(an) * 0.45, Math.sin(an) * 0.45, 0], { glow: 0.7 }); }
    puffy(0.24, 0.2, 6, body, 0.02); add(s, sph(0.18, 22, 16), body, [0, 0, 0.06], { scale: [1, 1, 0.7], glow: 0.3 }); fz = 0.195; fk = 0.85;
  } else if (f === 4) { // lantern: a four-pointed light in a brass ring
    puffy(0.42 * q, 0.2 * q, 4, body); add(s, sph(0.2, 22, 16), body, [0, 0, 0.05], { scale: [1, 1, 0.7], glow: 0.5 });
    add(s, tor(0.31, 0.02, 8, 36), M(P.brass), [0, 0, 0.03]); if (i % 2) add(s, tor(0.31, 0.02, 8, 36), M(P.brass), [0, 0, 0.0], { rot: [0, 1.0, 0] });
    add(s, tor(0.06, 0.016, 6, 18), M(P.brass), [0, 0.47, 0]); for (let k = 0; k < i % 4; k++) add(s, sph(0.035, 10, 8), G(0xffe9a0, 1.5), [(k - 1) * 0.13, -0.42 - (k % 2) * 0.05, 0.03], { glow: true }); fz = 0.2; fk = 0.9;
  } else if (f === 5) { // song: a star with a bell's brim and notes
    puffy(0.36 * q, 0.2 * q, 5, body, 0, (i % 3 - 1) * 0.16); add(s, sph(0.2, 22, 16), body, [0, 0, 0.05], { scale: [1.05, 1, 0.7], glow: 0.3 });
    for (let k = 0; k <= i % 3; k++) { const x = [0.42, -0.42, 0.3][k], y = [0.18, 0.28, -0.4][k]; add(s, sph(0.05, 12, 8), pale, [x, y, 0.06], { scale: [1.2, 0.85, 0.6], glow: 0.6 }); add(s, box(0.018, 0.17, 0.018, 0), pale, [x + 0.045, y + 0.09, 0.06], { glow: 0.6 }); add(s, box(0.07, 0.03, 0.018, 0), pale, [x + 0.07, y + 0.165, 0.06], { rot: [0, 0, -0.4], glow: 0.6 }); } fz = 0.2; fk = 0.95;
  } else if (f === 6) { // sea: a starfish round a pearl
    for (let k = 0; k < 5; k++) { const an = k / 5 * TAU + Math.PI / 2 + (i % 2) * 0.12; add(s, cap(0.095, 0.24, 6, 14), body, [Math.cos(an) * 0.2, Math.sin(an) * 0.2, 0], { rot: [0, 0, an - Math.PI / 2], scale: [1, 1, 0.75], glow: 0.25 }); for (let d = 0; d < 2 + i % 2; d++) add(s, sph(0.022, 8, 6), pale, [Math.cos(an) * (0.24 + d * 0.07), Math.sin(an) * (0.24 + d * 0.07), 0.075], { glow: 0.5 }); }
    add(s, sph(0.17, 22, 16), body, [0, 0, 0.05], { scale: [1, 1, 0.75], glow: 0.25 }); add(s, sph(0.075, 18, 14), M([0xf6f0ea, 0xff7fae, 0x2fcfc0, 0xffa62e, 0x9560ff, 0xffe98a][i >> 1], { rough: 0.15, em: 0xffffff, ei: 0.12 }), [0, 0.18, 0.14], { glow: 0.5 }); fz = 0.185; fk = 0.85;
  } else { // comet: a star with its tail
    const n = 2 + (i % 3); for (let k = 0; k <= n; k++) { const v = (k - n / 2) * 0.1; add(s, tube([[0.02, v, -0.06], [-0.28, v + 0.13, -0.08], [-0.52, v + 0.3 + k * 0.02, -0.08]], 0.05 - 0.008 * Math.abs(k - n / 2), 14), k % 2 ? pale : M(mix(c, 0xffd25a, 0.45), { em: 0xffb04a, ei: 0.4 }), [0, 0, 0], { glow: 0.5 }); }
    puffy(0.33 * q, 0.19 * q, 5, body, 0, -0.3); add(s, sph(0.19, 22, 16), body, [0, 0, 0.05], { scale: [1, 1, 0.7], glow: 0.35 }); fz = 0.195; fk = 0.9;
  }
  face(s, fz, fk, shut);
  // Slower stars wear more.
  if (i >= 4 && i < 8) for (let k = 0; k < 3 + (i % 4); k++) { const an = k / (3 + (i % 4)) * TAU + 0.4; add(s, sph(0.024, 8, 6), G(0xfff0b8, 1.6), [Math.cos(an) * 0.5, Math.sin(an) * 0.48, 0.02], { glow: true }); }
  if (i >= 8) { add(s, tor(0.5, 0.017, 8, 48), M(P.gold, { em: 0xffc94a, ei: 0.35 }), [0, -0.1, -0.02], { rot: [1.2, 0.12 * (i - 9), 0], glow: 0.5 }); add(s, sph(0.05, 12, 8), pale, [0.48, -0.08, 0.12], { glow: 0.6 }); }
  if (i >= 10) { const cr = grp(s, [0, 0.31, 0.1], [0.15, 0, 0]); add(cr, cyl(0.12, 0.1, 0.06, 18), M(P.gold)); for (let k = 0; k < 5; k++) { const an = k / 5 * TAU; add(cr, cone(0.032, 0.1, 8), M(P.gold), [Math.sin(an) * 0.1, 0.07, Math.cos(an) * 0.1]); } add(cr, sph(0.03, 10, 8), G(i === 11 ? 0xff7fae : 0x9fe8ff, 1.2), [0, 0.01, 0.12], { glow: true }); }
  return g;
}

const CLOUD = [0xf4eeff, 0xe6dcfa, 0xffeaf6];
function puff(p, n, R, r0, seed, y = 0) { const r = rng(seed); for (let i = 0; i < n; i++) { const a = i / n * TAU; add(p, sph(r0 * (0.8 + r() * 0.45), 16, 12), M(CLOUD[i % 3]), [Math.cos(a) * R, y + r() * 0.05, Math.sin(a) * R], { scale: [1.15, 0.72, 1.1] }); } }

// A little grass and a few flowers round the foot of [p], so it grows out
// of the lawn it stands on.
function tuft(p, n, R, seed) { const r = rng(seed); for (let i = 0; i < n; i++) { const a = i / n * TAU + r() * 0.3, x = Math.cos(a) * R, z = Math.sin(a) * R; const m = M([0x5a8fb0, 0x6fa8a8, 0x7f7fc8][i % 3]); for (let k = -1; k <= 1; k++) add(p, cone(0.022, 0.1 + r() * 0.08, 6), m, [x + k * 0.03, 0.05, z], { rot: [0, 0, -k * 0.35] }); if (i % 3 === 0) add(p, sph(0.026, 8, 6), G([0xffc6e6, 0xfff0b8, 0xbfe6ff][i % 9 / 3 | 0], 0.9), [x, 0.13, z], { glow: 0.6 }); } }

// A bed of dark soil in a ring of stones: empty, or with something in it (stage 1 and 2; a grown
// star is drawn on the stalk of stage 3).
function bed(opt) {
  const g = new T.Group(); const r0 = rng(5);
  add(g, sph(0.42, 26, 10), M(0x4f3a78), [0, 0.0, 0], { scale: [1, 0.42, 1] }); add(g, sph(0.34, 22, 8), M(0x6a4f98), [0, 0.06, 0], { scale: [1, 0.42, 1] });
  for (let i = 0; i < 11; i++) { const a = i / 11 * TAU; add(g, sph(0.075 + r0() * 0.03, 12, 8), M([0xb9b4e6, 0xd6cdf2, 0x9fa4d8][i % 3]), [Math.cos(a) * 0.43, 0.03, Math.sin(a) * 0.43], { scale: [1.15, 0.75, 1], rot: [0, -a, 0] }); }
  const s = opt.stage ?? 0; const green = M(0x5fc088), leaf = M(0x86dca0);
  const lf = (y, k, ry) => { for (const v of [-1, 1]) add(g, sph(0.12 * k, 14, 8), leaf, [Math.cos(ry) * v * 0.1 * k, y, -Math.sin(ry) * v * 0.1 * k], { scale: [1.35, 0.28, 0.75], rot: [0, ry, v * 0.5] }); };
  if (s === 1) { add(g, cyl(0.022, 0.03, 0.18, 8), green, [0, 0.27, 0]); lf(0.37, 0.9, deg(45)); }
  if (s >= 2) { const h = s === 2 ? 0.4 : 0.58; add(g, tube([[0, 0.16, 0], [0.04, 0.16 + h * 0.5, 0], [0, 0.16 + h, 0]], 0.028, 14), green); lf(0.34, 1.2, deg(45)); if (s === 3) lf(0.52, 0.8, deg(45)); }
  if (s === 2) add(g, extrude(star(0.15, 0.09), 0.07, 0.035), M(0xb8b0cc, { em: 0x8f88b0, ei: 0.3 }), [0, 0.66, 0], { rot: [0, deg(45), 0.15] });
  return g;
}

function greenhouse(opt) {
  // Taller and richer with every family that lives in it.
  const g = new T.Group(); const n = opt.level ?? 0; tuft(g, 18, 0.74, 7); add(g, cyl(0.7, 0.74, 0.16, 30), M(0x9a94cc), [0, 0.06, 0]);
  const gold = M(P.gold), glass = M(0xc4efff, { em: 0x7fd8ff, ei: 0.32, rough: 0.12 }); const dome = (x, z, r, y) => { const d = grp(g, [x, y, z]); add(d, cyl(r * 1.05, r * 1.08, 0.12, 26), gold, [0, 0, 0]); add(d, cyl(r, r, 0.26, 26), glass, [0, 0.18, 0], { glow: 0.2 }); add(d, sph(r, 28, 14, 0, TAU, 0, Math.PI / 2), glass, [0, 0.31, 0], { glow: 0.25 }); for (let i = 0; i < 4; i++) add(d, tor(r * 1.01, 0.018, 6, 30, Math.PI), M(0xfff3dc), [0, 0.31, 0], { rot: [0, i * Math.PI / 4, 0] }); add(d, tor(r * 1.01, 0.02, 6, 34), M(0xfff3dc), [0, 0.31, 0], { rot: [Math.PI / 2, 0, 0] }); add(d, extrude(star(0.09, 0.045), 0.03, 0.012), G(0xffe27a, 1.4), [0, 0.42 + r, 0], { rot: [0, deg(45), 0], glow: true }); return d; };
  if (n > 0) dome(-0.5, 0.42, 0.28, 0.2); if (n > 1) dome(0.5, -0.42, 0.28, 0.2); if (n > 2) dome(0, 0.02, 0.24, 0.92);
  const m = dome(0, 0.02, 0.5, 0.2); const dr = grp(m, [0, 0, 0], [0, deg(45), 0]); add(dr, box(0.26, 0.4, 0.06, 0.03), M(0x8a6ab0), [0, 0.2, 0.5]); add(dr, sph(0.02, 8, 6), gold, [0.08, 0.2, 0.54]);
  for (let i = 0; i < 3 + n; i++) { const a = i / (3 + n) * TAU + 0.3; const c = FAM[Math.min(7, i)][0]; add(m, sph(0.07, 12, 8), G(c, 1), [Math.cos(a) * 0.36, 0.38 + (i % 2) * 0.1, Math.sin(a) * 0.36], { glow: 0.8 }); }
  return g;
}

function pollinator() {
  // Two glass bowls on brass arms, and a big flower where they meet.
  const g = new T.Group(); tuft(g, 12, 0.42, 11); add(g, cyl(0.36, 0.4, 0.16, 26), M(0x9a94cc), [0, 0.05, 0]); const f = grp(g, [0, 0.14, 0], [0, deg(45), 0]); const br = M(P.brass);
  add(f, cyl(0.12, 0.2, 0.2, 20), br, [0, 0.1, 0]); add(f, cyl(0.05, 0.07, 0.5, 14), br, [0, 0.4, 0]);
  for (const s of [-1, 1]) { add(f, tube([[0, 0.3, 0], [s * 0.3, 0.3, 0], [s * 0.45, 0.52, 0]], 0.03, 16), br); add(f, lathe([[0, 0], [0.13, 0.03], [0.2, 0.14], [0.21, 0.24], [0.185, 0.24], [0.17, 0.14], [0, 0.05]], 24), M(0xc4efff, { em: 0x7fd8ff, ei: 0.35, rough: 0.1 }), [s * 0.45, 0.52, 0], { glow: 0.25 }); add(f, extrude(star(0.12, 0.06), 0.05, 0.02), G(s < 0 ? 0x9fe8ff : 0xffb06a, 1.1), [s * 0.45, 0.72, 0.02], { rot: [0, 0, s * 0.2], glow: 0.8 }); }
  for (let k = 0; k < 7; k++) { const a = k / 7 * TAU + Math.PI / 2; add(f, sph(0.17, 18, 12), M(k % 2 ? 0xffa8d4 : 0xe88ad0), [Math.cos(a) * 0.24, 0.98 + Math.sin(a) * 0.24, 0], { scale: [1.3, 0.7, 0.4], rot: [0, 0, a] }); } add(f, sph(0.18, 22, 16), G(0xffe27a, 0.8), [0, 0.98, 0.06], { scale: [1, 1, 0.6], glow: 0.6 }); face(f, 0.175, 0.9, true, 0.98);
  return g;
}

function ondo(opt) {
  // The sky-whale: round, cloud-bellied, a wicker gondola below.
  const g = new T.Group(); const b = grp(g, [0, 1.15, 0], [0, 0, 0.05]); const skin = M(0xb4a0ee), belly = M(0xfff0fa);
  add(b, sph(0.66, 36, 26), skin, [0, 0, 0], { scale: [1.5, 0.86, 0.95] }); add(b, sph(0.6, 30, 22), belly, [0.1, -0.13, 0.13], { scale: [1.44, 0.74, 0.92] });
  const t = grp(b, [-0.95, 0.14, 0], [0, 0, 0.55]); add(t, sph(0.2, 16, 10), skin, [0, 0, 0], { scale: [1.8, 0.8, 0.65] }); for (const s of [-1, 1]) add(t, sph(0.22, 16, 10), skin, [-0.36, 0.06, s * 0.19], { scale: [0.8, 0.24, 1.25], rot: [0, s * 0.5, 0] });
  for (const s of [-1, 1]) add(b, sph(0.24, 16, 10), skin, [0.16, -0.28, s * 0.56], { scale: [1.3, 0.22, 0.8], rot: [s * 0.45, s * 0.4, -0.3] });
  for (const [x, y, z, r] of [[-0.25, 0.5, 0.1, 0.17], [0.0, 0.58, -0.05, 0.2], [0.24, 0.5, 0.05, 0.15]]) add(b, sph(r, 16, 12), M(0xffffff), [x, y, z], { scale: [1.1, 0.75, 1] });
add(b, tor(0.085, 0.02, 6, 18, Math.PI), M(P.ink), [0.56, 0.12, 0.555], { rot: [0, 0.6, Math.PI] }); add(b, sph(0.08, 12, 8), M(0xff9ab8), [0.6, -0.03, 0.585], { scale: [1.1, 0.65, 0.4], rot: [0, 0.6, 0] }); add(b, tube([[0.93, -0.06, 0.36], [0.82, -0.13, 0.53], [0.7, -0.13, 0.62]], 0.016, 12), M(P.ink));
  for (const [x, y, z] of [[-0.45, 0.32, 0.42], [-0.2, 0.36, 0.5], [0.12, 0.38, 0.48], [-0.65, 0.18, 0.38]]) add(b, extrude(star(0.055, 0.028), 0.02, 0.008), G(0xffe9a0, 1.5), [x, y, z], { rot: [-0.4, 0.2, 0.2], glow: true });
  if (opt.gondola !== false) { const w = M(0xc98f5a); add(g, box(0.72, 0.26, 0.46, 0.07), w, [0.05, 0.2, 0]); add(g, box(0.78, 0.06, 0.52, 0.03), M(P.gold), [0.05, 0.34, 0]); for (const x of [-0.26, 0.36]) for (const z of [-0.2, 0.2]) add(g, cyl(0.013, 0.013, 0.55, 6), M(0xfff3dc), [x, 0.6, z]); add(g, box(0.76, 0.1, 0.02, 0), M(0xff9ab8), [0.05, 0.23, 0.24]); lantern(g, [0.46, 0.12, 0.26], 1.1, 0xffe08a); }
  return g;
}

function moth() {
  const g = new T.Group(); const b = grp(g, [0, 0.42, 0], [0.15, deg(45), 0]); const w = M(0xd8c4ff), w2 = M(0xffd0e8);
  for (const s of [-1, 1]) { add(b, sph(0.24, 20, 12), w, [s * 0.26, 0.1, -0.03], { scale: [1.05, 0.85, 0.18], rot: [0, -s * 0.35, s * 0.5] }); add(b, sph(0.16, 18, 12), w2, [s * 0.2, -0.15, -0.03], { scale: [1, 0.95, 0.18], rot: [0, -s * 0.35, -s * 0.4] }); add(b, sph(0.06, 12, 8), G(0xffe27a, 0.8), [s * 0.3, 0.12, 0.03], { scale: [1, 1, 0.3], glow: 0.4 }); add(b, tube([[s * 0.05, 0.2, 0.08], [s * 0.12, 0.36, 0.08], [s * 0.21, 0.38, 0.08]], 0.014, 10), M(P.ink)); add(b, sph(0.025, 8, 6), G(0xffe27a, 1), [s * 0.21, 0.38, 0.08], { glow: true }); }
  add(b, sph(0.15, 22, 16), M(0xfff3ea), [0, 0.08, 0.05]); add(b, sph(0.12, 18, 12), M(0xf2dcc8), [0, -0.1, 0.03], { scale: [0.9, 1.3, 0.9] }); add(b, tor(0.1, 0.045, 8, 20), M(0xffffff), [0, -0.01, 0.05], { rot: [Math.PI / 2, 0, 0] }); face(b, 0.195, 0.62, false, 0.08);
  return g;
}
function puffkin() {
  const g = new T.Group(); const b = grp(g, [0, 0.45, 0], [0, deg(45), 0]); for (const [x, y, r] of [[0, 0.04, 0.32], [-0.27, -0.06, 0.2], [0.27, -0.06, 0.2], [-0.13, 0.22, 0.19], [0.14, 0.2, 0.17]]) add(b, sph(r, 22, 16), M(0xf4f0ff), [x, y, 0]); face(b, 0.31, 1.15, false, 0.02);
  for (const s of [-1, 1]) add(b, sph(0.07, 12, 8), M(0xffb86a), [s * 0.12, -0.3, 0.08], { scale: [1.1, 0.5, 1.3] }); add(b, extrude(shape([[-0.045, 0], [0.045, 0], [0, -0.06]]), 0.05, 0.015), M(0xffb04a), [0, -0.03, 0.33]);
  for (let i = 0; i < 3; i++) add(b, lathe([[0, -0.05], [0.035, -0.01], [0, 0.07]], 10), G(0x8fd8ff, 0.8), [-0.32 + i * 0.32, -0.42 - (i % 2) * 0.06, 0.05], { glow: 0.5 });
  return g;
}
function twinkit() {
  const g = new T.Group(); const b = grp(g, [0, 0.4, 0], [0, deg(45), 0]); const c = M(0xffcf7a), c2 = M(0xfff3dc);
  add(b, sph(0.25, 24, 18), c, [0, -0.1, 0], { scale: [1, 1.1, 0.95] }); add(b, sph(0.18, 20, 14), c2, [0, -0.13, 0.11], { scale: [1, 1.1, 0.8] }); add(b, sph(0.27, 26, 20), c, [0, 0.27, 0.03], { scale: [1.12, 0.95, 0.95] });
  for (const s of [-1, 1]) { add(b, cone(0.1, 0.2, 14), c, [s * 0.17, 0.52, 0.02], { rot: [0, 0, -s * 0.28] }); add(b, cone(0.055, 0.12, 12), M(0xff9ab8), [s * 0.165, 0.51, 0.065], { rot: [0, 0, -s * 0.28] }); add(b, sph(0.075, 12, 8), c, [s * 0.13, -0.36, 0.14], { scale: [1, 0.6, 1.3] }); }
  add(b, tube([[0.18, -0.25, -0.1], [0.42, -0.2, -0.1], [0.45, 0.08, -0.08], [0.36, 0.2, -0.06]], 0.045, 18), c); add(b, extrude(star(0.13, 0.065), 0.05, 0.02), G(0xffe98a, 1.5), [0.35, 0.29, -0.04], { glow: true }); add(b, extrude(star(0.055, 0.028), 0.02, 0.008), G(0xffe98a, 1.2), [0, 0.42, 0.25], { glow: 0.7 }); face(b, 0.285, 1.0, false, 0.26);
  return g;
}

function gardener(opt) {
  const g = new T.Group(); const c = [0x7fc48a, 0xf2a05a, 0xa890f0, 0xf07f9c][opt.k], hat = [0xffe08a, 0xffd0a0, 0xe0d4ff, 0xffe0ea][opt.k], skin = [0xffd9c4, 0xc98f6a, 0xffe6d4, 0x9a6a4c][opt.k]; const b = grp(g, [0, 0, 0], [0, deg(45), 0]);
  for (const s of [-1, 1]) { add(b, cap(0.075, 0.12, 6, 12), M(0x5a6fae), [s * 0.1, 0.15, 0]); add(b, box(0.14, 0.09, 0.24, 0.04), M(0xffc84a), [s * 0.11, 0.05, 0.04]); add(b, cap(0.06, 0.18, 6, 12), M(c), [s * 0.27, 0.45, 0.04], { rot: [-0.3, 0, s * 0.5] }); add(b, sph(0.07, 12, 8), M(skin), [s * 0.35, 0.34, 0.1]); }
  add(b, sph(0.24, 24, 16), M(c), [0, 0.42, 0], { scale: [1, 1.1, 0.85] }); add(b, box(0.26, 0.26, 0.05, 0.04), M(0xfff3dc), [0, 0.38, 0.2]); add(b, extrude(star(0.055, 0.028), 0.015, 0.005), M(0xffc84a), [0, 0.38, 0.235]);
  add(b, sph(0.25, 26, 18), M(skin), [0, 0.84, 0.02]); face(b, 0.27, 1.05, false, 0.82); add(b, cyl(0.4, 0.42, 0.045, 30), M(hat), [0, 0.98, 0], { rot: [-0.12, 0, 0] }); add(b, sph(0.24, 22, 12, 0, TAU, 0, Math.PI / 2), M(hat), [0, 0.98, -0.01], { rot: [-0.12, 0, 0] }); add(b, tor(0.235, 0.028, 8, 28), M(c), [0, 1.01, -0.01], { rot: [Math.PI / 2 - 0.12, 0, 0] });
  if (opt.k % 2 === 0) { add(b, cyl(0.09, 0.11, 0.16, 16), M(0x7fc8f0), [0.4, 0.28, 0.16]); add(b, tube([[0.47, 0.25, 0.18], [0.58, 0.34, 0.2]], 0.02, 6), M(0x7fc8f0)); add(b, tor(0.07, 0.014, 6, 16, Math.PI), M(0x5aa8d8), [0.4, 0.36, 0.16]); } else { add(b, cyl(0.016, 0.016, 0.85, 8), M(0xb07a4a), [0.4, 0.5, 0.14]); for (let i = -2; i <= 2; i++) add(b, box(0.014, 0.13, 0.014, 0), M(P.iron ?? 0x55597a), [0.4 + i * 0.045, 0.98, 0.14]); add(b, box(0.21, 0.02, 0.02, 0), M(P.iron ?? 0x55597a), [0.4, 0.92, 0.14]); }
  return g;
}

function barn() {
  const g = new T.Group(); tuft(g, 14, 0.62, 13); const b = grp(g, [0, 0.16, 0], [0, deg(40), 0]); const w = M(0xf08a9c), tr = M(0xfff3ea);
  add(b, box(0.84, 0.52, 0.66, 0.04), w, [0, 0.26, 0]); add(b, extrude(shape([[-0.42, 0], [0.42, 0], [0.3, 0.26], [0, 0.4], [-0.3, 0.26]]), 0.62, 0.02), w, [0, 0.5, 0]);
  for (const [x, y, a, l] of [[0.39, 0.62, -1.1, 0.34], [0.17, 0.85, -0.42, 0.38], [-0.17, 0.85, 0.42, 0.38], [-0.39, 0.62, 1.1, 0.34]]) add(b, box(l, 0.07, 0.8, 0.02), M(0x8a6ab0), [x, y, 0], { rot: [0, 0, a] });
  add(b, box(0.38, 0.4, 0.04, 0.02), M(0xffe9b8, { em: 0xffcf6a, ei: 0.7 }), [0, 0.22, 0.33], { glow: 0.5 }); for (const s of [-1, 1]) { add(b, box(0.2, 0.42, 0.04, 0.02), M(0xc85f7c), [s * 0.31, 0.22, 0.36]); add(b, box(0.03, 0.46, 0.02, 0), tr, [s * 0.31, 0.22, 0.39], { rot: [0, 0, s * 0.42] }); } add(b, extrude(star(0.1, 0.05), 0.03, 0.012), G(0xffe27a, 1.4), [0, 0.64, 0.35], { glow: true });
  for (let i = 0; i < 4; i++) add(b, extrude(star(0.09, 0.045), 0.04, 0.016), G(FAM[i][0], 0.9), [-0.12 + i * 0.08, 0.07 + (i % 2) * 0.07, 0.38], { rot: [0.2, 0, i], glow: 0.6 });
  return g;
}

function rainCloud() {
  const g = new T.Group(); const b = grp(g, [0, 0.62, 0], [0, deg(45), 0]); for (const [x, y, r] of [[0, 0.05, 0.3], [-0.32, -0.02, 0.21], [0.32, -0.02, 0.22], [-0.14, 0.2, 0.2], [0.16, 0.2, 0.18]]) add(b, sph(r, 20, 14), M(0xc2d4fa), [x, y, 0]); face(b, 0.3, 1.1, true, 0.02);
  for (let i = 0; i < 5; i++) add(b, lathe([[0, -0.06], [0.04, -0.015], [0, 0.08]], 12), G(0x6fc4ff, 0.7), [-0.36 + i * 0.18, -0.36 - (i % 2) * 0.12, 0], { glow: 0.5 });
  return g;
}

function seed(opt) {
  const g = new T.Group(); const b = grp(g, [0, 0.36, 0], [0, deg(45), 0.2]); const c = opt.color ?? 0xffe08a;
  add(b, lathe([[0, -0.26], [0.13, -0.16], [0.19, 0], [0.14, 0.14], [0.04, 0.26], [0, 0.28]], 24), M(0xb98a5a), [0, 0, 0]); add(b, extrude(star(0.13, 0.065), 0.04, 0.016), G(c, 1.6), [0, -0.02, 0.17], { glow: true }); add(b, sph(0.08, 12, 6), M(0x86dca0), [0.07, 0.29, 0], { scale: [1.3, 0.35, 0.7], rot: [0, 0, 0.5] });
  return g;
}
function fruit() {
  const g = new T.Group(); const b = grp(g, [0, 0.38, 0], [0, deg(45), 0.12]);
  add(b, extrude(star(0.3, 0.2), 0.16, 0.09), M(0xff9a5a, { em: 0xff7a3a, ei: 0.3 }), [0, 0, -0.06], { glow: 0.3 }); add(b, extrude(star(0.15, 0.09), 0.06, 0.03), M(0xffe9a0, { em: 0xffd25a, ei: 0.5 }), [0, 0, 0.13], { glow: 0.5 }); add(b, tube([[0, 0.28, 0], [0.03, 0.4, 0]], 0.022, 6), M(0x7a5a3a)); for (const s of [-1, 1]) add(b, sph(0.085, 12, 6), M(0x6fcf8a), [s * 0.09 + 0.03, 0.36, 0], { scale: [1.3, 0.3, 0.7], rot: [0, 0, s * 0.4] });
  return g;
}
function falling() {
  const g = new T.Group(); const b = grp(g, [0.2, 0.4, 0], [0, deg(45), 0]); for (let k = -1; k <= 1; k++) add(b, tube([[0, k * 0.08, -0.05], [-0.4, 0.22 + k * 0.05, -0.06], [-0.78, 0.44 + k * 0.02, -0.06]], 0.045 - Math.abs(k) * 0.012, 14), M(0xffe9b0, { em: 0xffc85a, ei: 0.6 }), [0, 0, 0], { glow: 0.6 });
  add(b, extrude(star(0.26, 0.15), 0.09, 0.05), G(0xffe27a, 1.1), [0, 0, 0], { rot: [0, 0, -0.3], glow: 0.6 }); face(b, 0.13, 0.95, false);
  return g;
}
function seedling() { return seed({}); }

export const GARDEN = { gstar, bed, greenhouse, pollinator, ondo, moth, puffkin, twinkit, gardener, barn, rainCloud, starSeed: seedling, starFruit: fruit, falling };
