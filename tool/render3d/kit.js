// Shared helpers for Dreamloom's original procedural models: soft, chunky,
// low-poly forms in the KayKit spirit (rounded boxes, smooth spheres).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

export const T = THREE;

// Dreamloom palette (night-friendly; lighting does the rest).
export const P = {
  plaster: 0xf3e8f4, plasterHarbour: 0xfbf8f1, plasterIsles: 0xf7f0e2,
  timber: 0x6e4a63, timberHarbour: 0x3d5e8c, timberIsles: 0x3f7f86,
  stone: 0x9a90bf, stoneDark: 0x6f6596, stoneLight: 0xc4bce0,
  wood: 0xa0694a, woodDark: 0x6b4434, woodLight: 0xc89466,
  roof: 0xece6f4, gold: 0xf2c35a, brass: 0xd9b45a, iron: 0x4b4466, ironLight: 0x6d6590,
  glass: 0xffd28a, moon: 0xcfe6ff, moonDeep: 0x8fb8ff, cream: 0xfff3dc, white: 0xffffff,
  cloth1: 0xffa8d2, cloth2: 0x8fc9ff, cloth3: 0xffd27a, cloth4: 0xa8e6a1, cloth5: 0xd3b5ff,
  leaf: 0x2f7470, flower1: 0xffb8d8, flower2: 0xd8c4ff, flower3: 0xfff0a8,
  ink: 0x2a2140, blush: 0xff9fb8,
};

export function M(color, o = {}) {
  return new THREE.MeshStandardMaterial({ color, roughness: o.rough ?? 0.78, metalness: 0, flatShading: o.flat ?? false,
    emissive: o.em ?? 0x000000, emissiveIntensity: o.ei ?? 0 });
}
// A glowing material (also flagged into the glow mask by add(..., {glow})).
export const G = (color, ei = 1.2) => M(color, { em: color, ei: ei * 0.45 });

export function add(parent, geo, mat, pos = [0, 0, 0], o = {}) {
  const m = new THREE.Mesh(geo, mat);
  m.position.set(pos[0], pos[1], pos[2]);
  if (o.rot) m.rotation.set(o.rot[0], o.rot[1], o.rot[2], o.order || 'XYZ');
  if (o.scale !== undefined) { if (Array.isArray(o.scale)) m.scale.set(...o.scale); else m.scale.setScalar(o.scale); }
  if (o.glow) m.userData.glow = o.glow === true ? 1 : o.glow;
  if (o.roof) m.userData.roof = 1;
  parent.add(m); return m;
}
export function grp(parent, pos = [0, 0, 0], rot = [0, 0, 0]) {
  const g = new THREE.Group(); g.position.set(...pos); g.rotation.set(...rot); if (parent) parent.add(g); return g;
}

export const box = (w, h, d, r = 0.03, s = 2) => {
  const rr = Math.min(r, w / 2 - 1e-3, h / 2 - 1e-3, d / 2 - 1e-3);
  return rr > 0.002 ? new RoundedBoxGeometry(w, h, d, s, rr) : new THREE.BoxGeometry(w, h, d);
};
export const sph = (r, ws = 18, hs = 12, ...rest) => new THREE.SphereGeometry(r, ws, hs, ...rest);
export const cyl = (rt, rb, h, s = 16, open = false) => new THREE.CylinderGeometry(rt, rb, h, s, 1, open);
export const cone = (r, h, s = 16) => new THREE.ConeGeometry(r, h, s);
export const tor = (R, r, rs = 8, ts = 24, arc = Math.PI * 2) => new THREE.TorusGeometry(R, r, rs, ts, arc);
export const cap = (r, l, cs = 6, rs = 12) => new THREE.CapsuleGeometry(r, l, cs, rs);
export const ico = (r, d = 0) => new THREE.IcosahedronGeometry(r, d);
export function lathe(pts, seg = 20) { return new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(p[0], p[1])), seg); }
export function extrude(shape, depth, bevel = 0.01) {
  const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 2, curveSegments: 12 });
  g.translate(0, 0, -depth / 2); return g;
}
export function shape(pts) { const s = new THREE.Shape(); s.moveTo(pts[0][0], pts[0][1]); for (const p of pts.slice(1)) s.lineTo(p[0], p[1]); return s; }
export function tube(points, r, seg = 24) {
  const c = new THREE.CatmullRomCurve3(points.map(p => new THREE.Vector3(...p)));
  return new THREE.TubeGeometry(c, seg, r, 8, false);
}
export function star(ro, ri, n = 5) {
  const pts = []; for (let i = 0; i < n * 2; i++) { const a = Math.PI / 2 + i * Math.PI / n; const r = i % 2 ? ri : ro; pts.push([Math.cos(a) * r, Math.sin(a) * r]); }
  return shape(pts);
}
export function crescent(R, cut = 0.8, off = 0.5) {
  // A crescent moon outline: the big circle minus an offset circle (radius
  // R*cut, centre R*off to the right), traced as one closed polygon.
  const r = R * cut, d = R * off, n = 28;
  const x = (R * R - r * r + d * d) / (2 * d), y = Math.sqrt(Math.max(0, R * R - x * x));
  const a0 = Math.atan2(y, x), b0 = Math.atan2(y, x - d);
  const pts = [];
  for (let i = 0; i <= n; i++) { const a = a0 + (TAU_ - 2 * a0) * i / n; pts.push([Math.cos(a) * R, Math.sin(a) * R]); }
  for (let i = 1; i < n; i++) { const a = -b0 - (TAU_ - 2 * b0) * i / n; pts.push([d + Math.cos(a) * r, Math.sin(a) * r]); }
  return shape(pts);
}
const TAU_ = Math.PI * 2;
export function rng(seed = 1) { let s = seed; return () => (s = (s * 16807) % 2147483647) / 2147483647; }
export const deg = (d) => d * Math.PI / 180;

// A simple house shell: plinth, plaster walls with timber frame, gable roof
// (flagged as roof for runtime tint), door, glowing windows and chimney.
// Front is +Z. Returns { g, top } where top is the ridge height.
export function house(parent, o = {}) {
  const w = o.w ?? 1, d = o.d ?? 0.9, h = o.h ?? 0.7, rh = o.rh ?? 0.45, y0 = o.y ?? 0;
  const g = grp(parent, o.pos ?? [0, 0, 0], [0, o.r ?? 0, 0]);
  const wall = M(o.wall ?? P.plaster), tim = M(o.timber ?? P.timber), st = M(o.stone ?? P.stone);
  add(g, box(w + 0.08, 0.14, d + 0.08, 0.03), st, [0, y0 + 0.07, 0]);
  add(g, box(w, h, d, 0.02), wall, [0, y0 + 0.14 + h / 2, 0]);
  // timber frame: corner posts + mid band
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, box(0.07, h, 0.07, 0.015), tim, [sx * w / 2, y0 + 0.14 + h / 2, sz * d / 2]);
  add(g, box(w + 0.04, 0.05, 0.05, 0.01), tim, [0, y0 + 0.14 + h * 0.55, d / 2 + 0.01]);
  add(g, box(0.05, 0.05, d + 0.04, 0.01), tim, [w / 2 + 0.01, y0 + 0.14 + h * 0.55, 0]);
  add(g, box(w + 0.06, 0.06, d + 0.06, 0.015), tim, [0, y0 + 0.14 + h, 0]);
  // gable roof along X
  const ov = 0.1, top = y0 + 0.14 + h + rh;
  const tri = shape([[-(d / 2 + ov), 0], [d / 2 + ov, 0], [0, rh]]);
  const roofMat = M(o.roof ?? P.roof);
  const slope = Math.atan2(rh, d / 2 + ov), len = Math.hypot(rh, d / 2 + ov);
  for (const s of [-1, 1]) {
    const pl = add(g, box(w + 2 * ov, 0.07, len + 0.04, 0.02), roofMat, [0, y0 + 0.14 + h + rh / 2 + 0.02, s * (d / 2 + ov) / 2], { rot: [s * slope, 0, 0], roof: true });
    // shingle ridges
    for (let i = 1; i < 4; i++) add(pl, box(w + 2 * ov + 0.01, 0.02, 0.025, 0.005), roofMat, [0, 0.04, -len / 2 + i * len / 4], { roof: true });
  }
  const gable = add(g, extrude(tri, w - 0.02, 0), wall, [0, y0 + 0.14 + h, 0], { rot: [0, Math.PI / 2, 0] });
  add(g, box(w + 2 * ov + 0.04, 0.06, 0.08, 0.02), tim, [0, top + 0.02, 0]);
  // door
  if (o.door !== false) {
    const ds = new THREE.Shape(); ds.moveTo(-0.11, 0); ds.lineTo(0.11, 0); ds.lineTo(0.11, 0.22); ds.absarc(0, 0.22, 0.11, 0, Math.PI, false); ds.lineTo(-0.11, 0);
    add(g, extrude(ds, 0.04, 0.008), M(o.doorColor ?? 0x8a5048), [o.doorX ?? -w * 0.22, y0 + 0.14, d / 2 + 0.01]);
    add(g, sph(0.015, 8, 6), M(P.gold), [(o.doorX ?? -w * 0.22) + 0.06, y0 + 0.3, d / 2 + 0.04]);
    add(g, box(0.3, 0.05, 0.14, 0.015), st, [o.doorX ?? -w * 0.22, y0 + 0.03, d / 2 + 0.09]);
  }
  // windows (glow)
  for (const wx of (o.windows ?? [w * 0.22])) window_(g, [wx, y0 + 0.14 + h * 0.48, d / 2 + 0.015], 0.16, 0.2, tim);
  for (const wz of (o.sideWindows ?? [0])) window_(g, [w / 2 + 0.015, y0 + 0.14 + h * 0.48, wz], 0.16, 0.2, tim, Math.PI / 2);
  if (o.chimney !== false) {
    const cx = o.chimneyX ?? w * 0.3;
    add(g, box(0.14, 0.38, 0.14, 0.02), st, [cx, top - 0.02, -d * 0.18]);
    add(g, box(0.18, 0.05, 0.18, 0.015), M(P.stoneDark), [cx, top + 0.18, -d * 0.18]);
  }
  return { g, top, y1: y0 + 0.14 + h };
}

export function window_(parent, pos, w = 0.16, h = 0.2, tim = M(P.timber), ry = 0) {
  const g = grp(parent, pos, [0, ry, 0]);
  const s = new THREE.Shape(); s.moveTo(-w / 2, -h / 2); s.lineTo(w / 2, -h / 2); s.lineTo(w / 2, h / 2 - w / 2); s.absarc(0, h / 2 - w / 2, w / 2, 0, Math.PI, false); s.lineTo(-w / 2, -h / 2);
  add(g, extrude(s, 0.02, 0), G(P.glass, 1.0), [0, 0, 0.0], { glow: true });
  add(g, box(w + 0.05, 0.035, 0.05, 0.01), tim, [0, -h / 2 - 0.01, 0.02]);
  add(g, box(0.02, h, 0.025, 0.005), tim, [0, 0, 0.015]);
  add(g, box(w, 0.02, 0.025, 0.005), tim, [0, 0.0, 0.015]);
  return g;
}

// Lantern: small cage with a glowing core.
export function lantern(parent, pos, s = 1, color = P.glass, frame = P.iron) {
  const g = grp(parent, pos); g.scale.setScalar(s);
  add(g, cyl(0.05, 0.065, 0.02, 8), M(frame), [0, 0.0, 0]);
  add(g, cyl(0.045, 0.045, 0.1, 8), G(color, 1.6), [0, 0.06, 0], { glow: true });
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; add(g, box(0.01, 0.11, 0.01, 0), M(frame), [Math.cos(a) * 0.05, 0.06, Math.sin(a) * 0.05]); }
  add(g, cone(0.07, 0.06, 8), M(frame), [0, 0.14, 0]);
  add(g, tor(0.02, 0.005, 4, 10), M(frame), [0, 0.185, 0]);
  return g;
}

export function flowers(parent, n, R, seed = 3, colors = [P.flower1, P.flower2, P.flower3]) {
  const r = rng(seed);
  const stemM = M(P.leaf);
  const mats = colors.map(c => M(c));
  for (let i = 0; i < n; i++) {
    const a = r() * Math.PI * 2, d = Math.sqrt(r()) * R; const x = Math.cos(a) * d, z = Math.sin(a) * d;
    add(parent, cyl(0.006, 0.006, 0.06, 4), stemM, [x, 0.03, z]);
    add(parent, sph(0.022, 6, 4), mats[Math.floor(r() * mats.length)], [x, 0.065, z], { scale: [1, 0.7, 1] });
  }
}
