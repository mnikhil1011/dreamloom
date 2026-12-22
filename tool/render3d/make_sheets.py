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


def pic(f):
    return f if os.path.exists(f) else f.replace('.png', '.jpg')


def side(old, new, out, lo, ln):
    new = pic(new)
    a = Image.open(old).convert('RGB'); b = Image.open(new).convert('RGB'); H = 1500
    a = a.resize((int(a.width * H / a.height), H)); b = b.resize((int(b.width * H / b.height), H))
    im = Image.new('RGB', (a.width + b.width + 30, H + 90), (12, 10, 36)); im.paste(a, (0, 90)); im.paste(b, (a.width + 30, 90))
    d = ImageDraw.Draw(im); d.text((20, 20), lo, font=fontb, fill=(255, 255, 255)); d.text((a.width + 50, 20), ln, font=fontb, fill=(255, 210, 122))
    im.save(out)


side(os.path.join(ROOT, 'store/screenshots/1_town.png'), D + '/mock_home.png', D + '/compare_village.png', 'Now: code-drawn vector (v2)', 'Prototype: pre-rendered 3D')
side(os.path.join(ROOT, 'docs/screens/c7_harbour_home.png'), D + '/mock_harbour.png', D + '/compare_harbour.png', 'Now: Harbour', 'Prototype: Harbour')
a = Image.open(os.path.join(ROOT, 'store/screenshots/1_town.png')).convert('RGB').crop((0, 300, 1080, 1050))
b = Image.open(pic(D + '/mock_home.png')).convert('RGB').crop((0, 300, 1080, 1050))
im = Image.new('RGB', (2190, 840), (12, 10, 36)); im.paste(a, (0, 90)); im.paste(b, (1110, 90)); d = ImageDraw.Draw(im)
d.text((20, 20), 'Now (town area, 1:1 pixels)', font=fontb, fill=(255, 255, 255)); d.text((1130, 20), 'Prototype (town area, 1:1 pixels)', font=fontb, fill=(255, 210, 122))
im.save(D + '/compare_town_crop.png')
print('sheets written to', D)


# ---------------------------------------------------------------- phase 2 (1.3)
def sheet2(rows, out, cell, title, scale=0.5, glow=True, label=True, scales={}):
    """rows: list of lists of sprite names (None = empty cell). Glow layer is
    added on top (as the game would) so the sheet reads like in-game."""
    cols = max(len(r) for r in rows)
    im = Image.new('RGB', (cols * cell[0] + 20, len(rows) * cell[1] + 90), BG); d = ImageDraw.Draw(im)
    d.text((24, 14), title, font=fontb, fill=(255, 255, 255))
    for ri, r in enumerate(rows):
        for ci, n in enumerate(r):
            if not n or n not in man: continue
            m = man[n]; sp = Image.open(os.path.join(S, m['file'])).convert('RGBA')
            if glow and m.get('glow'):
                g = Image.open(os.path.join(S, m['file'].replace('.png', '_glow.png'))).convert('RGBA')
                sp = Image.alpha_composite(Image.new('RGBA', sp.size, BG + (255,)), sp)
                sp = add_glow(sp, g)
                mask = Image.open(os.path.join(S, m['file'])).getchannel('A').filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(6))
                sp.putalpha(ImageChops.lighter(mask, g.getchannel('A').filter(ImageFilter.GaussianBlur(10))))
            sc = scales.get(n, scale)
            sp = sp.resize((max(1, int(sp.width * sc)), max(1, int(sp.height * sc))), Image.LANCZOS)
            cx = 10 + ci * cell[0]; cy = 90 + ri * cell[1]
            lh = 34 if label else 4
            im.paste(sp, (cx + (cell[0] - sp.width) // 2, cy + cell[1] - lh - sp.height), sp)
            if label: d.text((cx + 8, cy + cell[1] - 34), n, font=ImageFont.truetype(os.path.join(ROOT, 'assets/fonts/Baloo2.ttf'), 22), fill=(200, 195, 240))
    im.save(out); print('wrote', os.path.relpath(out, ROOT))


if 'moon_well' in man:
    sheet2([['moon_well_basic', 'moon_well', 'dream_post'], ['loom_workshop_1', 'loom_workshop_2', 'loom_workshop_3', 'loom_workshop_4'],
            ['moon_gate_0', 'moon_gate_1', 'moon_gate_2', 'moon_gate_3']], D + '/sheet_showpieces.png', (560, 760),
           'Showpieces: Moon Well, loom workshop tiers 1-4, Dream Post, Moon Gate power 0-3 (50%, glow on)', 0.5)
    PALS = ['blue', 'pink', 'mint', 'lavender']; ROLES = ['wellkeeper', 'postmaster', 'foreman', 'usher', 'stallkeeper', 'astronomer', 'warden']
    sheet2([[f'villager_{p}_walk_{i}' for i in range(6)] + [f'villager_{p}_idle'] for p in PALS] +
           [[f'{r}_l{l}_idle' for l in (1, 5, 10, 25)] + [f'{r}_l25_walk_{i}' for i in (0, 2, 4)] for r in ROLES],
           D + '/sheet_townsfolk.png', (230, 230), 'Townsfolk: 4 pyjama palettes (6-frame walk + idle); 7 keepers at Lv 1/5/10/25 + Lv25 walk (100%)', 1.0, label=False)
    sheet2([[f'portrait_{r}_l1' for r in ROLES[:4]] + [f'portrait_villager_{p}' for p in PALS[:2]], [f'portrait_{r}_l25' for r in ROLES[:4]] + [f'portrait_villager_{p}' for p in PALS[2:]],
            [f'portrait_{r}_l{l}' for r in ROLES[4:] for l in (1, 25)]], D + '/sheet_portraits.png', (300, 380), 'Helper-card portraits (front view; Lv 1 and Lv 25) (60%)', 0.6)
    sheet2([[f'luma_idle_{i}' for i in range(8)], ['luma_talk', 'luma_point', 'luma_happy', None, 'luma_perch'], ['luma_portrait', None, 'luma_portrait_happy']],
           D + '/sheet_luma.png', (300, 560), 'Luma the lantern-moth: 8-frame hover, talk / point / happy, portraits (50%), perch', 1.0, scales={'luma_portrait': 0.5, 'luma_portrait_happy': 0.5})
    # story frames strip under the Luma sheet
    st = [Image.open(f'{S}/story/{n}.png').convert('RGB') for n in ['story_1_dim_town', 'story_2_luma_wakes', 'story_3_looms_glow', 'story_4_dawn'] if os.path.exists(f'{S}/story/{n}.png')]
    if st:
        L = Image.open(D + '/sheet_luma.png'); w = 540; h = int(st[0].height * w / st[0].width)
        out = Image.new('RGB', (max(L.width, w * 4 + 50), L.height + h + 80), BG); out.paste(L, (0, 0)); dd = ImageDraw.Draw(out)
        dd.text((24, L.height + 10), 'Intro story frames: dim town / Luma wakes / looms glow / dawn', font=fontb, fill=(255, 255, 255))
        for k, s in enumerate(st): out.paste(s.resize((w, h), Image.LANCZOS), (10 + k * (w + 10), L.height + 70))
        out.save(D + '/sheet_luma.png')
    COMP = ['puddlemoth', 'snorebat', 'glimmerling', 'boohum', 'sheetling', 'lanternshade', 'halodrift', 'starwing', 'dawnfeather']
    sheet2([[f'{c}_idle_{i}' for i in range(6)] + [None] for c in COMP], D + '/sheet_companions.png', (250, 300),
           'Companions: dream pets / friendly ghosts / moonlight guardians: 6-frame float + portrait (frames 100%, portrait 40%)', 1.0, label=False)
    # portraits are big: rebuild the last column at 40%
    C = Image.open(D + '/sheet_companions.png'); dd = ImageDraw.Draw(C)
    for ri, c in enumerate(COMP):
        m = man.get(f'{c}_portrait');
        if not m: continue
        x0 = 10 + 6 * 250; y0 = 90 + ri * 300; dd.rectangle([x0, y0, x0 + 249, y0 + 299], fill=BG)
        sp = Image.open(os.path.join(S, m['file'])).convert('RGBA'); sp = sp.resize((int(sp.width * 0.4), int(sp.height * 0.4)), Image.LANCZOS)
        C.paste(sp, (x0 + (250 - sp.width) // 2, y0 + 300 - 10 - sp.height), sp)
    C.save(D + '/sheet_companions.png')
    sheet2([['loomworks_hall_1', 'loomworks_hall_2', 'loomworks_hall_3'], ['machine_polisher_1', 'machine_polisher_2', 'machine_polisher_3', 'machine_bottler_3', 'machine_ribboner_3'],
            ['conveyor_x_1', 'conveyor_x_2', 'conveyor_x_3', 'lamp_post_friendly', 'lamp_post_double', 'lamp_post_banner_pink', 'bunting'],
            ['parade_float_moon', 'parade_float_sheep', 'parade_float_star', 'market_stall_1', 'market_stall_2', 'market_stall_3'],
            ['market_awning', 'request_board', 'observatory_closed', 'observatory_open', 'telescope', 'luma_perch'],
            ['watchtower_1', 'watchtower_2', 'watchtower_3', 'nightmare_lab_1', 'nightmare_lab_2', 'nightmare_lab_3'],
            ['companion_nook', 'ward_wall', 'mistling_wisp_0', 'mistling_puff_0', 'mistling_kitten_0']],
           D + '/sheet_districts.png', (420, 520), 'Districts: Loomworks, Sleepwalk Boulevard, Market Square, Stargazing Hill, Nightmare Edge (50%)', 0.5, scales={'loomworks_hall_1': 0.4, 'loomworks_hall_2': 0.4, 'loomworks_hall_3': 0.4})
    sheet2([['moment_falling_star', 'moment_lost_sleepwalker_0', 'moment_jam_sparkle_0', 'moment_merchant_cart', 'moment_nightmare_0', 'moment_nightmare_2']],
           D + '/sheet_moments.png', (320, 340), 'Map moments: falling star, lost sleepwalker, jammed machine, merchant cart, nightmare (60%)', 0.6)
    sheet2([['ground_meadow', 'ground_loomworks', 'ground_boulevard'], ['ground_market', 'ground_hill', 'ground_edge']], D + '/sheet_grounds.png', (560, 360),
           'District ground backdrops (50%) + mist overlay tile', 0.5, glow=False)
    G2 = Image.open(D + '/sheet_grounds.png'); mt = Image.open(f'{S}/fx/mist_tile.png').convert('RGBA')
    tile = Image.new('RGBA', (512, 512), (40, 60, 70, 255)); tile.alpha_composite(mt)
    out = Image.new('RGB', (G2.width + 300, G2.height), BG); out.paste(G2, (0, 0)); out.paste(tile.resize((280, 280)).convert('RGB'), (G2.width + 10, 100)); out.save(D + '/sheet_grounds.png')


# docs/art3d is committed as JPEG: convert every PNG written above.
for f in sorted(os.listdir(D)):
    if f.endswith('.png'):
        Image.open(os.path.join(D, f)).convert('RGB').save(os.path.join(D, f[:-4] + '.jpg'), quality=86, optimize=True)
        os.remove(os.path.join(D, f)); print('jpg', f[:-4] + '.jpg')
