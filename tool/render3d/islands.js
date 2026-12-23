// Dreamloom 1.6: the Dream Boat, Driftlight Station, the Nautilus Bell,
// Mossback, and the small island models of the world map. All procedural,
// written for Dreamloom. Front faces +Z.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, ico, lathe, extrude, shape, tube, star, crescent, rng, deg, house, window_, lantern, flowers } from './kit.js';

const TAU = Math.PI * 2;

// A soft wavy patch of sea with a foam rim.
function sea(parent, R, color, rim, seed = 1) {
  const r = rng(seed); const pts = []; const n = 40; const ph = r() * 6;
  for (let i = 0; i < n; i++) { const a = i / n * TAU; const d = R * (1 + 0.05 * Math.sin(a * 5 + ph) + 0.03 * Math.sin(a * 9)); pts.push([Math.cos(a) * d, Math.sin(a) * d]); }
  const flat = (k, y, h, m) => { const g = extrude(shape(pts.map(p => [p[0] * k, p[1] * k])), h, 0.015); add(parent, g, m, [0, y, 0], { rot: [-Math.PI / 2, 0, 0] }); };
  flat(1, 0, 0.1, M(rim, { rough: 0.5 })); flat(0.95, 0.04, 0.08, M(color, { rough: 0.35 }));
  for (let i = 0; i < 9; i++) { const a = r() * TAU, d = R * (0.35 + r() * 0.5); add(parent, tor(0.1 + r() * 0.08, 0.01, 4, 14, Math.PI * 0.8), M(rim, { rough: 0.5 }), [Math.cos(a) * d, 0.095, Math.sin(a) * d], { rot: [-Math.PI / 2, 0, r() * 6] }); }
}

// ------------------------------------------------------------ Dream Boat
// A crescent-moon hull with a quilt sail. wreck: tilted, holed, sail torn.
export function dreamBoat(opt) {
  const g = new T.Group(); const w = !!opt.wreck;
  const b = grp(g, [0, w ? 0.14 : 0.1, 0], w ? [deg(10), 0, deg(-17)] : [0, 0, 0]);
  const hullM = M(w ? 0x8a7488 : 0x8f6ad0), rimM = M(w ? 0xa9967a : P.gold), deck = M(w ? 0x7a5c50 : P.woodLight);
  // hull: stacked lens-shaped layers, prow and stern curling up
  const lens = (L, W) => { const s = new T.Shape(); s.moveTo(-L, 0); s.quadraticCurveTo(0, W * 2, L, 0); s.quadraticCurveTo(0, -W * 2, -L, 0); return s; };
  for (let i = 0; i < 6; i++) { const k = 0.62 + i * 0.076; const e = extrude(lens(1.0 * k, 0.4 * k), 0.075, 0.012); add(b, e, hullM, [0, 0.05 + i * 0.07, 0], { rot: [-Math.PI / 2, 0, 0] }); }
  add(b, extrude(lens(0.94, 0.36), 0.03, 0), deck, [0, 0.45, 0], { rot: [-Math.PI / 2, 0, 0] });
  for (const s of [-1, 1]) {
    const pts = []; for (let i = 0; i <= 12; i++) { const t = -1 + i / 6; pts.push([t, 0.5 + 0.16 * t * t, s * 0.4 * (1 - t * t)]); }
    add(b, tube(pts, 0.035, 30), rimM);
    const end = tube([[s * 0.93, 0.56, 0], [s * 1.12, 0.78, 0], [s * 1.08, 1.02, 0], [s * 0.92, 1.05, 0]], 0.05, 16);
    add(b, end, hullM);
    if (!(w && s < 0)) add(b, extrude(star(0.11, 0.05), 0.04, 0.01), w ? M(0xb0a27c) : G(0xffe9a8, 1.3), [s * 0.88, 1.03, 0], { glow: !w });
  }
  for (let i = 0; i < 4; i++) add(b, box(0.03, 0.02, 0.5 - Math.abs(i - 1.5) * 0.08, 0.004), M(w ? 0x5f463f : P.wood), [-0.45 + i * 0.3, 0.475, 0]);
  if (w) {
    // a hole in the side, barnacles, seaweed and moss
    for (const [x, y, k] of [[0.18, 0.3, 0.15], [0.3, 0.26, 0.11]]) add(b, sph(k, 12, 8), M(0x2a2038), [x, y, 0.31], { scale: [1, 0.8, 0.25] });
    const r = rng(4); for (let i = 0; i < 16; i++) add(b, sph(0.03 + r() * 0.025, 6, 4), M(i % 3 ? 0xcfc4d8 : 0x6fa08a), [-0.75 + r() * 1.4, 0.12 + r() * 0.28, 0.3 + r() * 0.06]);
    for (let i = 0; i < 5; i++) add(b, tube([[-0.6 + i * 0.3, 0.52, 0.33], [-0.58 + i * 0.3, 0.36, 0.42], [-0.62 + i * 0.3, 0.16, 0.41]], 0.022, 8), M(0x4f8a72));
    // the snapped mast and a drooping torn sail
    add(b, cyl(0.045, 0.055, 0.62, 10), M(0x7a5c50), [0, 0.76, 0]);
    add(b, cyl(0.04, 0.045, 0.8, 10), M(0x7a5c50), [-0.3, 0.98, 0.08], { rot: [0, 0.2, 1.05] });
    add(b, extrude(shape([[0, 0], [0.66, 0.36], [0.5, -0.02], [0.4, 0.04], [0.32, -0.16], [0.2, -0.04], [0.1, -0.18]]), 0.02, 0.004), M(0xb9aecb, { rough: 0.95 }), [-0.62, 0.8, 0.16]);
    lantern(b, [0.62, 0.48, 0.05], 1.3, 0x5b5570);
    // sand heaped round the keel
    for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; add(g, sph(0.34, 14, 8), M(0xd9c6a2), [Math.cos(a) * 0.62, 0.0, Math.sin(a) * 0.32], { scale: [1.2, 0.36, 0.9] }); }
    add(g, box(0.5, 0.04, 0.1, 0.01), M(0x7a5c50), [0.75, 0.1, 0.55], { rot: [0, 0.6, 0.06] });
  } else {
    add(b, cyl(0.04, 0.055, 1.7, 12), M(P.woodLight), [0, 1.3, 0]);
    // a patchwork-quilt sail, billowing
    const cols = [0xffa8d2, 0x8fc9ff, 0xffe3a0, 0xc3a8ff, 0xa8e6c1];
    const yaw = grp(b, [0, 0, 0], [0, deg(18), 0]);
    for (let r = 0; r < 5; r++) for (let c = 0; c < 5; c++) {
      const at = (u, v) => { const W = 1.3 - v * 0.62; return [(u - 0.5) * W, 0.78 + v * 1.26, 0.05 + 0.34 * Math.sin(u * Math.PI) * Math.sin((0.12 + v * 0.8) * Math.PI)]; };
      const n = 5, pos = [], idx = []; for (let j = 0; j <= n; j++) for (let i = 0; i <= n; i++) pos.push(...at((c + i / n) / 5, (r + j / n) / 5));
      for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const a = j * (n + 1) + i; idx.push(a, a + 1, a + n + 2, a, a + n + 2, a + n + 1); }
      const geo = new T.BufferGeometry(); geo.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); geo.setIndex(idx); geo.computeVertexNormals();
      const m = M(cols[(r * 2 + c) % 5], { rough: 0.9, em: cols[(r * 2 + c) % 5], ei: 0.28 }); m.side = T.DoubleSide; add(yaw, geo, m);
      // stitches along the seams
      for (let k = 0; k < 3; k++) { const q = at((c + 1) / 5, (r + (k + 0.5) / 3) / 5), w2 = at((c + (k + 0.5) / 3) / 5, (r + 1) / 5); if (c < 4) add(yaw, box(0.05, 0.012, 0.012, 0), M(0xfff6e8), [q[0], q[1], q[2] + 0.008]); if (r < 4) add(yaw, box(0.012, 0.05, 0.012, 0), M(0xfff6e8), [w2[0], w2[1], w2[2] + 0.008]); }
    }
    add(yaw, cyl(0.03, 0.03, 1.36, 8), M(P.wood), [0, 0.78, 0.03], { rot: [0, 0, Math.PI / 2] });
    add(yaw, cyl(0.025, 0.025, 0.72, 8), M(P.wood), [0, 2.04, 0.03], { rot: [0, 0, Math.PI / 2] });
    add(b, extrude(crescent(0.17), 0.05, 0.012), G(0xffe9a8, 1.3), [0, 2.3, 0], { glow: true });
    lantern(b, [0.66, 0.5, 0], 1.7, 0xffd890); lantern(b, [-0.66, 0.5, 0], 1.7, 0xffd890);
    add(b, sph(0.13, 12, 8), M(0xfff3dc), [-0.4, 0.55, 0.05], { scale: [1.4, 0.7, 1] }); // a pillow aboard
    add(b, sph(0.12, 12, 8), M(0xffc4dc), [-0.3, 0.6, -0.08], { scale: [1.3, 0.6, 1] });
  }
  return g;
}

// ------------------------------------------------- the cove in the town
// A crescent of sand round a small bay: the wreck under mist, or the
// repaired boat at a lit pier.
export function cove(opt) {
  const g = new T.Group(); const pier = !!opt.pier;
  sea(g, 1.75, 0x2c5a94, 0x8fc4ea, 5);
  for (let i = 0; i < 20; i++) { const a = i / 20 * TAU; const back = Math.cos(a - deg(225)) > -0.35; const k = back ? 1 : 0.62; add(g, sph(0.5 * k, 18, 10), M(i % 2 ? 0xd9c6a2 : 0xe3d2b0), [Math.cos(a) * (back ? 1.42 : 1.62), back ? 0.02 : 0.03, Math.sin(a) * (back ? 1.42 : 1.62)], { scale: [1.15, back ? 0.34 : 0.3, 1.15] }); }
  const r = rng(3); for (let i = 0; i < 6; i++) { const a = deg(170 + i * 30), d = 1.5; if (i % 2) add(g, ico(0.12 + r() * 0.07, 1), M(0x9a90bf, { flat: true }), [Math.cos(a) * d, 0.2, Math.sin(a) * d]); else add(g, extrude(star(0.09, 0.045), 0.03, 0.01), M(0xffa98a), [Math.cos(a) * d, 0.2, Math.sin(a) * d], { rot: [-Math.PI / 2, 0, i] }); }
  if (pier) {
    const wood = M(P.woodLight), dark = M(P.woodDark);
    for (let i = 0; i < 9; i++) add(g, box(0.17, 0.06, 0.52, 0.012), i % 2 ? wood : M(0xb88458), [-1.35 + i * 0.185, 0.36, -0.62]);
    for (let i = 0; i < 3; i++) for (const z of [-0.86, -0.38]) { const x = -1.2 + i * 0.68; add(g, cyl(0.045, 0.055, 0.62, 8), dark, [x, 0.24, z]); if (z > -0.5 || i === 2) lantern(g, [x, 0.56, z], 1.5, 0xffd890); }
    const b = dreamBoat({}); b.position.set(0.32, 0.05, 0.28); b.rotation.y = deg(20); b.scale.setScalar(0.95); g.add(b);
  } else {
    const b = dreamBoat({ wreck: true }); b.position.set(-0.25, 0.12, -0.1); b.rotation.y = deg(20); g.add(b);
    const s = grp(g, [1.02, 0.1, 0.62], [0, deg(45), 0]); add(s, cyl(0.03, 0.04, 0.55, 8), M(P.woodDark), [0, 0.28, 0]); add(s, box(0.36, 0.32, 0.05, 0.02), M(P.woodLight), [0, 0.62, 0]);
    add(s, tube([[-0.065, 0.69, 0.035], [-0.03, 0.745, 0.035], [0.04, 0.74, 0.035], [0.06, 0.68, 0.035], [0.01, 0.62, 0.035], [0, 0.575, 0.035]], 0.017, 16), G(0xffe2a0, 1.2), [0, 0, 0], { glow: true }); add(s, sph(0.022, 8, 6), G(0xffe2a0, 1.2), [0, 0.525, 0.035], { glow: true });
  }
  return g;
}

// ----------------------------------------------------- Driftlight Station
// A lighthouse on stilts over the sea, with a jetty and a clock.
export function driftStation(opt) {
  const g = new T.Group();
  if (opt.sea !== false) sea(g, 1.75, 0x2f5fa8, 0x9fd0f0, 6);
  const wood = M(P.woodLight), dark = M(P.woodDark);
  for (const [x, z] of [[-0.75, -0.6], [0.75, -0.6], [-0.75, 0.6], [0.75, 0.6], [0, 0.75], [0, -0.75]]) { add(g, cyl(0.055, 0.075, 0.85, 8), dark, [x, 0.4, z]); add(g, tor(0.09, 0.015, 4, 14), M(0x9fd0f0), [x, 0.11, z], { rot: [Math.PI / 2, 0, 0] }); }
  for (const s of [-1, 1]) add(g, box(1.75, 0.04, 0.05, 0.01), dark, [0, 0.45, s * 0.6], { rot: [0, 0, 0.32 * s] });
  for (let i = 0; i < 9; i++) add(g, box(0.215, 0.07, 1.62, 0.015), i % 2 ? wood : M(0xb88458), [-0.9 + i * 0.225, 0.85, 0]);
  // jetty with two lanterns
  for (let i = 0; i < 6; i++) add(g, box(0.5, 0.05, 0.15, 0.012), i % 2 ? wood : M(0xb88458), [0.5, 0.52 - i * 0.045 + 0.24, 0.9 + i * 0.16]);
  for (const x of [0.24, 0.76]) { add(g, cyl(0.03, 0.04, 0.75, 8), dark, [x, 0.45, 1.72]); lantern(g, [x, 0.83, 1.72], 1.5, 0xffd890); }
  // the tower: cream and plum bands, tapering
  const bands = [0xfff3dc, 0x7d62c9, 0xfff3dc, 0x7d62c9, 0xfff3dc]; let y = 0.88;
  bands.forEach((c, i) => { const r0 = 0.44 - i * 0.032, r1 = r0 - 0.032; add(g, cyl(r1, r0, 0.36, 24), M(c), [-0.2, y + 0.18, -0.15]); y += 0.36; });
  add(g, cyl(0.42, 0.36, 0.08, 24), M(P.gold), [-0.2, y + 0.04, -0.15]);
  for (let i = 0; i < 14; i++) { const a = i / 14 * TAU; add(g, cyl(0.012, 0.012, 0.16, 5), M(P.brass), [-0.2 + Math.cos(a) * 0.38, y + 0.16, -0.15 + Math.sin(a) * 0.38]); }
  add(g, tor(0.38, 0.016, 5, 28), M(P.brass), [-0.2, y + 0.24, -0.15], { rot: [Math.PI / 2, 0, 0] });
  add(g, cyl(0.22, 0.22, 0.36, 16), G(0xffe2a0, 1.8), [-0.2, y + 0.25, -0.15], { glow: true });
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; add(g, box(0.025, 0.36, 0.025, 0), M(P.iron), [-0.2 + Math.cos(a) * 0.225, y + 0.25, -0.15 + Math.sin(a) * 0.225]); }
  add(g, cone(0.36, 0.34, 20), M(0x5a49ac), [-0.2, y + 0.6, -0.15]);
  add(g, extrude(crescent(0.13), 0.04, 0.01), G(0xffe9a8, 1.3), [-0.2, y + 0.92, -0.15], { glow: true });
  // door, clock and windows, turned to the camera
  const f = grp(g, [-0.2, 0, -0.15], [0, deg(45), 0]);
  add(f, extrude(shape([[-0.12, 0], [0.12, 0], [0.12, 0.28], [0, 0.4], [-0.12, 0.28]]), 0.05, 0.01), M(0x8a5048), [0, 0.9, 0.43]);
  add(f, cyl(0.17, 0.17, 0.05, 24), M(P.gold), [0, 1.62, 0.37], { rot: [Math.PI / 2, 0, 0] });
  add(f, cyl(0.14, 0.14, 0.055, 24), G(0xfff6dc, 0.7), [0, 1.62, 0.375], { rot: [Math.PI / 2, 0, 0], glow: 0.5 });
  add(f, box(0.016, 0.1, 0.01, 0), M(P.ink), [0, 1.66, 0.41]); add(f, box(0.07, 0.016, 0.01, 0), M(P.ink), [0.03, 1.62, 0.41]);
  window_(f, [0, 2.2, 0.32], 0.13, 0.18, M(P.timber));
  // station hut, bench, buoys, signpost with three arrows
  house(g, { pos: [0.55, 0.88, -0.35], w: 0.55, d: 0.5, h: 0.38, rh: 0.26, roof: 0x5a49ac, chimney: false, windows: [0.12], doorX: -0.12, wall: 0xfff3dc });
  const sp = grp(g, [0.05, 0.88, 0.62]); add(sp, cyl(0.025, 0.03, 0.8, 8), dark, [0, 0.4, 0]);
  [[0x57b8d8, 0.7, 0.3], [0xf2a7d8, 0.54, 2.2], [0xe9b44c, 0.38, 1.0]].forEach(([c, yy, a]) => { const s = grp(sp, [0, yy, 0], [0, a, 0]); add(s, extrude(shape([[0, -0.055], [0.26, -0.055], [0.34, 0], [0.26, 0.055], [0, 0.055]]), 0.03, 0.006), M(c), [0, 0, 0.02]); });
  for (const [x, z, c] of [[1.25, 0.75, 0xff8f8f], [-1.3, 0.5, 0x8fc9ff]]) { add(g, sph(0.13, 14, 10), M(c), [x, 0.14, z]); add(g, cyl(0.02, 0.02, 0.18, 6), dark, [x, 0.3, z]); add(g, sph(0.04, 8, 6), G(0xffe2a0, 1.6), [x, 0.41, z], { glow: true }); }
  return g;
}

// ---------------------------------------------------------- Nautilus Bell
// A round glass diving bell in a spiral brass shell. lvl 1..3: rivets, a
// bigger window, twin lamps.
export function nautilusBell(opt) {
  const g = new T.Group(); const l = opt.level ?? 1;
  const b = grp(g, [0, 0.72, 0]); const brass = M(P.brass, { rough: 0.45 }), teal = M([0x3f8f9c, 0x3a7fc0, 0x7a5fd0][l - 1], { rough: 0.5 });
  add(b, sph(0.56, 32, 22), teal);
  // the shell's spiral, down the back
  const pts = []; for (let i = 0; i <= 40; i++) { const t = i / 40, a = t * TAU * 1.45, r = 0.52 * (1 - t * 0.82); pts.push([-0.1 - 0.42 * t * 0.4 + Math.cos(a) * r - 0.2, 0.1 + Math.sin(a) * r, -0.3 - t * 0.18]); }
  add(b, tube(pts, 0.1, 80), M([0xf0dcc0, 0xffd9c4, 0xffe9a8][l - 1]));
  // window, turned to the camera
  const f = grp(b, [0, 0, 0], [0, deg(45), 0]); const R = [0.3, 0.34, 0.38][l - 1];
  add(f, sph(R, 30, 20), M(0x8fdcff, { em: 0x3fa8d8, ei: 0.4, rough: 0.15 }), [0, 0.04, 0.46], { scale: [1, 1, 0.5], glow: 0.4 });
  add(f, tor(R + 0.01, 0.055, 10, 32), brass, [0, 0.04, 0.47]);
  const n = 8 + l * 2; for (let i = 0; i < n; i++) { const a = i / n * TAU; add(f, sph(0.021, 6, 5), M(0xfff0c8), [Math.cos(a) * (R + 0.01), 0.04 + Math.sin(a) * (R + 0.01), 0.525]); }
  add(f, sph(0.07, 12, 8), M(0xffffff, { em: 0xffffff, ei: 0.5 }), [-R * 0.42, 0.04 + R * 0.45, 0.6], { scale: [1.3, 0.8, 0.3] });
  add(f, tor(0.57, 0.04, 8, 40, Math.PI * 1.12), brass, [0, 0, 0], { rot: [Math.PI / 2, 0, Math.PI * 0.94] });
  // hatch, periscope, propeller, feet, lamps, claw
  add(b, cyl(0.2, 0.24, 0.12, 20), brass, [0, 0.56, 0]); add(b, sph(0.19, 18, 10, 0, TAU, 0, Math.PI / 2), M(0xe86f7c), [0, 0.61, 0]); add(b, tor(0.06, 0.016, 6, 14), brass, [0, 0.82, 0]);
  add(b, tube([[-0.24, 0.45, -0.1], [-0.26, 0.85, -0.1], [-0.24, 0.95, -0.02], [-0.16, 0.97, 0.08]], 0.035, 16), brass);
  for (let i = 0; i < 3; i++) add(b, sph(0.13, 12, 8), brass, [-0.55 + Math.cos(i * TAU / 3) * 0.04, -0.1 + Math.cos(i * TAU / 3) * 0.13, -0.42 + Math.sin(i * TAU / 3) * 0.13], { scale: [0.25, 0.9, 0.6] });
  for (const s of [-1, 1]) add(f, cap(0.05, 0.4, 5, 10), M(P.iron), [s * 0.3, -0.62, 0.05], { rot: [Math.PI / 2, 0, 0] });
  for (const s of (l >= 3 ? [-1, 1] : [1])) { const lp = grp(f, [s * 0.5, 0.36, 0.22]); add(lp, cyl(0.1, 0.06, 0.14, 14), brass, [0, 0, 0], { rot: [Math.PI / 2, 0, 0] }); add(lp, sph(0.085, 14, 10), G(0xfff0b8, 2), [0, 0, 0.07], { glow: true }); }
  add(f, tube([[-0.42, -0.34, 0.2], [-0.56, -0.44, 0.38], [-0.48, -0.56, 0.52]], 0.035, 12), M(P.iron));
  for (const s of [-1, 1]) add(f, tor(0.075, 0.02, 6, 12, Math.PI * 0.8), brass, [-0.47 + s * 0.035, -0.6, 0.55], { rot: [0, 0, s > 0 ? -0.9 : 2.2] });
  return g;
}

// -------------------------------------------------------------- Mossback
// The sleepy sea-turtle station master: a mossy shell, a cap and a lantern.
export function mossback(opt) {
  const g = new T.Group(); const nod = opt.nod ? -0.18 : 0; const skin = M(0x8fcfa0), pale = M(0xd8efc8);
  const body = grp(g, [0, 0.42, 0], [deg(-18), 0, 0]);
  add(body, sph(0.44, 24, 18), pale, [0, 0, 0.06], { scale: [0.92, 1, 0.7] });
  add(body, sph(0.5, 26, 18), M(0x5a8f74), [0, 0.04, -0.12], { scale: [1, 1.05, 0.72] });
  add(body, tor(0.46, 0.05, 8, 30), M(0xe2cf9a), [0, 0.02, -0.02], { scale: [1, 1.05, 1] });
  const r = rng(7); for (let i = 0; i < 26; i++) { const a = r() * TAU, d = Math.sqrt(r()) * 0.42; const z = -0.12 - Math.sqrt(Math.max(0, 0.25 - d * d)) * 0.7; add(body, sph(0.055 + r() * 0.05, 8, 6), M([0x7fbf6a, 0x9fd37a, 0x6aa85f][i % 3]), [Math.cos(a) * d, 0.04 + Math.sin(a) * d, z]); }
  const fl = grp(body, [0.1, 0.42, -0.3]); flowers(fl, 7, 0.16, 12);
  for (const s of [-1, 1]) { add(body, sph(0.2, 14, 10), skin, [s * 0.46, -0.02, 0.16], { scale: [0.55, 1.15, 0.45], rot: [0, 0, s * 0.45] }); add(body, sph(0.17, 14, 10), skin, [s * 0.24, -0.42, 0.16], { scale: [0.9, 0.5, 1.2] }); }
  const h = grp(g, [0, 0.98, 0.16], [nod === 0 ? 0 : 0.3, 0, 0]);
  add(g, cyl(0.13, 0.17, 0.26, 14), skin, [0, 0.82, 0.06]);
  add(h, sph(0.27, 24, 18), skin, [0, 0, 0], { scale: [1.05, 0.95, 1] });
  add(h, sph(0.16, 16, 10), pale, [0, -0.1, 0.17], { scale: [1.15, 0.65, 0.8] });
  for (const s of [-1, 1]) {
    if (opt.nod) add(h, tor(0.045, 0.011, 4, 12, Math.PI), M(P.ink), [s * 0.12, 0.05, 0.245], { rot: [0, 0, Math.PI] });
    else { add(h, sph(0.042, 12, 8), M(P.ink), [s * 0.12, 0.03, 0.245]); add(h, sph(0.014, 6, 4), G(0xffffff, 0.6), [s * 0.12 + 0.012, 0.045, 0.285]); add(h, sph(0.058, 12, 8, 0, TAU, 0, Math.PI / 2), skin, [s * 0.12, 0.045, 0.24]); }
    add(h, sph(0.04, 8, 6), M(P.blush), [s * 0.2, -0.05, 0.19], { scale: [1, 0.6, 0.5] });
    add(h, tube([[s * 0.06, 0.165, 0.24], [s * 0.12, 0.155, 0.23], [s * 0.19, 0.105, 0.2]], 0.02, 8), M(0xe9f3dc));
  }
  add(h, tor(0.06, 0.012, 4, 12, Math.PI), M(P.ink), [0, -0.07, 0.31], { rot: [0, 0, Math.PI] });
  // station master's cap
  add(h, cyl(0.25, 0.23, 0.13, 22), M(0x4a3f9a), [0, 0.26, -0.03]); add(h, cyl(0.29, 0.25, 0.05, 22), M(0x5a4fb0), [0, 0.34, -0.03]);
  add(h, tor(0.235, 0.018, 6, 26), M(P.gold), [0, 0.21, -0.03], { rot: [Math.PI / 2, 0, 0] }); add(h, cyl(0.2, 0.2, 0.025, 20), M(P.ink), [0, 0.2, 0.13], { rot: [0.2, 0, 0], scale: [1, 1, 0.6] });
  add(h, extrude(crescent(0.055), 0.02, 0.004), G(0xffe9a8, 1), [0, 0.28, 0.22], { glow: true });
  add(g, cyl(0.015, 0.015, 0.3, 6), M(P.woodDark), [0.52, 0.52, 0.3]); lantern(g, [0.52, 0.2, 0.3], 1.8, 0xffe08a);
  return g;
}

// ------------------------------------------------------ bottle, small fry
export function bottleNote() {
  const g = new T.Group(); const b = grp(g, [0, 0.2, 0], [0, 0.4, deg(62)]);
  add(b, lathe([[0, -0.32], [0.15, -0.31], [0.17, -0.26], [0.17, 0.04], [0.12, 0.14], [0.06, 0.2], [0.055, 0.32], [0.075, 0.33], [0.075, 0.36], [0, 0.36]], 24), M(0x8fe0d0, { em: 0x4fc0b0, ei: 0.35, rough: 0.2 }), [0, 0, 0], { glow: 0.35 });
  add(b, cyl(0.05, 0.045, 0.1, 12), M(0xc89466), [0, 0.38, 0]); add(b, cyl(0.075, 0.075, 0.3, 14), M(0xfff3dc), [0, -0.1, 0.11]); add(b, tor(0.077, 0.014, 6, 16), M(0xe86f7c), [0, -0.1, 0.11], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; add(g, sph(0.2, 12, 8), M(0xd9c6a2), [Math.cos(a) * 0.24, 0, Math.sin(a) * 0.16], { scale: [1.2, 0.3, 1] }); }
  add(g, extrude(star(0.09, 0.045), 0.03, 0.012), M(0xffa98a), [0.34, 0.09, 0.2], { rot: [-1.1, 0, 0.3] });
  return g;
}
export function flyingFish(opt) {
  const g = new T.Group(); const b = grp(g, [0, 0.3, 0], [0, 0, deg(18)]);
  add(b, sph(0.2, 18, 12), M(opt.color ?? 0x8fc9ff), [0, 0, 0], { scale: [1.5, 0.75, 0.6] }); add(b, sph(0.17, 16, 10), M(0xfff3dc), [0.03, -0.04, 0], { scale: [1.4, 0.6, 0.62] });
  for (const s of [-1, 1]) { add(b, extrude(shape([[0, 0], [-0.34, 0.32], [-0.4, 0.1], [-0.2, -0.04]]), 0.012, 0.004), M(0xd8f0ff, { em: 0x8fd0ff, ei: 0.2 }), [0.05, 0.05, s * 0.12], { rot: [s * 0.9, 0, 0] }); add(b, sph(0.03, 8, 6), M(P.ink), [0.2, 0.04, s * 0.085]); }
  add(b, extrude(shape([[0, 0], [-0.2, 0.17], [-0.13, 0], [-0.2, -0.17]]), 0.02, 0.005), M(0x6fb0ea), [-0.27, 0, 0]);
  return g;
}

// ---------------------------------------------------- world map islands
export function islandTown() {
  const g = new T.Group(); sea(g, 1.6, 0x2c5a94, 0x8fc4ea, 3);
  add(g, cyl(1.12, 1.25, 0.26, 28), M(0xd9c6a2), [0, 0.14, 0]); add(g, cyl(1.02, 1.12, 0.2, 28), M(0x3f7a62), [0, 0.32, 0]); add(g, cyl(0.42, 0.42, 0.03, 24), M(P.stoneLight), [0, 0.43, 0]);
  house(g, { pos: [-0.5, 0.42, -0.45], w: 0.6, d: 0.5, h: 0.5, rh: 0.34, roof: 0x8fc9ff, r: 0.3 }); house(g, { pos: [0.45, 0.42, -0.55], w: 0.55, d: 0.5, h: 0.72, rh: 0.36, roof: 0xffa8d2, r: -0.2 });
  house(g, { pos: [-0.62, 0.42, 0.42], w: 0.5, d: 0.45, h: 0.36, rh: 0.28, roof: 0xa8e6a1, r: 0.9, chimney: false }); house(g, { pos: [0.66, 0.42, 0.32], w: 0.45, d: 0.45, h: 0.4, rh: 0.28, roof: 0xffd27a, r: -0.6, chimney: false });
  add(g, cyl(0.2, 0.22, 0.16, 18), M(P.stone), [0, 0.5, 0.05]); add(g, cyl(0.17, 0.17, 0.02, 18), G(0x9fd0ff, 1), [0, 0.585, 0.05], { glow: 0.7 });
  for (const s of [-1, 1]) add(g, box(0.04, 0.5, 0.04, 0.01), M(P.woodLight), [s * 0.19, 0.75, 0.05]); add(g, extrude(crescent(0.18), 0.05, 0.012), G(0xffd98a, 1), [0, 1.12, 0.05], { glow: 0.6 });
  for (const [x, z, k] of [[0.05, -0.85, 1], [-0.9, -0.05, 0.8], [0.95, -0.12, 0.7], [0.1, 0.85, 0.6]]) { add(g, cyl(0.03, 0.04, 0.2 * k, 6), M(P.woodDark), [x, 0.5, z]); add(g, cone(0.16 * k, 0.34 * k, 10), M(0x4b57a0), [x, 0.62 + 0.1 * k, z]); add(g, cone(0.12 * k, 0.26 * k, 10), M(0x5b68b4), [x, 0.78 + 0.1 * k, z]); }
  return g;
}
export function islandSleepsea() {
  // A bowl of deep sea: kelp, coral, a glowing reef and a sleeping whale.
  const g = new T.Group(); sea(g, 1.6, 0x1c6f9c, 0x9fe8f0, 8);
  add(g, cyl(1.18, 0.7, 0.62, 30), M(0x174a78), [0, 0.0, 0]); add(g, cyl(1.12, 1.12, 0.03, 30), G(0x2f9fc4, 0.6), [0, 0.16, 0], { glow: 0.18 });
  add(g, tor(1.15, 0.06, 8, 40), M(0xe2cf9a), [0, 0.18, 0], { rot: [Math.PI / 2, 0, 0] });
  // the whale's back and tail
  add(g, sph(0.52, 24, 16), M(0x5a78c8), [-0.2, 0.2, -0.3], { scale: [1.3, 0.72, 0.85] }); add(g, sph(0.4, 20, 12), M(0xdfe8ff), [-0.05, 0.16, -0.12], { scale: [1.2, 0.5, 0.75] });
  const tl = grp(g, [-0.92, 0.42, -0.42], [0, 0.3, 0.5]); add(tl, cyl(0.06, 0.14, 0.36, 10), M(0x5a78c8), [0, 0.05, 0]); for (const s of [-1, 1]) add(tl, sph(0.17, 12, 8), M(0x6a88d8), [0, 0.28, s * 0.15], { scale: [0.35, 0.5, 1.15], rot: [s * -0.4, 0, 0] });
  for (const [x, z] of [[0.3, 0.06], [0.42, -0.26]]) add(g, tor(0.06, 0.016, 5, 14, Math.PI), M(P.ink), [x, 0.4, z], { rot: [0, deg(50), Math.PI] });
  for (let i = 0; i < 3; i++) add(g, sph(0.05 + i * 0.02, 10, 8), M(0xcff4ff, { em: 0x8fe0ff, ei: 0.5 }), [0.06 + i * 0.09, 0.72 + i * 0.2, -0.3], { glow: 0.5 });
  const r = rng(5); const cc = [0xff8fa8, 0xffb86a, 0xc79bff, 0x7fe3c4];
  for (let i = 0; i < 12; i++) { const a = 0.1 + i / 12 * 2.4 - 0.1, d = 0.72 + r() * 0.26; const x = Math.cos(a) * d, z = Math.sin(a) * d; const c = cc[i % 4]; for (let k = 0; k < 4; k++) add(g, cap(0.032, 0.14 + r() * 0.16, 4, 8), G(c, 0.6), [x + (r() - 0.5) * 0.14, 0.26, z + (r() - 0.5) * 0.14], { rot: [(r() - 0.5) * 0.9, 0, (r() - 0.5) * 0.9], glow: 0.35 }); }
  for (let i = 0; i < 5; i++) { const a = 2.6 + i * 0.28; const x = Math.cos(a) * 0.95, z = Math.sin(a) * 0.95; add(g, tube([[x, 0.15, z], [x + 0.06, 0.35, z], [x - 0.05, 0.55, z], [x + 0.04, 0.78, z]], 0.03, 14), M(0x3f9a72)); }
  for (const [x, z] of [[0.62, 0.4], [0.32, 0.72]]) { add(g, sph(0.15, 16, 8, 0, TAU, Math.PI / 2, Math.PI / 2), M(0xffd9e6), [x, 0.3, z]); add(g, sph(0.08, 14, 10), G(0xfff6ea, 1.2), [x, 0.33, z], { glow: true }); }
  return g;
}
export function islandStargarden() {
  // A cloud lawn with a greenhouse and stars ripening on their stems.
  const g = new T.Group(); const r = rng(9);
  for (let i = 0; i < 20; i++) { const a = i / 20 * TAU * 2.0, d = i < 10 ? 1.0 : 0.62; add(g, sph(0.32 + r() * 0.16, 16, 12), M(i % 3 ? 0xf0eaff : 0xffe4f4), [Math.cos(a) * d, 0.18 + r() * 0.12 - (i < 10 ? 0.05 : 0.16), Math.sin(a) * d], { scale: [1.15, 0.75, 1.15] }); }
  add(g, cyl(0.95, 0.9, 0.16, 28), M(0x9fdcae), [0, 0.42, 0]);
  const gh = grp(g, [-0.32, 0.5, -0.32]); add(gh, sph(0.42, 22, 12, 0, TAU, 0, Math.PI / 2), M(0xbfeeff, { em: 0x7fd8ff, ei: 0.35, rough: 0.15 }), [0, 0.1, 0], { glow: 0.3 }); add(gh, cyl(0.44, 0.46, 0.12, 22), M(P.gold), [0, 0.06, 0]);
  for (let i = 0; i < 4; i++) add(gh, tor(0.425, 0.016, 5, 26, Math.PI), M(0xfff3dc), [0, 0.1, 0], { rot: [0, i * Math.PI / 4, 0] }); add(gh, sph(0.06, 10, 8), M(P.gold), [0, 0.54, 0]);
  const sc = [0xffe27a, 0xffb8dc, 0xaee4ff, 0xffe27a, 0xd8c4ff, 0xffe27a, 0xb9b3c9];
  [[0.42, -0.45, 0.62], [0.7, 0.0, 0.5], [0.38, 0.2, 0.75], [0.1, 0.6, 0.5], [0.58, 0.48, 0.4], [-0.42, 0.55, 0.62], [-0.72, 0.22, 0.34]].forEach(([x, z, h], i) => {
    add(g, tube([[x, 0.48, z], [x + 0.03, 0.48 + h * 0.6, z], [x, 0.48 + h, z]], 0.02, 10), M(0x5fae7c)); for (const s of [-1, 1]) add(g, sph(0.07, 10, 6), M(0x7fcf94), [x + s * 0.06, 0.55 + h * 0.3, z], { scale: [1.2, 0.35, 0.7], rot: [0, 0, s * 0.5] });
    add(g, extrude(star(0.17 - (i === 6 ? 0.05 : 0), 0.085), 0.07, 0.025), i === 6 ? M(sc[i]) : G(sc[i], 1.1), [x, 0.6 + h, z], { rot: [0, deg(45), 0.15 * (i % 2 ? 1 : -1)], glow: i !== 6 }); });
  return g;
}
export function islandDunes() {
  // Rolling gold dunes, a giant hourglass, an oasis and a sleepy camel.
  const g = new T.Group(); sea(g, 1.6, 0x4b3f8c, 0xb7a2e8, 12);
  add(g, cyl(1.16, 1.3, 0.24, 30), M(0xd9a557), [0, 0.13, 0]); add(g, cyl(1.1, 1.16, 0.1, 30), M(0xedc272), [0, 0.28, 0]);
  for (const [x, z, k, c] of [[-0.62, -0.5, 0.52, 0xf2cb7e], [0.55, -0.72, 0.42, 0xe6b663], [0.86, 0.02, 0.32, 0xf2cb7e], [-0.85, 0.2, 0.32, 0xe6b663], [0.0, -0.9, 0.35, 0xf2cb7e]]) add(g, sph(k, 22, 12), M(c), [x, 0.26, z], { scale: [1.25, 0.6, 0.9] });
  const h = grp(g, [-0.06, 0.34, -0.2], [0, deg(45), 0]); const wood = M(0x7a4c8a), gold = M(P.gold);
  for (const y of [0.04, 1.44]) { add(h, cyl(0.4, 0.4, 0.09, 24), wood, [0, y, 0]); add(h, tor(0.4, 0.028, 6, 28), gold, [0, y, 0], { rot: [Math.PI / 2, 0, 0] }); }
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + deg(45); add(h, cyl(0.03, 0.03, 1.4, 8), gold, [Math.cos(a) * 0.35, 0.74, Math.sin(a) * 0.35]); }
  add(h, lathe([[0.02, 0.08], [0.25, 0.1], [0.28, 0.28], [0.2, 0.5], [0.05, 0.72], [0.05, 0.76], [0.2, 0.98], [0.28, 1.2], [0.25, 1.38], [0.02, 1.4]], 26), M(0xcdf0ff, { em: 0x6fb8e0, ei: 0.25, rough: 0.12 }), [0, 0, 0], { glow: 0.2 });
  add(h, cone(0.29, 0.34, 22), G(0xffcf6a, 1), [0, 0.27, 0.03], { glow: 0.7 }); add(h, cyl(0.285, 0.1, 0.32, 22), G(0xffcf6a, 1), [0, 1.0, 0.03], { glow: 0.7 });
  add(g, cyl(0.3, 0.3, 0.03, 22), G(0x4fc0d8, 0.6), [0.42, 0.34, 0.6], { glow: 0.25 }); add(g, tor(0.3, 0.035, 6, 22), M(0x9fcf72), [0.42, 0.34, 0.6], { rot: [Math.PI / 2, 0, 0] });
  for (const [x, z, k] of [[0.72, 0.42, 1], [0.22, 0.88, 0.8]]) { add(g, tube([[x, 0.3, z], [x + 0.05, 0.55 * k + 0.1, z], [x + 0.02, 0.85 * k + 0.1, z]], 0.035, 12), M(P.wood)); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; add(g, sph(0.17 * k, 10, 6), M(0x5fb87c), [x + 0.02 + Math.cos(a) * 0.15, 0.85 * k + 0.1, z + Math.sin(a) * 0.15], { scale: [1.2, 0.22, 0.5], rot: [0, -a, -0.35] }); } }
  const c = grp(g, [-0.55, 0.34, 0.52], [0, 0.5, 0]); const cm = M(0xe8c39a);
  add(c, sph(0.2, 16, 12), cm, [0, 0.2, 0], { scale: [1.4, 0.85, 0.8] }); add(c, sph(0.12, 12, 10), cm, [-0.02, 0.38, 0]); add(c, box(0.24, 0.06, 0.32, 0.02), M(0xe86f9c), [-0.02, 0.36, 0]); add(c, tube([[0.22, 0.22, 0], [0.38, 0.28, 0], [0.38, 0.5, 0]], 0.055, 12), cm); add(c, sph(0.1, 14, 10), cm, [0.43, 0.54, 0], { scale: [1.35, 0.9, 0.9] }); add(c, cone(0.08, 0.16, 12), M(0x7d62c9), [0.38, 0.68, 0], { rot: [0, 0, 0.3] });
  add(c, sph(0.03, 8, 6), M(0xffffff), [0.36, 0.77, 0]); for (const [x, z] of [[-0.18, 0.1], [0.18, 0.1], [-0.18, -0.1], [0.18, -0.1]]) add(c, cyl(0.035, 0.03, 0.16, 8), cm, [x, 0.06, z]);
  return g;
}

export const ISLANDS = { cove, dreamBoat, driftStation, nautilusBell, mossback, bottleNote, flyingFish, islandTown, islandSleepsea, islandStargarden, islandDunes };
