#!/usr/bin/env python3
"""Contact sheet of the 1.4 building looks: docs/art3d/sheet_tiers.jpg.
One row per building, tiers 1-5 left to right, all at the same scale and
standing on one ground line (each sprite placed by its anchor), composed the
way the game draws them: colour, the turning layer at the same anchor, the
roof tinted with a loom colour (looms only) and the glow added on top.
Run after `node tool/render3d/render.js sprites '^(moon_well|loom_workshop|dream_post)_t|^prop_'`."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import json, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
S = os.path.join(ROOT, 'assets/3d/sprites')
man = json.load(open(S + '/manifest.json'))
font = ImageFont.truetype(os.path.join(ROOT, 'assets/fonts/Baloo2.ttf'), 22)
fontb = ImageFont.truetype(os.path.join(ROOT, 'assets/fonts/Baloo2.ttf'), 34)
BG = (29, 26, 58)
SCALE = 0.42
LEVELS = [1, 10, 25, 50, 100]
ROWS = [('moon_well', 'Moon Well', '_crank', None), ('loom_workshop', 'Loom workshop (tinted: Flying dreams)', '_wheel', (0x8f, 0xc9, 0xff)),
        ('dream_post', 'Dream Post', None, None)]


def load(name, suffix=''):
    m = man[name]
    return Image.open(os.path.join(S, m['file'][:-4] + suffix + '.png')).convert('RGBA'), m


def compose(name, layer, tint):
    col, m = load(name)
    ax, ay = m['anchor']
    # a canvas big enough for the base and the turning layer, origin at anchor
    parts = [(col, m)]
    if layer:
        parts.append(load(name + layer))
    x0 = min(-p[1]['anchor'][0] for p in parts); y0 = min(-p[1]['anchor'][1] for p in parts)
    x1 = max(p[0].width - p[1]['anchor'][0] for p in parts); y1 = max(p[0].height - p[1]['anchor'][1] for p in parts)
    out = Image.new('RGBA', (x1 - x0, y1 - y0), (0, 0, 0, 0))
    glow = Image.new('RGBA', out.size, (0, 0, 0, 0))
    for img, mm in parts:
        pos = (-mm['anchor'][0] - x0, -mm['anchor'][1] - y0)
        if tint and mm['roof']:
            roof = Image.open(os.path.join(S, mm['file'][:-4] + '_roof.png')).convert('RGBA')
            t = ImageChops.multiply(img, Image.new('RGBA', img.size, tint + (255,)))
            t.putalpha(ImageChops.multiply(roof.getchannel('A'), img.getchannel('A')))
            img = img.copy(); img.alpha_composite(t)
        out.alpha_composite(img, pos)
        if mm['glow']:
            gl = Image.open(os.path.join(S, mm['file'][:-4] + '_glow.png')).convert('RGBA')
            glow.alpha_composite(gl, pos)
    return out, glow, (-x0, -y0)


def add_glow(base, glow):
    blk = lambda g: Image.alpha_composite(Image.new('RGBA', g.size, (0, 0, 0, 255)), g).convert('RGB')
    t = ImageChops.add(base.convert('RGB'), blk(glow.filter(ImageFilter.GaussianBlur(8))))
    return ImageChops.add(t, blk(glow).point(lambda v: int(v * 0.5)))


cells = []
for key, title, layer, tint in ROWS:
    row = [compose(f'{key}_t{t}', layer, tint) for t in range(1, 6)]
    cells.append((title, key, row))
colw = int(max(c[0].width for _, _, r in cells for c in r) * SCALE) + 20
rowh = [int(max(c[2][1] for c in r) * SCALE) + int(max(c[0].height - c[2][1] for c in r) * SCALE) + 70 for _, _, r in cells]
W, H = colw * 5, sum(rowh) + 70
sheet = Image.new('RGB', (W, H), BG); d = ImageDraw.Draw(sheet)
d.text((20, 12), '1.4 building looks: tiers 1-5 at Lv 1 / 10 / 25 / 50 / 100 (same scale, one ground line)', font=fontb, fill=(255, 255, 255))
y = 70
for (title, key, row), rh in zip(cells, rowh):
    above = int(max(c[2][1] for c in row) * SCALE)
    d.text((20, y + 4), title, font=fontb, fill=(220, 214, 255))
    ground = y + 46 + above
    d.line([(10, ground), (W - 10, ground)], fill=(60, 55, 100), width=2)
    layer = Image.new('RGBA', (W, H), BG + (255,))
    for i, (img, glow, (ax, ay)) in enumerate(row):
        sw, sh = max(1, int(img.width * SCALE)), max(1, int(img.height * SCALE))
        im = img.resize((sw, sh), Image.LANCZOS); gl = glow.resize((sw, sh), Image.LANCZOS)
        cx = i * colw + colw // 2
        px, py = cx - int(ax * SCALE), ground - int(ay * SCALE)
        tile = Image.new('RGBA', (sw, sh), BG + (255,)); tile.alpha_composite(im)
        tile = add_glow(tile, gl)
        mask = im.getchannel('A').point(lambda v: 255 if v > 0 else 0).filter(ImageFilter.MaxFilter(9))
        sheet.paste(tile, (px, py), ImageChops.lighter(mask, gl.getchannel('A')))
        n = f'{key}_t{i + 1}'
        d.text((i * colw + 14, ground + 6), f't{i + 1}  Lv {LEVELS[i]}   {man[n]["w"]}x{man[n]["h"]}', font=font, fill=(200, 195, 240))
    y += rh
props = [k for k in ['prop_flag', 'prop_lamp', 'prop_flowerbox', 'prop_weathervane', 'prop_bunting', 'prop_bench', 'prop_scaffold'] if k in man]
if props:
    ims = [load(p)[0] for p in props]
    ph = int(max(i.height for i in ims) * SCALE) + 60
    full = Image.new('RGB', (W, H + ph), BG); full.paste(sheet, (0, 0)); dd = ImageDraw.Draw(full)
    dd.text((20, H), 'Between-tier props and the tier-up scaffold', font=fontb, fill=(220, 214, 255))
    x = 20
    for p, im in zip(props, ims):
        sm = im.resize((int(im.width * SCALE), int(im.height * SCALE)), Image.LANCZOS)
        full.paste(sm, (x, H + ph - 30 - sm.height), sm); dd.text((x, H + ph - 28), p, font=font, fill=(200, 195, 240)); x += max(sm.width, 190) + 40
    sheet = full
out = os.path.join(ROOT, 'docs/art3d/sheet_tiers.jpg')
sheet.thumbnail((2000, 3000))
sheet.save(out, quality=82, optimize=True)
print('wrote', out, sheet.size, os.path.getsize(out) // 1024, 'KB')
