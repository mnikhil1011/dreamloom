// Renders launcher icons, the Play store icon and the feature graphic from
// the SVGs in assets/svg. Run: node tool/render_icons.js (needs Playwright).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const svg = (n) => fs.readFileSync(path.join(root, 'assets/svg', n), 'utf8');
const res = path.join(root, 'android/app/src/main/res');
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

const fontUrl = 'file://' + path.join(root, 'assets/fonts/Baloo2.ttf');
const fontCss = `<style>@font-face{font-family:Baloo;src:url('${fontUrl}')}</style>`;

async function shot(page, html, w, h, out) {
  await page.setViewportSize({ width: w, height: h });
  await page.goto('file://' + path.join(root, 'tool'));
  await page.setContent(`<html><head>${fontCss}</head><body style="margin:0;background:transparent">${html}</body></html>`);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  await page.screenshot({ path: out, omitBackground: true, clip: { x: 0, y: 0, width: w, height: h } });
}
const sized = (s, w, h) => s.replace('<svg', `<svg width="${w}" height="${h}" style="display:block"`);

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const [d, k] of Object.entries(densities)) {
    const legacy = Math.round(48 * k);
    const layer = Math.round(108 * k);
    const dir = path.join(res, `mipmap-${d}`);
    // Legacy icon: full art inside a rounded square.
    await shot(page, `<div style="width:${legacy}px;height:${legacy}px;border-radius:${legacy * 0.22}px;overflow:hidden">${sized(svg('launcher_full.svg'), legacy, legacy)}</div>`, legacy, legacy, path.join(dir, 'ic_launcher.png'));
    await shot(page, `<div style="width:${legacy}px;height:${legacy}px;border-radius:50%;overflow:hidden">${sized(svg('launcher_full.svg'), legacy, legacy)}</div>`, legacy, legacy, path.join(dir, 'ic_launcher_round.png'));
    await shot(page, sized(svg('launcher_foreground.svg'), layer, layer), layer, layer, path.join(dir, 'ic_launcher_foreground.png'));
    await shot(page, sized(svg('launcher_background.svg'), layer, layer), layer, layer, path.join(dir, 'ic_launcher_background.png'));
  }
  // Play Console store icon (512x512, full square; Play rounds it).
  await shot(page, sized(svg('launcher_full.svg'), 512, 512), 512, 512, path.join(root, 'store/icon_512.png'));
  // Feature graphic 1024x500.
  const full = svg('launcher_full.svg');
  await shot(page, `
    <div style="width:1024px;height:500px;position:relative;overflow:hidden;
      background:linear-gradient(180deg,#14123A 0%,#2B2560 100%);font-family:Baloo,sans-serif">
      ${Array.from({ length: 70 }, (_, i) => {
        const x = (i * 137.5) % 1024, y = (i * 61.3) % 330, r = 1 + (i % 3);
        return `<div style="position:absolute;left:${x}px;top:${y}px;width:${r}px;height:${r}px;border-radius:50%;background:#FFE7A3;opacity:${0.4 + (i % 5) / 10}"></div>`;
      }).join('')}
      <div style="position:absolute;left:80px;top:90px;width:320px;height:320px;border-radius:70px;overflow:hidden;box-shadow:0 20px 60px rgba(0,0,0,.45)">${sized(full, 320, 320)}</div>
      <div style="position:absolute;left:450px;top:150px;color:#F4F1FF">
        <div style="font-size:96px;font-weight:800;letter-spacing:1px">Dreamloom</div>
        <div style="font-size:38px;color:#F6C75A;margin-top:6px">Spin dreams for a sleeping town</div>
      </div>
    </div>`, 1024, 500, path.join(root, 'store/feature_graphic.png'));
  await browser.close();
  console.log('icons written');
})();
