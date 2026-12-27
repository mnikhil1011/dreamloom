// Dreamloom 1.6.2: the pictures of the menus, in the clay look of the town.
// All procedural, written for Dreamloom. Front faces +Z; every picture is
// about one metre high round y = 0.8.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, lathe, extrude, shape, tube, star, crescent, deg } from './kit.js';

const TAU = Math.PI * 2, HALF = Math.PI;
const GOLD = 0xffc84a, VIOLET = 0x7b5fd0, DEEP = 0x4a3a9a, PINK = 0xff8fc0, MINT = 0x5fd0a0, BLUE = 0x6fb8ff, CREAM = 0xfff1d8;
const front = (g, y = 0.8, tilt = 0) => grp(g, [0, y, 0], [tilt, deg(45), 0]);
const gold = (ei = 0.25) => M(GOLD, { em: 0xffa020, ei, rough: 0.35 });
const spark = (p, x, y, z, r = 0.09) => add(p, extrude(star(r, r * 0.38, 4), 0.02, 0.01), G(0xfff6d8, 1.4), [x, y, z], { glow: true });
const starPiece = (p, r, pos, rot = [0, 0, 0], c = GOLD) => add(p, extrude(star(r, r * 0.52), r * 0.32, r * 0.12), M(c, { em: c, ei: 0.28, rough: 0.35 }), pos, { rot });

// A cut gem, point down: a flat crown over a deep cone, six sided.
const gemPiece = (p, r, pos, a = 0, c = 0xb85cff) => { const q = grp(p, pos, [0.12, 0.3, a]); const m = M(c, { em: c, ei: 0.38, rough: 0.12, flat: true });
  add(q, cyl(r * 0.62, r, r * 0.42, 6), m, [0, r * 0.38, 0]); add(q, cyl(r, 0.001, r * 1.15, 6), m, [0, -r * 0.4, 0]); add(q, cyl(r * 0.5, r * 0.56, r * 0.06, 6), M(0xffffff, { em: c, ei: 0.3 }), [0, r * 0.6, 0]); };

const MAKE = {
  upgrade(p) { // a hammer, and an arrow that goes up
    const h = grp(p, [0.08, -0.06, 0], [0, 0, -0.6]);
    add(h, cyl(0.05, 0.065, 0.95, 14), M(0xb9794a), [0, -0.1, 0]); add(h, cyl(0.072, 0.072, 0.2, 14), M(VIOLET), [0, -0.5, 0]);
    add(h, box(0.5, 0.25, 0.26, 0.06), M(0x9aa8d8, { rough: 0.35 }), [0, 0.42, 0]); add(h, box(0.1, 0.3, 0.31, 0.04), gold(), [-0.27, 0.42, 0]); add(h, box(0.1, 0.3, 0.31, 0.04), gold(), [0.27, 0.42, 0]);
    add(p, extrude(shape([[0, 0.34], [0.26, 0.06], [0.11, 0.06], [0.11, -0.26], [-0.11, -0.26], [-0.11, 0.06], [-0.26, 0.06]]), 0.12, 0.035), G(MINT, 0.9), [-0.32, 0.26, 0.2], { glow: 0.35 });
  },
  dawn(p) { // the sun comes up behind two hills
    add(p, sph(0.38, 32, 24), G(0xffc24a, 1.2), [0, 0.06, -0.1], { glow: 0.5 });
    for (let i = 0; i < 9; i++) { const a = i / 8 * HALF; add(p, cap(0.036, 0.13, 6, 10), G(0xffdf7a, 1.2), [Math.cos(a) * 0.56, 0.08 + Math.sin(a) * 0.56, -0.1], { rot: [0, 0, a - HALF / 2], glow: 0.5 }); }
    add(p, sph(0.44, 28, 16), M(VIOLET), [-0.3, -0.36, 0.1], { scale: [1.15, 0.75, 0.7] }); add(p, sph(0.42, 28, 16), M(0x9a7ce6), [0.32, -0.4, 0.2], { scale: [1.2, 0.72, 0.7] });
  },
  shop(p) { // a stall with a striped roof
    add(p, box(0.95, 0.42, 0.42, 0.05), M(0xb9794a), [0, -0.32, 0]); add(p, box(1.04, 0.09, 0.5, 0.03), M(CREAM), [0, -0.09, 0.02]);
    for (const s of [-1, 1]) add(p, cyl(0.035, 0.035, 0.6, 10), M(0x8a5a3a), [s * 0.44, 0.18, 0.16]);
    for (let i = 0; i < 6; i++) { const m = M(i % 2 ? CREAM : 0xf0608a); add(p, box(0.187, 0.06, 0.62, 0.02), m, [-0.467 + i * 0.187, 0.47, 0.06], { rot: [0.35, 0, 0] }); add(p, cyl(0.093, 0.093, 0.05, 18), m, [-0.467 + i * 0.187, 0.35, 0.36], { rot: [HALF / 2, 0, 0] }); }
    starPiece(p, 0.14, [-0.24, 0.07, 0.14]); add(p, sph(0.11, 18, 12), M(BLUE), [0.05, 0.05, 0.12]); add(p, box(0.17, 0.18, 0.15, 0.03), M(PINK), [0.3, 0.05, 0.12]);
  },
  chest(p) {
    const w = M(0x9a5f3a), g = gold(0.35);
    add(p, box(0.96, 0.44, 0.62, 0.05), w, [0, -0.28, 0]); add(p, cyl(0.31, 0.31, 0.94, 26), w, [0, -0.04, 0], { rot: [0, 0, HALF / 2] });
    for (const x of [-0.34, 0.34]) { add(p, tor(0.32, 0.045, 8, 30), g, [x, -0.04, 0], { rot: [0, HALF / 2, 0] }); add(p, box(0.1, 0.42, 0.68, 0.02), g, [x, -0.28, 0]); }
    add(p, box(1.0, 0.07, 0.67, 0.02), g, [0, -0.06, 0]); add(p, box(0.24, 0.26, 0.1, 0.05), g, [0, -0.1, 0.34]); add(p, extrude(crescent(0.075, 0.8, 0.45), 0.03, 0.008), M(DEEP), [0, -0.1, 0.4]);
    spark(p, 0.42, 0.42, 0.2, 0.13); spark(p, -0.4, 0.44, 0.1, 0.09);
  },
  missions(p) { // a scroll with three ticks
    add(p, box(0.74, 0.92, 0.06, 0.03), M(CREAM), [0, 0, 0]); for (const y of [0.48, -0.48]) { add(p, cyl(0.075, 0.075, 0.86, 18), M(0xe8cfa0), [0, y, 0.02], { rot: [0, 0, HALF / 2] }); for (const s of [-1, 1]) add(p, sph(0.085, 14, 10), gold(), [s * 0.45, y, 0.02]); }
    [0.24, 0, -0.24].forEach((y, i) => { add(p, box(0.17, 0.17, 0.05, 0.03), M(i < 2 ? MINT : 0xcdbfe8), [-0.2, y, 0.05]); if (i < 2) add(p, tube([[-0.25, y, 0.09], [-0.21, y - 0.05, 0.1], [-0.13, y + 0.07, 0.1]], 0.022, 14), M(0xffffff)); add(p, box(0.3, 0.06, 0.03, 0.015), M(0xa58fcf), [0.12, y, 0.045]); });
  },
  trophy(p) {
    const g = gold(0.3); add(p, lathe([[0.02, 0], [0.12, 0.02], [0.3, 0.2], [0.36, 0.5], [0.37, 0.56], [0.32, 0.56], [0.28, 0.3], [0.02, 0.14]], 34), g, [0, -0.08, 0]);
    add(p, cyl(0.05, 0.08, 0.22, 16), g, [0, -0.16, 0]); add(p, cyl(0.24, 0.28, 0.12, 24), g, [0, -0.3, 0]); add(p, box(0.6, 0.18, 0.44, 0.04), M(DEEP), [0, -0.44, 0]);
    for (const s of [-1, 1]) add(p, tor(0.16, 0.04, 8, 24), g, [s * 0.4, 0.26, 0]); starPiece(p, 0.17, [0, 0.24, 0.33], [0, 0, 0], 0xfff0b0);
  },
  rare(p) { // three dreams in glass
    for (const [x, y, z, r, c, s] of [[-0.24, -0.16, 0.05, 0.31, 0xff9fc8, 'h'], [0.28, -0.06, -0.02, 0.27, 0x8fd0ff, 's'], [0.02, 0.32, -0.06, 0.24, 0xc7a0ff, 'm']]) { add(p, sph(r, 30, 22), M(c, { em: c, ei: 0.4, rough: 0.15 }), [x, y, z], { glow: 0.25 }); add(p, sph(r * 0.2, 12, 8), M(0xffffff, { em: 0xffffff, ei: 0.6 }), [x - r * 0.42, y + r * 0.45, z + r * 0.72]); if (s === 'm') add(p, extrude(crescent(r * 0.5), 0.04, 0.01), G(CREAM, 1), [x, y, z + r * 0.92]); else starPiece(p, r * 0.46, [x + 0.02, y - 0.03, z + r * 0.88], [0, 0, 0.2], CREAM); }
  },
  cards(p) {
    [[0.24, 0.02, -0.08, -0.32, BLUE], [0, 0.05, 0, 0, 0xb98cff], [-0.24, 0.0, 0.08, 0.3, 0xffb84a]].forEach(([x, y, z, a, c], i) => { const q = grp(p, [x, y, z], [0, 0, a]); add(q, box(0.52, 0.8, 0.05, 0.05), M(CREAM), [0, 0, 0]); add(q, box(0.44, 0.72, 0.05, 0.04), M(c, { em: c, ei: 0.15 }), [0, 0, 0.012]); if (i === 2) { add(q, sph(0.15, 22, 16), M(0xffe2cc), [0, -0.03, 0.05], { scale: [1, 1, 0.5] }); add(q, cone(0.16, 0.24, 20), M(0xf0608a), [0, 0.16, 0.05], { scale: [1, 1, 0.5] }); add(q, sph(0.05, 12, 8), M(0xffffff), [0, 0.29, 0.06]); for (const s of [-1, 1]) add(q, sph(0.02, 8, 6), M(P.ink), [s * 0.055, -0.03, 0.125]); } });
  },
  tree(p) {
    add(p, tube([[0, -0.55, 0], [0.04, -0.25, 0], [-0.03, 0.05, 0]], 0.095, 18), M(0x9a78c8)); add(p, tube([[0.02, -0.2, 0], [0.2, 0.02, 0.03]], 0.05, 10), M(0x9a78c8)); add(p, sph(0.3, 18, 10), M(0x6f58b0), [0, -0.56, 0], { scale: [1.2, 0.3, 1] });
    for (const [x, y, z, r] of [[0, 0.26, 0, 0.34], [-0.28, 0.12, 0.05, 0.25], [0.3, 0.12, 0.06, 0.25], [-0.13, 0.44, 0.04, 0.23], [0.17, 0.43, 0, 0.22]]) add(p, sph(r, 22, 16), M(0x7d8cf5, { em: 0x5a68e0, ei: 0.25 }), [x, y, z]);
    for (const [x, y] of [[-0.3, 0.14], [0.06, 0.18], [0.32, 0.2], [-0.06, 0.48]]) starPiece(p, 0.1, [x, y, 0.33]);
  },
  friends(p) {
    for (const [x, z, c, hat] of [[0.24, -0.1, BLUE, 0x4a78d8], [-0.2, 0.12, PINK, 0xe0508a]]) { add(p, cap(0.22, 0.2, 10, 24), M(c), [x, -0.32, z]); add(p, sph(0.26, 26, 20), M(0xffe2cc), [x, 0.1, z]); add(p, cone(0.26, 0.42, 26), M(hat), [x + 0.03, 0.42, z], { rot: [0, 0, -0.16] }); add(p, tor(0.225, 0.055, 8, 28), M(CREAM), [x, 0.23, z], { rot: [HALF / 2, 0, 0] }); add(p, sph(0.07, 14, 10), M(CREAM), [x + 0.07, 0.64, z]); for (const s of [-1, 1]) { add(p, sph(0.032, 10, 8), M(P.ink), [x + s * 0.09, 0.1, z + 0.24]); add(p, sph(0.04, 10, 6), M(0xff9fae), [x + s * 0.15, 0.03, z + 0.205], { scale: [1.2, 0.7, 0.4] }); } add(p, tor(0.045, 0.012, 5, 12, HALF), M(P.ink), [x, 0.05, z + 0.25], { rot: [0, 0, HALF] }); }
  },
  settings(p) {
    const m = M(0x9aa6e0, { rough: 0.4 }); const q = grp(p, [0, 0, 0], [0, -0.25, 0]); add(q, tor(0.3, 0.13, 14, 40), m); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; add(q, box(0.2, 0.19, 0.22, 0.05), m, [Math.cos(a) * 0.46, Math.sin(a) * 0.46, 0], { rot: [0, 0, a] }); } add(q, tor(0.2, 0.035, 8, 30), gold(), [0, 0, 0.09]);
  },
  games(p) { // a pad with a moon for a stick
    add(p, box(0.98, 0.46, 0.2, 0.09), M(VIOLET), [0, 0, 0]); for (const s of [-1, 1]) add(p, cap(0.2, 0.22, 8, 20), M(0x8f72e8), [s * 0.42, -0.16, 0.02], { rot: [0, 0, s * 0.35] });
    add(p, cyl(0.13, 0.15, 0.1, 20), M(DEEP), [-0.26, 0.05, 0.13], { rot: [HALF / 2, 0, 0] }); add(p, sph(0.09, 16, 12), M(CREAM), [-0.26, 0.05, 0.22]); [[0.26, 0.15, PINK], [0.26, -0.05, MINT], [0.16, 0.05, BLUE], [0.36, 0.05, GOLD]].forEach(([x, y, c]) => add(p, sph(0.055, 14, 10), M(c, { em: c, ei: 0.35 }), [x, y, 0.13])); add(p, extrude(crescent(0.09, 0.8, 0.45), 0.03, 0.01), G(CREAM, 1), [0, 0.1, 0.12]);
  },
  boost(p) { // lightning
    add(p, extrude(shape([[0.1, 0.62], [-0.32, -0.04], [-0.04, -0.04], [-0.14, -0.6], [0.34, 0.14], [0.05, 0.14]]), 0.14, 0.045), G(0xffcf3a, 1.0), [0, 0, 0], { glow: 0.4 }); spark(p, -0.36, 0.38, 0.12, 0.11); spark(p, 0.4, -0.3, 0.12, 0.09);
  },
  warp(p) { // a pocket watch that runs ahead
    add(p, cyl(0.46, 0.46, 0.14, 40), gold(), [0, -0.06, 0], { rot: [HALF / 2, 0, 0] }); add(p, cyl(0.38, 0.38, 0.16, 36), M(CREAM), [0, -0.06, 0.005], { rot: [HALF / 2, 0, 0] }); add(p, cyl(0.07, 0.07, 0.12, 14), gold(), [0, 0.46, 0]); add(p, tor(0.1, 0.028, 8, 20), gold(), [0, 0.58, 0]);
    for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; add(p, sph(i % 3 ? 0.016 : 0.03, 8, 6), M(DEEP), [Math.cos(a) * 0.31, -0.06 + Math.sin(a) * 0.31, 0.09]); } add(p, tube([[0, -0.06, 0.1], [0, 0.17, 0.1]], 0.024, 6), M(DEEP)); add(p, tube([[0, -0.06, 0.1], [0.15, 0.02, 0.1]], 0.028, 6), M(DEEP));
    for (const x of [-0.14, 0.08]) add(p, extrude(shape([[0, 0.16], [0.2, 0], [0, -0.16]]), 0.08, 0.025), G(MINT, 0.9), [x + 0.3, -0.42, 0.24], { glow: 0.3 });
  },
  film(p) { // a clapper board: watch and get
    add(p, box(0.92, 0.6, 0.1, 0.05), M(DEEP), [0, -0.16, 0]); const q = grp(p, [-0.44, 0.18, 0], [0, 0, 0.26]); add(q, box(0.94, 0.15, 0.11, 0.03), M(CREAM), [0.46, 0.05, 0]); for (let i = 0; i < 4; i++) add(q, box(0.1, 0.16, 0.12, 0.01), M(DEEP), [0.15 + i * 0.22, 0.05, 0], { rot: [0, 0, -0.35] });
    add(p, extrude(shape([[-0.11, 0.17], [0.19, 0], [-0.11, -0.17]]), 0.07, 0.03), gold(0.4), [0, -0.17, 0.06]);
  },
  noads(p) { // a quiet telly, asleep
    add(p, box(0.92, 0.7, 0.32, 0.1), M(0xf0a050), [0, -0.08, 0]); add(p, box(0.62, 0.5, 0.05, 0.08), M(0x2f3f8a, { em: 0x4058c0, ei: 0.3 }), [-0.09, -0.08, 0.16]); for (const y of [0.08, -0.08]) add(p, cyl(0.05, 0.05, 0.06, 14), M(CREAM), [0.34, y, 0.17], { rot: [HALF / 2, 0, 0] }); for (const s of [-1, 1]) add(p, tube([[0, 0.25, 0], [s * 0.24, 0.58, 0]], 0.02, 6), M(DEEP)); for (const s of [-1, 1]) add(p, tor(0.07, 0.018, 6, 16, HALF), M(CREAM), [-0.09 + s * 0.13, -0.05, 0.2], { rot: [0, 0, HALF] }); add(p, extrude(crescent(0.11, 0.8, 0.45), 0.03, 0.01), G(CREAM, 1.2), [0.1, 0.12, 0.19], { glow: 0.4 });
  },
  gift(p) {
    add(p, box(0.76, 0.56, 0.76, 0.05), M(VIOLET), [0, -0.24, 0]); add(p, box(0.86, 0.17, 0.86, 0.04), M(0x9a7ce6), [0, 0.1, 0]); add(p, box(0.16, 0.58, 0.79, 0.02), gold(), [0, -0.23, 0]); add(p, box(0.17, 0.18, 0.89, 0.02), gold(), [0, 0.1, 0]); add(p, box(0.89, 0.18, 0.17, 0.02), gold(), [0, 0.1, 0]); for (const s of [-1, 1]) add(p, tor(0.15, 0.052, 10, 24), gold(), [s * 0.16, 0.3, 0.02], { rot: [0, 0, s * 0.4], scale: [1.1, 0.75, 1] }); add(p, sph(0.08, 14, 10), gold(), [0, 0.24, 0.03]);
  },
  loom(p) { // the golden loom
    const g = gold(0.35); for (const s of [-1, 1]) { add(p, box(0.12, 1.0, 0.16, 0.04), g, [s * 0.42, 0, 0]); add(p, sph(0.09, 14, 10), g, [s * 0.42, 0.54, 0]); add(p, box(0.16, 0.08, 0.5, 0.03), g, [s * 0.42, -0.5, 0]); } for (const y of [0.4, -0.36]) add(p, cyl(0.06, 0.06, 0.8, 14), g, [0, y, 0], { rot: [0, 0, HALF / 2] });
    for (let i = 0; i < 9; i++) { const c = [0xff9fd0, 0xb98cff, 0x8fd0ff][i % 3]; add(p, cyl(0.016, 0.016, 0.74, 6), M(c, { em: c, ei: 0.35 }), [-0.3 + i * 0.075, 0.02, 0]); } add(p, box(0.68, 0.3, 0.05, 0.02), M(0xc79bff, { em: 0xb080ff, ei: 0.3 }), [0, -0.17, 0.01], { glow: 0.2 }); starPiece(p, 0.12, [0, -0.17, 0.05]); spark(p, 0.3, 0.6, 0.1, 0.1);
  },
  pouch(p, k) { // more and more stars
    const put = (x, y, z, r, a) => starPiece(p, r, [x, y, z], [-0.15, 0, a]);
    if (k === 0) { put(-0.2, -0.16, 0, 0.32, 0.2); put(0.24, -0.1, 0.06, 0.26, -0.25); put(0.02, 0.26, -0.05, 0.24, 0.05); return; }
    if (k === 1) { add(p, sph(0.44, 28, 20), M(VIOLET), [0, -0.2, 0], { scale: [1.05, 0.86, 0.9] }); add(p, cyl(0.3, 0.24, 0.16, 24), M(VIOLET), [0, 0.14, 0]); add(p, tor(0.25, 0.04, 8, 26), gold(), [0, 0.09, 0], { rot: [HALF / 2, 0, 0] }); put(-0.14, 0.32, 0.05, 0.2, 0.2); put(0.14, 0.3, 0.05, 0.19, -0.3); put(0.0, 0.46, -0.05, 0.18, 0); starPiece(p, 0.17, [0, -0.2, 0.39]); return; }
    add(p, box(1.0, 0.42, 0.62, 0.05), M(0x9a5f3a), [0, -0.32, 0]); for (const x of [-0.36, 0.36]) add(p, box(0.1, 0.45, 0.66, 0.02), gold(), [x, -0.32, 0]); add(p, box(1.02, 0.07, 0.65, 0.02), gold(), [0, -0.12, 0]);
    const n = k === 2 ? 7 : 12; for (let i = 0; i < n; i++) { const a = i * 2.4; const d = 0.34 * Math.sqrt(i / n); put(Math.cos(a) * d * 1.05, 0.0 + (1 - d / 0.36) * (k === 2 ? 0.26 : 0.44), Math.sin(a) * d * 0.5 + 0.06, k === 2 ? 0.2 : 0.21, a); } if (k === 3) { spark(p, 0.5, 0.42, 0.1, 0.13); spark(p, -0.48, 0.5, 0.1, 0.11); }
  },
  gems(p, k) { // moon gems: a few, a pouch, a chest, a great heap
    const put = (x, y, z, r, a, c) => gemPiece(p, r, [x, y, z], a, c);
    if (k === 0) { put(-0.24, -0.16, 0, 0.27, 0.18); put(0.27, -0.12, 0.04, 0.22, -0.22, 0x8fd0ff); put(0.03, 0.3, -0.05, 0.2, 0.05, 0xff9fe0); return; }
    if (k === 1) { put(0, 0.12, 0, 0.36, 0.06); put(-0.4, -0.22, 0.1, 0.2, 0.25, 0x8fd0ff); put(0.4, -0.2, 0.1, 0.22, -0.25, 0xff9fe0); put(-0.06, -0.42, 0.24, 0.17, 0.1, 0xc9a0ff); spark(p, 0.42, 0.44, 0.1, 0.12); return; }
    if (k === 2) { add(p, sph(0.46, 28, 20), M(VIOLET), [0, -0.22, 0], { scale: [1.05, 0.84, 0.9] }); add(p, cyl(0.34, 0.26, 0.16, 24), M(VIOLET), [0, 0.1, 0]); add(p, tor(0.27, 0.04, 8, 26), gold(), [0, 0.05, 0], { rot: [HALF / 2, 0, 0] }); put(-0.19, 0.27, 0.05, 0.2, 0.2); put(0.19, 0.26, 0.05, 0.19, -0.3, 0x8fd0ff); put(0.0, 0.44, -0.03, 0.2, 0, 0xff9fe0); add(p, extrude(crescent(0.16, 0.8, 0.45), 0.05, 0.02), gold(0.4), [0, -0.22, 0.4]); return; }
    const big = k - 3; // chests, fuller and fuller
    if (k === 5) add(p, cyl(0.78, 0.82, 0.08, 40), gold(0.3), [0, -0.58, 0]);
    add(p, box(1.0, 0.42, 0.62, 0.05), M(k === 5 ? 0x5b45b8 : 0x9a5f3a), [0, -0.32, 0]); for (const x of [-0.36, 0.36]) add(p, box(0.1, 0.45, 0.66, 0.02), gold(), [x, -0.32, 0]); add(p, box(1.02, 0.07, 0.65, 0.02), gold(), [0, -0.12, 0]); add(p, extrude(crescent(0.13, 0.8, 0.45), 0.05, 0.02), gold(0.5), [0, -0.32, 0.33]);
    const n = [7, 12, 18][big], C = [0xb85cff, 0x8fd0ff, 0xff9fe0];
    for (let i = 0; i < n; i++) { const a = i * 2.4, d = 0.38 * Math.sqrt(i / n); put(Math.cos(a) * d * 1.05, 0.02 + (1 - d / 0.4) * [0.26, 0.42, 0.56][big], Math.sin(a) * d * 0.5 + 0.06, 0.18, (i % 5 - 2) * 0.2, C[i % 3]); }
    if (big > 0) { spark(p, 0.52, 0.42, 0.1, 0.13); spark(p, -0.5, 0.5, 0.1, 0.11); } if (big > 1) { put(-0.66, -0.44, 0.3, 0.17, 0.3, 0x8fd0ff); put(0.66, -0.44, 0.3, 0.17, -0.3); spark(p, 0, 0.8, 0.1, 0.12); }
  },
  build(p) { // a house going up: a crane swings the roof in
    add(p, box(0.6, 0.42, 0.44, 0.04), M(CREAM), [-0.14, -0.36, 0]); add(p, box(0.15, 0.25, 0.04, 0.02), M(DEEP), [-0.27, -0.44, 0.22]); add(p, box(0.16, 0.15, 0.04, 0.02), G(0xffe39a, 1), [0.0, -0.33, 0.22], { glow: 0.5 });
    const roof = extrude(shape([[-0.42, 0], [0, 0.32], [0.42, 0]]), 0.5, 0.03); add(p, roof, M(VIOLET), [-0.14, -0.04, -0.02], { rot: [0, 0, 0.07] });
    for (const x of [-0.42, 0.14]) add(p, tube([[x, 0.04, 0], [-0.14, 0.46, 0]], 0.012, 6), M(DEEP));
    add(p, cyl(0.05, 0.05, 1.22, 10), gold(), [0.48, 0.0, 0]); add(p, box(0.92, 0.09, 0.09, 0.02), gold(), [0.14, 0.6, 0]); add(p, box(0.17, 0.17, 0.17, 0.03), M(0xf0608a), [0.58, 0.55, 0]); add(p, tube([[0.48, 0.3, 0], [0.18, 0.58, 0]], 0.025, 6), gold()); add(p, tube([[-0.14, 0.58, 0], [-0.14, 0.44, 0]], 0.018, 6), M(DEEP)); add(p, box(0.36, 0.09, 0.34, 0.03), M(DEEP), [0.48, -0.56, 0]);
  },
  rank(p) { // a medal
    for (const s of [-1, 1]) add(p, box(0.2, 0.52, 0.04, 0.02), M(s < 0 ? 0xf0608a : BLUE), [s * 0.12, 0.34, -0.03], { rot: [0, 0, s * -0.3] }); add(p, cyl(0.36, 0.36, 0.1, 36), gold(0.35), [0, -0.18, 0], { rot: [HALF / 2, 0, 0] }); add(p, tor(0.33, 0.045, 8, 36), M(0xffe08a), [0, -0.18, 0.05]); add(p, extrude(crescent(0.2, 0.8, 0.45), 0.05, 0.02), M(CREAM, { em: 0xffe0a0, ei: 0.3 }), [0, -0.18, 0.06]);
  },
  book(p) { // the journal
    const q = grp(p, [0, 0, 0], [0, -0.3, 0.08]); add(q, box(0.78, 0.98, 0.08, 0.04), M(VIOLET), [0, 0, 0.13]); add(q, box(0.78, 0.98, 0.08, 0.04), M(DEEP), [0, 0, -0.13]); add(q, box(0.7, 0.9, 0.2, 0.02), M(CREAM), [0.03, 0, 0]); add(q, cyl(0.17, 0.17, 0.98, 18), M(DEEP), [-0.36, 0, 0], { scale: [0.5, 1, 1] });
    add(q, extrude(crescent(0.22, 0.8, 0.45), 0.05, 0.02), gold(0.4), [0.03, 0.08, 0.18]); for (const [x, y] of [[-0.29, 0.4], [0.33, 0.4], [-0.29, -0.4], [0.33, -0.4]]) add(q, box(0.13, 0.13, 0.11, 0.03), gold(), [x, y, 0.13]); add(q, box(0.1, 0.34, 0.03, 0.01), M(0xf0608a), [0.2, -0.56, 0]);
  },
  face(p) { // a sleepy helper, bareheaded; the cap is a picture of its own
    add(p, cap(0.24, 0.12, 10, 24), M(0x6f62c8), [0, -0.52, 0], { scale: [1.25, 1, 0.9] }); add(p, sph(0.42, 34, 26), M(0xffe2cc), [0, -0.08, 0]);
    for (const s of [-1, 1]) { add(p, tor(0.075, 0.018, 6, 16, HALF), M(P.ink), [s * 0.17, -0.1, 0.385], { rot: [0, 0, HALF] }); add(p, sph(0.07, 12, 8), M(0xff9fae), [s * 0.26, -0.2, 0.31], { scale: [1.2, 0.7, 0.4] }); add(p, sph(0.09, 14, 10), M(0xffd8bf), [s * 0.41, -0.12, 0]); } add(p, tor(0.05, 0.015, 6, 14, HALF), M(0xc06a5a), [0, -0.2, 0.39], { rot: [0, 0, HALF] });
  },
  cap(p) { // white, tinted in the game
    add(p, sph(0.375, 32, 20, 0, TAU, 0, HALF / 2), M(0xffffff), [0, 0.1, 0]); add(p, tube([[0, 0.36, 0], [0.1, 0.52, 0], [0.28, 0.54, 0.04], [0.42, 0.34, 0.08]], 0.13, 24), M(0xffffff)); add(p, sph(0.2, 20, 14), M(0xffffff), [0.03, 0.42, 0]);
  },
  brim(p) { add(p, tor(0.4, 0.075, 12, 40), M(CREAM), [0, 0.06, 0], { rot: [HALF / 2, 0, 0] }); add(p, sph(0.12, 18, 14), M(CREAM), [0.52, 0.27, 0.1]); },
  pass(p) { // the Night Pass: a ticket with a moon, its stub half torn
    const q = grp(p, [0, 0, 0], [0, -0.2, 0.22]); add(q, box(0.74, 0.62, 0.07, 0.06), M(VIOLET), [-0.16, 0, 0]); add(q, box(0.3, 0.62, 0.07, 0.06), M(0x9a7ce6), [0.42, -0.02, 0.01], { rot: [0, 0, -0.1] });
    add(q, box(0.64, 0.52, 0.06, 0.04), M(DEEP), [-0.16, 0, 0.014]); for (const y of [-0.24, -0.12, 0, 0.12, 0.24]) add(q, sph(0.024, 10, 8), M(CREAM), [0.24, y, 0.04]);
    add(q, extrude(crescent(0.19, 0.8, 0.45), 0.06, 0.02), gold(0.45), [-0.2, 0.02, 0.05]); starPiece(q, 0.1, [0.43, 0, 0.07]); for (const [x, y] of [[0.05, 0.14], [0.02, -0.13]]) starPiece(q, 0.055, [x, y, 0.05], [0, 0, 0.3], CREAM); spark(p, -0.5, 0.42, 0.1, 0.12); spark(p, 0.5, -0.42, 0.1, 0.09);
  },
  next(p) { // what comes next: a spyglass that has found a star
    const q = grp(p, [-0.06, 0.06, 0], [0, -0.5, 0.42]); add(q, cyl(0.15, 0.15, 0.34, 26), M(VIOLET), [-0.32, 0, 0], { rot: [0, 0, HALF / 2] }); add(q, cyl(0.18, 0.18, 0.36, 26), M(0x9a7ce6), [0, 0, 0], { rot: [0, 0, HALF / 2] }); add(q, cyl(0.24, 0.21, 0.3, 28), M(VIOLET), [0.32, 0, 0], { rot: [0, 0, HALF / 2] });
    for (const [x, r] of [[-0.49, 0.16], [-0.16, 0.19], [0.17, 0.215], [0.47, 0.25]]) add(q, tor(r, 0.035, 8, 28), gold(), [x, 0, 0], { rot: [0, HALF / 2, 0] }); add(q, sph(0.21, 20, 14), G(0x9fdcff, 0.9), [0.45, 0, 0], { scale: [0.25, 1, 1], glow: 0.4 });
    add(p, cyl(0.05, 0.07, 0.22, 14), gold(), [-0.04, -0.2, 0]); for (const a of [-0.5, 0.5]) add(p, cap(0.035, 0.42, 6, 10), M(0x9a5f3a), [-0.04 + Math.sin(a) * 0.3, -0.46, a * 0.2], { rot: [0, 0, a] }); starPiece(p, 0.15, [0.46, 0.5, 0.05], [0, 0, 0.2]); spark(p, 0.1, 0.56, 0, 0.08);
  },
  letter(p) { // a letter with a heart for a seal
    const q = grp(p, [0, 0, 0], [0, -0.2, 0.08]); add(q, box(0.96, 0.64, 0.1, 0.05), M(CREAM), [0, -0.04, 0]); add(q, extrude(shape([[-0.45, 0.27], [0.45, 0.27], [0, -0.12]]), 0.05, 0.015), M(0xf5dcb0), [0, 0.0, 0.05]);
    for (const s of [-1, 1]) add(q, sph(0.1, 18, 12), M(0xf0608a, { em: 0xf0608a, ei: 0.2 }), [s * 0.07, -0.03, 0.1], { scale: [1, 1, 0.5] }); add(q, extrude(shape([[-0.155, 0.02], [0.155, 0.02], [0, -0.18]]), 0.07, 0.03), M(0xf0608a, { em: 0xf0608a, ei: 0.2 }), [0, -0.07, 0.07]); spark(p, 0.46, 0.44, 0.1, 0.12);
  },
  news(p) { // a horn
    const q = grp(p, [0, 0, 0], [0, -0.35, 0.2]); add(q, lathe([[0.1, 0], [0.13, 0.2], [0.24, 0.5], [0.42, 0.72], [0.38, 0.72], [0.2, 0.48], [0.08, 0.2]], 28), gold(), [-0.38, 0, 0], { rot: [0, 0, -HALF / 2] }); add(q, cyl(0.14, 0.14, 0.24, 20), M(0xf0608a), [-0.42, 0, 0], { rot: [0, 0, HALF / 2] }); add(q, box(0.09, 0.34, 0.1, 0.03), M(DEEP), [-0.26, -0.24, 0], { rot: [0, 0, 0.2] });
  },
};
function menu(opt) { const g = new T.Group(); MAKE[opt.k](front(g, 0.8, opt.tilt || 0), opt.n || 0); return g; }

// The keepsake of Opening Night: a tall gold lantern with a star in it,
// bunting on its post. Only first-nighters have one.
function openingLantern() {
  const g = new T.Group(); const gd = gold(0.3);
  add(g, cyl(0.42, 0.5, 0.12, 28), M(DEEP), [0, 0.06, 0]); add(g, cyl(0.34, 0.38, 0.1, 28), gd, [0, 0.16, 0]);
  add(g, cyl(0.055, 0.075, 1.3, 16), M(VIOLET), [0, 0.82, 0]); for (const y of [0.36, 0.9, 1.42]) add(g, tor(0.08, 0.03, 8, 20), gd, [0, y, 0], { rot: [HALF / 2, 0, 0] });
  add(g, cyl(0.32, 0.2, 0.1, 8), gd, [0, 1.52, 0]); add(g, cyl(0.3, 0.3, 0.62, 8), G(0xffe39a, 0.9), [0, 1.86, 0], { glow: 0.5 }); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU; add(g, box(0.045, 0.68, 0.045, 0.01), gd, [Math.sin(a) * 0.3, 1.86, Math.cos(a) * 0.3], { rot: [0, a, 0] }); }
  add(g, cone(0.44, 0.36, 8), M(VIOLET), [0, 2.36, 0]); add(g, cyl(0.38, 0.4, 0.07, 8), gd, [0, 2.2, 0]); const st = grp(g, [0, 2.7, 0], [0, deg(45), 0]); starPiece(st, 0.24, [0, 0, 0]);
  const face = grp(g, [0, 1.86, 0], [0, deg(45), 0]); starPiece(face, 0.2, [0, 0, 0.34], [0, 0, 0], 0xff8fc0);
  for (const s of [-1, 1]) { const w = grp(g, [0, 0, 0], [0, deg(45), 0]); add(w, tube([[0, 1.42, 0], [s * 0.4, 1.2, 0.06], [s * 0.78, 1.3, 0]], 0.014, 14), M(CREAM)); [[0.2, 1.25, PINK], [0.4, 1.16, BLUE], [0.6, 1.19, MINT]].forEach(([x, y, c]) => add(w, extrude(shape([[-0.08, 0], [0.08, 0], [0, -0.17]]), 0.02, 0.005), M(c), [s * x, y, 0.05])); }
  return g;
}
export const MENU = { menu, openingLantern };
