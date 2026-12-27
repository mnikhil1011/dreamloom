// Small procedural props built in the KayKit low-poly style (flat facets,
// soft gradients) for things the CC0 packs do not include: boats, a
// lighthouse, a dock, floating-island rock, banners, kites, dream orbs.
// Everything here is original geometry written for Dreamloom.

const C = {
  white: 0xf2efe8, whiteShade: 0xd9d4e6, red: 0xd2504f, wood: 0xa0694a, woodDark: 0x7a4c36,
  rock: 0x7d7189, rockDark: 0x564b66, grass: 0x6fae55, sail: 0xf6efe0, glass: 0xffd27a, roofBlue: 0x3d6fb6,
  dirt: 0x8a6a55, gold: 0xf2c35a,
};

function mat(T, color, o = {}) {
  return new T.MeshStandardMaterial({ color, roughness: o.rough ?? 0.8, metalness: 0, flatShading: o.flat ?? true,
    emissive: o.emissive ?? 0x000000, emissiveIntensity: o.ei ?? 0 });
}

function mesh(T, geo, m, pos = [0, 0, 0], glow) {
  const x = new T.Mesh(geo, m); x.position.set(...pos); if (glow) x.userData.glow = glow; return x;
}

function boat(T, opt) {
  // Hull = boat-shaped outline (pointed bow) extruded upward, narrower keel
  // below, white gunwale; mast and sail optional; a stern lantern glows.
  const g = new T.Group();
  const hullColor = opt.color ?? C.red;
  const outline = (w, l) => { const sh = new T.Shape(); sh.moveTo(0, l); sh.quadraticCurveTo(w, l * 0.35, w * 0.9, -l * 0.75); sh.quadraticCurveTo(0, -l * 1.0, -w * 0.9, -l * 0.75); sh.quadraticCurveTo(-w, l * 0.35, 0, l); return sh; };
  const layerMesh = (w, l, y0, h, color) => { const geo = new T.ExtrudeGeometry(outline(w, l), { depth: h, bevelEnabled: false, curveSegments: 8 }); geo.rotateX(-Math.PI / 2); const m = mesh(T, geo, mat(T, color)); m.position.y = y0; return m; };
  g.add(layerMesh(0.22, 0.6, 0.0, 0.12, C.woodDark));          // keel
  g.add(layerMesh(0.32, 0.78, 0.1, 0.2, hullColor));           // hull
  g.add(layerMesh(0.34, 0.8, 0.3, 0.05, C.white));             // gunwale
  g.add(layerMesh(0.27, 0.68, 0.31, 0.03, C.wood));            // deck (sits just inside the rim)
  g.add(mesh(T, new T.BoxGeometry(0.5, 0.05, 0.12), mat(T, C.woodDark), [0, 0.36, -0.15])); // bench
  if (opt.sail !== false) {
    g.add(mesh(T, new T.CylinderGeometry(0.02, 0.025, 1.2, 6), mat(T, C.woodDark), [0, 0.95, 0.1]));
    const sh = new T.Shape(); sh.moveTo(0, 0); sh.lineTo(0, 0.95); sh.quadraticCurveTo(0.3, 0.4, 0.55, 0.02); sh.lineTo(0, 0);
    const sail = mesh(T, new T.ExtrudeGeometry(sh, { depth: 0.012, bevelEnabled: false }), mat(T, C.sail, { flat: false }));
    sail.position.set(0, 0.42, 0.08); sail.rotation.y = Math.PI / 2; g.add(sail);
    g.add(mesh(T, new T.BoxGeometry(0.01, 0.09, 0.16), mat(T, opt.flag ?? C.gold), [0, 1.5, 0.02]));
  }
  g.add(mesh(T, new T.CylinderGeometry(0.012, 0.012, 0.28, 5), mat(T, C.woodDark), [0, 0.48, -0.55]));
  g.add(mesh(T, new T.BoxGeometry(0.08, 0.1, 0.08), mat(T, C.glass, { emissive: 0xffa040, ei: 1.5 }), [0, 0.66, -0.55], 1));
  return g;
}

function lighthouse(T, opt) {
  const g = new T.Group();
  const bands = 5, h = 3.2, r0 = 0.62, r1 = 0.42;
  const base = mesh(T, new T.CylinderGeometry(0.95, 1.05, 0.35, 10), mat(T, C.rock), [0, 0.17, 0]); g.add(base);
  for (let i = 0; i < bands; i++) {
    const a = i / bands, b = (i + 1) / bands;
    const geo = new T.CylinderGeometry(r0 + (r1 - r0) * b, r0 + (r1 - r0) * a, h / bands, 12);
    g.add(mesh(T, geo, mat(T, i % 2 ? C.red : C.white, { flat: false }), [0, 0.35 + h * (a + b) / 2, 0]));
  }
  const top = 0.35 + h;
  // Little windows up the tower (glow).
  for (let i = 0; i < 3; i++) {
    const y = 0.9 + i * 0.95; const r = r0 + (r1 - r0) * ((y - 0.35) / h);
    const w = mesh(T, new T.BoxGeometry(0.12, 0.2, 0.05), mat(T, C.glass, { emissive: 0xffb050, ei: 1.2 }), [Math.sin(0.8) * r, y, Math.cos(0.8) * r], 1);
    w.rotation.y = 0.8; g.add(w);
  }
  g.add(mesh(T, new T.CylinderGeometry(0.62, 0.62, 0.1, 12), mat(T, C.woodDark), [0, top + 0.05, 0]));
  const rail = mesh(T, new T.TorusGeometry(0.6, 0.02, 4, 16), mat(T, C.woodDark), [0, top + 0.28, 0]); rail.rotation.x = Math.PI / 2; g.add(rail);
  const lamp = mesh(T, new T.CylinderGeometry(0.3, 0.3, 0.5, 8), mat(T, C.glass, { emissive: 0xffd080, ei: 3 }), [0, top + 0.35, 0], 1); g.add(lamp);
  g.add(mesh(T, new T.ConeGeometry(0.45, 0.45, 8), mat(T, C.red), [0, top + 0.82, 0]));
  g.add(mesh(T, new T.SphereGeometry(0.07, 6, 4), mat(T, C.gold), [0, top + 1.08, 0]));
  return g;
}

function dock(T, opt) {
  const g = new T.Group();
  const len = opt.len ?? 3, wid = opt.wid ?? 0.9;
  const n = Math.round(len / 0.22);
  for (let i = 0; i < n; i++) {
    const p = mesh(T, new T.BoxGeometry(wid, 0.06, 0.19), mat(T, i % 3 ? C.wood : 0x94604a), [0, 0.42 + (i % 2) * 0.005, -len / 2 + i * 0.22 + 0.1]);
    p.rotation.z = (i % 3 - 1) * 0.01; g.add(p);
  }
  for (let i = 0; i <= Math.floor(len / 1); i++) for (const sx of [-1, 1]) {
    g.add(mesh(T, new T.CylinderGeometry(0.06, 0.07, 0.9, 6), mat(T, C.woodDark), [sx * (wid / 2 + 0.02), 0.2, -len / 2 + i * 1 + 0.1]));
  }
  // Lantern post at the end.
  g.add(mesh(T, new T.CylinderGeometry(0.03, 0.03, 0.9, 6), mat(T, C.woodDark), [wid / 2 - 0.05, 0.9, len / 2 - 0.15]));
  g.add(mesh(T, new T.BoxGeometry(0.14, 0.16, 0.14), mat(T, C.glass, { emissive: 0xffa040, ei: 1.6 }), [wid / 2 - 0.05, 1.38, len / 2 - 0.15], 1));
  // Rope coil and crate.
  const coil = mesh(T, new T.TorusGeometry(0.11, 0.04, 5, 10), mat(T, 0xc9a77a), [-wid / 4, 0.49, len / 2 - 0.4]); coil.rotation.x = Math.PI / 2; g.add(coil);
  return g;
}

function floatingRock(T, opt) {
  // An inverted, jagged cone of rock under a hex-ish grass cap.
  const g = new T.Group();
  const r = opt.r ?? 1.15, depth = opt.depth ?? 1.8;
  const geo = new T.ConeGeometry(r, depth, 9, 4, true);
  const pos = geo.attributes.position;
  let seed = opt.seed ?? 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < pos.count; i++) {
    const y = pos.getY(i); const k = (y + depth / 2) / depth; // 0 at tip
    if (k < 0.999) { pos.setX(i, pos.getX(i) * (0.85 + rnd() * 0.35)); pos.setZ(i, pos.getZ(i) * (0.85 + rnd() * 0.35)); pos.setY(i, y + (rnd() - 0.5) * 0.15); }
  }
  geo.computeVertexNormals();
  const cone = mesh(T, geo, mat(T, C.rock)); cone.rotation.x = Math.PI; cone.position.y = -depth / 2; g.add(cone);
  // Darker underside band.
  const band = mesh(T, new T.CylinderGeometry(r * 1.0, r * 0.82, 0.25, 9), mat(T, C.dirt), [0, -0.12, 0]); g.add(band);
  // Hanging glowing crystals.
  for (let i = 0; i < 3; i++) {
    const a = i * 2.1 + 0.4; const cr = mesh(T, new T.OctahedronGeometry(0.09), mat(T, 0xc6a8ff, { emissive: 0xa080ff, ei: 2 }), [Math.cos(a) * r * 0.45, -depth * 0.55 - i * 0.12, Math.sin(a) * r * 0.45], 1);
    cr.scale.y = 1.8; g.add(cr);
  }
  return g;
}

function banner(T, opt) {
  const g = new T.Group();
  g.add(mesh(T, new T.CylinderGeometry(0.02, 0.025, opt.h ?? 1.0, 6), mat(T, C.woodDark), [0, (opt.h ?? 1.0) / 2, 0]));
  const sh = new T.Shape(); sh.moveTo(0, 0); sh.lineTo(0.34, 0); sh.lineTo(0.34, -0.42); sh.lineTo(0.17, -0.32); sh.lineTo(0, -0.42); sh.lineTo(0, 0);
  const f = mesh(T, new T.ExtrudeGeometry(sh, { depth: 0.01, bevelEnabled: false }), mat(T, opt.color ?? 0xffffff, { flat: false }), [0.02, (opt.h ?? 1.0) - 0.04, 0]);
  f.userData.roof = 1; g.add(f);
  g.add(mesh(T, new T.SphereGeometry(0.035, 6, 4), mat(T, C.gold), [0, (opt.h ?? 1.0) + 0.02, 0]));
  return g;
}

function orb(T, opt) {
  const g = new T.Group();
  const s = mesh(T, new T.IcosahedronGeometry(opt.r ?? 0.12, 1), mat(T, opt.color ?? 0xd8c4ff, { emissive: opt.color ?? 0xb89cff, ei: 0.35, flat: false }), [0, 0, 0], 1);
  g.add(s); return g;
}

function kite(T, opt) {
  const g = new T.Group();
  const sh = new T.Shape(); sh.moveTo(0, 0.42); sh.lineTo(0.26, 0); sh.lineTo(0, -0.55); sh.lineTo(-0.26, 0); sh.lineTo(0, 0.42);
  const k = mesh(T, new T.ExtrudeGeometry(sh, { depth: 0.02, bevelEnabled: false }), mat(T, opt.color ?? 0xffa8d2, { flat: false }));
  g.add(k);
  const cross = mesh(T, new T.BoxGeometry(0.5, 0.015, 0.03), mat(T, C.woodDark), [0, 0, 0.02]); g.add(cross);
  for (let i = 0; i < 4; i++) { const b = mesh(T, new T.BoxGeometry(0.07, 0.07, 0.01), mat(T, i % 2 ? C.gold : 0xffffff), [0.05 * Math.sin(i), -0.62 - i * 0.14, 0]); b.rotation.z = 0.785; g.add(b); }
  return g;
}

function waterPatch(T, opt) {
  const g = new T.Group();
  const geo = new T.CircleGeometry(opt.r ?? 3, 32);
  const m = new T.MeshStandardMaterial({ color: 0x24407a, roughness: 0.25, metalness: 0.1 });
  const w = new T.Mesh(geo, m); w.rotation.x = -Math.PI / 2; g.add(w);
  return g;
}

// ---- Loomworks: conveyor belts, dream machines, chimney stacks ----------
function conveyor(T, opt) {
  // A belt segment along +X, length `len`, on short legs, with rollers and
  // a few glowing dream jars riding on it.
  const g = new T.Group();
  const len = opt.len ?? 2, w = 0.42, h = 0.34;
  g.add(mesh(T, new T.BoxGeometry(len, 0.08, w + 0.08), mat(T, 0x6d6590), [0, h - 0.06, 0]));          // frame
  g.add(mesh(T, new T.BoxGeometry(len, 0.03, w), mat(T, 0x3a3450, { rough: 0.6 }), [0, h, 0]));          // belt
  for (let i = 0; i < Math.round(len / 0.25); i++) {                                                     // belt slats
    g.add(mesh(T, new T.BoxGeometry(0.03, 0.035, w - 0.02), mat(T, 0x4b4466), [-len / 2 + 0.12 + i * 0.25, h + 0.005, 0]));
  }
  for (const sx of [-1, 1]) {                                                                            // end rollers
    const r = mesh(T, new T.CylinderGeometry(0.07, 0.07, w + 0.1, 10), mat(T, 0xc9a24a, { rough: 0.4 }), [sx * len / 2, h - 0.03, 0]);
    r.rotation.x = Math.PI / 2; g.add(r);
  }
  for (let i = 0; i <= Math.floor(len / 0.9); i++) for (const sz of [-1, 1]) {                           // legs
    g.add(mesh(T, new T.BoxGeometry(0.06, h - 0.08, 0.06), mat(T, 0x55496f), [-len / 2 + 0.1 + i * 0.9, (h - 0.08) / 2, sz * (w / 2)]));
  }
  for (const sz of [-1, 1]) g.add(mesh(T, new T.BoxGeometry(len, 0.05, 0.03), mat(T, 0xd9b45a), [0, h + 0.04, sz * (w / 2 + 0.03)])); // rails
  const jars = opt.jars ?? Math.max(1, Math.round(len / 0.8));
  for (let i = 0; i < jars; i++) {
    const x = -len / 2 + (i + 0.5) * len / jars;
    g.add(mesh(T, new T.CylinderGeometry(0.09, 0.1, 0.2, 10), mat(T, opt.jar ?? 0xd8c4ff, { emissive: opt.jar ?? 0xb89cff, ei: 0.9, flat: false }), [x, h + 0.13, 0], 1));
    g.add(mesh(T, new T.CylinderGeometry(0.06, 0.06, 0.05, 8), mat(T, C.wood), [x, h + 0.255, 0]));
  }
  return g;
}

function machine(T, opt) {
  // Chunky brass-and-plum dream machine. kind: polisher | bottler | ribboner
  const g = new T.Group(); const kind = opt.kind ?? 'polisher';
  const body = opt.color ?? 0x8e7cc3;
  g.add(mesh(T, new T.BoxGeometry(1.0, 0.18, 0.9), mat(T, 0x5a5070), [0, 0.09, 0]));                     // plinth
  g.add(mesh(T, new T.BoxGeometry(0.85, 0.75, 0.75), mat(T, body), [0, 0.55, 0]));
  g.add(mesh(T, new T.BoxGeometry(0.9, 0.08, 0.8), mat(T, C.gold, { rough: 0.4 }), [0, 0.95, 0]));       // brass lid
  for (const [cx, cz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) g.add(mesh(T, new T.BoxGeometry(0.09, 0.78, 0.09), mat(T, 0x5a4068), [cx * 0.43, 0.56, cz * 0.38])); // timber corners
  g.add(mesh(T, new T.BoxGeometry(0.88, 0.07, 0.78), mat(T, 0x5a4068), [0, 0.24, 0]));                  // base beam
  // Porthole window (glows) on the front (+Z) and side (+X).
  const port = (pos, rotY) => {
    const ring = mesh(T, new T.TorusGeometry(0.15, 0.035, 6, 14), mat(T, C.gold, { rough: 0.4 }), pos); ring.rotation.y = rotY; g.add(ring);
    const gl = mesh(T, new T.CircleGeometry(0.14, 14), mat(T, 0xffd28a, { emissive: 0xffa040, ei: 1.4, flat: false }), pos, 1); gl.rotation.y = rotY; g.add(gl);
  };
  port([0, 0.58, 0.38], 0); port([0.43, 0.58, 0], Math.PI / 2);
  if (kind === 'polisher') {                                                                             // spinning brush drum on top
    const d = mesh(T, new T.CylinderGeometry(0.26, 0.26, 0.5, 12), mat(T, 0xf0e2ff, { flat: false }), [0, 1.22, 0]); d.rotation.z = Math.PI / 2; g.add(d);
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; const f = mesh(T, new T.BoxGeometry(0.52, 0.05, 0.1), mat(T, 0xb79be0), [0, 1.22 + Math.sin(a) * 0.27, Math.cos(a) * 0.27]); f.rotation.x = a; g.add(f); }
    g.add(mesh(T, new T.BoxGeometry(0.08, 0.35, 0.08), mat(T, C.gold), [-0.3, 1.1, 0])); g.add(mesh(T, new T.BoxGeometry(0.08, 0.35, 0.08), mat(T, C.gold), [0.3, 1.1, 0]));
  } else if (kind === 'bottler') {                                                                       // funnel + glass tank
    g.add(mesh(T, new T.CylinderGeometry(0.3, 0.1, 0.35, 10), mat(T, C.gold, { rough: 0.4 }), [0, 1.17, 0]));
    g.add(mesh(T, new T.CylinderGeometry(0.2, 0.2, 0.45, 12), mat(T, 0xc9b8ff, { emissive: 0x9c7cff, ei: 1.2, flat: false }), [0.25, 1.22, -0.15], 1));
    g.add(mesh(T, new T.SphereGeometry(0.2, 12, 6, 0, Math.PI * 2, 0, Math.PI / 2), mat(T, C.gold), [0.25, 1.45, -0.15]));
    for (let i = 0; i < 3; i++) g.add(mesh(T, new T.CylinderGeometry(0.05, 0.06, 0.16, 8), mat(T, 0xffd0f0, { emissive: 0xff9ad0, ei: 0.8 }), [-0.25 + i * 0.12, 1.07, 0.3], 1));
  } else {                                                                                               // ribboner: spools + ribbon arc
    for (let i = 0; i < 3; i++) {
      const sp = mesh(T, new T.CylinderGeometry(0.13, 0.13, 0.16, 12), mat(T, [0xffa8d2, 0x8fc9ff, 0xffd27a][i], { flat: false }), [-0.25 + i * 0.25, 1.1, 0]); sp.rotation.x = Math.PI / 2; g.add(sp);
    }
    const arc = mesh(T, new T.TorusGeometry(0.35, 0.03, 6, 20, Math.PI), mat(T, 0xffa8d2), [0, 1.15, 0.1]); g.add(arc);
  }
  // A short smoke stack with a glowing cap.
  g.add(mesh(T, new T.CylinderGeometry(0.08, 0.1, 0.5, 8), mat(T, 0x4b4466), [-0.32, 1.2, -0.28]));
  g.add(mesh(T, new T.CylinderGeometry(0.12, 0.09, 0.08, 8), mat(T, C.gold), [-0.32, 1.48, -0.28]));
  // Input/output chutes left and right.
  g.add(mesh(T, new T.BoxGeometry(0.2, 0.22, 0.46), mat(T, 0x6d6590), [-0.55, 0.42, 0]));
  g.add(mesh(T, new T.BoxGeometry(0.2, 0.22, 0.46), mat(T, 0x6d6590), [0.55, 0.42, 0]));
  return g;
}

function chimneyStack(T, opt) {
  const g = new T.Group(); const h = opt.h ?? 2.6;
  g.add(mesh(T, new T.BoxGeometry(0.7, 0.4, 0.7), mat(T, 0x6d5a7a), [0, 0.2, 0]));
  g.add(mesh(T, new T.CylinderGeometry(0.22, 0.3, h, 10), mat(T, 0x9a6a5a), [0, 0.4 + h / 2, 0]));
  for (let i = 1; i < 4; i++) g.add(mesh(T, new T.CylinderGeometry(0.31 - i * 0.02, 0.31 - i * 0.02, 0.08, 10), mat(T, 0x6d4a50), [0, 0.4 + h * i / 4, 0]));
  g.add(mesh(T, new T.CylinderGeometry(0.3, 0.24, 0.16, 10), mat(T, C.gold, { rough: 0.4 }), [0, 0.4 + h + 0.08, 0]));
  return g;
}

function questionSign(T, opt) {
  // A wooden signpost with a lantern-lit "?" plaque for misty, locked plots.
  const g = new T.Group();
  g.add(mesh(T, new T.CylinderGeometry(0.05, 0.06, 1.3, 6), mat(T, C.woodDark), [0, 0.65, 0]));
  const board = mesh(T, new T.BoxGeometry(0.75, 0.6, 0.07), mat(T, C.wood), [0, 1.2, 0.05]); g.add(board);
  const q = new T.Shape();
  // a chunky "?" glyph from boxes
  const glyph = new T.Group();
  const gm = mat(T, 0xffe2a0, { emissive: 0xffb050, ei: 1.5 });
  [[0, 0.16, 0.26, 0.07], [0.1, 0.09, 0.07, 0.16], [0.02, 0.0, 0.14, 0.07], [0, -0.07, 0.07, 0.1], [0, -0.2, 0.08, 0.08]].forEach(([x, y, w, h]) => glyph.add(mesh(T, new T.BoxGeometry(w, h, 0.03), gm, [x, y, 0], 1)));
  glyph.position.set(0, 1.22, 0.1); g.add(glyph);
  return g;
}

// Low-poly meadow: a subdivided disc with gentle noise and per-facet colour
// variation (flat shaded), so the ground reads as one continuous lawn.
function groundDisc(T, opt) {
  const R = opt.R ?? 10, seg = opt.seg ?? Math.round(R * 5);
  const geo = new T.PlaneGeometry(R * 2, R * 2, seg, seg).toNonIndexed();
  geo.rotateX(-Math.PI / 2);
  const pos = geo.attributes.position; const cols = [];
  const base = new T.Color(opt.color ?? 0x2e5a55), alt = new T.Color(opt.alt ?? 0x3b6a5c), dark = new T.Color(opt.dark ?? 0x24484a);
  const h = (x, z) => Math.sin(x * 1.7 + z * 0.6) * Math.cos(z * 1.3 - x * 0.4) * 0.5 + Math.sin(x * 4.1 + 1) * Math.sin(z * 3.7) * 0.25;
  for (let i = 0; i < pos.count; i++) {
    let x = pos.getX(i), z = pos.getZ(i); const r = Math.hypot(x, z);
    if (r > R) { x *= R / r; z *= R / r; pos.setX(i, x); pos.setZ(i, z); }   // round rim
    pos.setY(i, r >= R ? 0 : h(x, z) * 0.04);
  }
  let sd = opt.seed ?? 3; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < pos.count; i += 3) {
    const x = pos.getX(i), z = pos.getZ(i); const n = h(x * 0.7, z * 0.7) * 0.5 + 0.5;
    let c = base.clone().lerp(alt, n * 0.8).lerp(dark, rnd() * 0.35);
    const cx = (pos.getX(i) + pos.getX(i + 1) + pos.getX(i + 2)) / 3, cz = (pos.getZ(i) + pos.getZ(i + 1) + pos.getZ(i + 2)) / 3;
    for (const pt of (opt.patches || [])) { const d = Math.hypot(cx - pt.p[0], cz - pt.p[1]) / pt.r + (rnd() - 0.5) * 0.35; if (d < 1) c = c.lerp(new T.Color(pt.color), Math.min(1, (1 - d) * 2) * (pt.k ?? 0.8)); }
    for (const pa of (opt.paths || [])) { const [a, b, w, col] = pa; const dx = b[0] - a[0], dz = b[1] - a[1]; const L2 = dx * dx + dz * dz;
      const t = Math.max(0, Math.min(1, ((cx - a[0]) * dx + (cz - a[1]) * dz) / L2)); const d = Math.hypot(cx - a[0] - t * dx, cz - a[1] - t * dz) + (rnd() - 0.5) * 0.12;
      if (d < w) c = new T.Color(col).lerp(new T.Color(0x000000), rnd() * 0.12); }
    for (let k = 0; k < 3; k++) cols.push(c.r, c.g, c.b);
  }
  geo.setAttribute('color', new T.Float32BufferAttribute(cols, 3));
  // drop faces outside the radius
  const keep = []; const P = pos.array, Cc = cols;
  const np = [], nc = [];
  for (let i = 0; i < pos.count; i += 3) {
    const cx = (P[i * 3] + P[i * 3 + 3] + P[i * 3 + 6]) / 3, cz = (P[i * 3 + 2] + P[i * 3 + 5] + P[i * 3 + 8]) / 3;
    const ar = Math.abs((P[i * 3 + 3] - P[i * 3]) * (P[i * 3 + 8] - P[i * 3 + 2]) - (P[i * 3 + 6] - P[i * 3]) * (P[i * 3 + 5] - P[i * 3 + 2]));
    if (ar < 1e-6 || (opt.cutLines || []).some(([a, b, c]) => a * cx + b * cz > c)) continue;
    for (let k = 0; k < 9; k++) { np.push(P[i * 3 + k]); nc.push(Cc[i * 3 + k]); }
  }
  const g2 = new T.BufferGeometry(); g2.setAttribute('position', new T.Float32BufferAttribute(np, 3)); g2.setAttribute('color', new T.Float32BufferAttribute(nc, 3));
  g2.computeVertexNormals();
  const m = new T.MeshStandardMaterial({ vertexColors: true, roughness: 0.95, flatShading: true });
  const g = new T.Group(); const me = new T.Mesh(g2, m); me.receiveShadow = true; g.add(me);
  if (!opt.cutLines) {   // diorama skirt: earth and rock under the meadow rim
    const sk = new T.Mesh(new T.CylinderGeometry(R, R * 0.97, 0.7, 96, 1, true), new T.MeshStandardMaterial({ color: 0x3a2f4f, roughness: 1, flatShading: true }));
    sk.position.y = -0.35; g.add(sk);
    const lip = new T.Mesh(new T.CylinderGeometry(R, R, 0.08, 96, 1, true), new T.MeshStandardMaterial({ color: 0x24484a, roughness: 1 }));
    lip.position.y = -0.04; g.add(lip);
  }
  return g;
}

function waterPlane(T, opt) {
  const R = opt.R ?? 14;
  const m = new T.MeshStandardMaterial({ color: opt.color ?? 0x14275a, roughness: 0.3, metalness: 0.05, flatShading: true });
  const geo = new T.CircleGeometry(R, 64); geo.rotateX(-Math.PI / 2);
  const g = new T.Group(); const me = new T.Mesh(geo, m); me.receiveShadow = true; g.add(me); return g;
}

import { BUILD } from './buildings.js';
import { TIERS } from './tiers.js';
import { CREATURES } from './creatures.js';
import { ISLANDS } from './islands.js';
import { SEA } from './sea.js';
import { GOODS } from './goods.js';
import { VENUES } from './venues.js';
import { STREET } from './street.js';
import { STREET2 } from './street2.js';
import { GARDEN } from './garden.js';
import { DUNES } from './dunes.js';
import { MENU } from './menu.js';

// A cluster of flowers and grass tufts for the meadow.
function flowerPatch(T, opt) {
  const g = new T.Group(); let sd = opt.seed ?? 5; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
  const R = opt.R ?? 0.5, n = opt.n ?? 18;
  const cols = opt.colors ?? [0xffb8d8, 0xd8c4ff, 0xfff0a8, 0xbfe0ff];
  const stem = mat(T, 0x3f8a70), tuft = mat(T, 0x4f9a78, { flat: true });
  for (let i = 0; i < n; i++) {
    const a = rnd() * Math.PI * 2, d = Math.sqrt(rnd()) * R; const x = Math.cos(a) * d, z = Math.sin(a) * d;
    g.add(mesh(T, new T.CylinderGeometry(0.01, 0.01, 0.12, 4), stem, [x, 0.06, z]));
    const c = cols[Math.floor(rnd() * cols.length)];
    const f = mesh(T, new T.SphereGeometry(0.05, 7, 5), mat(T, c, { emissive: c, ei: 0.12, flat: false }), [x, 0.125, z]); f.scale.y = 0.6; g.add(f);
  }
  for (let i = 0; i < n * 0.6; i++) {
    const a = rnd() * Math.PI * 2, d = Math.sqrt(rnd()) * R * 1.2; const t = mesh(T, new T.ConeGeometry(0.04, 0.1, 4), tuft, [Math.cos(a) * d, 0.05, Math.sin(a) * d]); t.rotation.y = rnd(); g.add(t);
  }
  return g;
}

const BUILDERS = { flowerPatch, groundDisc, waterPlane, boat, lighthouse, dock, floatingRock, banner, orb, kite, waterPatch, conveyor, machine, chimneyStack, questionSign };

export function buildProc(name, opt, T) {
  if (BUILD[name]) return BUILD[name](opt);
  if (TIERS[name]) return TIERS[name](opt);
  if (CREATURES[name]) return CREATURES[name](opt);
  if (ISLANDS[name]) return ISLANDS[name](opt);
  if (GOODS[name]) return GOODS[name](opt);
  if (VENUES[name]) return VENUES[name](opt);
  if (STREET[name]) return STREET[name](opt);
  if (STREET2[name]) return STREET2[name](opt);
  if (SEA[name]) return SEA[name](opt);
  if (GARDEN[name]) return GARDEN[name](opt);
  if (DUNES[name]) return DUNES[name](opt);
  if (MENU[name]) return MENU[name](opt);
  const f = BUILDERS[name];
  if (!f) throw new Error('unknown procedural part ' + name);
  return f(T, opt);
}
