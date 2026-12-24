// Dreamloom 1.8: what the keepers carry through the town. Chunky and
// glowing, so each one is told apart at thumbnail size. Procedural,
// written for Dreamloom. Front faces +Z.
import { T, P, M, G, add, grp, box, sph, cyl, tor, extrude, star, crescent, lathe, deg } from './kit.js';

const TAU = Math.PI * 2;

// A dark wooden pail full to the rim with blue moonlight.
function moon() {
  const g = new T.Group(); const wood = M(0x6b3a1c);
  add(g, cyl(0.38, 0.29, 0.56, 24), wood, [0, 0.29, 0]);
  for (const [y, r] of [[0.14, 0.325], [0.42, 0.37]]) add(g, tor(r, 0.028, 8, 28), M(P.gold), [0, y, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, tor(0.37, 0.045, 10, 32), wood, [0, 0.57, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, cyl(0.34, 0.34, 0.05, 28), M(0x0a4ad8, { em: 0x0a50e8, ei: 0.25 }), [0, 0.57, 0], { glow: 0.5 });
  add(g, extrude(crescent(0.15, 0.12, 0.07), 0.03, 0.01), M(0xcfeaff), [0, 0.61, 0], { rot: [-Math.PI / 2, 0, 0] });
  add(g, tor(0.38, 0.03, 8, 28, Math.PI), M(P.gold), [0, 0.57, 0]);
  return g;
}

// A dream: a plump violet cloud with a star asleep in it.
function dream() {
  const g = new T.Group(); const m = M(0x9468ea, { em: 0x7a4ce0, ei: 0.18 });
  for (const [x, y, z, r] of [[0, 0.34, 0, 0.3], [-0.29, 0.25, 0.02, 0.21], [0.3, 0.26, 0, 0.23], [-0.12, 0.47, -0.02, 0.2], [0.16, 0.5, 0, 0.18], [0.02, 0.19, 0.08, 0.2]]) add(g, sph(r, 22, 16), m, [x, y, z], { glow: 0.45 });
  add(g, extrude(star(0.17, 0.08), 0.06, 0.02), M(0xffc21a, { em: 0xffb000, ei: 0.35 }), [0, 0.35, 0.29], { glow: 0.9 });
  return g;
}

// A letter with a dream sealed inside.
function letter() {
  const g = new T.Group(); const b = grp(g, [0, 0.32, 0], [deg(-8), 0, deg(-7)]);
  add(b, box(0.78, 0.52, 0.09, 0.03), M(0xfff6e2, { em: 0xfff0d0, ei: 0.35 }), [0, 0, 0], { glow: 0.2 });
  for (const s of [-1, 1]) add(b, box(0.47, 0.035, 0.02, 0.008), M(0xb06a2a), [s * 0.19, 0.12, 0.05], { rot: [0, 0, s * 0.56] });
  add(b, cyl(0.1, 0.1, 0.05, 20), M(0xf0408c), [0, 0.01, 0.06], { rot: [Math.PI / 2, 0, 0], glow: 0.5 });
  return g;
}

// Dreamlight: the golden light the town pays with, like its counter.
function light() {
  const g = new T.Group();
  add(g, sph(0.3, 28, 20), M(0xffa514, { em: 0xff9a00, ei: 0.25 }), [0, 0.38, 0], { glow: 1 });
  add(g, tor(0.35, 0.035, 10, 36), M(0xe88a10, { em: 0xd87800, ei: 0.15 }), [0, 0.38, 0], { glow: 0.5 });
  add(g, extrude(star(0.17, 0.08), 0.05, 0.015), G(0xfffbe6, 2), [0, 0.38, 0.29], { glow: 1 });
  return g;
}

// A polished dream, bottled and ribboned by the Loomworks.
function jar() {
  const g = new T.Group();
  add(g, lathe([[0, 0], [0.24, 0], [0.29, 0.06], [0.29, 0.42], [0.2, 0.52], [0.2, 0.58], [0, 0.58]], 28), M(0x9468ea, { em: 0x7a4ce0, ei: 0.2 }), [0, 0, 0], { glow: 0.6 });
  add(g, cyl(0.22, 0.22, 0.11, 20), M(P.woodLight), [0, 0.62, 0]);
  add(g, tor(0.21, 0.04, 8, 24), M(0xff8fc0), [0, 0.52, 0], { rot: [Math.PI / 2, 0, 0] });
  for (const s of [-1, 1]) add(g, sph(0.1, 12, 8), M(0xff8fc0), [s * 0.12, 0.5, 0.2], { scale: [1.1, 0.7, 0.5], rot: [0, 0, s * 0.4] });
  add(g, extrude(star(0.14, 0.065), 0.05, 0.015), M(0xffc21a, { em: 0xffb000, ei: 0.35 }), [0, 0.24, 0.29], { glow: 0.9 });
  return g;
}

// A star the Astronomer found, for the Dream Library.
function starFound() {
  const g = new T.Group();
  add(g, extrude(star(0.42, 0.21), 0.14, 0.05), M(0xffc21a, { em: 0xffb000, ei: 0.3 }), [0, 0.42, 0], { rot: [0, 0, 0.12], glow: 0.9 });
  return g;
}

// A caught wisp of nightmare: the Warden's essence.
function essence() {
  const g = new T.Group(); const m = M(0x5a3f96, { em: 0x6a45c0, ei: 0.5 });
  add(g, sph(0.3, 22, 16), m, [0, 0.32, 0], { glow: 0.35 });
  for (let i = 0; i < 3; i++) add(g, sph(0.12, 14, 10), m, [-0.2 + i * 0.2, 0.1, 0.03], { scale: [1, 1.2, 1] });
  add(g, sph(0.14, 14, 10), m, [0.1, 0.62, 0], { scale: [0.7, 1.3, 0.7], rot: [0, 0, -0.5] });
  for (const s of [-1, 1]) add(g, sph(0.065, 12, 8), G(0xfff3b0, 1.6), [s * 0.11, 0.36, 0.27], { glow: 0.9 });
  return g;
}

const KINDS = { moon, dream, letter, light, jar, star: starFound, essence };
export const GOODS = { goods: (opt) => { const g = KINDS[opt.k](); g.rotation.y = deg(45); const o = new T.Group(); o.add(g); return o; } };
