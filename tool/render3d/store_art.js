#!/usr/bin/env node
// The store page's art: three icon versions, the feature graphic and the
// mark on the loading screen. Luma comes from her model here; the moon and
// the islands are the big pictures of tool/blender/parts.py (store/parts/).
//
//   node tool/render3d/store_art.js [out folder]   (default: store)  [--app]
//
// Writes icon_whale.png, icon_town.png (512 x 512, no
// see-through), icon_512.png (the one in use: Luma) and feature_graphic.png
// (1024 x 500). With --app also the app's own icon in android/ and
// store/parts/mark.png.
const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const { SPRITES } = require('./sprites.js');

const ROOT = path.resolve(__dirname, '..', '..');
const APP = process.argv.includes('--app');
const OUT = path.resolve(process.argv.slice(2).find(a => !a.startsWith('--')) || path.join(ROOT, 'store'));
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.png': 'image/png',
  '.gltf': 'model/gltf+json', '.webp': 'image/webp', '.ttf': 'font/ttf' };

// Bigger than in the game, so they stay sharp.
const BIG = { luma_portrait: 1.6, luma_portrait_happy: 1.6 };
const PARTS = ['brand_moon', 'map_town', 'map_sleepsea', 'map_stargarden', 'map_dunes'];

const stars = (n, w, h, seed) => {
  let s = seed; const r = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  return Array.from({ length: n }, () => { const d = 1 + r() * 2.4;
    return `<i style="left:${r() * w}px;top:${r() * h}px;width:${d}px;height:${d}px;opacity:${0.35 + r() * 0.65}"></i>`; }).join('');
};
const BASE = `<style>
@font-face{font-family:Baloo2;src:url(/assets/fonts/Baloo2.ttf);font-weight:400 800}
*{margin:0;box-sizing:border-box}body{overflow:hidden;font-family:Baloo2}
#a{position:relative;overflow:hidden}#a>*,.l,.l>*{position:absolute}
i{position:absolute;border-radius:50%;background:#fff6dc}
.moon{border-radius:50%;background:radial-gradient(circle at 38% 36%,#fffbe9,#ffe3a0 58%,#f6bf63);box-shadow:0 0 60px 18px #ffdf9a88,0 0 160px 60px #ffc77a44}
.lit{filter:drop-shadow(0 0 14px #ffdc8c99) drop-shadow(0 14px 22px #0b083080)}
</style>`;
// A picture with its lamps on top, as the game draws it.
const pic = (img, n, css, cls = '') => `<div class="${cls}" style="${css}"><img src="${img[n].color}" style="width:100%;display:block">${
  img[n].glow ? `<img src="${img[n].glow}" style="position:absolute;inset:0;width:100%;mix-blend-mode:screen">` : ''}</div>`;

// Luma in the lap of a crescent lantern, on a box of 512.
const mark = (img, luma = 'luma_portrait') => `
    ${pic(img, 'brand_moon', 'left:22px;top:18px;width:436px', 'lit')}
    ${pic(img, luma, 'left:112px;top:78px;width:384px', 'lit')}`;
// The town's own grass: Luma's violet and the moon both stand out on it.
const night = 'radial-gradient(circle at 46% 44%,#3fb3ae 0,#1f7488 45%,#152b5e 100%)';
const dusk = 'linear-gradient(#2b2170,#6a4fc4 52%,#ff9fb4 100%)';

const icons = {
  luma: img => `<div id="a" style="width:512px;height:512px;background:${night}">${stars(26, 512, 512, 7)}${mark(img)}</div>`,
  whale: img => `<div id="a" style="width:512px;height:512px;background:${dusk}">${stars(30, 512, 260, 11)}
    ${pic(img, 'brand_moon', 'left:250px;top:22px;width:210px', 'lit')}${pic(img, 'map_sleepsea', 'left:-14px;top:150px;width:540px', 'lit')}</div>`,
  town: img => `<div id="a" style="width:512px;height:512px;background:${dusk}">${stars(30, 512, 260, 5)}
    ${pic(img, 'brand_moon', 'left:150px;top:-6px;width:250px', 'lit')}${pic(img, 'map_town', 'left:10px;top:110px;width:492px', 'lit')}</div>`,
};

const feature = img => {
  // The islands are only shapes in the mist: something to find.
  const far = (n, css) => `<img src="${img[n].color}" style="${css};filter:brightness(0) saturate(100%) invert(24%) sepia(38%) saturate(2200%) hue-rotate(226deg) brightness(92%);opacity:.88">`;
  const mist = css => `<div style="${css};border-radius:50%;background:radial-gradient(closest-side,#c9a4e8aa,#c9a4e800)"></div>`;
  return `<div id="a" style="width:1024px;height:500px;background:linear-gradient(#17113f,#3b2c8a 38%,#8a5cc0 66%,#e79ac9 84%,#5a49b8 85%,#241b62)">${stars(90, 1024, 260, 3)}
    ${pic(img, 'brand_moon', 'left:660px;top:112px;width:150px', 'lit')}
    ${far('map_dunes', 'left:752px;top:214px;width:210px')}${far('map_stargarden', 'left:52px;top:112px;width:190px')}${far('map_sleepsea', 'left:92px;top:300px;width:160px')}
    ${mist('left:20px;top:200px;width:300px;height:110px')}${mist('left:40px;top:372px;width:270px;height:84px')}${mist('left:690px;top:340px;width:360px;height:120px')}
    <div style="left:0;right:0;top:425px;height:75px;background:linear-gradient(#5a49b8,#241b62)"></div>
    ${mist('left:300px;top:390px;width:424px;height:90px')}
    ${pic(img, 'map_town', 'left:322px;top:118px;width:380px', 'lit')}
    <div style="left:0;right:0;top:20px;text-align:center;font-size:104px;line-height:1;font-weight:800;color:#fff6dc;letter-spacing:1px;
      -webkit-text-stroke:14px #2a1f6e;paint-order:stroke fill;text-shadow:0 10px 0 #17113f">Dreamloom</div></div>`;
};

// Android's icon: a back layer (sky and moon) and a front one (Luma), each
// 108 dp with the middle 72 dp in view, and the old shapes for Android 7.
// The one-colour version (ic_launcher_mono) stays the moon over a window.
async function appIcon(page, base, img) {
  const res = path.join(ROOT, 'android', 'app', 'src', 'main', 'res');
  const back = `<div style="left:0;top:0;width:768px;height:768px;background:radial-gradient(circle at 48% 46%,#3fb3ae 0,#1f7488 32%,#152b5e 72%)">
    <div class="l" style="inset:0">${stars(40, 768, 768, 7)}</div></div>`;
  // The mark keeps inside the 66 dp every launcher shows (469 of 768).
  const front = `<div class="l" style="left:172px;top:168px;width:512px;height:512px;transform:scale(.82);transform-origin:0 0">${mark(img)}</div>`;
  const whole = (radius) => `<div style="left:16px;top:16px;width:480px;height:480px;overflow:hidden;border-radius:${radius}">
    <div class="l" style="left:-16px;top:-16px">${icons.luma(img).replace('id="a"', 'class="l"')}</div></div>`;
  for (const [d, k] of [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]]) {
    for (const [name, html, size, dp] of [['background', back, 768, 108], ['foreground', front, 768, 108], ['', whole('22%'), 512, 48], ['round', whole('50%'), 512, 48]]) {
      const px = dp * k;
      await page.setContent(`<base href="${base}/">${BASE}<style>#a{width:${px}px;height:${px}px}#a>div{left:0;top:0;width:${size}px;height:${size}px;transform-origin:0 0;transform:scale(${px / size})}</style>
        <div id="a"><div><div class="k">${html}</div></div></div><style>.k{position:relative}.k>*{position:absolute}</style>`, { waitUntil: 'load' });
      await page.locator('#a').screenshot({ path: path.join(res, `mipmap-${d}`, `ic_launcher${name && '_' + name}.png`), omitBackground: true });
    }
  }
  console.log('wrote the app icon');
}

(async () => {
  const srv = http.createServer((q, r) => {
    const f = path.join(ROOT, path.normalize(decodeURIComponent(q.url.split('?')[0])));
    if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
    r.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' });
    fs.createReadStream(f).pipe(r);
  });
  await new Promise(ok => srv.listen(0, '127.0.0.1', ok));
  const base = `http://127.0.0.1:${srv.address().port}`;
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  try {
    const page = await browser.newPage({ viewport: { width: 1024, height: 512 } });
    page.on('pageerror', e => console.log('[pageerror]', e.message));
    await page.goto(base + '/tool/render3d/scene.html');
    await page.waitForFunction('window.DL_READY === true');
    const img = {};
    for (const [name, k] of Object.entries(BIG)) {
      const spec = SPRITES.find(s => s.name === name);
      if (!spec) throw new Error('no model called ' + name);
      img[name] = await page.evaluate(s => window.DL.render(s),
        { ...spec, ppu: spec.ppu * k, canvas: (spec.canvas || [900, 900]).map(v => Math.round(v * k)) });
      if (img[name].empty) throw new Error(name + ' came out empty');
      console.log(name, img[name].w, img[name].h);
    }
    for (const n of PARTS) img[n] = { color: `/store/parts/${n}.png`, glow: `/store/parts/${n}_glow.png` };
    const shoot = async (html, file) => {
      await page.setContent(`<base href="${base}/">${BASE}${html}`, { waitUntil: 'load' });
      await page.evaluate(() => document.fonts.ready);
      await page.locator('#a').screenshot({ path: path.join(OUT, file) });
      console.log('wrote', path.join(OUT, file));
    };
    for (const n of ['whale', 'town']) await shoot(icons[n](img), `icon_${n}.png`);
    await shoot(icons.luma(img), 'icon_512.png');
    await shoot(feature(img), 'feature_graphic.png');
    if (APP) {
      await appIcon(page, base, img);
      await page.setContent(`<base href="${base}/">${BASE}<div id="a" style="width:512px;height:512px">${mark(img, 'luma_portrait_happy')}</div>`, { waitUntil: 'load' });
      await page.locator('#a').screenshot({ path: path.join(ROOT, 'store/parts/mark.png'), omitBackground: true });
    }
  } finally { await browser.close(); srv.close(); }
})();
