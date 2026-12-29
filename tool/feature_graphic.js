#!/usr/bin/env node
// Google Play's feature graphic (1024 x 500, no see-through): the town and
// its three islands under the name, from the pictures in the game itself.
//
//   node tool/feature_graphic.js   writes store/feature_graphic.png
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const ROOT = path.resolve(__dirname, '..');
const data = (f, type) => `data:${type};base64,${fs.readFileSync(path.join(ROOT, f)).toString('base64')}`;
const isle = n => data(`assets/3d/webp/islands/${n}.webp`, 'image/webp');

// A picture with its lamps on top, as the game draws it.
const pic = (n, x, y, w) => `<div class="p" style="left:${x}px;top:${y}px;width:${w}px">
  <img src="${isle(n)}"><img class="g" src="${isle(n + '_glow')}"></div>`;
const mist = (x, y, w, h) => `<div class="m" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px"></div>`;
let seed = 3;
const r = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const stars = Array.from({ length: 90 }, () => {
  const d = 1 + r() * 2.4;
  return `<i style="left:${r() * 1024}px;top:${r() * 250}px;width:${d}px;height:${d}px;opacity:${0.35 + r() * 0.65}"></i>`;
}).join('');

// The middle holds the name and the town: Google may cut the edges.
const html = `<style>
@font-face{font-family:Baloo2;src:url(${data('assets/fonts/Baloo2.ttf', 'font/ttf')});font-weight:400 800}
*{margin:0;box-sizing:border-box}
#a{position:relative;overflow:hidden;width:1024px;height:500px;
  background:linear-gradient(#17113f,#3b2c8a 36%,#8a5cc0 62%,#e79ac9 78%,#5a49b8 79%,#241b62)}
#a>*,.p img.g{position:absolute}
.p{filter:drop-shadow(0 0 12px #ffdc8c88) drop-shadow(0 12px 18px #0b083080)}
.p img{width:100%;display:block}.p .g{inset:0;mix-blend-mode:screen}
.m{border-radius:50%;background:radial-gradient(closest-side,#d9b8f0b0,#c9a4e800)}
i{border-radius:50%;background:#fff6dc}
h1{left:0;right:0;top:14px;text-align:center;font:800 112px/1 Baloo2;color:#fff6dc;letter-spacing:1px;
  -webkit-text-stroke:14px #2a1f6e;paint-order:stroke fill;text-shadow:0 10px 0 #17113f}
</style><div id="a">${stars}
${mist(20, 200, 330, 120)}${mist(700, 190, 330, 120)}
${pic('map_stargarden', 64, 112, 230)}${pic('map_dunes', 726, 124, 236)}
${mist(270, 400, 500, 90)}${mist(20, 420, 330, 70)}
${pic('map_sleepsea', 74, 306, 238)}
${pic('map_town', 318, 128, 388)}
<h1>Dreamloom</h1></div>`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 500 } });
  await page.setContent(html, { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(ROOT, 'store', 'feature_graphic.png') });
  await browser.close();
})();
