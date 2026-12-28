// The home-screen widget's jar: node tool/widget/render.js <folder>
// Needs Playwright with Chromium. Writes PNGs to the folder given; then run
// tool/widget/pictures.py.
const fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
(async () => {
  const out = process.argv[2];
  const svg = fs.readFileSync(path.join(__dirname, 'jar.svg'), 'utf8');
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 288, height: 288 } });
  for (const [name, hide] of [['widget_jar', 'fill'], ['widget_jar_light', 'glass']]) {
    await p.setContent(`<style>body{margin:0}svg{display:block}#${hide}{display:none}</style>${svg}`);
    await p.screenshot({ path: path.join(out, name + '.png'), omitBackground: true });
  }
  await b.close();
})();
