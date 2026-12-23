#!/usr/bin/env node
// Dreamloom 3D sprite renderer.
//
//   node tool/render3d/render.js sprites [filter]   render sprite specs (sprites.js) to assets/3d/sprites/
//   node tool/render3d/render.js webp [filter]      pack sprite PNGs to WebP in assets/3d/webp/
//   node tool/render3d/render.js mock [name]        composite docs/art3d/mock_*.png (village|harbour|loomworks|map)
//   node tool/render3d/render.js contact <regex>    contact sheet of raw source models (survey aid)
//   node tool/render3d/render.js all                sprites + webp + every mock-up
//
// It serves the repository over a throwaway local HTTP server, opens
// scene.html in headless Chromium (Playwright) and calls window.DL.render().
const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'assets', '3d', 'sprites');
const WEBP = path.join(ROOT, 'assets', '3d', 'webp');
const DOCS = path.join(ROOT, 'docs', 'art3d');
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json',
  '.png': 'image/png', '.gltf': 'model/gltf+json', '.glb': 'model/gltf-binary', '.bin': 'application/octet-stream', '.webp': 'image/webp',
  '.ttf': 'font/ttf', '.otf': 'font/otf' };

function serve() {
  return new Promise(res => {
    const srv = http.createServer((req, rsp) => {
      const u = decodeURIComponent(req.url.split('?')[0]);
      const f = path.join(ROOT, path.normalize(u));
      if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { rsp.writeHead(404); rsp.end(); return; }
      rsp.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' });
      fs.createReadStream(f).pipe(rsp);
    });
    srv.listen(0, '127.0.0.1', () => res(srv));
  });
}

function savePng(file, dataUrl) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, Buffer.from(dataUrl.split(',')[1], 'base64'));
}

async function withPage(fn, viewport = { width: 1080, height: 2400 }) {
  const srv = await serve();
  const base = `http://127.0.0.1:${srv.address().port}`;
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport });
  page.on('console', m => { if (m.type() === 'error' || process.env.DL_VERBOSE) console.log('[page]', m.text()); });
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  try { return await fn(page, base); } finally { await browser.close(); srv.close(); }
}

async function renderSprites(filter) {
  const { SPRITES } = require('./sprites.js');
  const set13 = /^@1[36]$/.test(filter || '') ? new Set(require(`./specs${filter.slice(1)}.js`).SPRITES.map(s => s.name)) : null;
  const list = SPRITES.filter(s => set13 ? set13.has(s.name) : (!filter || new RegExp(filter).test(s.name)));
  const manPath = path.join(OUT, 'manifest.json');
  const manifest = fs.existsSync(manPath) ? JSON.parse(fs.readFileSync(manPath, 'utf8')) : {};
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    for (const spec of list) {
      const t0 = Date.now();
      const r = await page.evaluate(s => window.DL.render(s), spec);
      if (r.empty) { console.log('EMPTY', spec.name); continue; }
      const dir = path.join(OUT, spec.dir || '');
      savePng(path.join(dir, spec.name + '.png'), r.color);
      if (r.glow) savePng(path.join(dir, spec.name + '_glow.png'), r.glow);
      if (r.roof) savePng(path.join(dir, spec.name + '_roof.png'), r.roof);
      if (r.debug) savePng(path.join(dir, spec.name + '_cells.png'), r.debug);
      manifest[spec.name] = { file: path.posix.join(spec.dir || '', spec.name + '.png'), w: r.w, h: r.h, anchor: r.anchor, ppu: r.ppu,
        glow: !!r.glow, roof: !!r.roof, group: spec.group || null };
      // A rotating layer (wheel, crank) records its hub: rotate about it.
      if (spec.pivotName && r.points && r.points.length) manifest[spec.name].pivot = r.points[r.points.length - 1];
      console.log(`${spec.name.padEnd(28)} ${r.w}x${r.h} anchor ${r.anchor}  ${Date.now() - t0} ms`);
    }
  }, { width: 512, height: 512 });
  fs.writeFileSync(manPath, JSON.stringify(manifest, null, 1));
}

// Encode PNGs as WebP with Chromium's encoder (keeps alpha), no extra deps.
async function packWebp(only) {
  const files = [];
  (function walk(d) { for (const f of fs.readdirSync(d)) { const p = path.join(d, f); if (fs.statSync(p).isDirectory()) walk(p); else if (f.endsWith('.png') && !f.endsWith('_cells.png')) files.push(p); } })(OUT);
  if (only) files.splice(0, files.length, ...files.filter(f => new RegExp(only).test(path.relative(OUT, f))));
  let total = 0, totalPng = 0;
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    for (const f of files) {
      const rel = path.relative(ROOT, f).split(path.sep).join('/');
      // Glow and roof masks are soft; they compress well at lower quality.
      const q = /_(glow|roof)\.png$/.test(f) ? 0.8 : 0.9;
      const data = await page.evaluate(async ([url, q]) => {
        const img = new Image(); img.src = url; await img.decode();
        const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
        c.getContext('2d').drawImage(img, 0, 0); return c.toDataURL('image/webp', q);
      }, ['/' + rel, q]);
      const out = path.join(WEBP, path.relative(OUT, f)).replace(/\.png$/, '.webp');
      savePng(out, data);
      total += fs.statSync(out).size; totalPng += fs.statSync(f).size;
    }
  }, { width: 256, height: 256 });
  console.log(`WebP: ${files.length} files, ${(total / 1048576).toFixed(2)} MB (PNG ${(totalPng / 1048576).toFixed(2)} MB)`);
}

const UI = {
  village: { money: '8.42B', rate: '10.8M/s', stars: '145', wish: "Tonight's wish: Sweet dreams Lv 100", sheetTitle: 'Looms',
    cards: [{ name: 'Flying dreams', lv: 'Lv 182', rate: '188K/s', cost: '1.11M', p: 0.7, color: '#8fc9ff', icon: 'loom_flying', can: true },
      { name: 'Sweet dreams', lv: 'Lv 96', rate: '276K/s', cost: '50.3M', p: 0.35, color: '#ffa8d2', icon: 'loom_sweet', can: false },
      { name: 'Ocean dreams', lv: 'Lv 40', rate: '61K/s', cost: '2.4M', p: 0.55, color: '#7fe3d4', icon: 'loom_ocean', can: true }] },
  harbour: { money: '4.20B', rate: '231M/s', stars: '230', wish: "Tonight's wish: light the lighthouse", sheetTitle: 'Harbour looms',
    cards: [{ name: 'Gull-flight dreams', lv: 'Lv 64', rate: '630K/s', cost: '519K', p: 0.3, color: '#8fc9ff', icon: 'loom_harbour_gull', can: true },
      { name: 'Warm-chowder', lv: 'Lv 41', rate: '9.37M/s', cost: '23.1B', p: 0.2, color: '#ffc59e', icon: 'loom_harbour_chowder', can: false }] },
  loomworks: { money: '12.9M', rate: '41.2K/s', stars: '18', wish: "Tonight's wish: clear the jam on line 2", sheetTitle: 'Loomworks lines',
    cards: [{ name: 'Polisher', lv: 'x2.0 value', rate: 'Line 1 · 12 jars/min', cost: '88K', p: 0.6, color: '#d3b5ff', icon: 'dream_jar', can: true },
      { name: 'Bottler', lv: 'x3 batch', rate: 'Line 2 · jammed!', cost: '310K', p: 0.15, color: '#8fc9ff', icon: 'dream_jar', can: false }] },
};

async function mock(town) {
  delete require.cache[require.resolve('./layouts.js')];
  const L = require('./layouts.js')[town]();
  const { STYLE, fixedRoof } = require('./sprites.js');
  const manifest = JSON.parse(fs.readFileSync(path.join(OUT, 'manifest.json'), 'utf8'));
  const decorPal = fixedRoof('village', 0x6c5cb8);
  const jitter = (pal, j) => { const o = JSON.parse(JSON.stringify(pal)); const r = o.medieval.remap; const c = r[16];
    const f = 0.88 + j * 0.24; r[16] = (Math.min(255, Math.round(((c >> 16) & 255) * f)) << 16) | (Math.min(255, Math.round(((c >> 8) & 255) * f)) << 8) | Math.min(255, Math.round((c & 255) * f)); return o; };
  const parts = L.ground.map(p => (p.proc ? p : { m: p.m, p: p.p, s: p.s, palette: jitter(L.pg[p.pal], p.j ?? 0.5) }))
    .concat(L.decor.map(p => ({ ...p, palette: decorPal })));
  const pts = L.items.map(i => i.p).concat((L.mist || []).map(m => m.p), (L.labels || []).map(l => l.p));
  const [W, Ht] = L.view;
  const spec = { name: 'backdrop_' + town, ppu: L.ppu, canvas: [W, Ht], ss: L.ss ?? 2, noCrop: true, target: L.centre, parts, palette: STYLE.village,
    lights: L.lights, glow: false, autoLights: false, ao: false, shadowExtent: L.R + 3, points: pts, hemi: 0.9, moon: 1.8 };
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    const t0 = Date.now();
    const r = await page.evaluate(s => window.DL.render(s), spec);
    console.log(`backdrop ${town}: ${Date.now() - t0} ms`);
    const n = L.items.length, nm = (L.mist || []).length;
    const data = { canvas: town === 'map' ? [W, Ht] : [1080, 2400], view: L.view, top: 0, ppu: L.ppu, backdrop: r.color, manifest,
      items: L.items, points: r.points.slice(0, n), mist: (L.mist || []).map((m, k) => ({ ...m, pt: r.points[n + k] })),
      labels: (L.labels || []).map((l, k) => ({ ...l, pt: r.points[n + nm + k] })), map: town === 'map',
      horizon: Math.max(120, Math.min(...r.points.slice(0, n).map(p => p[1])) - 260), ui: UI[town] || UI.village, trails: L.trails };
    await page.goto(`${base}/tool/render3d/mock.html`);
    await page.setViewportSize({ width: data.canvas[0], height: data.canvas[1] });
    await page.evaluate(d => window.compose(d), data);
    const f = path.join(DOCS, `mock_${town === 'village' ? 'home' : town}.png`);
    fs.mkdirSync(DOCS, { recursive: true });
    await page.screenshot({ path: f });
    console.log('wrote', path.relative(ROOT, f));
  }, { width: 1080, height: 2400 });
}

// Contact sheet: every source model matching a regex, one tile each.
async function contact(re) {
  const dir = path.join(ROOT, 'assets', '3d', 'src');
  const models = [];
  for (const pack of fs.readdirSync(dir)) {
    if (!fs.statSync(path.join(dir, pack)).isDirectory()) continue;
    for (const f of fs.readdirSync(path.join(dir, pack))) if (/\.(gltf|glb)$/.test(f) && new RegExp(re).test(f)) models.push(pack + '/' + f);
  }
  const tiles = [];
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    for (const m of models) {
      const r = await page.evaluate(s => window.DL.render(s), { name: m, parts: [{ m }], ppu: 110, canvas: [512, 640], target: [0, 0.8, 0], ao: false, glow: true, debugCells: true });
      tiles.push({ m, ...r });
    }
    const html = `<body style="margin:0;background:#2a2550;font:12px sans-serif;color:#fff;display:flex;flex-wrap:wrap">` +
      tiles.map(t => `<div style="width:240px;text-align:center;padding:4px"><img src="${t.color}" style="max-width:110px;max-height:150px"><img src="${t.debug}" style="max-width:60px;max-height:80px"><img src="${t.glow}" style="max-width:60px;max-height:80px;background:#000"><br>${t.m.split('/')[1]}</div>`).join('') + '</body>';
    await page.setContent(html);
    await page.waitForTimeout(300);
    fs.mkdirSync(path.join(ROOT, 'tool', 'render3d', 'out'), { recursive: true });
    const f = path.join(ROOT, 'tool', 'render3d', 'out', 'contact.png');
    await page.screenshot({ path: f, fullPage: true });
    console.log('wrote', f);
  }, { width: 1440, height: 900 });
}

// Preview: render specs from a module to out/look.png on a dark sheet.
async function look(file, filter) {
  delete require.cache[require.resolve(path.resolve(file))];
  const mod = require(path.resolve(file));
  const specs = (mod.SPRITES || mod).filter(s => !filter || new RegExp(filter).test(s.name));
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    const tiles = [];
    for (const s of specs) tiles.push({ n: s.name, ...(await page.evaluate(x => window.DL.render(x), s)) });
    const html = `<body style="margin:0;background:#1d1a3a;font:14px sans-serif;color:#fff;display:flex;flex-wrap:wrap;align-items:flex-end">` +
      tiles.map(t => `<div style="padding:6px;text-align:center"><div style="display:flex;gap:4px;align-items:flex-end"><img src="${t.color}">${t.glow ? `<img src="${t.glow}" style="background:#000;width:${Math.round(t.w / 3)}px">` : ''}${t.roof ? `<img src="${t.roof}" style="background:#000;width:${Math.round(t.w / 3)}px">` : ''}${t.debug ? `<img src="${t.debug}" style="width:${Math.round(t.w / 3)}px">` : ''}</div>${t.n} ${t.w}x${t.h}</div>`).join('') + '</body>';
    await page.setContent(html); await page.waitForTimeout(300);
    const f = path.join(__dirname, 'out', 'look.png'); fs.mkdirSync(path.dirname(f), { recursive: true });
    await page.screenshot({ path: f, fullPage: true }); console.log('wrote', f);
  }, { width: 1600, height: 900 });
}

// Luma intro story frames: 3D scene + sky + additive glow, full-screen.
async function story() {
  delete require.cache[require.resolve('./story.js')];
  const { FRAMES } = require('./story.js');
  const SKY = { night_dim: ['#0b0a1f', '#1a1640', '#2a2350'], night: ['#120f33', '#2a2063', '#4a3a86'], dawn: ['#3a3a7a', '#c97aa8', '#ffc89a'] };
  const manPath = path.join(OUT, 'manifest.json');
  const manifest = JSON.parse(fs.readFileSync(manPath, 'utf8'));
  await withPage(async (page, base) => {
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    for (const f of FRAMES) {
      const t0 = Date.now();
      const r = await page.evaluate(s => window.DL.render(s), { name: f.name, ...f.spec });
      const png = await page.evaluate(async ([r, sky, mood]) => {
        const W = r.w, H = r.h; const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d');
        const gr = g.createLinearGradient(0, 0, 0, H); gr.addColorStop(0, sky[0]); gr.addColorStop(0.55, sky[1]); gr.addColorStop(1, sky[2]); g.fillStyle = gr; g.fillRect(0, 0, W, H);
        let sd = 9; const rnd = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
        if (mood !== 'dawn') { for (let i = 0; i < 160; i++) { g.globalAlpha = 0.3 + rnd() * 0.7; g.fillStyle = '#fff'; g.beginPath(); g.arc(rnd() * W, rnd() * H * 0.45, rnd() * 1.8 + 0.4, 0, 7); g.fill(); } g.globalAlpha = 1;
          const mg = g.createRadialGradient(W * 0.78, H * 0.1, 10, W * 0.78, H * 0.1, 160); mg.addColorStop(0, mood === 'night_dim' ? 'rgba(220,225,255,0.5)' : 'rgba(230,235,255,0.8)'); mg.addColorStop(1, 'rgba(200,200,255,0)'); g.fillStyle = mg; g.fillRect(0, 0, W, H);
          const mc = document.createElement('canvas'); mc.width = mc.height = 120; const m2 = mc.getContext('2d'); m2.fillStyle = '#f4f2ff'; m2.beginPath(); m2.arc(60, 60, 46, 0, 7); m2.fill(); m2.globalCompositeOperation = 'destination-out'; m2.beginPath(); m2.arc(82, 50, 42, 0, 7); m2.fill(); g.drawImage(mc, W * 0.78 - 60, H * 0.1 - 60); }
        else { const sg = g.createRadialGradient(W * 0.5, H * 0.42, 20, W * 0.5, H * 0.42, W * 0.8); sg.addColorStop(0, 'rgba(255,220,170,0.75)'); sg.addColorStop(1, 'rgba(255,180,160,0)'); g.fillStyle = sg; g.fillRect(0, 0, W, H); }
        const load = (u) => new Promise(res => { const i = new Image(); i.onload = () => res(i); i.src = u; });
        const col = await load(r.color); g.drawImage(col, 0, 0);
        if (r.glow) { const gl = await load(r.glow); g.globalCompositeOperation = 'lighter';
          for (const [b, a] of [[28, 0.6], [10, 0.6], [0, 0.35]]) { g.filter = b ? `blur(${b}px)` : 'none'; g.globalAlpha = a; g.drawImage(gl, 0, 0); }
          g.filter = 'none'; g.globalAlpha = 1; g.globalCompositeOperation = 'source-over'; }
        const v = g.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, H * 0.8); v.addColorStop(0, 'rgba(10,8,30,0)'); v.addColorStop(1, mood === 'dawn' ? 'rgba(60,30,60,0.35)' : 'rgba(5,4,20,0.6)'); g.fillStyle = v; g.fillRect(0, 0, W, H);
        return c.toDataURL('image/png');
      }, [r, SKY[f.mood], f.mood]);
      savePng(path.join(OUT, 'story', f.name + '.png'), png);
      manifest[f.name] = { file: 'story/' + f.name + '.png', w: r.w, h: r.h, anchor: [0, 0], ppu: f.spec.ppu, glow: false, roof: false, group: 'story', caption: f.caption };
      console.log(f.name, Date.now() - t0, 'ms');
    }
  }, { width: 1080, height: 1350 });
  fs.writeFileSync(manPath, JSON.stringify(manifest, null, 1));
}

(async () => {
  const [cmd = 'all', arg] = process.argv.slice(2);
  if (cmd === 'sprites') await renderSprites(arg);
  else if (cmd === 'webp') await packWebp(arg);
  else if (cmd === 'mock') { for (const t of (arg ? [arg] : ['village', 'harbour', 'loomworks', 'map'])) await mock(t); }
  else if (cmd === 'story') await story();
  else if (cmd === 'look') await look(arg, process.argv[4]);
  else if (cmd === 'contact') await contact(arg || '.');
  else if (cmd === 'all') { await renderSprites(); await packWebp(); for (const t of ['village', 'harbour', 'loomworks', 'map']) await mock(t); }
  else { console.log(fs.readFileSync(__filename, 'utf8').split('\n').slice(1, 9).join('\n')); process.exit(1); }
})().catch(e => { console.error(e); process.exit(1); });
