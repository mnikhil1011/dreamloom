// Draws the icons that GameIcon shows as pictures (GameIcon.pictures in
// lib/ui/widgets/common.dart) from their SVGs:
//
//   node tool/render_icons.js
//
// Needs Playwright with Chromium.
const { chromium } = require('playwright');
const fs = require('fs');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 192, height: 192 } });
  for (const name of ['cur_dreamlight']) {
    const svg = fs.readFileSync(`assets/svg/${name}.svg`, 'utf8')
      .replace('width="96" height="96"', 'width="192" height="192"');
    await page.setContent(`<body style="margin:0">${svg}</body>`);
    await page.locator('svg').screenshot({
      path: `assets/icons/${name}.png`, omitBackground: true });
  }
  await browser.close();
})();
