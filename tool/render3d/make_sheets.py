#!/usr/bin/env python3
"""Builds the docs/art3d review images from rendered sprites and mock-ups:
sprite sheets, the layer demo and the current-vs-prototype comparisons.
Run after `node tool/render3d/render.js all`:  python3 tool/render3d/make_sheets.py"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import json, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
S = os.path.join(ROOT, 'assets/3d/sprites'); D = os.path.join(ROOT, 'docs/art3d')
font = ImageFont.truetype(os.path.join(ROOT, 'assets/fonts/Baloo2.ttf'), 30)
fontb = ImageFont.truetype(os.path.join(ROOT, 'assets/fonts/Baloo2.ttf'), 44)
man = json.load(open(S + '/manifest.json'))
BG = (29, 26, 58)


def sheet(names, out, cols, cell, title, scale=0.5):
    rows = (len(names) + cols - 1) // cols
    im = Image.new('RGB', (cols * cell[0], rows * cell[1] + 80), BG); d = ImageDraw.Draw(im)
    d.text((24, 14), title, font=fontb, fill=(255, 255, 255))
    for k, n in enumerate(names):
        m = man[n]; sp = Image.open(os.path.join(S, m['file'])).convert('RGBA')
        sp = sp.resize((max(1, int(sp.width * scale)), max(1, int(sp.height * scale))), Image.LANCZOS)
        cx = (k % cols) * cell[0]; cy = 80 + (k // cols) * cell[1]
        im.paste(sp, (cx + (cell[0] - sp.width) // 2, cy + cell[1] - 44 - sp.height), sp)
        d.text((cx + 10, cy + cell[1] - 40), f"{n}  {m['w']}x{m['h']}", font=font, fill=(200, 195, 240))
    im.save(out)


def tint(sp, roof, col):
    # Same as the game should do: sprite pixels under the roof mask, multiplied by the loom colour.
    t = ImageChops.multiply(sp, Image.new('RGBA', sp.size, col + (255,)))
    t.putalpha(ImageChops.multiply(roof.getchannel('A'), sp.getchannel('A')))
    o = sp.copy(); o.alpha_composite(t); return o


def onbg(img, bg=BG):
    b = Image.new('RGBA', img.size, bg + (255,)); b.alpha_composite(img); return b


def add_glow(base, glow):
    blk = lambda g: Image.alpha_composite(Image.new('RGBA', g.size, (0, 0, 0, 255)), g).convert('RGB')
    t = ImageChops.add(base.convert('RGB'), blk(glow.filter(ImageFilter.GaussianBlur(10))))
    return ImageChops.add(t, blk(glow).point(lambda v: int(v * 0.6))).convert('RGBA')


tiers = [f'{t}_workshop_t{i}' for t in ['village', 'harbour', 'isles'] for i in range(1, 5)]
sheet(tiers, D + '/sheet_workshops.png', 4, (560, 560), 'Workshops: 4 tiers x 3 towns (50%; roofs neutral, tinted per loom at runtime)')
props = ['village_cottage_a', 'village_cottage_b', 'harbour_cottage_a', 'isles_cottage_b', 'tree_pine', 'tree_pine_small', 'tree_blossom', 'tree_grove',
         'well', 'lamp_post', 'lamp_standing', 'fence_wood', 'fence_wood_gate', 'path_stones_a', 'path_stones_b', 'crates', 'rock', 'mist_sign',
         'harbour_lighthouse', 'harbour_dock', 'harbour_boat', 'harbour_boat_small', 'isles_rock_base', 'isles_cloud', 'isles_kite',
         'loomworks_hall', 'machine_polisher', 'machine_bottler', 'machine_ribboner', 'conveyor_x', 'conveyor_z', 'conveyor_x_empty']
sheet(props, D + '/sheet_props.png', 6, (520, 560), 'Cottages, nature, lamps, Harbour, Isles and Loomworks (50%)')
sheet([f'helper_walk_{i}' for i in range(8)] + ['helper_idle_0', 'helper_idle_1'], D + '/sheet_helpers.png', 5, (300, 300),
      'Helper: 8-frame walk + 2 idle (rigged KayKit Mage, 100%)', 1.0)

n = 'village_workshop_t3'
base = Image.open(f'{S}/village/{n}.png').convert('RGBA'); glow = Image.open(f'{S}/village/{n}_glow.png').convert('RGBA'); roof = Image.open(f'{S}/village/{n}_roof.png').convert('RGBA')
panels = [('colour', onbg(base)), ('glow layer', onbg(glow, (0, 0, 0))), ('roof mask', onbg(roof, (0, 0, 0)))]
for name, col in [('Flying', (0x8f, 0xc9, 0xff)), ('Sweet', (0xff, 0xa8, 0xd2)), ('Adventure', (0xa8, 0xe6, 0xa1))]:
    panels.append((f'tinted: {name} + glow', add_glow(onbg(tint(base, roof, col)), glow)))
w, h = base.size; sc = 0.6; pw, ph = int(w * sc), int(h * sc)
im = Image.new('RGB', (pw * 3 + 40, (ph + 50) * 2 + 80), BG); d = ImageDraw.Draw(im)
d.text((20, 14), 'Colour + glow + roof mask; tint at runtime', font=fontb, fill=(255, 255, 255))
for k, (lab, p) in enumerate(panels):
    x = 10 + (k % 3) * (pw + 10); y = 80 + (k // 3) * (ph + 50)
    im.paste(p.resize((pw, ph), Image.LANCZOS).convert('RGB'), (x, y)); d.text((x + 6, y + ph + 4), lab, font=font, fill=(200, 195, 240))
im.save(D + '/layers_demo.png')


def side(old, new, out, lo, ln):
    a = Image.open(old).convert('RGB'); b = Image.open(new).convert('RGB'); H = 1500
    a = a.resize((int(a.width * H / a.height), H)); b = b.resize((int(b.width * H / b.height), H))
    im = Image.new('RGB', (a.width + b.width + 30, H + 90), (12, 10, 36)); im.paste(a, (0, 90)); im.paste(b, (a.width + 30, 90))
    d = ImageDraw.Draw(im); d.text((20, 20), lo, font=fontb, fill=(255, 255, 255)); d.text((a.width + 50, 20), ln, font=fontb, fill=(255, 210, 122))
    im.save(out)


side(os.path.join(ROOT, 'store/screenshots/1_town.png'), D + '/mock_home.png', D + '/compare_village.png', 'Now: code-drawn vector (v2)', 'Prototype: pre-rendered 3D')
side(os.path.join(ROOT, 'docs/screens/c7_harbour_home.png'), D + '/mock_harbour.png', D + '/compare_harbour.png', 'Now: Harbour', 'Prototype: Harbour')
a = Image.open(os.path.join(ROOT, 'store/screenshots/1_town.png')).convert('RGB').crop((0, 300, 1080, 1050))
b = Image.open(D + '/mock_home.png').convert('RGB').crop((0, 300, 1080, 1050))
im = Image.new('RGB', (2190, 840), (12, 10, 36)); im.paste(a, (0, 90)); im.paste(b, (1110, 90)); d = ImageDraw.Draw(im)
d.text((20, 20), 'Now (town area, 1:1 pixels)', font=fontb, fill=(255, 255, 255)); d.text((1130, 20), 'Prototype (town area, 1:1 pixels)', font=fontb, fill=(255, 210, 122))
im.save(D + '/compare_town_crop.png')
print('sheets written to', D)
