// Dreamloom 1.6, the Hourglass Dunes: oases, sleepy camels, the Sandglass
// Market, the Great Hourglass, Grain and the Sandman, the Sandglass Railway
// and the friends of the sands. All procedural, written for Dreamloom.
// Front faces +Z.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, lathe, extrude, shape, tube, star, crescent, rng, deg, lantern } from './kit.js';

const TAU = Math.PI * 2;
const HALF = Math.PI;
const SAND = [0xf2cb7e, 0xe6b663, 0xf8dca0];
const PURPLE = 0x7a4c8a;
const GLASS = () => M(0xcdf0ff, { em: 0x6fb8e0, ei: 0.25, rough: 0.12 });
const GLOW = 0xffcf6a;
const CAMEL = 0xe8c39a;

function face(p, z, k = 1, shut = false, y = 0) {
  const ink = M(P.ink);
  for (const s of [-1, 1]) {
    if (shut) add(p, tor(0.04 * k, 0.011 * k, 5, 14, HALF), ink, [s * 0.1 * k, y + 0.03 * k, z], { rot: [0, 0, HALF] });
    else { add(p, sph(0.036 * k, 12, 10), ink, [s * 0.1 * k, y + 0.03 * k, z], { scale: [1, 1.15, 0.5] }); add(p, sph(0.012 * k, 6, 5), M(0xffffff, { em: 0xffffff, ei: 2 }), [s * 0.1 * k + 0.012 * k, y + 0.048 * k, z + 0.018 * k]); }
    add(p, sph(0.032 * k, 10, 6), M(0xff8f9c), [s * 0.17 * k, y - 0.035 * k, z - 0.005], { scale: [1.2, 0.7, 0.3] });
  }
  add(p, tor(0.03 * k, 0.009 * k, 5, 12, HALF), ink, [0, y - 0.02 * k, z + 0.004], { rot: [0, 0, HALF] });
}

// Green that spreads from the water and thins out into the sand; no plate.
const base = (g, r = 0.86) => { const q = rng(9), c = [0x7fae6a, 0x93bd70, 0x6fa86f]; for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, d = r * (0.42 + q() * 0.42), k = r * (0.24 + q() * 0.16); add(g, sph(k, 18, 8), M(c[i % 3]), [Math.cos(a) * d, 0.02, Math.sin(a) * d], { scale: [1.25, 0.16, 1] }); } add(g, sph(r * 0.7, 26, 8), M(c[0]), [0, 0.03, 0], { scale: [1, 0.1, 1] }); for (let i = 0; i < 20; i++) { const a = q() * TAU, d = r * (0.85 + q() * 0.25); add(g, cone(0.018, 0.1 + q() * 0.08, 4), M(c[i % 3]), [Math.cos(a) * d, 0.05, Math.sin(a) * d], { rot: [(q() - 0.5) * 0.6, 0, (q() - 0.5) * 0.6] }); } };
function palm(p, x, z, k = 1, lean = 0.08) {
  add(p, tube([[x, 0.05, z], [x + lean * k, 0.4 * k, z], [x + lean * 0.6 * k, 0.8 * k, z]], 0.042 * k, 12), M(P.wood));
  const tx = x + lean * 0.6 * k, ty = 0.82 * k;
  for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; add(p, sph(0.2 * k, 12, 6), M(i % 2 ? 0x5fb87c : 0x74cc8c), [tx + Math.cos(a) * 0.17 * k, ty - 0.02, z + Math.sin(a) * 0.17 * k], { scale: [1.25, 0.22, 0.48], rot: [0, -a, -0.35] }); }
  for (let i = 0; i < 3; i++) add(p, sph(0.045 * k, 10, 8), M(0xd98a4a), [tx + Math.cos(i * 2.1) * 0.06, ty - 0.08 * k, z + Math.sin(i * 2.1) * 0.06]);
}
const pond = (p, x, z, r, c = 0x4fc0d8) => { add(p, tor(r, 0.05, 8, 30), M(0x9fcf72), [x, 0.12, z], { rot: [Math.PI / 2, 0, 0] }); add(p, cyl(r, r, 0.03, 28), G(c, 0.6), [x, 0.13, z], { glow: 0.25 }); };

// Each good, small: also what a load looks like on a camel.
function goodShape(p, k, s = 1) {
  const b = grp(p); b.scale.setScalar(s);
  if (k === 0) { // a lullaby shell: a spiral that hums
    const c = M(0xffb8c8), c2 = M(0xfff0e4); add(b, sph(0.24, 24, 18), c, [0.05, 0, 0], { scale: [1.05, 0.95, 0.8] }); for (let i = 0; i < 5; i++) add(b, tor(0.2 - i * 0.035, 0.05 - i * 0.006, 8, 26), i % 2 ? c2 : c, [0.05 - i * 0.085, 0.02 + i * 0.05, 0], { rot: [0, Math.PI / 2, 0], scale: [1, 1, 1] }); add(b, cone(0.05, 0.16, 12), c2, [-0.4, 0.26, 0], { rot: [0, 0, 1.0] }); add(b, sph(0.13, 18, 12), M(0xffe2d2, { em: 0xff9fb0, ei: 0.3 }), [0.14, -0.02, 0.15], { scale: [1, 1.2, 0.4], glow: 0.3 });
  } else if (k === 1) { // moon tea: a round pot with a crescent
    const c = M(0x8fd0c4), gd = M(P.gold); add(b, sph(0.25, 26, 20), c, [0, 0, 0], { scale: [1.1, 0.92, 1.1] }); add(b, cyl(0.11, 0.13, 0.05, 20), gd, [0, 0.22, 0]); add(b, sph(0.045, 12, 8), gd, [0, 0.28, 0]); add(b, tube([[0.24, -0.02, 0], [0.36, 0.04, 0], [0.42, 0.18, 0]], 0.042, 12), c); add(b, tor(0.13, 0.03, 8, 20, HALF), gd, [-0.27, 0, 0], { rot: [0, 0, Math.PI / 2] }); add(b, extrude(crescent(0.12, 0.8, 0.45), 0.03, 0.01), G(0xfff0b8, 1.1), [0, 0, 0.26], { glow: 0.6 });
  } else if (k === 2) { // cactus honey: a jar with a flower on it
    add(b, sph(0.25, 26, 18), G(0xffa92e, 0.6), [0, -0.04, 0], { scale: [1, 1, 1], glow: 0.3 }); add(b, cyl(0.17, 0.2, 0.08, 22), M(0xfff3dc), [0, 0.19, 0]); add(b, cyl(0.2, 0.2, 0.06, 22), M(0x5fb87c), [0, 0.25, 0]); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU; add(b, sph(0.055, 12, 8), M(0xff8fc0), [Math.cos(a) * 0.065, 0.32, Math.sin(a) * 0.065], { scale: [1, 0.6, 1] }); } add(b, sph(0.035, 10, 8), M(0xffe08a), [0, 0.35, 0]); add(b, box(0.2, 0.14, 0.03, 0.02), M(0xfff3dc), [0, -0.05, 0.245]); add(b, sph(0.04, 10, 8), M(0xffa92e), [0, -0.05, 0.27], { scale: [1, 1.3, 0.4] });
  } else if (k === 3) { // dune glass: a cluster of clear prisms
    for (const [x, y, z, r, h, a, c] of [[0, 0.03, 0, 0.13, 0.36, 0, 0x8fe8ff], [-0.17, -0.06, 0.05, 0.09, 0.24, 0.35, 0xb8c8ff], [0.18, -0.05, 0.03, 0.1, 0.28, -0.3, 0x9ff0d8], [0.05, -0.14, 0.16, 0.075, 0.16, -0.1, 0xffffff]]) { const m = M(c, { em: c, ei: 0.35, rough: 0.08 }); const q = grp(b, [x, y, z], [0, 0.4, a]); add(q, cyl(r, r * 0.8, h, 6), m, [0, 0, 0], { glow: 0.35 }); add(q, cone(r, r * 1.2, 6), m, [0, h / 2 + r * 0.6, 0], { glow: 0.35 }); } add(b, cyl(0.28, 0.3, 0.07, 20), M(SAND[1]), [0, -0.22, 0.03]);
  } else if (k === 4) { // mirage silk: a bolt, shimmering
    const cs = [0xc79bff, 0xff9fd0, 0x8fd0ff]; for (let i = 0; i < 3; i++) { const y = i === 2 ? 0.13 : -0.11, x = i === 2 ? 0 : (i ? 0.15 : -0.15); const m = M(cs[i], { em: cs[i], ei: 0.18, rough: 0.35 }); add(b, cyl(0.135, 0.135, 0.52, 26), m, [x, y, 0], { rot: [Math.PI / 2, 0, 0], glow: 0.15 }); for (const s of [-1, 1]) add(b, cyl(0.05, 0.05, 0.56 + 0.02, 14), M(P.gold), [x, y, 0], { rot: [Math.PI / 2, 0, 0] }); add(b, tor(0.09, 0.012, 6, 22), M(0xffffff), [x, y, 0.262]); } add(b, tor(0.3, 0.022, 6, 34), M(P.gold), [0, 0, 0.05], { scale: [1, 0.9, 1] });
  } else { // sleep sand: a tied sack that glimmers violet
    const c = M(0x9b86e0); add(b, sph(0.25, 24, 18), c, [0, -0.05, 0], { scale: [1.08, 0.95, 1] }); add(b, cone(0.12, 0.2, 18), c, [0, 0.19, 0]); add(b, tor(0.075, 0.025, 8, 20), M(P.gold), [0, 0.2, 0], { rot: [Math.PI / 2, 0, 0] }); add(b, cone(0.11, 0.12, 18), c, [0, 0.28, 0], { rot: [Math.PI, 0, 0] }); add(b, sph(0.1, 14, 8), G(0xd8c8ff, 1.3), [0, 0.33, 0], { scale: [1, 0.5, 1], glow: true }); add(b, extrude(crescent(0.12, 0.8, 0.45), 0.03, 0.01), G(0xefe6ff, 1.2), [0, -0.05, 0.25], { glow: 0.7 });
  }
  return b;
}
function good(opt) { const g = new T.Group(); goodShape(grp(g, [0, 0.42, 0], [0, deg(45), 0]), opt.k, 1.25); return g; }

// An oasis: water, palms, and what it makes.
function oasis(opt) {
  const g = new T.Group(); const k = opt.k; base(g); const r = rng(k + 3);
  pond(g, 0.16, 0.3, 0.36, [0x4fc0d8, 0x7fe0c0, 0x5ac8e8, 0x9fe8ff, 0x9a9cf8, 0x8a78e8][k]);
  palm(g, -0.52, -0.14, 1.15, 0.1); if (k !== 3) palm(g, 0.62, -0.32, 0.85, -0.08);
  for (let i = 0; i < 6; i++) { const a = r() * TAU, d = 0.62 + r() * 0.15; add(g, sph(0.05 + r() * 0.03, 10, 6), M(i % 2 ? 0x7fcf94 : 0x5fb87c), [Math.cos(a) * d, 0.12, Math.sin(a) * d], { scale: [1.2, 0.8, 1.2] }); }
  const t = grp(g, [-0.08, 0.1, -0.3], [0, deg(45), 0]);
  const tent = (c, c2) => { for (let i = 0; i < 8; i++) { const a0 = i / 8 * TAU; add(t, cone(0.36, 0.42, 8), M(c), [0, 0.55, 0], { rot: [0, a0 * 0, 0] }); } add(t, cyl(0.34, 0.34, 0.36, 8), M(c2), [0, 0.18, 0]); add(t, sph(0.05, 10, 8), G(GLOW, 1.2), [0, 0.8, 0], { glow: true }); add(t, box(0.17, 0.26, 0.04, 0.02), M(PURPLE), [0, 0.13, 0.32]); };
  if (k === 0) { const s = goodShape(grp(t, [0, 0.42, 0]), 0, 1.55); s.rotation.y = 0.1; for (let i = 0; i < 3; i++) add(g, sph(0.05, 12, 8), M(0xffd0dc), [0.55 - i * 0.14, 0.13, 0.66 + (i % 2) * 0.06], { scale: [1.2, 0.6, 1] }); }
  if (k === 1) { tent(0x6fc0b0, 0xfff3dc); goodShape(grp(g, [-0.42, 0.24, 0.52], [0, deg(45), 0]), 1, 0.75); for (let i = 0; i < 3; i++) add(g, sph(0.05 + i * 0.02, 10, 8), M(0xffffff, { em: 0xffffff, ei: 0.2 }), [-0.28 + i * 0.05, 0.52 + i * 0.13, 0.4]); }
  if (k === 2) { const c = M(0x5fae7c); for (const [x, h, w] of [[0, 0.7, 0.16], [-0.3, 0.42, 0.11], [0.3, 0.5, 0.12]]) { add(t, cap(w, h, 8, 16), c, [x, h / 2 + 0.05, 0]); add(t, sph(0.075, 12, 8), M(0xff8fc0), [x, h + w + 0.06, 0], { scale: [1, 0.7, 1] }); } add(t, tube([[0.14, 0.3, 0], [0.3, 0.3, 0.05], [0.3, 0.5, 0.05]], 0.06, 12), c); goodShape(grp(g, [-0.45, 0.24, 0.5], [0, deg(45), 0]), 2, 0.8); }
  if (k === 3) { const s = goodShape(grp(t, [0.05, 0.36, 0]), 3, 1.7); s.rotation.y = 0.2; goodShape(grp(g, [-0.5, 0.2, 0.45], [0, deg(45), 0]), 3, 0.7); goodShape(grp(g, [0.62, 0.18, -0.2], [0, deg(45), 0]), 3, 0.6); }
  if (k === 4) { const wd = M(P.woodDark); for (const x of [-0.42, 0.42]) add(t, cyl(0.03, 0.03, 0.95, 8), wd, [x, 0.46, 0]); add(t, cyl(0.025, 0.025, 0.95, 8), M(P.gold), [0, 0.92, 0], { rot: [0, 0, Math.PI / 2] }); [0xc79bff, 0xff9fd0, 0x8fd0ff].forEach((c, i) => add(t, box(0.24, 0.62 - i * 0.06, 0.035, 0.015), M(c, { em: c, ei: 0.2 }), [-0.27 + i * 0.27, 0.6 + i * 0.03, 0.02], { rot: [0.05 * (i - 1), 0, 0], glow: 0.15 })); goodShape(grp(g, [-0.45, 0.24, 0.52], [0, deg(45), 0]), 4, 0.65); }
  if (k === 5) { const gl = GLASS(); add(t, cyl(0.24, 0.3, 0.2, 20), M(PURPLE), [0, 0.1, 0]); add(t, sph(0.3, 26, 18), G(0xa890f0, 0.7), [0, 0.44, 0], { glow: 0.5 }); add(t, sph(0.33, 26, 18), gl, [0, 0.44, -0.06], { glow: 0.2 }); add(t, extrude(crescent(0.17, 0.8, 0.45), 0.05, 0.015), G(0xfff0b8, 1.3), [0, 0.45, 0.31], { glow: true }); goodShape(grp(g, [-0.46, 0.22, 0.5], [0, deg(45), 0]), 5, 0.75); }
  return g;
}

// A sleepy camel pulling a sand-sailer; seen from the side, going right.
function camel(p, x, k = 1, night = PURPLE) {
  const c = grp(p, [x, 0, 0]); c.scale.setScalar(k); const cm = M(CAMEL);
  add(c, sph(0.27, 22, 16), cm, [0, 0.42, 0], { scale: [1.35, 0.85, 0.85] }); add(c, sph(0.16, 18, 12), cm, [-0.04, 0.63, 0]);
  add(c, box(0.32, 0.07, 0.46, 0.03), M(0xe86f9c), [-0.04, 0.63, 0], { rot: [0, 0, 0] }); add(c, box(0.3, 0.24, 0.04, 0.02), M(0xe86f9c), [-0.04, 0.5, 0.235]); for (let i = 0; i < 4; i++) add(c, sph(0.025, 8, 6), M(P.gold), [-0.15 + i * 0.075, 0.37, 0.25]);
  add(c, tube([[0.27, 0.42, 0], [0.45, 0.45, 0], [0.46, 0.68, 0.0], [0.48, 0.84, 0]], 0.078, 16), cm); add(c, sph(0.135, 20, 14), cm, [0.54, 0.9, 0], { scale: [1.3, 0.95, 0.95] }); add(c, sph(0.09, 16, 10), M(0xf6dcc0), [0.68, 0.86, 0], { scale: [1.1, 0.85, 1] });
  add(c, tor(0.035, 0.011, 5, 14, HALF), M(P.ink), [0.57, 0.92, 0.125], { rot: [0, 0.3, HALF] }); add(c, sph(0.03, 10, 6), M(0xff8f9c), [0.62, 0.86, 0.115], { scale: [1.2, 0.7, 0.4] }); for (const s of [-1, 1]) add(c, sph(0.045, 10, 8), cm, [0.44, 1.01, s * 0.09], { scale: [0.8, 1.2, 0.6] });
  add(c, cone(0.12, 0.26, 16), M(night), [0.5, 1.1, 0], { rot: [0, 0, 0.4] }); add(c, tor(0.115, 0.03, 8, 20), M(0xffffff), [0.53, 1.0, 0], { rot: [Math.PI / 2, 0.3, 0] }); add(c, sph(0.045, 10, 8), M(0xffffff), [0.43, 1.23, 0]);
  for (const [lx, lz, a] of [[-0.2, 0.13, 0.15], [0.2, 0.13, -0.15], [-0.24, -0.13, -0.12], [0.17, -0.13, 0.2]]) { add(c, cap(0.05, 0.24, 6, 10), cm, [lx, 0.18, lz], { rot: [0, 0, a] }); add(c, sph(0.06, 10, 6), M(0xc99a70), [lx + a * 0.2, 0.03, lz], { scale: [1.2, 0.6, 1] }); }
  add(c, tube([[-0.34, 0.46, 0], [-0.44, 0.38, 0], [-0.43, 0.26, 0]], 0.022, 8), cm); add(c, sph(0.04, 8, 6), M(P.wood), [-0.43, 0.24, 0]); return c;
}
function caravan(opt) {
  const g = new T.Group(); const b = grp(g, [0.1, 0, 0], [0, deg(45), 0]); camel(b, 0.5, 1);
  const s = grp(b, [-0.62, 0, 0]); const w = M(P.woodLight), d = M(P.woodDark);
  for (const z of [-0.22, 0.22]) add(s, tube([[0.5, 0.18, z], [0.36, 0.05, z], [-0.42, 0.05, z], [-0.5, 0.12, z]], 0.032, 20), d);
  add(s, box(0.86, 0.1, 0.5, 0.04), w, [0, 0.2, 0]); add(s, box(0.86, 0.16, 0.05, 0.02), M(PURPLE), [0, 0.3, 0.24]); add(s, box(0.86, 0.16, 0.05, 0.02), M(PURPLE), [0, 0.3, -0.24]);
  add(s, cyl(0.026, 0.026, 1.25, 10), d, [-0.02, 0.86, 0]); const sail = shape([[0, 0], [0.62, 0.05], [0.42, 0.45], [0, 0.95]]); add(s, extrude(sail, 0.02, 0.008), M(0xfff0d8), [0.02, 0.46, 0], { rot: [0, 0.15, 0] }); add(s, extrude(shape([[0, 0], [-0.4, 0.05], [0, 0.72]]), 0.02, 0.008), M(0xff9fc0), [-0.05, 0.5, 0], { rot: [0, -0.15, 0] }); add(s, extrude(crescent(0.12, 0.8, 0.45), 0.02, 0.006), G(GLOW, 1), [0.22, 0.82, 0.03], { rot: [0, 0.15, 0], glow: 0.6 });
  add(s, extrude(shape([[0, 0], [-0.24, 0.05], [0, 0.12]]), 0.015, 0.004), M(0xffc84a), [-0.02, 1.38, 0]);
  if (opt.load !== false) { add(s, sph(0.15, 16, 12), M(0x9b86e0), [-0.3, 0.38, 0.06]); add(s, box(0.24, 0.2, 0.24, 0.03), w, [0.26, 0.36, 0.04]); add(s, sph(0.12, 14, 10), M(0xffb8c8), [-0.05, 0.36, 0.12]); }
  add(b, tube([[-0.14, 0.24, 0.12], [0.05, 0.36, 0.2], [0.3, 0.42, 0.22]], 0.016, 14), M(0xfff3dc)); lantern(s, [0.46, 0.44, 0.2], 1.1, 0xffe08a); return g;
}

function hourglass(p, lvl, H = 1.7, R = 0.42) {
  // Sand below grows as the bank fills; a thread falls while it isn't full.
  const h = grp(p, [0, 0, 0], [0, deg(45), 0]); const wood = M(PURPLE), gold = M(P.gold); const y1 = H + 0.1;
  for (const y of [0.05, y1]) { add(h, cyl(R * 1.32, R * 1.4, 0.13, 30), wood, [0, y, 0]); add(h, tor(R * 1.34, 0.035, 8, 40), gold, [0, y, 0], { rot: [Math.PI / 2, 0, 0] }); }
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + deg(45); add(h, cyl(0.04, 0.04, H, 10), gold, [Math.cos(a) * R * 1.22, H / 2 + 0.08, Math.sin(a) * R * 1.22]); add(h, sph(0.065, 12, 8), gold, [Math.cos(a) * R * 1.22, H / 2 + 0.08, Math.sin(a) * R * 1.22]); }
  const q = (v) => 0.12 + v * (H - 0.08); const prof = [[0.02, 0], [0.86, 0.01], [1, 0.12], [0.94, 0.26], [0.6, 0.4], [0.16, 0.485], [0.12, 0.5], [0.16, 0.515], [0.6, 0.6], [0.94, 0.74], [1, 0.88], [0.86, 0.99], [0.02, 1]];
  // The pane is drawn dark and thin behind; the sand in front keeps its glow.
  add(h, lathe(prof.map(([r, v]) => [r * R, q(v)]), 34), M(0xa8dcf4, { em: 0x5fa8d8, ei: 0.22, rough: 0.1 }), [0, 0, -0.04], { glow: 0.12 });
  const sand = G(GLOW, 1); const low = 0.04 + 0.28 * lvl; const wide = (v) => v < 0.26 ? 0.96 : 0.96 - (v - 0.26) * 2.3;
  if (lvl > 0) { const top = low; add(h, lathe([[0.02, q(0.012)], [R * 0.86, q(0.015)], [R * 0.98, q(Math.min(top, 0.12))], [R * wide(top) * 0.97, q(top * 0.9)], [R * 0.02, q(top + 0.09)]], 34), sand, [0, 0, 0.045], { glow: 0.75 }); }
  if (lvl < 1) { const s = 0.24 * (1 - lvl) + 0.04; const vt = 0.56 + s; add(h, lathe([[R * 0.08, q(0.51)], [R * 0.52, q(0.575)], ...(vt > 0.76 ? [[R * 0.99, q(0.74)]] : []), [R * (vt < 0.74 ? 0.5 + (vt - 0.56) * 2.3 : 0.94), q(vt)], [R * 0.02, q(vt - 0.03)]], 34), sand, [0, 0, 0.045], { glow: 0.75 }); add(h, cyl(0.014, 0.014, H * 0.36, 8), sand, [0, q(0.3), 0.05], { glow: true }); }
  add(h, extrude(crescent(0.17, 0.8, 0.45), 0.05, 0.015), G(0xfff0b8, 1.3), [0, y1 + 0.27, 0], { glow: true });
  return h;
}
function greatGlass(opt) {
  const g = new T.Group(); add(g, cyl(0.86, 1.0, 0.16, 34), M(SAND[1]), [0, 0.0, 0]); add(g, cyl(0.74, 0.8, 0.14, 34), M(0xd8c6ea), [0, 0.12, 0]); add(g, cyl(0.62, 0.66, 0.1, 34), M(0xf0e4fa), [0, 0.22, 0]);
  hourglass(grp(g, [0, 0.27, 0]), opt.lvl / 4); for (const [x, z] of [[0.72, 0.3], [0.3, 0.72]]) lantern(g, [x, 0.18, z], 1.5, 0xffe08a); return g;
}

function market() {
  // The Sandglass Market: striped awnings round a tall tent.
  const g = new T.Group(); add(g, cyl(1.12, 1.24, 0.14, 34), M(SAND[1]), [0, 0.0, 0]); add(g, cyl(1.06, 1.1, 0.06, 34), M(SAND[2]), [0, 0.09, 0]); const t = grp(g, [-0.18, 0.1, -0.18], [0, deg(45), 0]);
  add(t, cyl(0.5, 0.52, 0.55, 12), M(0xfff0d8), [0, 0.28, 0]); for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU; const s = shape([[-0.17, 0], [0.17, 0], [0, 0.72]]); const q = grp(t, [Math.sin(a) * 0.62, 0.52, Math.cos(a) * 0.62], [0, a, 0]); add(q, extrude(s, 0.03, 0.01), M(i % 2 ? 0xfff0d8 : 0xe86f9c), [0, 0, 0], { rot: [-0.72, 0, 0] }); add(q, sph(0.17, 12, 8, 0, TAU, Math.PI / 2, Math.PI / 2), M(i % 2 ? 0xfff0d8 : 0xe86f9c), [0, 0.02, 0.01], { scale: [1, 0.45, 0.3] }); } add(t, cone(0.2, 0.3, 14), M(PURPLE), [0, 1.18, 0]); add(t, sph(0.06, 12, 8), G(GLOW, 1.4), [0, 1.36, 0], { glow: true });
  add(t, box(0.3, 0.42, 0.05, 0.04), G(0xffd28a, 0.9), [0, 0.24, 0.5], { glow: 0.6 });
  const stall = (x, z, r, c, k) => { const s = grp(g, [x, 0.1, z], [0, r, 0]); for (const v of [-0.26, 0.26]) add(s, cyl(0.022, 0.022, 0.62, 8), M(P.woodDark), [v, 0.31, 0.15]); add(s, box(0.6, 0.24, 0.3, 0.03), M(P.woodLight), [0, 0.13, 0]); for (let i = 0; i < 5; i++) add(s, box(0.125, 0.04, 0.46, 0.015), M(i % 2 ? 0xfff0d8 : c), [-0.25 + i * 0.125, 0.64, 0.02], { rot: [0.3, 0, 0] }); goodShape(grp(s, [-0.14, 0.34, 0.03]), k, 0.42); goodShape(grp(s, [0.14, 0.34, 0.03]), (k + 2) % 5, 0.42); };
  stall(0.72, 0.12, deg(60), 0x8fc9ff, 0); stall(0.12, 0.74, deg(30), 0xffc84a, 1);
  for (let i = 0; i < 7; i++) { const f = i / 6; add(g, sph(0.035, 10, 8), G([0xffe08a, 0xff9fd0, 0x9fe8ff][i % 3], 1.4), [0.9 - f * 0.95 + 0.05, 0.98 - Math.sin(f * HALF) * 0.16, 0.0 + f * 0.95], { glow: true }); } for (const [x, z] of [[0.95, -0.02], [-0.02, 0.98]]) add(g, cyl(0.02, 0.024, 0.92, 8), M(P.woodDark), [x, 0.54, z]);
  return g;
}

// A person of the dunes: a robe, a wrap round the head.
function person(p, o) {
  const b = grp(p, [0, 0, 0], [0, deg(45), 0]); const robe = M(o.robe), skin = M(o.skin); const k = o.kid ? 0.85 : 1; b.scale.setScalar(k);
  add(b, lathe([[0.02, 0.02], [0.27, 0.03], [0.25, 0.2], [0.19, 0.45], [0.13, 0.62], [0.02, 0.66]], 26), robe); add(b, tor(0.2, 0.03, 8, 28), M(o.sash), [0, 0.4, 0], { rot: [Math.PI / 2, 0, 0] }); for (const s of [-1, 1]) { add(b, cap(0.06, 0.2, 6, 12), robe, [s * 0.23, 0.42, 0.05], { rot: [-0.35, 0, s * 0.5] }); add(b, sph(0.058, 12, 8), skin, [s * 0.31, 0.31, 0.12]); add(b, sph(0.075, 12, 8), M(P.woodDark), [s * 0.1, 0.03, 0.18], { scale: [0.9, 0.6, 1.3] }); }
  add(b, sph(0.235, 26, 18), skin, [0, 0.82, 0.02]); face(b, 0.255, 1.0, o.shut, 0.8);
  if (o.wrap) { const w = M(o.wrap); add(b, sph(0.265, 24, 14, 0, TAU, 0, Math.PI / 2), w, [0, 0.87, -0.02]); add(b, tor(0.235, 0.05, 8, 30), w, [0, 0.9, -0.01], { rot: [Math.PI / 2 - 0.15, 0, 0] }); add(b, tor(0.225, 0.035, 8, 30), M(o.sash), [0, 0.97, -0.02], { rot: [Math.PI / 2 - 0.1, 0, 0] }); add(b, sph(0.045, 12, 8), G(o.gem ?? GLOW, 1.2), [0, 0.98, 0.215], { glow: 0.7 }); }
  return b;
}
function duner(opt) {
  const g = new T.Group(); const k = opt.k; const o = [
    { robe: 0xe86f9c, sash: 0xffc84a, skin: 0xc98f6a, wrap: 0xfff0d8, gem: 0x9fe8ff }, { robe: 0x5a8fd8, sash: 0xfff0d8, skin: 0x9a6a4c, wrap: 0xffb86a },
    { robe: 0x6fbf8a, sash: 0xe86f9c, skin: 0xffd9c4, wrap: 0x7a4c8a, gem: 0xffe08a }, { robe: 0x9b86e0, sash: 0x9fe8ff, skin: 0xe0ac84, wrap: 0xf0e4fa, gem: 0xff9fd0 },
    { robe: 0x4fb0b8, sash: 0xffe08a, skin: 0xffe0c8, wrap: 0xf07f9c }, { robe: 0xf2a05a, sash: 0x7a4c8a, skin: 0x8a5a40, wrap: 0x8fd0c4 }][k]; const b = person(g, o);
  if (k < 4) { add(b, cyl(0.016, 0.016, 1.0, 8), M(P.wood), [0.38, 0.5, 0.14]); add(b, tor(0.07, 0.016, 6, 18, HALF * 1.3), M(P.wood), [0.31, 1.0, 0.14]); lantern(b, [0.25, 0.84, 0.16], 0.9, [0xffe08a, 0x9fe8ff, 0xffb0d0, 0xc8b4ff][k]); }
  else { add(b, cyl(0.1, 0.085, 0.17, 16), M(P.woodLight), [0.37, 0.24, 0.18]); add(b, cyl(0.09, 0.09, 0.02, 16), G(0x6fd0f0, 0.8), [0.37, 0.33, 0.18], { glow: 0.4 }); add(b, tor(0.1, 0.013, 6, 18, HALF), M(P.gold), [0.37, 0.33, 0.18]); }
  return g;
}
function grain(opt) {
  // The Sandman's apprentice: a nightcap too big, a sack of sand.
  const g = new T.Group(); const b = person(g, { robe: 0x5a4a9c, sash: P.gold, skin: 0xffdcc0, kid: false }); const c = M(0xffd27a), hair = M(0xb87a4a);
  for (let i = 0; i < 7; i++) { const a = -0.9 + i * 0.3; add(b, sph(0.075, 12, 8), hair, [Math.sin(a) * 0.21, 0.96 + Math.cos(a) * 0.02, 0.13 * Math.cos(a) + 0.02]); }
  add(b, tor(0.225, 0.055, 10, 30), M(0xfff6e4), [0, 1.0, -0.02], { rot: [Math.PI / 2 - 0.15, 0, 0] }); add(b, tube([[0, 1.0, -0.03], [0.02, 1.2, -0.05], [0.16, 1.34, -0.04], [0.34, 1.26, 0.0]], 0.13, 22), c); add(b, sph(0.2, 20, 12), c, [0, 1.07, -0.03], { scale: [1.02, 0.75, 1.02] }); add(b, extrude(star(0.09, 0.045), 0.04, 0.015), G(GLOW, 1.5), [0.42, 1.2, 0.03], { glow: true });
  for (const [x, y, z] of [[-0.11, 0.24, 0.25], [0.1, 0.32, 0.22], [0.02, 0.14, 0.27]]) add(b, extrude(star(0.035, 0.017), 0.01, 0.004), G(0xffe9a0, 1.2), [x, y, z], { rot: [-0.2, 0, 0.2], glow: 0.7 });
  goodShape(grp(b, [-0.42, 0.26, 0.16]), 5, 0.72); if (opt.wave) add(b, sph(0.058, 12, 8), M(0xffdcc0), [0.42, 0.72, 0.1]); return g;
}
function sandman(opt) {
  // Asleep he is a hill in a blanket; awake he stretches over the dunes.
  const g = new T.Group(); const skin = M(0xffe0c4), beard = M(0xf8f0ff), cap_ = M(0x6a5ac0), gold = M(P.gold);
  if (!opt.awake) {
    add(g, cyl(1.12, 1.26, 0.14, 34), M(SAND[1]), [0, 0, 0]); const b = grp(g, [0, 0.05, 0], [0, deg(45), 0]);
    const q = [0x9b86e0, 0xb7a2f0, 0x8270d0]; add(b, sph(0.72, 34, 18, 0, TAU, 0, Math.PI / 2), M(q[0]), [0.24, 0, 0], { scale: [1.15, 0.95, 0.85] }); for (let i = 0; i < 9; i++) { const a = i * 0.7, e = 0.35 + (i % 3) * 0.3; add(b, extrude(star(0.09, 0.045), 0.02, 0.008), G(0xffe9a0, 1), [0.24 + Math.sin(a) * Math.cos(e) * 0.78, Math.sin(e) * 0.67 + 0.03, Math.abs(Math.cos(a)) * Math.cos(e) * 0.6 + 0.02], { rot: [-e, a * 0.2, 0], glow: 0.6 }); }
    add(b, sph(0.33, 28, 20), skin, [-0.74, 0.3, 0.12]); face(b, 0.44, 1.25, true, 0.32); b.children.slice(-5).forEach((m) => { m.position.x -= 0.72; }); for (let i = 0; i < 6; i++) add(b, sph(0.13, 14, 10), beard, [-0.98 + i * 0.095, 0.1 + Math.abs(2.5 - i) * 0.03, 0.36]); add(b, sph(0.055, 12, 8), M(0xffb8a0), [-0.73, 0.3, 0.46]);
    add(b, tor(0.3, 0.07, 10, 30), M(0xffffff), [-0.78, 0.5, 0.08], { rot: [Math.PI / 2 - 0.25, 0.3, 0] }); add(b, tube([[-0.8, 0.52, 0.06], [-0.92, 0.82, 0.04], [-1.16, 0.84, 0.1], [-1.24, 0.6, 0.16]], 0.17, 24), cap_); add(b, sph(0.1, 14, 10), G(0xfff0b8, 1.2), [-1.25, 0.47, 0.18], { glow: true });
    for (let i = 0; i < 3; i++) add(b, extrude(shape([[-0.06, 0.06], [0.06, 0.06], [0.06, 0.035], [-0.015, -0.035], [0.06, -0.035], [0.06, -0.06], [-0.06, -0.06], [-0.06, -0.035], [0.015, 0.035], [-0.06, 0.035]]), 0.03, 0.005), G(0xefe6ff, 1.2), [-0.45 + i * 0.17, 1.02 + i * 0.2, 0.1], { scale: 0.9 + i * 0.35, glow: 0.8 }); return g;
  }
  const b = grp(g, [0, 0, 0], [0, deg(45), 0]); add(b, lathe([[0.02, 0.0], [0.62, 0.02], [0.6, 0.3], [0.46, 0.75], [0.3, 1.05], [0.02, 1.1]], 34), M(0x7a68d0)); for (let i = 0; i < 11; i++) { const y = 0.12 + (i % 4) * 0.2, x = -0.4 + (i * 0.37) % 0.8; add(b, extrude(star(0.06, 0.03), 0.02, 0.006), G(0xffe9a0, 1.1), [x * (1 - y * 0.4), y, Math.sqrt(Math.max(0.02, 0.38 - x * x * 0.8)) * (1 - y * 0.32) + 0.03], { rot: [-0.3, 0, i], glow: 0.7 }); }
  add(b, tor(0.49, 0.05, 8, 36), gold, [0, 0.66, 0], { rot: [Math.PI / 2, 0, 0] }); for (const s of [-1, 1]) { add(b, cap(0.13, 0.5, 8, 16), M(0x7a68d0), [s * 0.55, 1.08, 0.06], { rot: [0, 0, -s * 0.65] }); add(b, sph(0.13, 16, 12), skin, [s * 0.78, 1.4, 0.08]); }
  add(b, sph(0.38, 30, 22), skin, [0, 1.38, 0.06]); face(b, 0.435, 1.55, false, 1.42); add(b, sph(0.07, 14, 10), M(0xffb8a0), [0, 1.38, 0.45]); for (let i = 0; i < 7; i++) { const a = -1.15 + i * 0.383; add(b, sph(0.15, 16, 12), beard, [Math.sin(a) * 0.32, 1.12 - Math.cos(a) * 0.06, 0.24 + Math.cos(a) * 0.1]); } add(b, sph(0.2, 18, 14), beard, [0, 0.96, 0.32], { scale: [1, 1.3, 0.7] }); for (const s of [-1, 1]) add(b, cap(0.05, 0.1, 6, 10), beard, [s * 0.1, 1.29, 0.44], { rot: [0, 0, s * 1.25] });
  add(b, tor(0.35, 0.08, 10, 32), M(0xffffff), [0, 1.62, 0.02], { rot: [Math.PI / 2 - 0.15, 0, 0] }); add(b, sph(0.32, 24, 14), cap_, [0, 1.7, 0.0], { scale: [1, 0.8, 1] }); add(b, tube([[0, 1.75, 0], [0.05, 2.02, -0.02], [0.3, 2.14, 0], [0.52, 1.94, 0.05]], 0.18, 24), cap_); add(b, extrude(star(0.16, 0.08), 0.06, 0.025), G(GLOW, 1.5), [0.62, 1.82, 0.08], { glow: true });
  for (let i = 0; i < 12; i++) { const s = i % 2 ? 1 : -1, f = i / 12; add(b, sph(0.02 + 0.015 * (i % 3), 8, 6), G(0xffe08a, 1.6), [s * (0.8 + Math.sin(i * 2.3) * 0.14), 1.35 - f * 1.1, 0.12 + Math.cos(i) * 0.1], { glow: true }); } return g;
}

function train() {
  // The Sandglass Railway: an engine with an hourglass for a boiler.
  const g = new T.Group(); const b = grp(g, [0, 0, 0], [0, deg(45), 0]); const pu = M(PURPLE), gd = M(P.gold), cr = M(0xfff0d8);
  add(b, box(2.5, 0.05, 0.5, 0.01), M(SAND[1]), [0, -0.02, 0]); for (let i = 0; i < 9; i++) add(b, box(0.08, 0.04, 0.6, 0.01), M(P.woodDark), [-1.15 + i * 0.29, 0.02, 0]); for (const z of [-0.19, 0.19]) add(b, box(2.5, 0.04, 0.04, 0.01), gd, [0, 0.06, z]);
  const wheel = (x, r = 0.13) => { for (const z of [-0.24, 0.24]) { add(b, cyl(r, r, 0.06, 20), gd, [x, r + 0.07, z], { rot: [Math.PI / 2, 0, 0] }); add(b, cyl(r * 0.55, r * 0.55, 0.075, 16), M(0xe86f9c), [x, r + 0.07, z], { rot: [Math.PI / 2, 0, 0] }); } };
  // engine
  add(b, box(1.05, 0.12, 0.46, 0.04), pu, [0.62, 0.3, 0]); wheel(0.32, 0.17); wheel(0.72, 0.13); wheel(1.0, 0.13);
  const h = grp(b, [0.86, 0.6, 0], [0, 0, Math.PI / 2]); add(h, lathe([[0.02, -0.34], [0.2, -0.33], [0.24, -0.24], [0.2, -0.1], [0.05, -0.01], [0.05, 0.01], [0.2, 0.1], [0.24, 0.24], [0.2, 0.33], [0.02, 0.34]], 28), M(0xa8dcf4, { em: 0x5fa8d8, ei: 0.25, rough: 0.1 }), [0, 0, 0], { glow: 0.15 }); for (const y of [-0.36, 0.36]) add(h, cyl(0.27, 0.27, 0.06, 26), gd, [0, y, 0]); for (const s of [-1, 1]) add(h, sph(0.16, 18, 12), G(GLOW, 1), [-0.02, s * 0.21, 0.09], { scale: [0.9, 1, 0.9], glow: 0.7 }); for (const z of [-0.2, 0.2]) add(h, cyl(0.02, 0.02, 0.72, 8), gd, [0.14, 0, z]);
  add(b, box(0.42, 0.62, 0.5, 0.05), M(0xe86f9c), [0.24, 0.66, 0]); add(b, box(0.24, 0.24, 0.03, 0.03), G(0xffd28a, 1), [0.24, 0.76, 0.25], { glow: 0.7 }); add(b, box(0.56, 0.08, 0.62, 0.04), pu, [0.24, 1.0, 0]); add(b, extrude(crescent(0.13, 0.8, 0.45), 0.04, 0.012), G(0xfff0b8, 1.3), [0.24, 1.17, 0], { glow: true }); add(b, cyl(0.07, 0.045, 0.24, 14), gd, [1.1, 0.94, 0]); for (let i = 0; i < 4; i++) add(b, sph(0.08 + i * 0.03, 14, 10), M(0xffe9c0, { em: 0xffcf6a, ei: 0.35 }), [1.06 - i * 0.17, 1.14 + i * 0.14, 0], { glow: 0.3 }); lantern(b, [1.24, 0.42, 0], 1.2, 0xffe08a);
  // carriage
  add(b, box(0.98, 0.12, 0.46, 0.04), pu, [-0.62, 0.3, 0]); wheel(-0.95); wheel(-0.3); add(b, box(0.92, 0.46, 0.46, 0.05), cr, [-0.62, 0.58, 0]); for (let i = 0; i < 3; i++) add(b, box(0.17, 0.2, 0.03, 0.04), G(0xffd28a, 1), [-0.9 + i * 0.28, 0.62, 0.235], { glow: 0.7 }); add(b, box(0.94, 0.06, 0.48, 0.02), gd, [-0.62, 0.42, 0]); add(b, cyl(0.29, 0.29, 1.0, 26), M(0x5a8fd8), [-0.62, 0.8, 0], { rot: [0, 0, Math.PI / 2], scale: [0.42, 1, 1] }); add(b, box(0.16, 0.06, 0.1, 0.02), gd, [-0.07, 0.3, 0]);
  return g;
}

function humpkin() {
  const g = new T.Group(); const b = grp(g, [0, 0, 0], [0, deg(20), 0]); const c = camel(b, -0.08, 1.05, 0x5a8fd8); return g;
}
function fennip() {
  const g = new T.Group(); const b = grp(g, [0, 0.36, 0], [0, deg(45), 0]); const c = M(0xffd9a0), c2 = M(0xfff6e8);
  add(b, sph(0.22, 22, 16), c, [0, -0.12, 0], { scale: [1, 1.05, 0.95] }); add(b, sph(0.15, 18, 12), c2, [0, -0.13, 0.1], { scale: [1, 1.05, 0.8] }); add(b, sph(0.26, 26, 20), c, [0, 0.24, 0.02], { scale: [1.15, 0.92, 0.95] }); for (const s of [-1, 1]) { add(b, sph(0.17, 20, 14), c, [s * 0.26, 0.6, -0.02], { scale: [0.62, 1.55, 0.3], rot: [0, 0, -s * 0.38] }); add(b, sph(0.12, 18, 12), M(0xff9ab8), [s * 0.255, 0.59, 0.03], { scale: [0.6, 1.55, 0.25], rot: [0, 0, -s * 0.38] }); add(b, sph(0.12, 16, 12), c2, [s * 0.1, 0.15, 0.18], { scale: [1, 0.7, 0.6] }); add(b, sph(0.065, 12, 8), c, [s * 0.11, -0.32, 0.12], { scale: [1, 0.6, 1.3] }); }
  face(b, 0.275, 1.05, false, 0.24); add(b, sph(0.03, 10, 8), M(P.ink), [0, 0.225, 0.29]); add(b, tube([[0.14, -0.25, -0.12], [0.42, -0.24, -0.1], [0.5, 0.0, -0.06]], 0.1, 18), c); add(b, sph(0.125, 16, 12), c2, [0.51, 0.06, -0.05], { scale: [0.9, 1.25, 0.9] }); add(b, tor(0.17, 0.04, 8, 24), M(0x8f7ae0), [0, 0.04, 0.02], { rot: [Math.PI / 2, 0, 0] }); add(b, extrude(star(0.06, 0.03), 0.03, 0.01), G(GLOW, 1.2), [0, -0.01, 0.21], { glow: 0.7 }); return g;
}
function tumblet() {
  const g = new T.Group(); const b = grp(g, [0, 0.42, 0], [0, deg(45), 0]); const r = rng(8); add(b, sph(0.29, 26, 20), M(0xd8a86a), [0, 0, 0]); for (let i = 0; i < 12; i++) add(b, tor(0.3 + r() * 0.03, 0.02, 6, 30), M([0xb8844a, 0xe8c08a, 0xc99a5c][i % 3]), [0, 0, 0], { rot: [r() * 3, r() * 3, r() * 3] }); add(b, sph(0.21, 22, 16), M(0xf0cfa0), [0, 0.01, 0.13], { scale: [1.05, 0.95, 0.8] }); face(b, 0.305, 1.2, false, 0.02); add(b, tube([[0.02, 0.3, 0], [0.04, 0.42, 0]], 0.018, 6), M(0x5fae7c)); for (const s of [-1, 1]) add(b, sph(0.075, 12, 6), M(0x7fcf94), [0.04 + s * 0.08, 0.44, 0], { scale: [1.25, 0.35, 0.7], rot: [0, 0, s * 0.45] }); add(b, sph(0.05, 12, 8), M(0xff9fd0), [0.04, 0.47, 0.03]); return g;
}

function storm() {
  const g = new T.Group(); const r = rng(6); const cs = [0xe6b663, 0xf2cb7e, 0xd8a050]; for (let i = 0; i < 7; i++) { const y = 0.15 + i * 0.2, R = 0.2 + i * 0.09; add(g, tor(R, 0.1 + i * 0.012, 10, 34), M(cs[i % 3]), [Math.sin(i * 1.3) * 0.07, y, Math.cos(i * 1.3) * 0.07], { rot: [Math.PI / 2 + Math.sin(i) * 0.12, Math.cos(i * 2) * 0.1, 0], scale: [1, 1, 0.8] }); add(g, sph(R * 0.95, 18, 10), M(cs[(i + 1) % 3]), [Math.sin(i * 1.3) * 0.07, y, Math.cos(i * 1.3) * 0.07], { scale: [1, 0.35, 1] }); } for (let i = 0; i < 9; i++) { const a = r() * TAU; add(g, sph(0.03 + r() * 0.03, 8, 6), M(cs[2]), [Math.cos(a) * (0.5 + r() * 0.4), 0.2 + r() * 1.2, Math.sin(a) * (0.5 + r() * 0.4)]); }
  const f = grp(g, [0, 0.98, 0], [0, deg(45), 0]); face(f, 0.68, 1.6, true, 0); return g;
}
function find() {
  // Something half out of the sand, with a glint.
  const g = new T.Group(); add(g, sph(0.55, 28, 12), M(SAND[0]), [0, 0.02, 0], { scale: [1.15, 0.42, 1.0] }); add(g, sph(0.3, 20, 10), M(SAND[2]), [0.4, 0.02, 0.24], { scale: [1.1, 0.35, 0.9] }); const b = grp(g, [-0.04, 0.24, 0.02], [0.25, deg(45), 0.3]); add(b, box(0.42, 0.3, 0.3, 0.05), M(P.wood), [0, 0.04, 0]); add(b, cyl(0.15, 0.15, 0.42, 20, false), M(0xb87a4a), [0, 0.18, 0], { rot: [0, 0, Math.PI / 2] }); for (const x of [-0.14, 0.14]) add(b, tor(0.16, 0.018, 6, 24), M(P.gold), [x, 0.17, 0], { rot: [0, Math.PI / 2, 0] }); add(b, sph(0.045, 10, 8), M(P.gold), [0, 0.14, 0.17]);
  for (const [x, y, z, s] of [[0.3, 0.66, 0, 0.15], [-0.32, 0.55, 0.1, 0.09], [0.12, 0.84, 0.02, 0.07]]) add(g, extrude(star(s, s * 0.32, 4), 0.02, 0.008), G(0xfff0b8, 1.8), [x, y, z], { rot: [0, deg(45), 0], glow: true }); return g;
}
function crate() {
  const g = new T.Group(); const b = grp(g, [0, 0.3, 0], [0, deg(30), 0]); add(b, box(0.56, 0.4, 0.46, 0.04), M(P.woodLight), [0, 0, 0]); for (const y of [-0.14, 0.14]) add(b, box(0.6, 0.06, 0.5, 0.02), M(P.wood), [0, y, 0]); [0x8fc9ff, 0xffa8d2, 0xc8b4ff, 0xffe08a].forEach((c, i) => add(b, sph(0.13, 18, 14), G(c, 0.9), [-0.15 + (i % 2) * 0.28, 0.26 + (i > 1 ? 0.03 : 0), -0.09 + (i >> 1) * 0.18], { glow: 0.6 })); add(b, extrude(crescent(0.11, 0.8, 0.45), 0.02, 0.008), G(0xfff0b8, 1.1), [0, 0, 0.255], { glow: 0.6 }); return g;
}

export const DUNES = { oasis, duneGood: good, caravan, greatGlass, duneMarket: market, duner, grain, sandman, sandTrain: train, humpkin, fennip, tumblet, sandstorm: storm, duneFind: find, dreamCrate: crate };
