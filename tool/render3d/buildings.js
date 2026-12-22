// Original Dreamloom buildings and props for 1.3: showpieces (Moon Well,
// loom workshop tiers, Dream Post, Moon Gate) and the district sets
// (Loomworks, Sleepwalk Boulevard, Market Square, Stargazing Hill,
// Nightmare Edge) plus map-moment props. All procedural, written for
// Dreamloom. Front faces +Z; 1 unit = half a KayKit hex tile.
import { T, P, M, G, add, grp, box, sph, cyl, cone, tor, cap, ico, lathe, extrude, shape, tube, star, crescent, rng, deg, house, window_, lantern, flowers } from './kit.js';

const TAU = Math.PI * 2;
const TOWN = {
  village: { wall: P.plaster, timber: P.timber, stone: P.stone },
  harbour: { wall: P.plasterHarbour, timber: P.timberHarbour, stone: 0xb8b2c8 },
  isles: { wall: P.plasterIsles, timber: P.timberIsles, stone: 0xb7c1dc },
};
const LOOMC = [0xffa8d2, 0x8fc9ff, 0xffd27a, 0xa8e6a1, 0xd3b5ff, 0x7fe3d4];

function stoneRing(parent, R, h, n, y = 0, mat = M(P.stone), seed = 1) {
  const r = rng(seed);
  for (let i = 0; i < n; i++) {
    const a = i / n * TAU; const w = TAU * R / n * 0.96;
    add(parent, box(w, h * (0.92 + r() * 0.16), 0.16, 0.03), mat, [Math.cos(a) * R, y + h / 2, Math.sin(a) * R], { rot: [0, -a + Math.PI / 2, 0] });
  }
}
function runeGlyph(parent, pos, s, mat, kind, ry = 0) {
  const g = grp(parent, pos, [0, ry, 0]); g.scale.setScalar(s);
  const seg = (x, y, w, h, r = 0) => add(g, box(w, h, 0.02, 0.004), mat, [x, y, 0], { rot: [0, 0, r], glow: true });
  [[() => { seg(0, 0, 0.02, 0.12); seg(0.03, 0.03, 0.02, 0.07, -0.7); seg(-0.03, -0.03, 0.02, 0.07, -0.7); }],
    [() => { seg(0, 0, 0.02, 0.12); seg(0.025, 0.04, 0.06, 0.02); seg(-0.025, -0.04, 0.06, 0.02); }],
    [() => { add(g, extrude(crescent(0.05), 0.02, 0), mat, [0, 0, 0], { glow: true }); }],
    [() => { add(g, extrude(star(0.06, 0.025, 4), 0.02, 0), mat, [0, 0, 0], { glow: true }); }],
    [() => { seg(-0.025, 0, 0.02, 0.12, 0.3); seg(0.025, 0, 0.02, 0.12, -0.3); seg(0, -0.01, 0.05, 0.02); }],
  ][kind % 5][0]();
  return g;
}

// ------------------------------------------------------------ Moon Well
export function moonWell(opt) {
  const g = new T.Group(); const lvl = opt.level ?? 3;
  // round flagstone apron
  add(g, cyl(0.95, 1.0, 0.08, 24), M(P.stoneLight), [0, 0.04, 0]);
  for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; add(g, box(0.28, 0.03, 0.2, 0.02), M(i % 2 ? P.stone : 0xb0a6d0), [Math.cos(a) * 0.8, 0.09, Math.sin(a) * 0.8], { rot: [0, -a, 0] }); }
  // basin: stone ring, glowing pool
  stoneRing(g, 0.52, 0.32, 14, 0.08, M(P.stone), 3);
  add(g, tor(0.53, 0.07, 8, 28), M(P.stoneLight), [0, 0.42, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, cyl(0.47, 0.47, 0.04, 28), G(0x4f8fe0, 0.9), [0, 0.33, 0], { glow: 0.45 });
  add(g, cyl(0.28, 0.28, 0.045, 24), G(0x9fd0ff, 0.9), [0, 0.335, 0], { glow: 0.6 });
  for (let i = 0; i < 4; i++) { const a = i * 1.7; add(g, tor(0.12 + i * 0.07, 0.006, 4, 24), G(0xcfe8ff, 0.8), [Math.cos(a) * 0.05, 0.36, Math.sin(a) * 0.05], { rot: [Math.PI / 2, 0, 0], glow: true }); }
  // crescent arch over the pool: two posts and a big crescent moon
  const tim = M(P.stoneLight);
  for (const s of [-1, 1]) {
    add(g, box(0.14, 1.25, 0.14, 0.03), tim, [s * 0.62, 0.7, 0]);
    add(g, box(0.2, 0.1, 0.2, 0.03), M(P.stone), [s * 0.62, 0.13, 0]);
    add(g, box(0.2, 0.08, 0.2, 0.03), M(P.stone), [s * 0.62, 1.34, 0]);
    add(g, sph(0.06, 12, 8), M(P.gold), [s * 0.62, 1.42, 0]);
  }
  add(g, box(1.42, 0.1, 0.14, 0.03), M(P.woodLight), [0, 1.28, 0]);
  const moon = grp(g, [0, 2.0, 0], [0, 0, deg(-25)]);
  add(g, cyl(0.03, 0.03, 0.3, 6), M(P.stoneLight), [0, 1.72, 0]);
  add(moon, extrude(crescent(0.36, 0.82, 0.5), 0.09, 0.025), M(0xffd98a, { em: 0xffc060, ei: 0.25 }), [0, 0, 0], { glow: 0.2 });
  for (const s of [-1, 1]) add(g, sph(0.035, 10, 8), G(0xfff6d8, 1.6), [s * 0.46, 2.15 + s * 0.05, 0.02], { glow: true });
  add(g, extrude(star(0.07, 0.03), 0.03, 0.01), G(0xfff6d8, 1.4), [0.12, 2.42, 0], { glow: true });
  // winch: axle, crank, rope, bucket full of moonlight
  add(g, cyl(0.04, 0.04, 1.26, 10), M(P.woodDark), [0, 1.1, 0], { rot: [0, 0, Math.PI / 2] });
  add(g, cyl(0.09, 0.09, 0.3, 14), M(P.wood), [0, 1.1, 0], { rot: [0, 0, Math.PI / 2] });
  for (let i = 0; i < 5; i++) add(g, tor(0.092, 0.012, 4, 14), M(0xd8c098), [-0.12 + i * 0.06, 1.1, 0], { rot: [0, Math.PI / 2, 0] });
  add(g, box(0.04, 0.22, 0.04, 0.01), M(P.iron), [0.72, 1.0, 0.0]);
  add(g, cyl(0.025, 0.025, 0.16, 8), M(P.woodLight), [0.78, 0.9, 0.0], { rot: [0, 0, Math.PI / 2] });
  add(g, cyl(0.008, 0.008, 0.42, 6), M(0xd8c098), [0.05, 0.84, 0.0]);
  const b = grp(g, [0.05, 0.6, 0.0]);
  add(b, cyl(0.1, 0.08, 0.14, 14), M(P.woodLight), [0, 0, 0]);
  for (const y of [-0.04, 0.04]) add(b, tor(0.095, 0.01, 4, 16), M(P.iron), [0, y, 0], { rot: [Math.PI / 2, 0, 0] });
  add(b, cyl(0.088, 0.088, 0.01, 14), G(0xcfeaff, 1.8), [0, 0.065, 0], { glow: true });
  add(b, tor(0.1, 0.008, 4, 14, Math.PI), M(P.iron), [0, 0.07, 0]);
  // little roof over the winch on higher levels
  if (lvl >= 2) {
    const roofM = M(opt.roofColor ?? 0x6c5cb8);
    for (const s of [-1, 1]) add(g, box(1.5, 0.05, 0.36, 0.02), roofM, [0, 1.48, s * 0.15], { rot: [s * 0.75, 0, 0], roof: true });
  }
  // lanterns and flowers
  for (const s of [-1, 1]) lantern(g, [s * 0.86, 0.1, 0.55], 1.1, 0xbfe4ff);
  const fl = grp(g, [-0.75, 0.08, -0.6]); flowers(fl, 8, 0.22, 5);
  const fr = grp(g, [0.75, 0.08, -0.55]); flowers(fr, 8, 0.22, 6);
  return g;
}

// --------------------------------------------- loom workshop (4 tiers)
function loomFrame(parent, pos, s, color, wheel = true) {
  // A big upright loom seen through a window: frame, warp threads, a glowing
  // cloth panel, the beam and a spoked loom wheel.
  const g = grp(parent, pos); g.scale.setScalar(s);
  const w = M(P.woodLight), wd = M(P.wood);
  for (const sx of [-1, 1]) add(g, box(0.05, 0.6, 0.05, 0.01), w, [sx * 0.28, 0.3, 0]);
  add(g, box(0.62, 0.05, 0.06, 0.01), w, [0, 0.58, 0]); add(g, box(0.62, 0.05, 0.06, 0.01), w, [0, 0.08, 0]);
  add(g, box(0.5, 0.3, 0.01, 0), G(color, 1.1), [0, 0.3, -0.01], { glow: 0.85 });
  for (let i = 0; i < 9; i++) add(g, box(0.006, 0.48, 0.006, 0), M(0xfff6e8), [-0.24 + i * 0.06, 0.33, 0.012]);
  add(g, box(0.56, 0.035, 0.04, 0.01), wd, [0, 0.46, 0.03]);
  if (wheel) {
    const wh = grp(g, [0.3, 0.34, 0.05]);
    add(wh, tor(0.2, 0.022, 6, 24), wd, [0, 0, 0]);
    for (let i = 0; i < 6; i++) add(wh, box(0.012, 0.38, 0.014, 0), w, [0, 0, 0], { rot: [0, 0, i * Math.PI / 6] });
    add(wh, cyl(0.04, 0.04, 0.05, 10), M(P.brass), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
    for (let i = 0; i < 6; i++) { const a = i * TAU / 6; add(wh, sph(0.018, 6, 4), G(color, 1.2), [Math.cos(a) * 0.2, Math.sin(a) * 0.2, 0.02], { glow: true }); }
  }
  return g;
}
function bigWindow(parent, pos, w, h, timber, glowColor = P.glass, ry = 0) {
  const g = grp(parent, pos, [0, ry, 0]);
  const s = new T.Shape(); s.moveTo(-w / 2, 0); s.lineTo(w / 2, 0); s.lineTo(w / 2, h - w / 2); s.absarc(0, h - w / 2, w / 2, 0, Math.PI, false); s.lineTo(-w / 2, 0);
  add(g, extrude(s, 0.01, 0), G(glowColor, 0.7), [0, 0, 0.0], { glow: 0.9 });
  const fr = new T.Shape(); fr.moveTo(-w / 2 - 0.05, -0.05); fr.lineTo(w / 2 + 0.05, -0.05); fr.lineTo(w / 2 + 0.05, h - w / 2); fr.absarc(0, h - w / 2, w / 2 + 0.05, 0, Math.PI, false); fr.lineTo(-w / 2 - 0.05, -0.05);
  fr.holes.push(new T.Path(s.getPoints()));
  add(g, extrude(fr, 0.06, 0.01), timber, [0, 0, 0.03]);
  add(g, box(w + 0.16, 0.05, 0.12, 0.015), timber, [0, -0.06, 0.04]);
  return g;
}
export function loomWorkshop(opt) {
  const tier = opt.tier ?? 1; const S = TOWN[opt.town ?? 'village'];
  const g = new T.Group(); const tim = M(S.timber), wall = M(S.wall), st = M(S.stone), roofM = M(P.roof);
  const cloth = opt.cloth ?? 0xffa8d2;
  // footprint grows per tier; tier 4 is four storeys with a tower
  const W = [1.25, 1.45, 1.6, 1.7][tier - 1], D = [1.0, 1.1, 1.2, 1.25][tier - 1];
  const storeys = tier; const sh = 0.62;
  add(g, box(W + 0.14, 0.16, D + 0.14, 0.03), st, [0, 0.08, 0]);
  let y = 0.16;
  for (let s = 0; s < storeys; s++) {
    const w = W - s * 0.12, d = D - s * 0.08, h = s === 0 ? 0.78 : sh;
    const m = s % 2 === 0 ? wall : M(S.wall === P.plaster ? 0xe6daf0 : S.wall);
    add(g, box(w, h, d, 0.02), m, [0, y + h / 2, 0]);
    for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, box(0.08, h, 0.08, 0.015), tim, [sx * w / 2, y + h / 2, sz * d / 2]);
    add(g, box(w + 0.1, 0.07, d + 0.1, 0.02), tim, [0, y + h, 0]);
    // diagonal braces on upper floors
    if (s > 0) for (const sx of [-1, 1]) add(g, box(0.04, h * 0.95, 0.04, 0.01), tim, [sx * w * 0.3, y + h / 2, d / 2 + 0.01], { rot: [0, 0, sx * 0.55] });
    if (s === 0) {
      // the big loom window on the ground floor, loom inside
      bigWindow(g, [w * 0.12, y + 0.08, d / 2 + 0.005], 0.62, 0.62, tim, 0xffd9a0);
      loomFrame(g, [w * 0.12, y + 0.1, d / 2 + 0.03], 0.82, cloth, true);
      // door at left
      const ds = new T.Shape(); ds.moveTo(-0.12, 0); ds.lineTo(0.12, 0); ds.lineTo(0.12, 0.26); ds.absarc(0, 0.26, 0.12, 0, Math.PI, false); ds.lineTo(-0.12, 0);
      add(g, extrude(ds, 0.04, 0.008), M(0x8a5048), [-w * 0.36, y, d / 2 + 0.01]);
      add(g, sph(0.016, 8, 6), M(P.gold), [-w * 0.36 + 0.07, y + 0.17, d / 2 + 0.05]);
      window_(g, [w / 2 + 0.01, y + 0.42, 0], 0.18, 0.24, tim, Math.PI / 2);
    } else {
      for (const wx of [-w * 0.25, w * 0.25]) window_(g, [wx, y + h * 0.5, d / 2 + 0.012], 0.16, 0.22, tim);
      window_(g, [w / 2 + 0.012, y + h * 0.5, 0], 0.16, 0.22, tim, Math.PI / 2);
      // flower boxes
      add(g, box(0.24, 0.06, 0.08, 0.015), M(P.wood), [-w * 0.25, y + h * 0.5 - 0.15, d / 2 + 0.05]);
      const fb = grp(g, [-w * 0.25, y + h * 0.5 - 0.15, d / 2 + 0.05]); flowers(fb, 5, 0.08, 11 + s);
    }
    y += h + 0.07;
  }
  // roof: steep gable, flagged for runtime loom tint
  const w = W - (storeys - 1) * 0.12, d = D - (storeys - 1) * 0.08, rh = 0.55 + tier * 0.04, ov = 0.12;
  const slope = Math.atan2(rh, d / 2 + ov), len = Math.hypot(rh, d / 2 + ov);
  for (const s of [-1, 1]) {
    const pl = add(g, box(w + 2 * ov, 0.08, len + 0.05, 0.02), roofM, [0, y + rh / 2, s * (d / 2 + ov) / 2], { rot: [s * slope, 0, 0], roof: true });
    for (let i = 1; i < 5; i++) add(pl, box(w + 2 * ov + 0.01, 0.025, 0.03, 0.006), roofM, [0, 0.045, -len / 2 + i * len / 5], { roof: true });
  }
  add(g, extrude(shape([[-(d / 2), 0], [d / 2, 0], [0, rh - 0.05]]), w - 0.02, 0), wall, [0, y, 0], { rot: [0, Math.PI / 2, 0] });
  window_(g, [w / 2 + 0.01, y + 0.17, 0], 0.13, 0.17, tim, Math.PI / 2);
  add(g, box(w + 2 * ov + 0.05, 0.07, 0.09, 0.02), tim, [0, y + rh + 0.02, 0]);
  // ridge finial: a spool
  add(g, cyl(0.05, 0.05, 0.12, 10), M(P.woodLight), [w / 2 + 0.05, y + rh + 0.12, 0]);
  add(g, cyl(0.055, 0.055, 0.07, 10), G(cloth, 1.1), [w / 2 + 0.05, y + rh + 0.12, 0], { glow: 0.7 });
  // chimney
  add(g, box(0.16, 0.5, 0.16, 0.02), st, [-w * 0.3, y + rh * 0.6, -d * 0.2]);
  add(g, box(0.2, 0.06, 0.2, 0.015), M(P.stoneDark), [-w * 0.3, y + rh * 0.6 + 0.26, -d * 0.2]);
  // the external loom wheel on the side (bigger per tier)
  const ws = [0.32, 0.38, 0.44, 0.5][tier - 1];
  const wh = grp(g, [W / 2 + 0.1, 0.16 + ws + 0.04, -0.05], [0, Math.PI / 2, 0]);
  add(wh, tor(ws, 0.04, 6, 28), M(P.wood), [0, 0, 0]);
  add(wh, tor(ws * 0.55, 0.025, 6, 20), M(P.woodLight), [0, 0, 0]);
  for (let i = 0; i < 8; i++) add(wh, box(0.03, ws * 2, 0.03, 0.008), M(P.woodLight), [0, 0, 0], { rot: [0, 0, i * Math.PI / 8] });
  for (let i = 0; i < 8; i++) { const a = i * TAU / 8 + 0.2; add(wh, box(0.12, 0.05, 0.1, 0.01), M(P.wood), [Math.cos(a) * ws, Math.sin(a) * ws, 0], { rot: [0, 0, a] }); }
  add(wh, cyl(0.07, 0.07, 0.16, 12), M(P.brass), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 4; i++) { const a = i * TAU / 4; add(wh, sph(0.03, 8, 6), G(cloth, 1.3), [Math.cos(a) * ws * 0.55, Math.sin(a) * ws * 0.55, 0.03], { glow: true }); }
  // props by tier
  lantern(g, [-W / 2 - 0.08, 0.16, D / 2 + 0.12], 1.3);
  if (tier >= 2) { add(g, box(0.22, 0.22, 0.22, 0.03), M(P.woodLight), [-W / 2 - 0.05, 0.27, -0.1], { rot: [0, 0.3, 0] }); add(g, cyl(0.09, 0.09, 0.12, 10), G(cloth, 1.0), [-W / 2 - 0.05, 0.44, -0.1], { glow: 0.6 }); }
  if (tier >= 3) { // cloth bolts drying on a line between poles
    for (const s of [-1, 1]) add(g, cyl(0.025, 0.03, 0.8, 6), M(P.woodDark), [-W / 2 - 0.35, 0.4, s * 0.35]);
    add(g, cyl(0.008, 0.008, 0.7, 4), M(0xfff6e8), [-W / 2 - 0.35, 0.74, 0], { rot: [Math.PI / 2, 0, 0] });
    LOOMC.slice(0, 3).forEach((c, i) => add(g, box(0.02, 0.28, 0.16, 0.005), M(c), [-W / 2 - 0.35, 0.6, -0.22 + i * 0.22]));
  }
  if (tier >= 4) { // a pennant tower with a spinning star
    const tx = -W / 2 + 0.25, tz = -D / 2 + 0.2;
    add(g, cyl(0.025, 0.025, 1.0, 6), M(P.woodDark), [tx, y + rh + 0.3, tz]);
    add(g, extrude(star(0.14, 0.06), 0.04, 0.01), G(0xffe7a0, 0.9), [tx, y + rh + 0.86, tz], { glow: true });
    add(g, extrude(shape([[0, 0], [0.4, -0.08], [0, -0.16]]), 0.01, 0), M(cloth), [tx + 0.02, y + rh + 0.62, tz]);
  }
  return g;
}

// ------------------------------------------------------------- Dream Post
export function dreamPost(opt) {
  const g = new T.Group(); const S = TOWN.village;
  const { top } = house(g, { w: 1.35, d: 1.0, h: 0.95, rh: 0.5, wall: 0xe8ecff, timber: 0x3c4a8c, stone: S.stone, windows: [0.32], sideWindows: [-0.15, 0.25], chimney: false, doorX: -0.3, doorColor: 0xd2606a, roof: opt.roofColor ?? 0x5a78c8 });
  // sign: an envelope plaque
  const sg = grp(g, [0.0, 0.92, 0.53]);
  add(sg, box(0.5, 0.2, 0.04, 0.02), M(0x3c4a8c), [0, 0, 0]);
  add(sg, box(0.22, 0.13, 0.02, 0.01), M(0xfffaf0), [0, 0, 0.03]);
  add(sg, box(0.16, 0.015, 0.01, 0), M(0xd2606a), [0, 0.02, 0.045], { rot: [0, 0, 0.5] }); add(sg, box(0.16, 0.015, 0.01, 0), M(0xd2606a), [0, 0.02, 0.045], { rot: [0, 0, -0.5] });
  add(sg, sph(0.02, 8, 6), M(P.gold), [0, -0.03, 0.05]);
  // letter chutes: three brass pipes curving up the side into the roof,
  // with glowing letters mid-flight
  const brass = M(P.brass);
  [[0.8, 0.3, 0.2], [0.82, 0.3, -0.12], [0.84, 0.3, -0.42]].forEach(([x, y0, z], i) => {
    const pc = [0x5a78c8, 0xd2606a, 0x6fb07a][i];
    const pts = [[x - 0.1, y0, z], [x + 0.05, y0 + 0.3, z], [x + 0.08, 1.1, z], [x - 0.05, top + 0.1 + i * 0.05, z]];
    add(g, tube(pts, 0.075, 24), M(pc));
    const cv = new T.CatmullRomCurve3(pts.map(q => new T.Vector3(...q)));
    for (let k = 1; k < 5; k++) { const q = cv.getPointAt(k / 5), tg = cv.getTangentAt(k / 5); const r = add(g, tor(0.08, 0.015, 6, 14), M(P.gold), [q.x, q.y, q.z]); r.quaternion.setFromUnitVectors(new T.Vector3(0, 0, 1), tg); }
    add(g, cyl(0.09, 0.09, 0.08, 12), M(P.brass), [x - 0.1, y0 - 0.02, z], { rot: [0, 0, deg(70)] });
    add(g, box(0.08, 0.05, 0.11, 0.01), G([0xffa8d2, 0x8fc9ff, 0xffd27a][i], 1.1), [x + 0.1, 0.75 + i * 0.12, z + 0.02], { rot: [0.2, 0, 0.3], glow: true });
  });
  // a mail slot box by the door
  add(g, box(0.22, 0.32, 0.18, 0.04), M(0xd2606a), [0.05, 0.32, 0.65]);
  add(g, box(0.14, 0.02, 0.02, 0.005), M(P.ink), [0.05, 0.42, 0.745]);
  add(g, cyl(0.11, 0.11, 0.18, 14, false), M(0xd2606a), [0.05, 0.48, 0.65], { rot: [Math.PI / 2, 0, 0], scale: [1, 1, 1] });
  // balloon mast: lattice mast on the roof with a moored dream balloon
  const mx = -0.35, mz = -0.1;
  add(g, cyl(0.04, 0.05, 1.5, 8), M(0x3c4a8c), [mx, top + 0.6, mz]);
  for (let i = 0; i < 4; i++) add(g, tor(0.08, 0.012, 4, 12), brass, [mx, top + 0.1 + i * 0.35, mz], { rot: [Math.PI / 2, 0, 0] });
  add(g, box(0.5, 0.035, 0.035, 0.008), brass, [mx, top + 1.2, mz]);
  add(g, sph(0.05, 10, 8), G(0xffd27a, 1.5), [mx, top + 1.38, mz], { glow: true });
  const bal = grp(g, [mx + 0.55, top + 1.55, mz + 0.05]);
  add(bal, sph(0.36, 24, 18), M(0xffb8d8), [0, 0, 0], { scale: [1, 1.15, 1] });
  for (let i = 0; i < 8; i++) add(bal, sph(0.362, 24, 18, i * TAU / 8, TAU / 16), M(0xfff0f6), [0, 0, 0], { scale: [1, 1.15, 1] });
  add(bal, cone(0.12, 0.12, 12), M(0xffb8d8), [0, -0.44, 0], { rot: [Math.PI, 0, 0] });
  for (let i = 0; i < 4; i++) { const a = i * TAU / 4 + 0.4; add(bal, cyl(0.004, 0.004, 0.3, 4), M(0xd8c098), [Math.cos(a) * 0.08, -0.6, Math.sin(a) * 0.08]); }
  add(bal, cyl(0.1, 0.08, 0.1, 10), M(P.woodLight), [0, -0.78, 0]);
  add(bal, box(0.1, 0.06, 0.07, 0.01), M(0xfffaf0), [0, -0.71, 0]);
  add(g, tube([[mx + 0.25, top + 1.2, mz], [mx + 0.4, top + 0.95, mz + 0.03], [mx + 0.55, top + 0.77, mz + 0.05]], 0.006, 8), M(0xd8c098));
  // a stack of parcels
  add(g, box(0.2, 0.14, 0.18, 0.02), M(P.woodLight), [-0.78, 0.23, 0.4], { rot: [0, 0.3, 0] });
  add(g, box(0.15, 0.11, 0.14, 0.02), M(0xe8c878), [-0.78, 0.36, 0.4], { rot: [0, -0.2, 0] });
  lantern(g, [0.55, 0.16, 0.7], 1.2);
  return g;
}

// --------------------------------------------------------------- Moon Gate
export function moonGate(opt) {
  const g = new T.Group(); const pw = opt.power ?? 0; // 0..3
  const st = M(0x8f87b8), stL = M(0xb3abd6), stD = M(0x6f6596);
  add(g, box(2.4, 0.14, 1.0, 0.04), stD, [0, 0.07, 0]);
  add(g, box(1.9, 0.1, 0.8, 0.04), st, [0, 0.19, 0]);
  for (let i = 0; i < 3; i++) add(g, box(0.9 - i * 0.15, 0.06, 0.3, 0.02), stL, [0, 0.03 + i * 0.06, 0.62 + i * 0.0 - i * 0.08]);
  // arch from voussoir blocks around a semicircle on pillars
  const R = 0.85, pillarH = 0.9, y0 = 0.24;
  for (const s of [-1, 1]) {
    add(g, box(0.36, pillarH, 0.42, 0.04), st, [s * (R + 0.08), y0 + pillarH / 2, 0]);
    add(g, box(0.44, 0.1, 0.5, 0.03), stL, [s * (R + 0.08), y0 + 0.05, 0]);
    add(g, box(0.44, 0.1, 0.5, 0.03), stL, [s * (R + 0.08), y0 + pillarH, 0]);
    for (let k = 0; k < 3; k++) runeGlyph(g, [s * (R + 0.08), y0 + 0.25 + k * 0.22, 0.215], 1.2, pw > k ? G(0x9fe0ff, 1.2 + pw * 0.3) : M(0x5a5288), (k + (s > 0 ? 2 : 0)));
  }
  const n = 11;
  for (let i = 0; i < n; i++) {
    const a = Math.PI - (i + 0.5) / n * Math.PI; const rr = R + 0.08;
    const b = add(g, box(0.3, 0.26, 0.42, 0.03), i === 5 ? stL : st, [Math.cos(a) * rr, y0 + pillarH + Math.sin(a) * rr, 0], { rot: [0, 0, a - Math.PI / 2] });
    if (i !== 5) runeGlyph(g, [Math.cos(a) * rr, y0 + pillarH + Math.sin(a) * rr, 0.215], 0.9, pw >= 1 + (Math.abs(i - 5) < 3 ? 1 : 0) + (Math.abs(i - 5) < 2 ? 1 : 0) ? G(0x9fe0ff, 1.0 + pw * 0.3) : M(0x5a5288), i, 0).rotation.z = a - Math.PI / 2;
  }
  // keystone moon
  const ks = grp(g, [0, y0 + pillarH + R + 0.32, 0.05]);
  add(ks, cyl(0.2, 0.2, 0.12, 20), stL, [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  add(ks, extrude(crescent(0.15), 0.04, 0.01), pw > 0 ? G(0xfff0c0, 0.6 + pw * 0.4) : M(0xd8d0f0), [0, 0, 0.07], { glow: pw > 0 });
  // the portal: inner disc that brightens with power
  if (pw > 0) {
    const inner = grp(g, [0, y0, 0]);
    const ps = new T.Shape(); ps.moveTo(-R + 0.06, 0); ps.lineTo(R - 0.06, 0); ps.lineTo(R - 0.06, pillarH); ps.absarc(0, pillarH, R - 0.06, 0, Math.PI, false); ps.lineTo(-R + 0.06, 0);
    add(inner, extrude(ps, 0.02, 0), M([0, 0x2a3270, 0x2f4590, 0x3a5cb0][pw], { em: [0, 0x3a5cc0, 0x4f7ae0, 0x6fa0ff][pw], ei: 0.35 + pw * 0.2 }), [0, 0, 0], { glow: [0, 0.35, 0.65, 1][pw] });
    if (pw >= 2) for (let i = 0; i < 3; i++) add(inner, tor(0.25 + i * 0.2, 0.012, 4, 32), G(0xbfe0ff, 0.6 + pw * 0.2), [0, pillarH * 0.8, 0.03], { glow: true });
    if (pw >= 3) for (let i = 0; i < 9; i++) { const a = i * 2.3; add(inner, extrude(star(0.04, 0.016), 0.01, 0), G(0xffffff, 1.6), [Math.cos(a) * 0.55, pillarH * 0.8 + Math.sin(a) * 0.5, 0.05], { glow: true }); }
  }
  // flanking braziers
  for (const s of [-1, 1]) {
    add(g, cyl(0.1, 0.14, 0.4, 8), stD, [s * 1.35, 0.34, 0.25]);
    add(g, cyl(0.16, 0.1, 0.1, 8), stL, [s * 1.35, 0.58, 0.25]);
    add(g, sph(0.1, 12, 8), pw > 0 ? G(0x9fe0ff, 1.5) : M(0x5a5288), [s * 1.35, 0.66, 0.25], { glow: pw > 0, scale: [1, 0.7 + pw * 0.2, 1] });
  }
  return g;
}

// ------------------------------------------------- Loomworks (3 tiers)
export function loomHall(opt) {
  const tier = opt.tier ?? 1; const g = new T.Group();
  const brick = M(0x9a6a7a), brickD = M(0x7a4f62), tim = M(0x4b3a5a), st = M(P.stone);
  const W = [1.8, 2.2, 2.6][tier - 1], D = 1.4, H = [0.95, 1.1, 1.25][tier - 1];
  add(g, box(W + 0.16, 0.16, D + 0.16, 0.03), st, [0, 0.08, 0]);
  add(g, box(W, H, D, 0.02), brick, [0, 0.16 + H / 2, 0]);
  for (let i = 0; i <= 4; i++) add(g, box(0.1, H, 0.06, 0.015), brickD, [-W / 2 + i * W / 4, 0.16 + H / 2, D / 2 + 0.02]);
  add(g, box(W + 0.08, 0.08, D + 0.08, 0.02), tim, [0, 0.16 + H, 0]);
  // tall arched windows along the front, glowing
  for (let i = 0; i < 4; i++) bigWindow(g, [-W / 2 + (i + 0.5) * W / 4, 0.36, D / 2 + 0.01], 0.26, H * 0.55, tim, 0xffd29a);
  for (let i = 0; i < 2; i++) bigWindow(g, [W / 2 + 0.01, 0.36, -D / 4 + i * D / 2], 0.24, H * 0.5, tim, 0xffd29a, Math.PI / 2);
  // sawtooth factory roof (tinted), with glass north lights
  const teeth = tier + 2, tw = W / teeth, y = 0.16 + H + 0.04, roofM = M(opt.roofColor ?? 0x7d5aa6);
  for (let i = 0; i < teeth; i++) {
    const x0 = -W / 2 + i * tw;
    const sl = Math.atan2(0.4, tw * 0.85);
    add(g, box(Math.hypot(0.4, tw * 0.85) + 0.02, 0.06, D + 0.1, 0.015), roofM, [x0 + tw * 0.425, y + 0.2, 0], { rot: [0, 0, sl], roof: true });
    add(g, box(0.02, 0.4, D, 0), G(0xffd9a0, 0.6), [x0 + tw * 0.85, y + 0.2, 0], { glow: 0.6 });
    add(g, box(tw * 0.15, 0.4, 0.04, 0.01), tim, [x0 + tw * 0.925, y + 0.2, D / 2 + 0.03]);
  }
  // big sliding door with a dream-jar sign
  add(g, box(0.5, 0.6, 0.05, 0.02), M(0x6a4a62), [-W / 2 + 0.45, 0.46, D / 2 + 0.04]);
  for (let i = 0; i < 3; i++) add(g, box(0.5, 0.025, 0.02, 0.005), tim, [-W / 2 + 0.45, 0.25 + i * 0.2, D / 2 + 0.07]);
  const sg = grp(g, [0, 0.16 + H + 0.05, D / 2 + 0.08]);
  add(sg, box(0.9, 0.22, 0.05, 0.03), M(0x3c3360), [0, 0, 0]);
  for (let i = 0; i < 5; i++) add(sg, cyl(0.035, 0.04, 0.1, 10), G(LOOMC[i], 1.2), [-0.32 + i * 0.16, 0, 0.04], { glow: true });
  // chimneys with gold caps, more per tier
  const ch = (x, z, h) => { add(g, cyl(0.12, 0.16, h, 10), M(0x9a6a5a), [x, y + h / 2, z]); for (let k = 1; k < 3; k++) add(g, cyl(0.165, 0.165, 0.05, 10), brickD, [x, y + h * k / 3, z]); add(g, cyl(0.17, 0.13, 0.1, 10), M(P.gold), [x, y + h, z]); };
  ch(W / 2 - 0.3, -D / 2 + 0.3, 0.9);
  if (tier >= 2) ch(-W / 2 + 0.3, -D / 2 + 0.25, 1.15);
  if (tier >= 3) { ch(0.1, -D / 2 + 0.2, 1.35); // and a glass dream tank tower
    add(g, cyl(0.28, 0.28, 0.6, 16), G(0xd8c4ff, 0.6), [W / 2 + 0.3, 0.5, D / 2 - 0.2], { glow: 0.7 });
    add(g, cyl(0.32, 0.32, 0.08, 16), M(P.brass), [W / 2 + 0.3, 0.82, D / 2 - 0.2]); add(g, cyl(0.32, 0.32, 0.08, 16), M(P.brass), [W / 2 + 0.3, 0.2, D / 2 - 0.2]);
    add(g, tube([[W / 2 + 0.3, 0.86, D / 2 - 0.2], [W / 2 + 0.3, 1.2, D / 2 - 0.2], [W / 2 - 0.1, 1.3, D / 2 - 0.3]], 0.05), M(P.brass)); }
  lantern(g, [W / 2 + 0.1, 0.16, D / 2 + 0.15], 1.3);
  add(g, box(0.25, 0.25, 0.25, 0.03), M(P.woodLight), [-W / 2 - 0.12, 0.29, D / 2 - 0.05], { rot: [0, 0.4, 0] });
  return g;
}
export function machineT(opt) {
  // A Loomworks machine at tier 1-3: tier 2 adds brass gauges, tier 3 a
  // glowing core and ribbon arc.
  const tier = opt.tier ?? 1; const kind = opt.kind ?? 'polisher'; const g = new T.Group();
  const col = { polisher: 0x8e7cc3, bottler: 0x6f8fc9, ribboner: 0xc97ca6 }[kind];
  const body = M(col), dk = M(0x4b3a5a), brass = M(P.brass);
  add(g, box(1.0, 0.16, 0.9, 0.04), M(0x5a5070), [0, 0.08, 0]);
  add(g, box(0.82, 0.7, 0.72, 0.08), body, [0, 0.52, 0]);
  add(g, box(0.88, 0.08, 0.78, 0.03), brass, [0, 0.9, 0]);
  for (const [cx, cz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, cyl(0.05, 0.05, 0.74, 8), dk, [cx * 0.41, 0.53, cz * 0.36]);
  for (const [p, r] of [[[0, 0.55, 0.37], 0], [[0.42, 0.55, 0], Math.PI / 2]]) { const pg = grp(g, p, [0, r, 0]); add(pg, tor(0.14, 0.03, 6, 18), brass, [0, 0, 0]); add(pg, cyl(0.13, 0.13, 0.02, 18), G(0xffd28a, 1.3), [0, 0, 0], { rot: [Math.PI / 2, 0, 0], glow: true }); }
  if (kind === 'polisher') {
    const d = grp(g, [0, 1.15, 0]); add(d, cyl(0.24, 0.24, 0.5, 16), M(0xf0e2ff), [0, 0, 0], { rot: [0, 0, Math.PI / 2] });
    for (let i = 0; i < 8; i++) { const a = i * TAU / 8; add(d, box(0.52, 0.04, 0.08, 0.01), M(0xb79be0), [0, Math.sin(a) * 0.25, Math.cos(a) * 0.25], { rot: [a, 0, 0] }); }
    for (const s of [-1, 1]) add(g, box(0.07, 0.3, 0.07, 0.015), brass, [s * 0.3, 1.04, 0]);
  } else if (kind === 'bottler') {
    add(g, cyl(0.28, 0.08, 0.32, 14), brass, [-0.15, 1.1, 0]);
    add(g, cyl(0.18, 0.18, 0.45, 16), G(0xc9b8ff, 0.9), [0.22, 1.16, -0.12], { glow: 0.8 });
    add(g, sph(0.18, 16, 8, 0, TAU, 0, Math.PI / 2), brass, [0.22, 1.38, -0.12]);
    for (let i = 0; i < 3; i++) add(g, cyl(0.05, 0.06, 0.14, 10), G(0xffd0f0, 0.9), [-0.25 + i * 0.13, 1.0, 0.3], { glow: true });
  } else {
    for (let i = 0; i < 3; i++) add(g, cyl(0.12, 0.12, 0.14, 14), M(LOOMC[i]), [-0.25 + i * 0.25, 1.05, 0], { rot: [Math.PI / 2, 0, 0] });
    add(g, tor(0.34, 0.025, 6, 24, Math.PI), M(0xffa8d2), [0, 1.08, 0.1]);
  }
  add(g, cyl(0.07, 0.09, 0.45, 10), dk, [-0.32, 1.15, -0.28]); add(g, cyl(0.11, 0.08, 0.07, 10), brass, [-0.32, 1.4, -0.28]);
  add(g, box(0.2, 0.22, 0.44, 0.04), M(0x6d6590), [-0.55, 0.4, 0]); add(g, box(0.2, 0.22, 0.44, 0.04), M(0x6d6590), [0.55, 0.4, 0]);
  if (tier >= 2) {
    for (let i = 0; i < 2; i++) { const gg = grp(g, [-0.2 + i * 0.4, 0.78, 0.375]); add(gg, cyl(0.07, 0.07, 0.03, 16), brass, [0, 0, 0], { rot: [Math.PI / 2, 0, 0] }); add(gg, cyl(0.055, 0.055, 0.035, 16), M(0xfff6e0), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] }); add(gg, box(0.006, 0.045, 0.01, 0), M(0xd04050), [0.01, 0.01, 0.02], { rot: [0, 0, -0.6 + i] }); }
    add(g, tube([[0.41, 0.9, -0.3], [0.55, 1.1, -0.3], [0.5, 1.3, 0.0]], 0.035), brass);
  }
  if (tier >= 3) {
    add(g, sph(0.12, 16, 12), G(LOOMC[{ polisher: 4, bottler: 1, ribboner: 0 }[kind]], 1.4), [0, 0.98, 0.3], { glow: true });
    add(g, tor(0.15, 0.02, 6, 20), brass, [0, 0.98, 0.3], { rot: [0.4, 0, 0] });
    for (const s of [-1, 1]) add(g, extrude(star(0.06, 0.025), 0.02, 0.005), G(0xffe7a0, 1.2), [s * 0.38, 1.02, 0.36], { glow: true });
  }
  return g;
}

// ------------------------------------------------- Sleepwalk Boulevard
export function lampPost(opt) {
  // A friendly curly lamp post: fluted post, a curled crook, a round lantern
  // and a little crescent on top. kind: single | double
  const g = new T.Group(); const dbl = opt.kind === 'double';
  const iron = M(opt.color ?? 0x3c4a8c), gold = M(P.gold);
  add(g, cyl(0.12, 0.15, 0.1, 10), iron, [0, 0.05, 0]);
  add(g, cyl(0.07, 0.1, 0.18, 10), iron, [0, 0.18, 0]);
  add(g, cyl(0.035, 0.045, 1.2, 10), iron, [0, 0.85, 0]);
  add(g, tor(0.05, 0.015, 6, 12), gold, [0, 0.45, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, tor(0.045, 0.012, 6, 12), gold, [0, 1.3, 0], { rot: [Math.PI / 2, 0, 0] });
  const arms = dbl ? [-1, 1] : [1];
  for (const s of arms) {
    add(g, tube([[0, 1.3, 0], [s * 0.12, 1.42, 0], [s * 0.28, 1.43, 0], [s * 0.34, 1.36, 0]], 0.022, 16), iron);
    add(g, tube([[s * 0.05, 1.22, 0], [s * 0.12, 1.26, 0], [s * 0.12, 1.32, 0], [s * 0.08, 1.33, 0]], 0.012, 10), iron);
    const l = grp(g, [s * 0.34, 1.12, 0]);
    add(l, cyl(0.004, 0.004, 0.1, 4), iron, [0, 0.21, 0]);
    add(l, sph(0.11, 18, 14), G(0xffd28a, 1.6), [0, 0.08, 0], { glow: true });
    add(l, cone(0.1, 0.07, 12), iron, [0, 0.2, 0]); add(l, sph(0.025, 8, 6), gold, [0, 0.25, 0]);
    add(l, cyl(0.05, 0.03, 0.04, 10), iron, [0, -0.04, 0]);
  }
  if (!dbl) add(g, extrude(crescent(0.07), 0.02, 0.005), gold, [0, 1.52, 0], { rot: [0, 0, deg(-30)] });
  else add(g, sph(0.05, 10, 8), gold, [0, 1.48, 0]);
  if (opt.flowers !== false) { add(g, cyl(0.17, 0.14, 0.1, 12), M(P.wood), [0, 0.05, 0]); const f = grp(g, [0, 0.08, 0]); flowers(f, 8, 0.12, 21); }
  if (opt.banner) {
    add(g, box(0.02, 0.02, 0.36, 0), iron, [0, 1.05, 0.15]);
    add(g, extrude(shape([[0, 0], [0.3, 0], [0.3, -0.42], [0.15, -0.34], [0, -0.42]]), 0.01, 0.004), M(opt.banner), [0.0, 1.04, 0.05], { rot: [0, -Math.PI / 2, 0] });
    add(g, extrude(star(0.05, 0.02), 0.012, 0.003), G(0xfff0c0, 0.8), [0.012, 0.88, 0.2], { rot: [0, Math.PI / 2, 0], glow: true });
  }
  return g;
}
export function bunting(opt) {
  // A pair of poles strung with pennants and paper lanterns (boulevard banner).
  const g = new T.Group(); const L = opt.len ?? 1.8;
  for (const s of [-1, 1]) { add(g, cyl(0.03, 0.04, 1.4, 8), M(P.woodDark), [s * L / 2, 0.7, 0]); add(g, sph(0.045, 10, 8), M(P.gold), [s * L / 2, 1.42, 0]); }
  const pts = []; for (let i = 0; i <= 12; i++) { const x = -L / 2 + i * L / 12; pts.push([x, 1.32 - Math.sin(i / 12 * Math.PI) * 0.22, 0]); }
  add(g, tube(pts, 0.006, 24), M(0xfff6e8));
  for (let i = 1; i < 12; i++) {
    const [x, y] = pts[i];
    if (i % 3 === 0) { add(g, sph(0.06, 12, 10), G(LOOMC[(i / 3) % 6], 1.2), [x, y - 0.08, 0], { glow: true, scale: [1, 1.2, 1] }); add(g, cyl(0.03, 0.03, 0.02, 8), M(P.ink), [x, y - 0.01, 0]); }
    else add(g, extrude(shape([[-0.05, 0], [0.05, 0], [0, -0.12]]), 0.008, 0), M(LOOMC[i % 6]), [x, y, 0]);
  }
  return g;
}
export function paradeFloat(opt) {
  // Parade floats on a little cart: kind moon | sheep | star
  const kind = opt.kind ?? 'moon'; const g = new T.Group();
  add(g, box(1.2, 0.18, 0.75, 0.04), M(0x5a4c9a), [0, 0.28, 0]);
  add(g, box(1.26, 0.06, 0.8, 0.02), M(P.gold), [0, 0.38, 0]);
  for (let i = 0; i < 8; i++) add(g, sph(0.05, 8, 6), M(LOOMC[i % 6]), [-0.55 + i * 0.157, 0.24, 0.4], { scale: [1, 1.2, 0.4] });
  for (const [x, z] of [[-0.42, 0.38], [0.42, 0.38], [-0.42, -0.38], [0.42, -0.38]]) { add(g, cyl(0.14, 0.14, 0.05, 16), M(P.woodLight), [x, 0.14, z], { rot: [Math.PI / 2, 0, 0] }); add(g, cyl(0.04, 0.04, 0.06, 8), M(P.gold), [x, 0.14, z], { rot: [Math.PI / 2, 0, 0] }); for (let k = 0; k < 4; k++) add(g, box(0.02, 0.24, 0.02, 0), M(P.wood), [x, 0.14, z + Math.sign(z) * 0.01], { rot: [0, 0, k * Math.PI / 4] }); }
  if (kind === 'moon') {
    const m = grp(g, [0, 0.98, 0], [0, 0, deg(-20)]);
    add(m, extrude(crescent(0.5, 0.82, 0.5), 0.22, 0.05), M(0xfff0c0), [0, 0, 0]);
    add(m, sph(0.05, 10, 8), M(P.ink), [-0.28, 0.1, 0.13]);
    add(m, sph(0.06, 10, 6), M(P.blush), [-0.3, -0.04, 0.12], { scale: [1, 0.6, 0.3] });
    add(m, cone(0.14, 0.3, 12), M(0x6f96d8), [-0.25, 0.48, 0], { rot: [0, 0, 0.8] });
    add(m, sph(0.05, 8, 6), M(0xffffff), [-0.38, 0.6, 0]);
    for (let i = 0; i < 3; i++) add(g, extrude(star(0.07, 0.03), 0.02, 0.005), G(0xfff0c0, 1.3), [0.4, 0.6 + i * 0.25, 0.1 - i * 0.1], { glow: true });
  } else if (kind === 'sheep') {
    const s = grp(g, [0, 0.62, 0]);
    for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; add(s, sph(0.16, 12, 10), M(0xfffaf2), [Math.cos(a) * 0.22, 0.1 + Math.sin(i * 2) * 0.05, Math.sin(a) * 0.15]); }
    add(s, sph(0.24, 16, 12), M(0xfffaf2), [0, 0.18, 0]);
    add(s, sph(0.13, 14, 10), M(0x4a3f60), [0.32, 0.28, 0.0]);
    for (const k of [-1, 1]) add(s, sph(0.05, 8, 6), M(0x4a3f60), [0.3, 0.38, k * 0.1], { scale: [0.6, 1, 1.6] });
    for (const k of [-1, 1]) add(s, tor(0.025, 0.006, 4, 8, Math.PI), M(0xffffff), [0.43, 0.3, k * 0.05], { rot: [0, Math.PI / 2, Math.PI] });
    for (const [x, z] of [[-0.15, -0.1], [-0.15, 0.1], [0.15, -0.1], [0.15, 0.1]]) add(s, cyl(0.035, 0.035, 0.18, 6), M(0x4a3f60), [x, -0.12, z]);
    add(g, cyl(0.12, 0.08, 0.2, 10), M(0x6f96d8), [0.1, 1.02, 0], { rot: [0, 0, -0.6] });
    for (let i = 0; i < 3; i++) add(g, box(0.06 + i * 0.02, 0.015, 0.01, 0), G(0xe8f0ff, 1.0), [0.45 + i * 0.1, 1.05 + i * 0.12, 0], { glow: true });
  } else {
    const s = grp(g, [0, 0.95, 0], [0, 0, deg(10)]);
    add(s, extrude(star(0.5, 0.24), 0.22, 0.06), M(0xffe08a), [0, 0, 0]);
    for (const k of [-1, 1]) add(s, sph(0.05, 10, 8), M(P.ink), [k * 0.12, 0.05, 0.14]);
    add(s, tor(0.06, 0.015, 4, 10, Math.PI), M(P.ink), [0, -0.06, 0.14], { rot: [0, 0, Math.PI] });
    for (const k of [-1, 1]) add(s, sph(0.05, 10, 6), M(P.blush), [k * 0.2, -0.04, 0.13], { scale: [1, 0.6, 0.3] });
    for (let i = 0; i < 5; i++) add(g, sph(0.04, 8, 6), G(LOOMC[i], 1.4), [-0.5 + i * 0.25, 0.48, 0.38], { glow: true });
  }
  // paper lanterns on poles at the corners
  for (const s of [-1, 1]) { add(g, cyl(0.012, 0.012, 0.6, 6), M(P.woodDark), [s * 0.55, 0.7, -0.3]); add(g, sph(0.07, 12, 10), G(0xffd28a, 1.4), [s * 0.55, 1.02, -0.3], { glow: true, scale: [1, 1.2, 1] }); }
  return g;
}

// ------------------------------------------------------ Market Square
export function stall(opt) {
  const tier = opt.tier ?? 1; const c = opt.color ?? 0xffa8d2; const g = new T.Group();
  const w = [1.0, 1.2, 1.4][tier - 1], d = 0.7;
  const wood = M(P.wood), wl = M(P.woodLight);
  add(g, box(w, 0.08, d, 0.02), M(P.stone), [0, 0.04, 0]);
  add(g, box(w - 0.06, 0.38, d * 0.55, 0.03), wl, [0, 0.27, d * 0.15]);
  add(g, box(w, 0.05, d * 0.6, 0.015), wood, [0, 0.48, d * 0.15]);
  for (let i = 0; i < 4; i++) add(g, box(0.02, 0.32, 0.02, 0), wood, [-w / 2 + 0.1 + i * (w - 0.2) / 3, 0.27, d * 0.15 + d * 0.28]);
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) add(g, cyl(0.03, 0.03, 1.15, 8), wood, [sx * (w / 2 - 0.04), 0.6, sz * (d / 2 - 0.04)]);
  // striped awning: alternating colour bands, scalloped edge
  awningOn(g, w + 0.16, d + 0.2, 1.15, c, tier);
  // goods on the counter
  const r = rng(tier * 7 + (opt.seed ?? 0));
  const goods = opt.goods ?? 'jars';
  for (let i = 0; i < 3 + tier; i++) {
    const x = -w / 2 + 0.15 + i * (w - 0.3) / (2 + tier);
    if (goods === 'jars') { add(g, cyl(0.045, 0.05, 0.11, 10), G(LOOMC[Math.floor(r() * 6)], 1.0), [x, 0.56, d * 0.15], { glow: 0.8 }); add(g, cyl(0.03, 0.03, 0.025, 8), M(P.wood), [x, 0.625, d * 0.15]); }
    else if (goods === 'fruit') { add(g, cyl(0.08, 0.06, 0.05, 10), wl, [x, 0.53, d * 0.15]); for (let k = 0; k < 3; k++) add(g, sph(0.035, 8, 6), M([0xffb050, 0xd85a6a, 0xa8e070][k]), [x + (k - 1) * 0.03, 0.58, d * 0.15]); }
    else { add(g, box(0.1, 0.05, 0.12, 0.01), M(LOOMC[Math.floor(r() * 6)]), [x, 0.53, d * 0.15], { rot: [0, r(), 0] }); add(g, box(0.09, 0.04, 0.1, 0.01), M(LOOMC[Math.floor(r() * 6)]), [x, 0.575, d * 0.15], { rot: [0, r(), 0] }); }
  }
  // hanging lantern(s); sign on higher tiers
  lantern(g, [w / 2 - 0.12, 0.88, d / 2 - 0.02], 0.9);
  if (tier >= 2) { lantern(g, [-w / 2 + 0.12, 0.88, d / 2 - 0.02], 0.9); add(g, box(w * 0.6, 0.18, 0.04, 0.02), M(0x3c3360), [0, 1.36, d / 2 + 0.1]); add(g, extrude(star(0.05, 0.02), 0.01, 0), G(0xffe7a0, 1.2), [0, 1.36, d / 2 + 0.13], { glow: true }); }
  if (tier >= 3) { add(g, box(0.25, 0.22, 0.25, 0.03), wl, [w / 2 + 0.12, 0.15, -0.05], { rot: [0, 0.3, 0] }); add(g, cyl(0.1, 0.1, 0.18, 12), wl, [-w / 2 - 0.12, 0.13, 0.1]); for (let k = 0; k < 3; k++) add(g, sph(0.045, 8, 6), G(LOOMC[k + 2], 1.0), [-w / 2 - 0.12 + (k - 1) * 0.05, 0.25, 0.1], { glow: 0.7 }); }
  return g;
}
function awningOn(g, w, d, y, c, tier = 1) {
  const bands = 7; const bw = w / bands; const slope = 0.35;
  for (let i = 0; i < bands; i++) {
    const m = M(i % 2 ? 0xfff6ec : c);
    add(g, box(bw, 0.03, d, 0.008), m, [-w / 2 + (i + 0.5) * bw, y + 0.12, 0], { rot: [slope, 0, 0], roof: false });
    add(g, sph(bw / 2, 10, 6, 0, TAU, Math.PI / 2, Math.PI / 2), m, [-w / 2 + (i + 0.5) * bw, y + 0.12 - Math.sin(slope) * d / 2 + 0.005, d / 2 * Math.cos(slope)], { scale: [1, 0.6, 0.25] });
  }
  if (tier >= 3) add(g, extrude(shape([[0, 0], [0.22, -0.04], [0, -0.08]]), 0.01, 0), M(c), [0, y + 0.42, -0.1]);
}
export function awning(opt) { const g = new T.Group(); for (const s of [-1, 1]) add(g, cyl(0.025, 0.025, 1.05, 8), M(P.wood), [s * 0.5, 0.52, 0.32]); awningOn(g, 1.15, 0.7, 0.95, opt.color ?? 0x8fc9ff); return g; }
export function requestBoard(opt) {
  const g = new T.Group();
  for (const s of [-1, 1]) add(g, cyl(0.04, 0.05, 1.3, 8), M(P.woodDark), [s * 0.45, 0.65, 0]);
  add(g, box(1.0, 0.75, 0.06, 0.02), M(P.woodLight), [0, 0.82, 0]);
  add(g, box(1.06, 0.06, 0.1, 0.015), M(P.wood), [0, 1.2, 0]); add(g, box(1.06, 0.06, 0.1, 0.015), M(P.wood), [0, 0.44, 0]);
  for (const s of [-1, 1]) add(g, box(0.7, 0.05, 0.3, 0.015), M(opt.roofColor ?? 0x8a5048), [s * 0.0, 1.35, s * 0.1], { rot: [s * 0.6, 0, 0], roof: true });
  const r = rng(4);
  const notes = [[-0.3, 0.95], [0.02, 1.0], [0.3, 0.93], [-0.22, 0.66], [0.12, 0.68], [0.36, 0.62]];
  notes.forEach(([x, y], i) => { const n = add(g, box(0.2, 0.22, 0.01, 0.004), M(i === 1 ? 0xfff0a8 : 0xfffaf0), [x, y, 0.04], { rot: [0, 0, (r() - 0.5) * 0.3] }); for (let k = 0; k < 3; k++) add(n, box(0.13, 0.012, 0.005, 0), M(0x8a80b0), [0, 0.05 - k * 0.04, 0.008]); add(g, sph(0.015, 6, 4), M([0xd04050, 0x4a88d0, P.gold][i % 3]), [x, y + 0.09, 0.05]); });
  add(g, extrude(star(0.07, 0.03), 0.015, 0.004), G(0xffe7a0, 1.3), [0.02, 1.0, 0.06], { glow: true });
  lantern(g, [0.45, 1.3, 0], 0.9);
  return g;
}

// ---------------------------------------------------- Stargazing Hill
export function observatory(opt) {
  const open = !!opt.open; const g = new T.Group();
  const st = M(P.stoneLight), stD = M(P.stone), tim = M(0x3c4a8c);
  add(g, cyl(0.95, 1.02, 0.16, 16), stD, [0, 0.08, 0]);
  add(g, cyl(0.78, 0.8, 0.85, 20), st, [0, 0.58, 0]);
  add(g, tor(0.8, 0.05, 6, 32), tim, [0, 1.01, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, tor(0.8, 0.04, 6, 32), tim, [0, 0.42, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 3; i++) { const a = deg(10 + i * 50); window_(g, [Math.sin(a) * 0.79, 0.62, Math.cos(a) * 0.79], 0.16, 0.24, tim, a); }
  const ds = new T.Shape(); ds.moveTo(-0.14, 0); ds.lineTo(0.14, 0); ds.lineTo(0.14, 0.3); ds.absarc(0, 0.3, 0.14, 0, Math.PI, false); ds.lineTo(-0.14, 0);
  add(g, extrude(ds, 0.06, 0.01), M(0x3c4a8c), [Math.sin(deg(-35)) * 0.79, 0.16, Math.cos(deg(-35)) * 0.79], { rot: [0, deg(-35), 0] });
  // dome: two halves on a ring; open = slit rotated to show the telescope
  const domeM = M(opt.roofColor ?? 0xc8d0f0);
  const dome = grp(g, [0, 1.05, 0], [0, deg(45), 0]);
  const gap = open ? 0.34 : 0.0;
  add(dome, sph(0.78, 28, 14, Math.PI / 2 + gap / 2, Math.PI - gap, 0, Math.PI / 2), domeM, [0, 0, 0], { roof: true });
  add(dome, sph(0.78, 28, 14, -Math.PI / 2 + gap / 2, Math.PI - gap, 0, Math.PI / 2), domeM, [0, 0, 0], { roof: true });
  for (let i = 0; i < 8; i++) add(dome, tor(0.78, 0.015, 4, 24, Math.PI / 2), M(0xb8c0e0), [0, 0, 0], { rot: [0, i * Math.PI / 4 + 0.2, Math.PI / 2] });
  add(dome, sph(0.07, 12, 8), M(P.gold), [0, 0.79, 0]);
  if (open) {
    add(dome, sph(0.74, 28, 14, 0, TAU, 0, Math.PI / 2), G(0x3a3070, 0.2), [0, 0, 0]);
    const tg = grp(g, [0, 1.05, 0], [0, deg(45), 0]);
    const tl = grp(tg, [0, 0.15, 0], [deg(40), 0, 0]);
    add(tl, cyl(0.1, 0.14, 1.1, 14), M(P.brass), [0, 0.45, 0]);
    add(tl, cyl(0.12, 0.12, 0.05, 14), M(0x8a6a3a), [0, 0.95, 0]);
    add(tl, cyl(0.1, 0.1, 0.02, 14), G(0xbfe0ff, 1.2), [0, 1.0, 0], { glow: true });
    for (let i = 0; i < 4; i++) add(tl, extrude(star(0.05 - i * 0.008, 0.02, 4), 0.01, 0), G(0xdff0ff, 1.5), [(i % 2 ? 0.1 : -0.1), 1.15 + i * 0.16, 0], { glow: true });
  }
  // little stars on a weather vane
  add(g, cyl(0.02, 0.02, 0.6, 6), tim, [0.55, 1.5, -0.3]);
  add(g, extrude(star(0.09, 0.04), 0.02, 0.005), G(0xffe7a0, 1.2), [0.55, 1.85, -0.3], { glow: true });
  lantern(g, [Math.sin(deg(-70)) * 1.0, 0.16, Math.cos(deg(-70)) * 1.0], 1.2);
  return g;
}
export function telescope(opt) {
  const g = new T.Group();
  for (let i = 0; i < 3; i++) { const a = i * TAU / 3; add(g, cyl(0.02, 0.025, 0.7, 6), M(P.woodLight), [Math.cos(a) * 0.15, 0.33, Math.sin(a) * 0.15], { rot: [Math.sin(a) * 0.4, 0, -Math.cos(a) * 0.4] }); }
  add(g, sph(0.05, 10, 8), M(P.brass), [0, 0.66, 0]);
  const t = grp(g, [0, 0.7, 0], [deg(-35), deg(30), 0]);
  add(t, cyl(0.05, 0.075, 0.6, 14), M(0x3c4a8c), [0, 0.1, 0], { rot: [Math.PI / 2, 0, 0] });
  for (const z of [-0.18, 0.06, 0.38]) add(t, cyl(0.08, 0.08, 0.04, 14), M(P.brass), [0, 0.1, z], { rot: [Math.PI / 2, 0, 0] });
  add(t, cyl(0.065, 0.065, 0.01, 14), G(0xbfe0ff, 1.2), [0, 0.1, 0.41], { rot: [Math.PI / 2, 0, 0], glow: true });
  add(t, cyl(0.02, 0.025, 0.1, 8), M(P.brass), [0, 0.1, -0.24], { rot: [Math.PI / 2, 0, 0] });
  return g;
}
export function lumaPerch(opt) {
  // Luma's Perch: a stone pillar with a lantern cradle and a cushion nest.
  const g = new T.Group();
  add(g, cyl(0.45, 0.5, 0.12, 12), M(P.stone), [0, 0.06, 0]);
  add(g, cyl(0.18, 0.24, 0.9, 10), M(P.stoneLight), [0, 0.57, 0]);
  for (let i = 0; i < 3; i++) add(g, tor(0.2, 0.03, 6, 16), M(0x6f8f78), [0, 0.3 + i * 0.25, 0], { rot: [Math.PI / 2 + 0.1 * (i - 1), 0, 0.1 * i] }); // ivy rings
  for (let i = 0; i < 10; i++) add(g, sph(0.04, 8, 6), M(P.leaf), [Math.cos(i * 1.3) * 0.21, 0.25 + i * 0.07, Math.sin(i * 1.3) * 0.21]);
  add(g, cyl(0.38, 0.24, 0.14, 14), M(P.woodLight), [0, 1.08, 0]);
  add(g, tor(0.33, 0.06, 8, 20), M(0xc8a070), [0, 1.16, 0], { rot: [Math.PI / 2, 0, 0] });
  add(g, sph(0.27, 18, 10), M(0xb8a0e8), [0, 1.16, 0], { scale: [1, 0.35, 1] });
  // arching crescent lantern hook over the nest
  add(g, tube([[-0.32, 1.1, -0.1], [-0.35, 1.55, -0.12], [-0.1, 1.8, -0.1], [0.15, 1.72, -0.06]], 0.025, 20), M(0x3c4a8c));
  add(g, cyl(0.004, 0.004, 0.14, 4), M(P.iron), [0.15, 1.64, -0.06]);
  lantern(g, [0.15, 1.42, -0.06], 1.1);
  for (let i = 0; i < 4; i++) add(g, sph(0.03, 8, 6), G(0xffe08a, 1.5), [Math.cos(i * 1.6) * 0.5, 1.2 + i * 0.12, Math.sin(i * 1.6) * 0.4], { glow: true });
  return g;
}

// ---------------------------------------------------- Nightmare Edge
const WARD = 0x9ff0e0;
export function watchtower(opt) {
  const tier = opt.tier ?? 1; const g = new T.Group();
  const st = M(0x8a82b0), stD = M(0x6a6290), wood = M(P.woodDark);
  const H = [1.4, 1.8, 2.2][tier - 1];
  add(g, cyl(0.62, 0.7, 0.16, 10), stD, [0, 0.08, 0]);
  add(g, cyl(0.42, 0.55, H, 10), st, [0, 0.16 + H / 2, 0]);
  for (let i = 1; i < 4; i++) add(g, cyl(0.55 - (i / 4) * 0.13 + 0.02, 0.55 - (i / 4) * 0.13 + 0.02, 0.06, 10), stD, [0, 0.16 + H * i / 4, 0]);
  window_(g, [0, 0.16 + H * 0.4, 0.5], 0.14, 0.2, wood);
  const ds = new T.Shape(); ds.moveTo(-0.12, 0); ds.lineTo(0.12, 0); ds.lineTo(0.12, 0.25); ds.absarc(0, 0.25, 0.12, 0, Math.PI, false); ds.lineTo(-0.12, 0);
  add(g, extrude(ds, 0.05, 0.01), M(0x5a3a4a), [0.35, 0.16, 0.38], { rot: [0, deg(45), 0] });
  // lantern room: balcony, posts, a big ward-lantern, cap
  const y = 0.16 + H;
  add(g, cyl(0.6, 0.55, 0.1, 12), stD, [0, y + 0.05, 0]);
  for (let i = 0; i < 12; i++) { const a = i * TAU / 12; add(g, box(0.03, 0.16, 0.03, 0), wood, [Math.cos(a) * 0.56, y + 0.18, Math.sin(a) * 0.56]); }
  add(g, tor(0.56, 0.02, 4, 24), wood, [0, y + 0.26, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 6; i++) { const a = i * TAU / 6; add(g, box(0.05, 0.5, 0.05, 0.01), M(P.iron), [Math.cos(a) * 0.3, y + 0.35, Math.sin(a) * 0.3]); }
  add(g, cyl(0.26, 0.26, 0.42, 6), G(WARD, 0.9 + tier * 0.25), [0, y + 0.33, 0], { glow: true });
  add(g, ico(0.12, 0), G(0xffffff, 1.6), [0, y + 0.33, 0], { glow: true });
  const roofM = M(opt.roofColor ?? 0x4f7f86);
  add(g, cone(0.5, 0.55 + tier * 0.08, 6), roofM, [0, y + 0.88 + tier * 0.04, 0], { roof: true });
  add(g, sph(0.05, 10, 8), M(P.gold), [0, y + 1.2 + tier * 0.08, 0]);
  if (tier >= 2) { // ward banners
    for (const s of [-1, 1]) { const bg = grp(g, [s * 0.44, 0.16 + H * 0.72, 0.2], [0, s * 0.6, 0]); add(bg, extrude(shape([[-0.1, 0], [0.1, 0], [0.1, -0.36], [0, -0.28], [-0.1, -0.36]]), 0.01, 0.004), M(0x4f7f86), [0, 0, 0]); add(bg, extrude(star(0.04, 0.018, 4), 0.012, 0), G(WARD, 1.2), [0, -0.12, 0.012], { glow: true }); }
  }
  if (tier >= 3) { // a ward beam sweeping out
    for (let i = 0; i < 6; i++) { const a = i * TAU / 6 + 0.3; add(g, ico(0.05, 0), G(WARD, 1.6), [Math.cos(a) * 0.75, 0.2, Math.sin(a) * 0.75], { glow: true }); }
    for (const s of [-1, 1]) lantern(g, [s * 0.68, 0.16, 0.3], 1.1, WARD);
  }
  lantern(g, [-0.55, 0.16, 0.4], 1.1, WARD);
  return g;
}
export function nightmareLab(opt) {
  // A crooked, cosy workshop with bubbling jars of bottled nightmares.
  const tier = opt.tier ?? 1; const g = new T.Group();
  const { top, y1 } = house(g, { w: [1.2, 1.35, 1.5][tier - 1], d: 1.0, h: [0.7, 0.8, 0.9][tier - 1], rh: 0.6, wall: 0xb8b0d8, timber: 0x3a2f4f, stone: 0x6a6290, windows: [0.25], sideWindows: [0.0], chimney: false, doorColor: 0x4f7f86, roof: opt.roofColor ?? 0x5a4c9a });
  g.children[0].rotation.z = 0.0;
  // a bent alchemical chimney
  add(g, tube([[-0.35, top - 0.2, -0.2], [-0.38, top + 0.3, -0.2], [-0.25, top + 0.55, -0.15], [-0.32, top + 0.8, -0.2]], 0.08, 20), M(P.brass));
  add(g, cyl(0.13, 0.09, 0.1, 10), M(P.brass), [-0.32, top + 0.84, -0.2]);
  for (let i = 0; i < 3; i++) add(g, sph(0.06 + i * 0.02, 10, 8), G(0xd8c4ff, 0.7), [-0.3 + i * 0.05, top + 1.0 + i * 0.14, -0.2], { glow: 0.5 });
  // jar shelf outside
  const shelf = grp(g, [0.78, 0, 0.1], [0, Math.PI / 2, 0]);
  for (let k = 0; k < tier + 1; k++) {
    add(shelf, box(0.7, 0.04, 0.22, 0.01), M(P.wood), [0, 0.22 + k * 0.28, 0]);
    for (let i = 0; i < 3; i++) { const jg = grp(shelf, [-0.22 + i * 0.22, 0.24 + k * 0.28, 0]); add(jg, cyl(0.07, 0.07, 0.17, 12), G(0x8070c0, 0.4), [0, 0.085, 0], { glow: 0.35 }); add(jg, cyl(0.05, 0.05, 0.03, 10), M(P.wood), [0, 0.185, 0]); add(jg, sph(0.035, 8, 6), G(0xffd27a, 1.5), [0.015, 0.1, 0.03], { glow: true }); }
  }
  for (const s of [-1, 1]) add(shelf, box(0.04, 0.3 + tier * 0.28, 0.22, 0.01), M(P.woodDark), [s * 0.36, 0.12 + tier * 0.14, 0]);
  // a big bubbling flask by the door
  add(g, lathe([[0, 0], [0.18, 0], [0.22, 0.12], [0.16, 0.26], [0.06, 0.32], [0.06, 0.45], [0, 0.45]], 18), M(0x3f8f86, { em: 0x5fd0c0, ei: 0.35 }), [-0.65, 0.0, 0.45], { glow: 0.6 });
  for (let i = 0; i < 3; i++) add(g, sph(0.025, 8, 6), G(0xffffff, 1.2), [-0.62 + i * 0.03, 0.5 + i * 0.07, 0.45], { glow: true });
  if (tier >= 2) { add(g, box(0.5, 0.15, 0.05, 0.02), M(0x3a2f4f), [0.15, y1 + 0.02, 0.56]); add(g, extrude(crescent(0.05), 0.012, 0), G(WARD, 1.3), [0.15, y1 + 0.02, 0.59], { glow: true }); }
  if (tier >= 3) { // glass dome annex with a captured (friendly) nightmare
    add(g, cyl(0.38, 0.4, 0.12, 14), M(0x6a6290), [-0.95, 0.06, -0.35]);
    add(g, sph(0.36, 20, 12, 0, TAU, 0, Math.PI / 2), G(0x9ff0e0, 0.25), [-0.95, 0.12, -0.35], { glow: 0.3 });
    add(g, sph(0.12, 12, 10), M(0x4a3f7a), [-0.95, 0.3, -0.35]);
    for (const s of [-1, 1]) add(g, sph(0.025, 8, 6), G(0xffd27a, 1.5), [-0.95 + s * 0.04, 0.32, -0.24], { glow: true });
  }
  lantern(g, [0.5, 0.16, 0.7], 1.1, WARD);
  return g;
}
export function companionNook(opt) {
  // A round, mossy burrow-house where tamed nightmares nap: a hobbit-ish
  // door, cushion baskets and a little moon lamp.
  const g = new T.Group();
  add(g, sph(1.0, 24, 12, 0, TAU, 0, Math.PI / 2), M(0x4f8a6a), [0, 0, 0], { scale: [1, 0.75, 1] });
  for (let i = 0; i < 18; i++) { const a = i * 2.4, r2 = 0.3 + (i % 5) * 0.14; add(g, sph(0.12, 10, 8), M(i % 3 ? 0x5a9a78 : 0x3f7a5a), [Math.cos(a) * r2, Math.sqrt(Math.max(0, 1 - r2 * r2)) * 0.75 - 0.05, Math.sin(a) * r2]); }
  // stone door ring on the front
  const fz = 0.86;
  add(g, tor(0.32, 0.07, 8, 20), M(P.stoneLight), [0, 0.3, fz], { rot: [0.25, 0, 0] });
  add(g, cyl(0.3, 0.3, 0.05, 20), M(0x6a4a62), [0, 0.3, fz - 0.02], { rot: [Math.PI / 2 + 0.25, 0, 0] });
  add(g, sph(0.03, 8, 6), M(P.gold), [0.12, 0.3, fz + 0.04]);
  for (const s of [-1, 1]) { window_(g, [s * 0.55, 0.32, 0.66], 0.13, 0.15, M(P.woodDark), s * 0.75); }
  // tiny chimney and a crescent weather vane
  add(g, cyl(0.07, 0.08, 0.3, 8), M(P.stone), [0.35, 0.8, -0.2]);
  add(g, extrude(crescent(0.08), 0.02, 0.005), G(0xfff0c0, 1.0), [0.35, 1.04, -0.2], { glow: true });
  // nap baskets out front
  for (const [x, z, c] of [[-0.7, 0.85, 0xb8a0e8], [0.68, 0.9, 0x8fc9ff]]) { add(g, cyl(0.18, 0.14, 0.1, 14), M(P.woodLight), [x, 0.05, z]); add(g, sph(0.15, 14, 8), M(c), [x, 0.1, z], { scale: [1, 0.35, 1] }); }
  add(g, sph(0.08, 10, 8), M(0x4a3f7a), [-0.7, 0.18, 0.85]); for (const s of [-1, 1]) add(g, tor(0.015, 0.005, 4, 8, Math.PI), M(0xffd27a), [-0.7 + s * 0.03, 0.2, 0.92], { rot: [0, 0, Math.PI] });
  for (const s of [-1, 1]) lantern(g, [s * 0.32, 0.0, 1.05], 1.0, 0xbfe4ff);
  return g;
}
export function wardWall(opt) {
  // A low, mossy stone wall segment along X with glowing ward stones.
  const L = opt.len ?? 2.0; const g = new T.Group(); const r = rng(opt.seed ?? 2);
  const n = Math.round(L / 0.3);
  for (let i = 0; i < n; i++) for (let k = 0; k < 2; k++) add(g, box(0.28 + r() * 0.04, 0.2, 0.3, 0.04), M(k ? 0x8a82b0 : 0x766e9e), [-L / 2 + (i + 0.5 + (k ? 0.5 : 0)) * L / n - (k ? L / n / 2 : 0), 0.1 + k * 0.2, 0], { rot: [0, (r() - 0.5) * 0.1, 0] });
  add(g, box(L, 0.06, 0.34, 0.03), M(0x5a8a70), [0, 0.43, 0]);
  for (let i = 0; i < 4; i++) add(g, sph(0.07, 8, 6), M(0x4f8a6a), [-L / 2 + r() * L, 0.46, (r() - 0.5) * 0.2]);
  for (const s of [-1, 1]) {
    const x = s * (L / 2 - 0.1);
    add(g, box(0.24, 0.75, 0.34, 0.04), M(0x8a82b0), [x, 0.37, 0]);
    add(g, cone(0.17, 0.2, 4), M(0x6a6290), [x, 0.85, 0], { rot: [0, Math.PI / 4, 0] });
    runeGlyph(g, [x, 0.48, 0.175], 1.0, G(WARD, 1.4), s > 0 ? 3 : 2);
  }
  return g;
}

// ------------------------------------------------------- map moments
export function fallingStar(opt) {
  const g = new T.Group();
  const s = grp(g, [0, 0.6, 0], [0, 0, deg(15)]);
  add(s, extrude(star(0.22, 0.1), 0.1, 0.03), G(0xfff0a8, 1.2), [0, 0, 0], { glow: true });
  for (const k of [-1, 1]) add(s, sph(0.025, 8, 6), M(P.ink), [k * 0.06, 0.02, 0.07]);
  add(s, tor(0.025, 0.007, 4, 8, Math.PI), M(P.ink), [0, -0.03, 0.07], { rot: [0, 0, Math.PI] });
  for (let i = 0; i < 6; i++) add(g, sph(0.07 - i * 0.009, 10, 8), G([0xfff0a8, 0xffc8e8, 0xc8d8ff][i % 3], 1.4), [-0.22 - i * 0.14, 0.75 + i * 0.12, -0.05], { glow: true });
  for (let i = 0; i < 5; i++) add(g, extrude(star(0.03, 0.012, 4), 0.01, 0), G(0xffffff, 1.5), [Math.cos(i * 1.3) * 0.32, 0.6 + Math.sin(i * 1.3) * 0.3, 0.05], { glow: true });
  return g;
}
export function jamSparkle(opt) {
  const g = new T.Group(); const t = opt.t ?? 0;
  for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + t * TAU / 7; const r = 0.22 + (i % 2) * 0.1; add(g, extrude(star(0.07 - (i % 2) * 0.03, 0.025, 4), 0.015, 0), G([0xffe08a, 0xffffff, 0xffa8d2][i % 3], 1.6), [Math.cos(a) * r, 0.5 + Math.sin(a) * r, 0.0], { glow: true, rot: [0, 0, a] }); }
  // a little cog with a "!" bubble
  const c = grp(g, [0, 0.5, 0]);
  add(c, cyl(0.12, 0.12, 0.05, 12), M(P.brass), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  for (let i = 0; i < 8; i++) add(c, box(0.05, 0.05, 0.05, 0.01), M(P.brass), [Math.cos(i * TAU / 8) * 0.14, Math.sin(i * TAU / 8) * 0.14, 0], { rot: [0, 0, i * TAU / 8] });
  add(c, cyl(0.04, 0.04, 0.06, 8), M(0x5a4068), [0, 0, 0], { rot: [Math.PI / 2, 0, 0] });
  const b = grp(g, [0.24, 0.85, 0]); add(b, sph(0.1, 14, 10), M(0xffffff), [0, 0, 0]); add(b, box(0.03, 0.08, 0.02, 0.006), M(0xd85a4a), [0, 0.02, 0.09]); add(b, sph(0.017, 6, 4), M(0xd85a4a), [0, -0.05, 0.09]);
  return g;
}
export function merchantCart(opt) {
  const g = new T.Group();
  add(g, box(1.0, 0.1, 0.6, 0.03), M(P.wood), [0, 0.32, 0]);
  add(g, box(1.0, 0.3, 0.04, 0.015), M(0x5a4c9a), [0, 0.5, 0.3]); add(g, box(1.0, 0.3, 0.04, 0.015), M(0x5a4c9a), [0, 0.5, -0.3]); add(g, box(0.04, 0.3, 0.6, 0.015), M(0x5a4c9a), [-0.5, 0.5, 0]);
  for (let i = 0; i < 6; i++) add(g, extrude(star(0.035, 0.015), 0.01, 0), M(P.gold), [-0.4 + i * 0.16, 0.5, 0.325]);
  // canvas hood (tinted like a roof) on hoops
  const hood = grp(g, [0.05, 0.62, 0]);
  add(hood, cyl(0.34, 0.34, 0.85, 18, true), M(0xfff0dc), [0, 0, 0], { rot: [0, 0, Math.PI / 2] });
  hood.children[0].geometry = new T.CylinderGeometry(0.34, 0.34, 0.85, 18, 1, true, -Math.PI / 2, Math.PI);
  for (let i = 0; i < 4; i++) add(hood, tor(0.345, 0.018, 4, 18, Math.PI), M(0xd2606a), [-0.38 + i * 0.25, 0, 0], { rot: [0, Math.PI / 2, 0] });
  for (const z of [0.3, -0.3]) for (const x of [-0.32, 0.32]) { add(g, cyl(0.2, 0.2, 0.05, 16), M(P.woodLight), [x, 0.2, z * 1.15], { rot: [Math.PI / 2, 0, 0] }); for (let k = 0; k < 4; k++) add(g, box(0.02, 0.36, 0.02, 0), M(P.wood), [x, 0.2, z * 1.2], { rot: [0, 0, k * Math.PI / 4] }); add(g, cyl(0.04, 0.04, 0.07, 8), M(P.gold), [x, 0.2, z * 1.2], { rot: [Math.PI / 2, 0, 0] }); }
  add(g, box(0.5, 0.03, 0.03, 0.008), M(P.woodDark), [0.75, 0.3, 0.18]); add(g, box(0.5, 0.03, 0.03, 0.008), M(P.woodDark), [0.75, 0.3, -0.18]);
  // goods peeking out and a lantern on a hook
  for (let i = 0; i < 4; i++) add(g, cyl(0.05, 0.055, 0.12, 10), G(LOOMC[i + 1], 1.0), [-0.38, 0.46 + (i % 2) * 0.06, -0.15 + i * 0.1], { glow: 0.7 });
  add(g, box(0.2, 0.16, 0.2, 0.02), M(P.woodLight), [-0.15, 0.46, 0.05], { rot: [0, 0.3, 0] });
  add(g, tube([[0.45, 0.6, 0.25], [0.6, 0.85, 0.25], [0.72, 0.82, 0.25]], 0.012), M(P.iron));
  lantern(g, [0.72, 0.6, 0.25], 1.0);
  return g;
}

export const BUILD = { moonWell, loomWorkshop, dreamPost, moonGate, loomHall, machineT, lampPost, bunting, paradeFloat, stall, awning, requestBoard, observatory, telescope, lumaPerch, watchtower, nightmareLab, companionNook, wardWall, fallingStar, jamSparkle, merchantCart };
