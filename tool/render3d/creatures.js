// Original Dreamloom characters: sleepy townsfolk (villagers and keepers with
// outfit levels), Luma the lantern-moth guide, the nine companions, mist
// creatures and the nightmare. All procedural, written for Dreamloom.
// Characters face +Z; `t` (0..1) is the animation phase.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, ico, lathe, extrude, shape, tube, star, crescent, rng, deg, lantern } from './kit.js';

const TAU = Math.PI * 2;

// ------------------------------------------------------------------ people
export const PYJAMAS = {
  blue: { pj: 0x7fa8e0, pj2: 0xe8f0ff, cap: 0x6f96d8, pom: 0xffffff, slip: 0xf3d6a0, skin: 0xf5d0b5 },
  pink: { pj: 0xf2a0c0, pj2: 0xfff0f6, cap: 0xe889b0, pom: 0xfff6c8, slip: 0xb8a0e8, skin: 0xd9a07a },
  mint: { pj: 0x7fd0b8, pj2: 0xeafff8, cap: 0x5fbfa4, pom: 0xffd6e8, slip: 0xf2a0c0, skin: 0x8d5a3b },
  lavender: { pj: 0xb8a0e8, pj2: 0xf4eeff, cap: 0xa088dc, pom: 0xfff3a8, slip: 0x7fd0b8, skin: 0xf0c09a },
};

// Keeper roles: clothing colours, identity item, level-5 hat, level-10 tool.
export const ROLES = {
  wellkeeper: { pj: 0x5aa0c8, pj2: 0xdff2ff, cap: 0x4a88b0, skin: 0xf0c09a, slip: 0x6b4434, item: 'bucket', hat: 'straw', tool: 'ladle', trim: 0x9fe0ff },
  postmaster: { pj: 0xd2606a, pj2: 0xfff0d8, cap: 0xc04f5a, skin: 0xd9a07a, slip: 0x4a3a6a, item: 'satchel', hat: 'postcap', tool: 'letters', trim: 0xffd27a },
  foreman: { pj: 0xe09a48, pj2: 0x6d5a8a, cap: 0xd08838, skin: 0x8d5a3b, slip: 0x5a4060, item: 'wrench', hat: 'hardhat', tool: 'oilcan', trim: 0xffe08a, goggles: true },
  usher: { pj: 0x5a4c9a, pj2: 0xd8d0ff, cap: 0x4a3f8a, skin: 0xf5d0b5, slip: 0x2a2140, item: 'polelantern', hat: 'tophat', tool: 'bell', trim: 0xffd27a },
  stallkeeper: { pj: 0x6fb07a, pj2: 0xfff6e0, cap: 0x5a9a68, skin: 0xf0c09a, slip: 0x8a5048, item: 'apron', hat: 'beret', tool: 'basket', trim: 0xffd27a },
  astronomer: { pj: 0x3c4a8c, pj2: 0xffe7a0, cap: 0x2f3c7a, skin: 0xd9a07a, slip: 0xd3b5ff, item: 'starrobe', hat: 'moonbeanie', tool: 'spyglass', trim: 0xbfe0ff },
  warden: { pj: 0x4f7f86, pj2: 0xdaf6f2, cap: 0x3f6f76, skin: 0x8d5a3b, slip: 0x3a2f4f, item: 'wardlantern', hat: 'hood', tool: 'wardstaff', trim: 0x9ff0e0 },
};

function sleepyFace(head, r, skin, o = {}) {
  const ink = M(P.ink);
  const eyeY = -0.005, eyeX = r * 0.36, eyeZ = r * 0.9;
  if (o.eyes === 'open') {
    for (const s of [-1, 1]) { add(head, sph(r * 0.11, 10, 8), ink, [s * eyeX, eyeY + 0.005, eyeZ]); add(head, sph(r * 0.04, 6, 4), G(0xffffff, 0.6), [s * eyeX + r * 0.03, eyeY + r * 0.05, eyeZ + r * 0.09]); }
  } else if (o.eyes === 'worried') {
    for (const s of [-1, 1]) add(head, tor(r * 0.12, r * 0.025, 4, 10, Math.PI), ink, [s * eyeX, eyeY - 0.01, eyeZ], { rot: [0, 0, 0] });
  } else {
    // closed, content: a downward curve (the classic sleepy "u")
    for (const s of [-1, 1]) add(head, tor(r * 0.12, r * 0.025, 4, 10, Math.PI), ink, [s * eyeX, eyeY + r * 0.06, eyeZ], { rot: [0, 0, Math.PI] });
  }
  for (const s of [-1, 1]) add(head, sph(r * 0.13, 10, 6), M(P.blush), [s * r * 0.56, -r * 0.2, r * 0.78], { scale: [1, 0.6, 0.4] });
  add(head, sph(r * 0.09, 8, 6), M(skin), [0, -r * 0.12, r * 0.98]);
  if (o.mouth === 'o') add(head, tor(r * 0.06, r * 0.02, 4, 10), ink, [0, -r * 0.36, r * 0.92]);
  else add(head, tor(r * 0.08, r * 0.018, 4, 10, Math.PI), ink, [0, -r * 0.3, r * 0.92], { rot: [0, 0, Math.PI] });
}

function nightcap(head, r, c, pom) {
  const g = grp(head, [0, r * 0.55, -r * 0.05], [deg(-12), 0, deg(-10)]);
  add(g, tor(r * 0.78, r * 0.12, 8, 20), M(0xffffff), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, cyl(r * 0.45, r * 0.8, r * 0.7, 16), M(c), [0, r * 0.35, 0]);
  const tip = grp(g, [0, r * 0.68, 0], [deg(-55), 0, deg(15)]);
  add(tip, cone(r * 0.45, r * 1.0, 14), M(c), [0, r * 0.45, 0]);
  add(tip, sph(r * 0.2, 10, 8), M(pom), [0, r * 0.95, 0]);
  return g;
}

function hatFor(head, r, kind, R) {
  const g = grp(head, [0, r * 0.62, 0]);
  if (kind === 'straw') { add(g, cyl(r * 1.35, r * 1.4, r * 0.08, 20), M(0xe8c878), [0, 0, 0]); add(g, cyl(r * 0.62, r * 0.72, r * 0.45, 16), M(0xe8c878), [0, r * 0.25, 0]); add(g, cyl(r * 0.73, r * 0.73, r * 0.1, 16), M(R.pj), [0, r * 0.08, 0]); }
  if (kind === 'postcap') { add(g, cyl(r * 0.78, r * 0.8, r * 0.38, 18), M(0x2f3c7a), [0, r * 0.15, 0]); add(g, box(r * 1.0, r * 0.06, r * 0.55, 0.01), M(0x1f2850), [0, -r * 0.02, r * 0.7]); add(g, extrude(star(r * 0.15, r * 0.07), 0.01, 0), M(P.gold), [0, r * 0.18, r * 0.8]); }
  if (kind === 'hardhat') { add(g, sph(r * 0.85, 18, 10, 0, TAU, 0, Math.PI / 2), M(0xffd24a), [0, -r * 0.05, 0]); add(g, cyl(r * 1.0, r * 1.02, r * 0.06, 20), M(0xffd24a), [0, -r * 0.05, r * 0.05]); }
  if (kind === 'tophat') { add(g, cyl(r * 1.1, r * 1.1, r * 0.06, 20), M(0x2a2140), [0, 0, 0]); add(g, cyl(r * 0.6, r * 0.62, r * 0.85, 18), M(0x2a2140), [0, r * 0.45, 0]); add(g, cyl(r * 0.63, r * 0.63, r * 0.14, 18), M(R.trim), [0, r * 0.12, 0]); }
  if (kind === 'beret') { add(g, sph(r * 0.85, 16, 10), M(0xc85a6a), [r * 0.1, r * 0.05, 0], { scale: [1.05, 0.35, 1.05] }); add(g, sph(r * 0.08, 6, 4), M(0xc85a6a), [r * 0.1, r * 0.35, 0]); }
  if (kind === 'moonbeanie') { add(g, sph(r * 0.85, 16, 10, 0, TAU, 0, Math.PI / 2), M(0x2f3c7a), [0, -r * 0.1, 0]); add(g, extrude(crescent(r * 0.22), 0.01, 0.003), G(0xffe7a0, 0.6), [0, r * 0.25, r * 0.72], { glow: 0.6 }); }
  if (kind === 'hood') { add(g, sph(r * 1.08, 18, 12, 0, TAU, 0, Math.PI * 0.62), M(R.pj), [0, -r * 0.45, -r * 0.08]); add(g, cone(r * 0.4, r * 0.6, 10), M(R.pj), [0, r * 0.55, -r * 0.5], { rot: [deg(-60), 0, 0] }); }
  return g;
}

function handItem(hand, kind, R) {
  const g = grp(hand, [0, -0.02, 0]);
  if (kind === 'bucket') {
    add(g, cyl(0.045, 0.035, 0.07, 12), M(P.woodLight), [0, -0.07, 0.0]); add(g, tor(0.044, 0.006, 4, 12), M(P.iron), [0, -0.055, 0], { rot: [Math.PI / 2, 0, 0] });
    add(g, cyl(0.04, 0.04, 0.005, 12), G(P.moon, 1.3), [0, -0.038, 0], { glow: 0.8 }); add(g, tor(0.045, 0.004, 4, 12, Math.PI), M(P.iron), [0, -0.035, 0]);
  }
  if (kind === 'ladle') { add(g, cyl(0.006, 0.006, 0.22, 6), M(P.wood), [0, 0.02, 0.02], { rot: [deg(20), 0, 0] }); add(g, sph(0.025, 8, 6, 0, TAU, Math.PI / 2, Math.PI / 2), M(P.ironLight), [0, -0.09, -0.02]); }
  if (kind === 'letters') { for (let i = 0; i < 3; i++) add(g, box(0.07, 0.012, 0.05, 0.003), M(0xfffaf0), [0, -0.02 + i * 0.013, 0.02], { rot: [0, i * 0.2, 0] }); add(g, sph(0.008, 6, 4), M(0xd04050), [0, 0.02, 0.045]); }
  if (kind === 'wrench') { add(g, box(0.014, 0.13, 0.014, 0.004), M(0xb8b0d8), [0, -0.04, 0.02]); add(g, tor(0.018, 0.007, 4, 10, Math.PI * 1.4), M(0xb8b0d8), [0, -0.11, 0.02]); }
  if (kind === 'oilcan') { add(g, cyl(0.03, 0.035, 0.05, 10), M(0xd85a4a), [0, -0.05, 0]); add(g, cyl(0.004, 0.008, 0.06, 6), M(P.brass), [0, -0.02, 0.03], { rot: [deg(50), 0, 0] }); }
  if (kind === 'polelantern') {
    add(g, cyl(0.008, 0.008, 0.5, 6), M(P.woodDark), [0, 0.12, 0.02]);
    add(g, tor(0.035, 0.005, 4, 10, Math.PI), M(P.iron), [0.035, 0.37, 0.02]);
    lantern(g, [0.07, 0.25, 0.02], 0.7);
  }
  if (kind === 'bell') { add(g, cone(0.03, 0.04, 10), M(P.gold), [0, -0.05, 0.02]); add(g, cyl(0.005, 0.005, 0.04, 6), M(P.woodDark), [0, -0.01, 0.02]); }
  if (kind === 'basket') { add(g, cyl(0.05, 0.04, 0.04, 12), M(P.woodLight), [0, -0.06, 0]); add(g, tor(0.045, 0.004, 4, 12, Math.PI), M(P.wood), [0, -0.04, 0], { rot: [0, Math.PI / 2, 0] }); for (let i = 0; i < 3; i++) add(g, cyl(0.011, 0.011, 0.03, 8), G([P.cloth1, P.cloth2, P.cloth3][i], 0.7), [-0.02 + i * 0.02, -0.03, 0], { glow: 0.4 }); }
  if (kind === 'spyglass') { add(g, cyl(0.012, 0.016, 0.12, 10), M(P.brass), [0, -0.02, 0.03], { rot: [deg(70), 0, 0] }); }
  if (kind === 'wardlantern') {
    const l = grp(g, [0, -0.1, 0.04]); add(l, cyl(0.004, 0.004, 0.06, 6), M(P.iron), [0, 0.06, 0]);
    add(l, cyl(0.045, 0.045, 0.07, 6), G(R.trim, 1.6), [0, 0, 0], { glow: true }); add(l, cone(0.06, 0.04, 6), M(P.iron), [0, 0.055, 0]); add(l, cyl(0.055, 0.05, 0.015, 6), M(P.iron), [0, -0.042, 0]);
  }
  if (kind === 'wardstaff') { add(g, cyl(0.007, 0.007, 0.32, 6), M(P.woodLight), [0, 0.06, 0.02]); add(g, ico(0.025, 0), G(R.trim, 1.5), [0, 0.24, 0.02], { glow: true }); }
  return g;
}

/**
 * A townsperson. opt: { palette | role, lvl (1,5,10,25), t, pose: walk|idle|lost|cheer }
 */
export function person(opt) {
  const R = opt.role ? ROLES[opt.role] : PYJAMAS[opt.palette ?? 'blue'];
  const lvl = opt.lvl ?? 1, t = opt.t ?? 0, pose = opt.pose ?? 'walk';
  const root = new T.Group();
  const ph = t * TAU;
  const walk = pose === 'walk';
  const swing = walk ? Math.sin(ph) * 0.55 : 0;
  const bob = walk ? Math.abs(Math.sin(ph)) * 0.018 : (pose === 'idle' ? Math.sin(ph) * 0.006 : 0);
  const body = grp(root, [0, bob, 0], [0, 0, walk ? Math.sin(ph) * 0.05 : 0]);
  const pj = M(R.pj), pj2 = M(R.pj2), skin = M(R.skin), slip = M(R.slip);
  // legs
  for (const s of [-1, 1]) {
    const hip = grp(body, [s * 0.045, 0.16, 0], [s * swing, 0, 0]);
    add(hip, cap(0.034, 0.08), pj, [0, -0.07, 0]);
    add(hip, box(0.07, 0.04, 0.1, 0.018), slip, [0, -0.14, 0.02]);
    add(hip, sph(0.016, 6, 4), M(0xffffff), [0, -0.125, 0.07]);
  }
  // torso (pyjama with stripes, or robe for the astronomer)
  if (R.item === 'starrobe') {
    add(body, lathe([[0, 0.12], [0.13, 0.12], [0.115, 0.2], [0.09, 0.3], [0.07, 0.36], [0, 0.36]], 18), pj, [0, 0, 0]);
    const rr = rng(4); for (let i = 0; i < 7; i++) { const a = rr() * TAU; const y = 0.15 + rr() * 0.17; const rad = 0.13 - (y - 0.12) * 0.25;
      add(body, extrude(star(0.016, 0.007), 0.004, 0), G(0xffe7a0, 0.8), [Math.sin(a) * (rad + 0.004), y, Math.cos(a) * (rad + 0.004)], { rot: [0, a, 0], glow: 0.5 }); }
  } else {
    add(body, cyl(0.085, 0.1, 0.2, 18), pj, [0, 0.25, 0]);
    for (const y of [0.19, 0.27]) add(body, cyl(0.1 - (y - 0.15) * 0.08, 0.101 - (y - 0.15) * 0.08, 0.022, 18), pj2, [0, y, 0]);
    for (let i = 0; i < 3; i++) add(body, sph(0.011, 6, 4), M(R.pj2), [0, 0.2 + i * 0.045, 0.094 - i * 0.004]);
    add(body, tor(0.07, 0.018, 6, 16), pj2, [0, 0.345, 0], { rot: [Math.PI / 2, 0, 0] });
  }
  if (R.item === 'apron') { add(body, box(0.14, 0.17, 0.02, 0.01), M(0xfff6e0), [0, 0.22, 0.1]); add(body, box(0.06, 0.04, 0.01, 0.005), M(0xe8d8b8), [0, 0.2, 0.112]); }
  if (R.item === 'satchel') { add(body, tor(0.11, 0.008, 4, 24), M(0x8a5048), [0, 0.25, 0], { rot: [Math.PI / 2, deg(45), 0], scale: [1, 1.3, 1] }); add(body, box(0.1, 0.08, 0.04, 0.012), M(0xb0764a), [0.1, 0.18, 0.04], { rot: [0, deg(70), 0] }); add(body, box(0.06, 0.03, 0.005, 0.004), M(0xfffaf0), [0.115, 0.215, 0.065], { rot: [0, deg(70), 0] }); }
  if (R.item === 'wardlantern' || opt.role === 'warden') add(body, lathe([[0.0, 0.34], [0.09, 0.34], [0.13, 0.2], [0.15, 0.1], [0, 0.1]], 16), M(R.cap), [0, 0, -0.015], { scale: [1, 1, 0.8] });
  // arms
  const hands = [];
  for (const s of [-1, 1]) {
    const sh = grp(body, [s * 0.1, 0.32, 0], [-s * swing * 0.8 + (pose === 'cheer' ? -2.6 : 0) + (pose === 'lost' ? -0.9 : 0), 0, s * (pose === 'cheer' ? 0.3 : 0.15)]);
    add(sh, cap(0.026, 0.08), R.item === 'starrobe' ? pj : pj, [0, -0.06, 0]);
    add(sh, sph(0.03, 10, 8), skin, [0, -0.125, 0]);
    hands.push(grp(sh, [0, -0.13, 0]));
  }
  // head
  const hr = 0.13;
  const head = grp(body, [0, 0.47, 0], [walk ? 0.06 : 0.03, 0, pose === 'lost' ? 0.15 : (pose === 'idle' ? Math.sin(ph) * 0.06 : 0)]);
  add(head, sph(hr, 22, 16), skin, [0, 0, 0]);
  add(head, sph(hr * 0.28, 8, 6), skin, [-hr * 0.98, -0.01, 0]); add(head, sph(hr * 0.28, 8, 6), skin, [hr * 0.98, -0.01, 0]);
  sleepyFace(head, hr, R.skin, { eyes: pose === 'lost' ? 'worried' : (opt.eyes ?? 'closed'), mouth: pose === 'cheer' ? 'o' : null });
  if (R.goggles) { add(head, tor(hr * 0.95, 0.008, 4, 24), M(0x5a4060), [0, hr * 0.42, 0], { rot: [Math.PI / 2 + 0.2, 0, 0] }); for (const s of [-1, 1]) { add(head, cyl(0.032, 0.032, 0.02, 12), M(P.brass), [s * 0.04, hr * 0.55, hr * 0.8], { rot: [Math.PI / 2 - 0.5, 0, 0] }); add(head, cyl(0.024, 0.024, 0.022, 12), G(0xbfe8ff, 0.4), [s * 0.04, hr * 0.56, hr * 0.81], { rot: [Math.PI / 2 - 0.5, 0, 0] }); } }
  // hat: nightcap by default; role hat from level 5
  if (opt.role && lvl >= 5) hatFor(head, hr, R.hat, R);
  else nightcap(head, hr, R.cap, R.pom ?? 0xffffff);
  // items
  if (opt.role && !['apron', 'satchel', 'starrobe'].includes(R.item)) handItem(hands[1], R.item, R);
  if (opt.role && lvl >= 10) handItem(hands[0], R.tool, R);
  if (opt.carry) { const c = grp(hands[1], [0, -0.03, 0.03]); add(c, sph(0.045, 12, 8), G(opt.carry, 1.4), [0, 0, 0], { glow: true }); }
  // level 25: glowing trim (collar, cuffs, hem)
  if (opt.role && lvl >= 25) {
    const tm = G(R.trim, 1.3);
    add(body, tor(0.072, 0.008, 4, 20), tm, [0, 0.36, 0], { rot: [Math.PI / 2, 0, 0], glow: true });
    add(body, tor(0.1, 0.008, 4, 22), tm, [0, 0.155, 0], { rot: [Math.PI / 2, 0, 0], glow: true });
    for (const h of hands) add(h, tor(0.03, 0.006, 4, 12), tm, [0, 0.03, 0], { rot: [Math.PI / 2, 0, 0], glow: true });
    add(head, tor(hr * 0.86, 0.007, 4, 24), tm, [0, hr * 0.6, 0], { rot: [Math.PI / 2, 0, 0], glow: true });
  }
  if (pose === 'lost') { // a little "?" thought bubble
    const b = grp(root, [0.12, 0.78, 0]);
    add(b, sph(0.07, 14, 10), M(0xffffff), [0, 0, 0]); add(b, sph(0.02, 8, 6), M(0xffffff), [-0.05, -0.08, 0]);
    add(b, box(0.03, 0.014, 0.01, 0), M(P.ink), [0, 0.03, 0.066]); add(b, box(0.014, 0.03, 0.01, 0), M(P.ink), [0.015, 0.015, 0.066]); add(b, box(0.014, 0.018, 0.01, 0), M(P.ink), [0, -0.005, 0.066]); add(b, box(0.014, 0.014, 0.01, 0), M(P.ink), [0, -0.035, 0.066]);
  }
  return root;
}

// --------------------------------------------------------------------- Luma
// A round, fuzzy lantern-moth with a glowing abdomen-lantern.
export function luma(opt) {
  const t = opt.t ?? 0, pose = opt.pose ?? 'idle', ph = t * TAU;
  const root = new T.Group();
  const flap = pose === 'happy' ? 0.9 : (pose === 'sleep' ? -0.15 : 0.45 + Math.sin(ph) * 0.45);
  const body = grp(root, [0, (pose === 'sleep' ? 0.22 : 0.55) + Math.sin(ph) * 0.03 + (pose === 'happy' ? 0.04 : 0), 0], [pose === 'point' ? 0.05 : 0, 0, pose === 'talk' ? 0.08 : 0]);
  const fur = M(0xf1e6ff), furDark = M(0xd8c4f4), ink = M(P.ink);
  // abdomen lantern behind/below
  const ab = grp(body, [0, -0.17, -0.05], [deg(-20), 0, 0]);
  for (let i = 0; i < 3; i++) add(ab, sph(0.12 - i * 0.025, 18, 12), M(0xffb050, { em: 0xff9a30, ei: 0.9 - i * 0.1 }), [0, -i * 0.085, -i * 0.04], { glow: true, scale: [1, 0.9, 1] });
  for (let i = 0; i < 2; i++) add(ab, tor(0.105 - i * 0.025, 0.012, 6, 20), M(0x8a6a9a), [0, -0.045 - i * 0.085, -0.02 - i * 0.04], { rot: [Math.PI / 2 + 0.4, 0, 0] });
  add(ab, cone(0.03, 0.05, 8), M(0x8a6a9a), [0, -0.25, -0.1], { rot: [deg(200), 0, 0] });
  // wings (behind the body)
  const wingM1 = M(0xc9b4f4), wingM2 = M(0xffc8b0), spot = M(0xffe6f0), spotRing = M(0x9a7ad8);
  const ell = (cx, cy, rx, ry, rot) => { const sh = new T.Shape(); sh.absellipse(cx, cy, rx, ry, 0, TAU, false, rot); return sh; };
  for (const s of [-1, 1]) {
    const w = grp(body, [s * 0.12, 0.02, -0.08], [0, s * (0.15 + flap * 0.7), 0]);
    w.scale.x = s;
    add(w, extrude(ell(0.2, 0.13, 0.21, 0.14, 0.55), 0.014, 0.008), wingM1, [0, 0, 0]);
    add(w, extrude(ell(0.14, -0.1, 0.13, 0.09, -0.5), 0.014, 0.008), wingM2, [0, 0, -0.01]);
    add(w, cyl(0.06, 0.06, 0.012, 18), spotRing, [0.24, 0.16, 0.012], { rot: [Math.PI / 2, 0, 0] });
    add(w, cyl(0.036, 0.036, 0.016, 18), M(0xffd27a, { em: 0xffb050, ei: 0.5 }), [0.24, 0.16, 0.014], { rot: [Math.PI / 2, 0, 0], glow: 0.6 });
    add(w, cyl(0.025, 0.025, 0.012, 14), spot, [0.15, -0.11, 0.012], { rot: [Math.PI / 2, 0, 0] });
  }
  // fuzzy round body/head
  add(body, sph(0.2, 28, 20), fur, [0, 0, 0]);
  const r = rng(7);
  for (let i = 0; i < 16; i++) { const a = i / 16 * TAU; add(body, sph(0.055, 10, 8), furDark, [Math.cos(a) * 0.17, -0.13 + Math.sin(i * 3) * 0.01, Math.sin(a) * 0.17]); }
  for (let i = 0; i < 9; i++) { const a = (i / 9 - 0.5) * 1.6; add(body, sph(0.045, 10, 8), fur, [Math.sin(a) * 0.12, 0.17 + r() * 0.02, Math.cos(a) * 0.05 - 0.02]); }
  // eyes
  const happy = pose === 'happy'; const sleep = pose === 'sleep';
  for (const s of [-1, 1]) {
    const e = grp(body, [s * 0.085, 0.02, 0.165]);
    if (happy) add(e, tor(0.04, 0.012, 6, 14, Math.PI), ink, [0, -0.01, 0.02]);
    else if (sleep) add(e, tor(0.04, 0.01, 6, 14, Math.PI), ink, [0, 0.0, 0.02], { rot: [0, 0, Math.PI] });
    else {
      add(e, sph(0.065, 18, 14), M(0xffffff), [0, 0, 0], { scale: [1, 1.12, 0.7] });
      add(e, sph(0.05, 16, 12), ink, [s * -0.006 + (pose === 'point' ? 0.012 : 0), -0.005, 0.022], { scale: [1, 1.15, 0.7] });
      add(e, sph(0.016, 8, 6), G(0xffffff, 1), [s * 0.0 + 0.018, 0.025, 0.055]);
      add(e, sph(0.008, 6, 4), G(0xffffff, 1), [-0.012, -0.02, 0.055]);
    }
  }
  for (const s of [-1, 1]) add(body, sph(0.03, 10, 6), M(P.blush), [s * 0.13, -0.05, 0.14], { scale: [1, 0.6, 0.4] });
  if (pose === 'talk') add(body, sph(0.03, 12, 8), M(0x6a3a5a), [0, -0.07, 0.19], { scale: [1, 0.8, 0.4] });
  else if (happy) add(body, sph(0.035, 12, 8, 0, TAU, Math.PI / 2, Math.PI / 2), M(0x6a3a5a), [0, -0.055, 0.185], { scale: [1, 1, 0.5] });
  else add(body, tor(0.022, 0.006, 4, 10, Math.PI), ink, [0, -0.055, 0.19], { rot: [0, 0, Math.PI] });
  // antennae: curly with fuzzy glowing tips
  for (const s of [-1, 1]) {
    add(body, tube([[s * 0.05, 0.17, 0.06], [s * 0.09, 0.3, 0.1], [s * 0.16, 0.38, 0.06], [s * 0.2, 0.36, 0.02]], 0.008), M(0x7a5a8a));
    add(body, sph(0.035, 12, 10), G(0xffe08a, 1.3), [s * 0.2, 0.36, 0.02], { glow: true });
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; add(body, sph(0.014, 6, 4), M(0xfff0c0), [s * 0.2 + Math.cos(a) * 0.035, 0.36 + Math.sin(a) * 0.035, 0.02]); }
  }
  // little arms (point: right arm extended)
  for (const s of [-1, 1]) {
    const pointing = pose === 'point' && s === 1;
    const waving = happy;
    const a = grp(body, [s * 0.14, -0.08, 0.1], [pointing ? -1.4 : (waving ? -2.4 : -0.3), pointing ? 0.5 : 0, s * (pointing ? 0.4 : 0.6)]);
    add(a, cap(0.022, 0.06), furDark, [0, -0.05, 0]);
    add(a, sph(0.026, 8, 6), fur, [0, -0.095, 0]);
  }
  for (const s of [-1, 1]) add(body, cap(0.018, 0.04), furDark, [s * 0.06, -0.21, 0.06], { rot: [0.3, 0, s * 0.2] });
  return root;
}

// --------------------------------------------------------------- companions
function eyesSimple(parent, pos, r, gap, o = {}) {
  const ink = M(P.ink);
  for (const s of [-1, 1]) {
    if (o.closed) add(parent, tor(r * 0.8, r * 0.25, 4, 10, Math.PI), ink, [pos[0] + s * gap, pos[1] + r * 0.4, pos[2]], { rot: [0, 0, Math.PI] });
    else { add(parent, sph(r, 12, 10), ink, [pos[0] + s * gap, pos[1], pos[2]], { scale: [1, 1.2, 0.6] }); add(parent, sph(r * 0.35, 6, 4), G(0xffffff, 1), [pos[0] + s * gap + r * 0.3, pos[1] + r * 0.4, pos[2] + r * 0.5]); }
  }
}
function blush(parent, pos, r, gap) { for (const s of [-1, 1]) add(parent, sph(r, 8, 6), M(P.blush), [pos[0] + s * gap, pos[1], pos[2]], { scale: [1, 0.6, 0.35] }); }
function smile(parent, pos, r) { add(parent, tor(r, r * 0.25, 4, 10, Math.PI), M(P.ink), pos, { rot: [0, 0, Math.PI] }); }

function ghostBody(color, h = 0.5, r = 0.2, wav = 0.03, phase = 0) {
  const pts = [[0, h]];
  for (let i = 1; i <= 10; i++) { const y = h - (i / 10) * h * 0.55; const x = r * Math.sin(Math.min(1, i / 6) * Math.PI / 2); pts.push([x, y]); }
  pts.push([r * 1.05, h * 0.2]); pts.push([r * 1.12, 0.03]);
  const g = lathe(pts, 32);
  const pos = g.attributes.position;
  for (let i = 0; i < pos.count; i++) { const y = pos.getY(i); if (y < 0.06) { const a = Math.atan2(pos.getZ(i), pos.getX(i)); pos.setY(i, y + Math.sin(a * 6 + phase) * wav); } }
  g.computeVertexNormals();
  return g;
}

export function companion(opt) {
  const kind = opt.kind, t = opt.t ?? 0, ph = t * TAU;
  const root = new T.Group();
  const f = grp(root, [0, 0.45 + Math.sin(ph) * 0.04, 0], [0, 0, Math.sin(ph) * 0.05]);
  const flap = Math.sin(ph * 2) * 0.5;
  if (kind === 'puddlemoth') {
    add(root, cyl(0.2, 0.2, 0.01, 32), M(0x3a5aa0, { em: 0x4f7fd0, ei: 0.4 }), [0, 0.005, 0], { glow: 0.2, scale: [1, 1, 0.75] });
    const body = grp(f, [0, -0.15, 0]);
    add(body, sph(0.13, 24, 18), M(0x9fc8ff), [0, 0, 0], { scale: [1, 1.1, 1] });
    add(body, sph(0.08, 16, 12), M(0xbfe0ff), [0, -0.09, -0.04]);
    for (const s of [-1, 1]) { const w = grp(body, [s * 0.08, 0.04, -0.08], [0, s * (0.6 + flap * 0.5), s * 0.6]); add(w, extrude(shape([[0, 0], [0.15, 0.06], [0.22, -0.02], [0.18, -0.14], [0.05, -0.08]]), 0.01, 0.005), M(0x6f9ae0), [0, 0, 0], { scale: [s, 1, 1] }); add(w, cyl(0.03, 0.03, 0.014, 12), G(0xcfe6ff, 0.8), [s * 0.13, -0.03, 0], { rot: [Math.PI / 2, 0, 0], glow: 0.6 }); }
    eyesSimple(body, [0, 0.02, 0.115], 0.025, 0.05); blush(body, [0, -0.02, 0.11], 0.02, 0.075); smile(body, [0, -0.035, 0.125], 0.015);
    for (const s of [-1, 1]) { add(body, tube([[s * 0.03, 0.12, 0.05], [s * 0.07, 0.22, 0.07], [s * 0.1, 0.24, 0.03]], 0.006), M(0x5a7ab8)); add(body, sph(0.02, 8, 6), G(0xcfe6ff, 1), [s * 0.1, 0.24, 0.03], { glow: true }); }
  }
  if (kind === 'snorebat') {
    add(f, sph(0.15, 24, 18), M(0x8a7ab8), [0, 0, 0]);
    add(f, sph(0.1, 16, 12), M(0xc4b4e8), [0, -0.04, 0.07], { scale: [1, 0.9, 0.6] });
    for (const s of [-1, 1]) { const w = grp(f, [s * 0.13, 0.02, -0.02], [0, 0, s * (0.2 + flap * 0.6)]); add(w, extrude(shape([[0, 0.04], [0.12, 0.08], [0.24, 0.02], [0.2, -0.04], [0.15, 0.0], [0.1, -0.05], [0.05, 0.0]]), 0.012, 0.004), M(0x5a4a8a), [0, 0, 0], { scale: [s, 1, 1] }); }
    for (const s of [-1, 1]) add(f, cone(0.04, 0.08, 8), M(0x8a7ab8), [s * 0.08, 0.15, 0], { rot: [0, 0, -s * 0.3] });
    eyesSimple(f, [0, 0.03, 0.135], 0.022, 0.05, { closed: true }); blush(f, [0, -0.0, 0.13], 0.02, 0.08);
    add(f, tor(0.012, 0.004, 4, 8), M(P.ink), [0, -0.035, 0.145]);
    const c = grp(f, [0, 0.1, -0.02], [-0.3, 0, -0.4]); add(c, cone(0.1, 0.22, 14), M(0x6f96d8), [0, 0.1, 0]); add(c, tor(0.09, 0.02, 6, 16), M(0xffffff), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] }); add(c, sph(0.03, 8, 6), M(0xffffff), [0, 0.22, 0]);
    for (const s of [-1, 1]) add(f, cone(0.015, 0.03, 6), M(0xffffff), [s * 0.02, -0.06, 0.14], { rot: [Math.PI, 0, 0] });
  }
  if (kind === 'glimmerling') {
    add(f, extrude(star(0.16, 0.08, 5), 0.07, 0.03), M(0xffd870, { em: 0xffb040, ei: 0.35 }), [0, 0, 0], { glow: 0.35 });
    eyesSimple(f, [0, 0.01, 0.075], 0.02, 0.04); blush(f, [0, -0.025, 0.07], 0.016, 0.06); smile(f, [0, -0.03, 0.08], 0.012);
    const rr = rng(5); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU + ph; add(root, ico(0.02, 0), G([0xffe08a, 0xd8c4ff, 0xffc8e8][i % 3], 1.4), [Math.cos(a) * 0.26, 0.45 + Math.sin(a * 2) * 0.06, Math.sin(a) * 0.26], { glow: true }); }
  }
  if (kind === 'boohum' || kind === 'sheetling' || kind === 'lanternshade') {
    const col = kind === 'boohum' ? 0xe8f0ff : (kind === 'sheetling' ? 0xfffaf2 : 0xd8d0ff);
    const gb = grp(f, [0, -0.25, 0]);
    add(gb, ghostBody(col, kind === 'sheetling' ? 0.48 : 0.42, kind === 'sheetling' ? 0.19 : 0.17, 0.025, ph), M(col), [0, 0, 0]);
    if (kind === 'boohum') {
      eyesSimple(gb, [0, 0.3, 0.15], 0.025, 0.055, { closed: true }); blush(gb, [0, 0.26, 0.145], 0.022, 0.09);
      add(gb, sph(0.025, 10, 8), M(0x6a3a5a), [0, 0.23, 0.16], { scale: [1, 1.2, 0.5] });
      const n = grp(gb, [0.2, 0.42 + Math.sin(ph) * 0.03, 0.05], [0, 0, 0.2]); add(n, sph(0.03, 10, 8), G(0xffc8e8, 1), [0, 0, 0], { scale: [1.2, 0.9, 0.8], glow: true }); add(n, box(0.012, 0.1, 0.012, 0), G(0xffc8e8, 1), [0.03, 0.05, 0], { glow: true }); add(n, box(0.04, 0.015, 0.012, 0), G(0xffc8e8, 1), [0.045, 0.1, 0], { rot: [0, 0, -0.4], glow: true });
      for (const s of [-1, 1]) add(gb, cap(0.025, 0.05), M(col), [s * 0.17, 0.2, 0.03], { rot: [0, 0, s * (0.9 + Math.sin(ph) * 0.2)] });
    }
    if (kind === 'sheetling') {
      for (const s of [-1, 1]) add(gb, sph(0.03, 12, 10), M(P.ink), [s * 0.05, 0.32, 0.16], { scale: [1, 1.3, 0.4] });
      add(gb, tor(0.02, 0.005, 4, 10, Math.PI), M(P.ink), [0, 0.26, 0.175], { rot: [0, 0, Math.PI] });
      for (let i = 0; i < 3; i++) add(gb, box(0.002, 0.2, 0.002, 0), M(0xe8e0d8), [Math.sin(i * 2.1) * 0.15, 0.15, Math.cos(i * 2.1) * 0.15]);
      for (const s of [-1, 1]) add(gb, box(0.05, 0.03, 0.07, 0.012), M(0xffb8d8), [s * 0.05, -0.01, 0.06]);
      add(gb, tor(0.05, 0.01, 6, 14), M(0xd04070), [0, 0.47, 0], { rot: [Math.PI / 2, 0, 0], scale: [1, 1, 1] }); // tiny bow band
      add(gb, sph(0.025, 8, 6), M(0xd04070), [0.045, 0.47, 0.02]);
    }
    if (kind === 'lanternshade') {
      add(gb, cyl(0.07, 0.15, 0.12, 16, true), M(0xffd8a8), [0, 0.48, 0]); add(gb, tor(0.15, 0.008, 4, 20), M(P.gold), [0, 0.42, 0], { rot: [Math.PI / 2, 0, 0] });
      eyesSimple(gb, [0, 0.29, 0.15], 0.024, 0.05); blush(gb, [0, 0.25, 0.145], 0.02, 0.085); smile(gb, [0, 0.24, 0.165], 0.014);
      const arm = grp(gb, [0.16, 0.2, 0.05], [0, 0, 0.6]); add(arm, cap(0.025, 0.06), M(col), [0, -0.04, 0]);
      add(gb, cyl(0.004, 0.004, 0.08, 6), M(P.iron), [0.24, 0.14, 0.05]); lantern(gb, [0.24, 0.0, 0.05], 0.9, 0xffc86a);
    }
  }
  if (kind === 'halodrift' || kind === 'starwing' || kind === 'dawnfeather') {
    const col = kind === 'halodrift' ? 0xe0f0ff : (kind === 'starwing' ? 0xe8e0ff : 0xffe0c8);
    const glowc = kind === 'halodrift' ? 0xbfe0ff : (kind === 'starwing' ? 0xd8c8ff : 0xffc890);
    if (kind === 'halodrift') {
      add(f, sph(0.13, 24, 18), M(0xbfd8ff, { em: 0x6f9ae0, ei: 0.3 }), [0, 0, 0], { glow: 0.2 });
      add(f, cone(0.1, 0.3, 16), M(0xbfd8ff, { em: 0x6f9ae0, ei: 0.25 }), [0, -0.2, -0.04], { rot: [Math.PI + 0.2, 0, 0], glow: 0.15 });
      // A Saturn-style ring with a fixed, nearly flat tilt, so it never passes
      // edge-on across the face; the motes orbit along it instead.
      const ring = grp(f, [0, -0.06, 0], [deg(-58), 0, deg(10)]); add(ring, tor(0.24, 0.012, 6, 40), G(0xfff0c0, 1.4), [0, 0, 0], { glow: true });
      for (let i = 0; i < 3; i++) add(ring, sph(0.018, 8, 6), G(0xffffff, 1.5), [Math.cos(i * 2.1 + ph) * 0.24, Math.sin(i * 2.1 + ph) * 0.24, 0], { glow: true });
      eyesSimple(f, [0, 0.01, 0.12], 0.02, 0.045, { closed: true }); blush(f, [0, -0.025, 0.115], 0.018, 0.07); smile(f, [0, -0.035, 0.125], 0.013);
    }
    if (kind === 'starwing') add(f, extrude(star(0.15, 0.085, 5), 0.08, 0.035), M(0xc8c0f8, { em: 0x8f80e0, ei: 0.3 }), [0, 0, 0], { glow: 0.2 });
    if (kind === 'dawnfeather') {
      add(f, sph(0.12, 24, 18), M(col), [0, 0, 0], { scale: [1, 0.95, 1.1] });
      add(f, sph(0.085, 16, 12), M(0xfff0e0), [0, -0.03, 0.06]);
      add(f, cone(0.025, 0.05, 8), M(0xffb050), [0, 0.0, 0.135], { rot: [Math.PI / 2, 0, 0] });
      for (let i = 0; i < 3; i++) add(f, sph(0.022, 8, 6), G(0xffc890, 1), [(i - 1) * 0.03, 0.12 + (i % 2) * 0.02, 0.0], { glow: 0.6 });
      for (let i = 0; i < 3; i++) { const tl = grp(f, [0, -0.02, -0.11], [deg(-120 - i * 8 + Math.sin(ph) * 6), deg((i - 1) * 22), 0]); add(tl, extrude(shape([[-0.025, 0], [0.025, 0], [0.04, 0.22], [0, 0.28], [-0.04, 0.22]]), 0.008, 0.004), G([0xffc890, 0xffa8c8, 0xffe0a0][i], 0.5), [0, 0, 0], { glow: 0.3 }); }
    }
    if (kind !== 'halodrift') { eyesSimple(f, [0, 0.015, kind === 'starwing' ? 0.085 : 0.1], 0.022, 0.045); blush(f, [0, -0.02, kind === 'starwing' ? 0.08 : 0.1], 0.018, 0.07); smile(f, [0, -0.03, kind === 'starwing' ? 0.09 : 0.11], 0.013); }
    if (kind !== 'halodrift') {
      for (const s of [-1, 1]) {
        const w = grp(f, [s * 0.1, 0.04, -0.05], [0, s * 0.4, s * (0.3 + flap * 0.5)]);
        for (let i = 0; i < 4; i++) add(w, extrude(shape([[0, -0.02], [0.2 - i * 0.03, 0.02 + i * 0.035], [0.22 - i * 0.03, 0.06 + i * 0.035], [0, 0.03]]), 0.008, 0.004), M(i % 2 ? glowc : 0xf4f0ff, { em: glowc, ei: 0.15 }), [0, i * 0.01, -i * 0.005], { scale: [s, 1, 1], glow: 0.2 });
      }
    }
    // a soft moonlight mote trail
    for (let i = 0; i < 3; i++) add(root, sph(0.018 - i * 0.004, 8, 6), G(glowc, 1.2), [-0.15 - i * 0.08, 0.3 - i * 0.05, -0.1], { glow: true });
  }
  return root;
}

// ---------------------------------------------- mist creatures / nightmare
export function mistling(opt) {
  const kind = opt.kind ?? 'wisp', t = opt.t ?? 0, ph = t * TAU;
  const root = new T.Group();
  const f = grp(root, [0, 0.3 + Math.sin(ph) * 0.03, 0]);
  const body = M(0x6a5aa8), bodyL = M(0x8a7ac0);
  if (kind === 'wisp') {
    add(f, sph(0.14, 20, 16), body, [0, 0, 0]);
    for (let i = 0; i < 4; i++) add(f, sph(0.07 - i * 0.012, 10, 8), bodyL, [-0.08 - i * 0.06, -0.08 - i * 0.03, -0.06], {});
    for (const s of [-1, 1]) add(f, sph(0.04, 12, 10), G(0xc8f0ff, 1.4), [s * 0.05, 0.02, 0.12], { glow: true, scale: [1, 1.2, 0.6] });
  }
  if (kind === 'puff') {
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; add(f, sph(0.08, 12, 10), body, [Math.cos(a) * 0.08, Math.sin(a) * 0.05, Math.sin(a) * 0.04]); }
    add(f, sph(0.11, 16, 12), bodyL, [0, 0, 0.03]);
    for (const s of [-1, 1]) add(f, cone(0.025, 0.07, 6), M(0x8a7ab8), [s * 0.07, 0.12, 0], { rot: [0, 0, -s * 0.35] });
    for (const s of [-1, 1]) add(f, sph(0.03, 10, 8), G(0xffe08a, 1.4), [s * 0.04, 0.02, 0.13], { glow: true });
    add(f, tor(0.02, 0.006, 4, 10, Math.PI), M(0x2a2140), [0, -0.03, 0.14], { rot: [0, 0, Math.PI] });
  }
  if (kind === 'kitten') {
    add(f, sph(0.12, 20, 16), body, [0, 0, 0], { scale: [1, 0.9, 1] });
    add(f, sph(0.1, 18, 14), body, [0, 0.1, 0.07]);
    for (const s of [-1, 1]) add(f, cone(0.04, 0.07, 6), body, [s * 0.06, 0.19, 0.06], { rot: [0, 0, -s * 0.25] });
    for (const s of [-1, 1]) add(f, sph(0.026, 10, 8), G(0xb8ffcc, 1.4), [s * 0.04, 0.11, 0.155], { glow: true, scale: [1, 1.3, 0.6] });
    add(f, tube([[0, 0, -0.1], [0.05, 0.08, -0.18], [0.12, 0.14, -0.14]], 0.02), body);
  }
  if (kind === 'nightmare') {
    // a grumpy storm-cloud nightmare: cute-spooky, never scary
    for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; add(f, sph(0.1, 14, 10), body, [Math.cos(a) * 0.13, Math.sin(a) * 0.06 + 0.02, Math.sin(a) * 0.05]); }
    add(f, sph(0.15, 18, 14), M(0x3a2f62), [0, 0.02, 0.03]);
    for (const s of [-1, 1]) { add(f, sph(0.035, 10, 8), G(0xffd27a, 1.5), [s * 0.055, 0.04, 0.16], { glow: true }); add(f, box(0.06, 0.012, 0.01, 0), M(0x1a1430), [s * 0.055, 0.085, 0.165], { rot: [0, 0, s * 0.35] }); }
    add(f, tor(0.025, 0.007, 4, 10, Math.PI), M(0x1a1430), [0, -0.035, 0.17]);
    for (let i = 0; i < 3; i++) add(f, cone(0.02, 0.09, 4), G(0xd8c4ff, 0.8), [-0.08 + i * 0.08, -0.13, 0.05], { rot: [Math.PI, 0, (i - 1) * 0.3], glow: 0.6 });
  }
  return root;
}

export const CREATURES = { person, luma, companion, mistling };
