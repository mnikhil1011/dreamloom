#!/usr/bin/env python3
"""Draws every pixel-art sprite of the town and packs them into one atlas.

All art here is original, drawn by this script from simple shapes and
hand-typed pixel grids, so it carries no third-party licence. Run it after
changing any sprite:

    python3 tool/gen_sprites.py

It writes assets/sprites/town.png (the atlas) and
lib/ui/town/sprites.g.dart (where each sprite sits in the atlas and its
anchor: the point that stands on the ground). Output is deterministic.
"""
from __future__ import annotations

import colorsys
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ------------------------------------------------------------------ colours
OUTLINE = (26, 20, 51, 255)
CLEAR = (0, 0, 0, 0)

GRASS = [(39, 56, 104), (46, 66, 118), (55, 78, 133), (33, 48, 92)]
PATH = [(98, 88, 150), (112, 102, 168), (84, 75, 132), (124, 116, 182)]
PLAZA = [(108, 96, 160), (122, 110, 178), (92, 82, 142)]
WALL_LIT = (214, 204, 236)
WALL_MID = (166, 152, 206)
WALL_DARK = (118, 104, 166)
WOOD = (122, 80, 66)
WOOD_DARK = (88, 56, 50)
WOOD_LIGHT = (156, 108, 84)
GLOW = (255, 231, 163)
GLOW_HOT = (246, 199, 90)
WIN_OFF = (52, 46, 98)
GOLD = (246, 199, 90)
GOLD_DARK = (196, 140, 58)
WHITE = (244, 241, 255)
SKIN = (255, 214, 186)
SKIN_DARK = (226, 172, 148)
WATER = [(92, 200, 240), (140, 226, 255), (64, 160, 214)]
LEAF = [(52, 118, 128), (70, 148, 150), (40, 92, 108), (96, 178, 168)]
PINE = [(38, 92, 104), (52, 116, 122), (30, 72, 88)]
FLOWERS = [(255, 158, 207), (255, 231, 163), (160, 210, 255), (200, 160, 255)]

# Loom colours, as in lib/config/balance.dart, in the same order.
LOOMS = [
    ("flying", (143, 201, 255)),
    ("sweet", (255, 168, 210)),
    ("ocean", (110, 224, 200)),
    ("friends", (255, 196, 140)),
    ("adventure", (255, 140, 120)),
    ("space", (170, 150, 255)),
    ("music", (130, 220, 140)),
    ("time", (246, 214, 120)),
]


def shade(c, f):
    """Lighter (f > 1) or darker (f < 1) version of a colour, kept vivid."""
    h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in c[:3]))
    l = max(0.0, min(1.0, l * f))
    if f < 1:
        s *= 0.55 + 0.45 * f  # shadows lose a little colour, like at night
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return (round(r * 255), round(g * 255), round(b * 255))


def rgba(c, a=255):
    return (c[0], c[1], c[2], a) if len(c) == 3 else c


class Sprite:
    def __init__(self, w, h, ax, ay):
        self.img = Image.new("RGBA", (w, h), CLEAR)
        self.ax, self.ay = ax, ay  # anchor: ground point
        self.d = ImageDraw.Draw(self.img)

    @property
    def w(self):
        return self.img.width

    @property
    def h(self):
        return self.img.height

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((int(x), int(y)), rgba(c))

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((int(x), int(y)))
        return CLEAR

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c)

    def poly(self, pts, c):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=rgba(c))

    def stamp(self, x, y, rows, pal):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in pal:
                    self.px(x + i, y + j, pal[ch])

    def outline(self, color=OUTLINE):
        """Adds a 1px dark outline around every opaque shape."""
        src = self.img.copy()
        for y in range(self.h):
            for x in range(self.w):
                if src.getpixel((x, y))[3] != 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < self.w and 0 <= yy < self.h:
                        if src.getpixel((xx, yy))[3] == 255:
                            self.img.putpixel((x, y), color)
                            break

    def flipped(self):
        s = Sprite(self.w, self.h, self.w - 1 - self.ax, self.ay)
        s.img = self.img.transpose(Image.FLIP_LEFT_RIGHT)
        s.d = ImageDraw.Draw(s.img)
        return s


SPRITES: dict[str, Sprite] = {}


def add(name, s):
    SPRITES[name] = s


# ------------------------------------------------------------------ tiles
TW, TH = 32, 16  # iso tile size in art pixels


def diamond(s, cx, cy, hw, c):
    hh = hw // 2
    s.poly([(cx - hw, cy), (cx, cy - hh), (cx + hw - 1, cy), (cx, cy + hh - 1)], c)


def tile(name, base, speck_colors, seed, specks=10, edge=None):
    s = Sprite(TW, TH, TW // 2, TH // 2)
    diamond(s, 16, 8, 16, base[0])
    r = random.Random(seed)
    # Soft light on the upper half, as if lit by the moon.
    for y in range(TH):
        for x in range(TW):
            p = s.get(x, y)
            if p[3] and y < 6 and r.random() < 0.35:
                s.px(x, y, base[1])
    for _ in range(specks):
        x, y = r.randrange(4, 28), r.randrange(3, 13)
        if s.get(x, y)[3] and s.get(x + 1, y)[3]:
            s.px(x, y, r.choice(speck_colors))
    if edge:
        # Lower-right and lower-left edges a touch darker for depth.
        for x in range(TW):
            for y in range(TH - 1, -1, -1):
                if s.get(x, y)[3]:
                    s.px(x, y, edge)
                    break
    add(name, s)


def cobble(name, base, seed):
    s = Sprite(TW, TH, TW // 2, TH // 2)
    diamond(s, 16, 8, 16, base[0])
    r = random.Random(seed)
    # Stones: little 3x2 blocks with a lit top pixel and a dark joint.
    for y in range(1, TH - 1, 3):
        off = (y // 3) % 2 * 2
        for x in range(off, TW, 4):
            if s.get(x, y)[3] and s.get(x + 2, y + 1)[3]:
                c = base[1] if r.random() < 0.5 else base[0]
                s.rect(x, y, 3, 2, c)
                s.px(x + 3, y + 1, base[2])
    add(name, s)


def make_tiles():
    tile("grass0", GRASS, FLOWERS, 1, specks=3, edge=GRASS[3])
    tile("grass1", GRASS, [GRASS[2], GRASS[3]], 2, specks=12, edge=GRASS[3])
    tile("grass2", GRASS, FLOWERS + [GRASS[2]], 3, specks=6, edge=GRASS[3])
    cobble("path0", PATH, 4)
    cobble("path1", PATH, 5)
    cobble("plaza", PLAZA, 6)
    # A bare plot waiting for a workshop: dug earth with a dashed border.
    s = Sprite(TW, TH, 16, 8)
    diamond(s, 16, 8, 16, GRASS[0])
    diamond(s, 16, 8, 12, (74, 60, 96))
    r = random.Random(7)
    for _ in range(14):
        x, y = r.randrange(8, 24), r.randrange(4, 12)
        if s.get(x, y) == rgba((74, 60, 96)):
            s.px(x, y, (90, 74, 112))
    for i, (x, y) in enumerate(_diamond_edge(16, 8, 12)):
        if i % 4 < 2:
            s.px(x, y, (180, 170, 220))
    add("plot", s)


def _diamond_edge(cx, cy, hw):
    hh = hw // 2
    pts = []
    for i in range(hw):
        pts += [
            (cx - hw + i, cy - i // 2),
            (cx + i, cy - hh + i // 2),
            (cx + hw - 1 - i, cy + i // 2),
            (cx - i, cy + hh - 1 - i // 2),
        ]
    return pts


# --------------------------------------------------------------- buildings
def face_px(side, cx, by, hw, u, v):
    """Pixel on a wall face. u runs along the wall, v up it."""
    hh = hw // 2
    if side == "L":  # from the left corner down to the front corner
        return cx - hw + u, by - v + u // 2
    return cx + u, by + hh - v - u // 2  # from front corner up to right


def box(s, cx, by, hw, H, lit, mid, top):
    """An iso block whose footprint's centre is (cx, by)."""
    hh = hw // 2
    # Left face
    for u in range(hw):
        for v in range(H):
            x, y = face_px("L", cx, by, hw, u, v)
            s.px(x, y, lit)
    for u in range(hw):
        for v in range(H):
            x, y = face_px("R", cx, by, hw, u, v)
            s.px(x, y, mid)
    diamond(s, cx, by - H, hw, top)
    # Front corner highlight and base shadow line.
    for v in range(H):
        s.px(cx - 1, by + hh - 1 - v, shade(lit, 1.06))
    for u in range(hw):
        x, y = face_px("L", cx, by, hw, u, 0)
        s.px(x, y, shade(lit, 0.8))
        x, y = face_px("R", cx, by, hw, u, 0)
        s.px(x, y, shade(mid, 0.8))


def window(s, side, cx, by, hw, u, v, lit=True, w=2, h=3):
    c = GLOW if lit else WIN_OFF
    for i in range(w):
        for j in range(h):
            x, y = face_px(side, cx, by, hw, u + i, v + j)
            s.px(x, y, c)
    if lit:
        x, y = face_px(side, cx, by, hw, u, v + h - 1)
        s.px(x, y, WHITE)


def door(s, cx, by, hw, u, w=3, h=5, color=WOOD):
    for i in range(w):
        for j in range(h):
            x, y = face_px("L", cx, by, hw, u + i, j)
            s.px(x, y, color if j < h - 1 or i in (0, w - 1) else shade(color, 0.8))
    x, y = face_px("L", cx, by, hw, u + w - 1, 2)
    s.px(x, y, GOLD)


def pyramid_roof(s, cx, ty, hw, rise, lit, mid, overhang=2):
    """Roof over a block whose top diamond is centred at (cx, ty)."""
    hw2 = hw + overhang
    hh2 = hw2 // 2
    apex = (cx, ty - rise)
    left, front, right = (cx - hw2, ty), (cx, ty + hh2), (cx + hw2 - 1, ty)
    s.poly([left, front, apex], lit)
    s.poly([front, right, apex], mid)
    # Shingle rows: a darker line every 3px along the slopes.
    for y in range(ty - rise + 3, ty + hh2, 3):
        for x in range(cx - hw2, cx + hw2):
            p = s.get(x, y)
            if p[3] and p[:3] in (lit, mid) and (x + y) % 4 != 0:
                s.px(x, y, shade(p[:3], 0.86))
    # Ridge from front corner to apex.
    for t in range(rise + hh2):
        y = ty + hh2 - t
        if y >= apex[1]:
            s.px(cx, y, shade(lit, 1.12))


def chimney(s, x, y, h=5):
    s.rect(x, y, 3, h, (150, 120, 140))
    s.rect(x, y, 1, h, (176, 146, 164))
    s.rect(x - 1, y - 1, 5, 1, (120, 96, 120))


# Rooftop props, one per loom, drawn on a palette of letters.
PROPS = {
    "flying": (
        [
            ".W.....W.",
            "WWW...WWW",
            ".WWW.WWW.",
            "..WWYWW..",
            "....Y....",
            "....Y....",
        ],
        {"W": WHITE, "Y": GOLD},
    ),
    "sweet": (
        [
            "...R...",
            "..ppp..",
            ".ppPpp.",
            "ppPpppp",
            ".TtTtT.",
            ".TtTtT.",
            "..TTT..",
        ],
        {"R": (240, 80, 110), "p": (255, 180, 214), "P": WHITE,
         "T": (214, 150, 100), "t": (186, 120, 80)},
    ),
    "ocean": (
        [
            "....b...",
            "..bbbb.b",
            ".bbkbbbb",
            "bbbbbb.b",
            "..bbbb..",
            "...YY...",
            "...YY...",
        ],
        {"b": (110, 224, 200), "k": OUTLINE, "Y": GOLD_DARK},
    ),
    "friends": (
        [
            ".rr.rr.",
            "rrRrrrr",
            "rRrrrrr",
            ".rrrrr.",
            "..rrr..",
            "...r...",
            "...w...",
            "...w...",
        ],
        {"r": (255, 120, 140), "R": WHITE, "w": WHITE},
    ),
    "adventure": (
        [
            "Yrrrr..",
            "Yrrrrrr",
            "Yrrrr..",
            "Y......",
            "Y......",
            "Y......",
            "Y......",
        ],
        {"Y": GOLD, "r": (255, 110, 100)},
    ),
    "space": (
        [
            "...w...",
            "..www..",
            "..wbw..",
            "..www..",
            ".rwwwr.",
            ".r.o.r.",
            "...O...",
        ],
        {"w": WHITE, "b": (110, 180, 255), "r": (255, 110, 120),
         "o": GOLD_DARK, "O": GOLD},
    ),
    "music": (
        [
            "...gggg",
            "...gGGg",
            "...g..g",
            "...g..g",
            ".ggg.gg",
            "gggg.gg",
            ".gg....",
        ],
        {"g": (130, 220, 140), "G": WHITE},
    ),
    "time": (
        [
            "..YYYYY..",
            ".YwwwwwY.",
            "YwwwkwwwY",
            "YwwwkwwwY",
            "YwwwkkwwY",
            "YwwwwwwwY",
            ".YwwwwwY.",
            "..YYYYY..",
        ],
        {"Y": GOLD, "w": (252, 246, 226), "k": OUTLINE},
    ),
}


def stamp_prop(s, loom, cx, top_y, outline_first=True):
    rows, pal = PROPS[loom]
    w = len(rows[0])
    x0 = cx - w // 2
    y0 = top_y - len(rows)
    if outline_first:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in pal:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x0 + i + dx, y0 + j + dy
                        if s.get(xx, yy)[3] == 0:
                            s.px(xx, yy, OUTLINE)
    s.stamp(x0, y0, rows, pal)


def workshop(loom, color, tier):
    """A loom workshop. Tier 0 to 3 grows with level milestones."""
    W, Hs = 40, 72
    cx, by = 20, 60  # footprint centre
    s = Sprite(W, Hs, cx, by)
    roof_lit, roof_mid = shade(color, 1.0), shade(color, 0.72)
    wall_lit = WALL_LIT if tier < 3 else (232, 222, 246)
    hw = [10, 12, 12, 14][tier]
    H = [10, 14, 14, 16][tier]
    box(s, cx, by, hw, H, wall_lit, WALL_MID, WALL_DARK)
    # Base trim in the loom colour from tier 1.
    if tier >= 1:
        for u in range(hw):
            for side, c in (("L", shade(color, 0.85)), ("R", shade(color, 0.62))):
                x, y = face_px(side, cx, by, hw, u, 0)
                s.px(x, y, c)
                x, y = face_px(side, cx, by, hw, u, 1)
                s.px(x, y, c)
    door(s, cx, by, hw, hw // 2 - 1, h=5 if tier < 3 else 6)
    # Windows: the woven-dream glow shows through them.
    if tier == 0:
        window(s, "R", cx, by, hw, 4, 4)
    else:
        for u in (2, hw - 5):
            window(s, "R", cx, by, hw, u, H - 8, w=3, h=4)
        window(s, "L", cx, by, hw, 1, H - 7, w=2, h=3)
    ty = by - H
    if tier < 2:
        rise = [9, 11][tier]
        pyramid_roof(s, cx, ty, hw, rise, roof_lit, roof_mid)
        if tier == 1:
            chimney(s, cx + 6, ty - 6, 6)
        stamp_prop(s, loom, cx, ty - rise)
    else:
        # A tower on top of the hall.
        diamond(s, cx, ty, hw + 2, roof_mid)
        diamond(s, cx, ty - 1, hw + 1, roof_lit)
        thw = 7 if tier == 2 else 8
        tH = 10 if tier == 2 else 14
        tby = ty + 1
        box(s, cx, tby, thw, tH, wall_lit, WALL_MID, WALL_DARK)
        window(s, "R", cx, tby, thw, 2, tH - 7, w=2, h=4)
        window(s, "L", cx, tby, thw, 2, tH - 7, w=2, h=4)
        rise = 10 if tier == 2 else 13
        pyramid_roof(s, cx, tby - tH, thw, rise, roof_lit, roof_mid)
        chimney(s, cx + 9, ty - 6, 5)
        if tier == 3:
            # Gold trim along the roof's lower edges and a finial.
            hw2 = thw + 2
            for i in range(hw2):
                s.px(cx - hw2 + i, tby - tH + i // 2, GOLD)
                s.px(cx + i, tby - tH + hw2 // 2 - i // 2, GOLD_DARK)
            # Pennants on the hall's corners.
            for fx, fy, c in ((cx - hw - 1, ty - 7, shade(color, 1.1)),
                              (cx + hw, ty - 7, shade(color, 0.9))):
                s.rect(fx, fy, 1, 8, GOLD_DARK)
                s.rect(fx + (1 if fx < cx else -3), fy, 3, 2, c)
                s.px(fx + (1 if fx < cx else -1), fy + 2, c)
        stamp_prop(s, loom, cx, tby - tH - rise)
    s.outline()
    return s


def make_buildings():
    for i, (loom, color) in enumerate(LOOMS):
        for tier in range(4):
            add(f"shop{i}_t{tier}", workshop(loom, color, tier))


def cottage(seed, lit):
    s = Sprite(32, 44, 16, 36)
    r = random.Random(seed)
    roof = [(140, 112, 196), (110, 150, 210), (196, 120, 160), (120, 170, 160)][seed % 4]
    hw, H = 10, 9 + r.randrange(0, 4)
    box(s, 16, 36, hw, H, (196, 184, 222), (150, 136, 192), (110, 98, 152))
    door(s, 16, 36, hw, 3, w=2, h=4, color=WOOD_DARK)
    window(s, "R", 16, 36, hw, 3, H - 6, lit=lit)
    window(s, "R", 16, 36, hw, 7, H - 6, lit=lit and seed % 2 == 0)
    pyramid_roof(s, 16, 36 - H, hw, 8 + r.randrange(0, 3), roof, shade(roof, 0.72))
    if seed % 3 == 0:
        chimney(s, 20, 36 - H - 6, 5)
    s.outline()
    return s


def make_props():
    for k in range(4):
        add(f"house{k}_on", cottage(k, True))
        add(f"house{k}_off", cottage(k, False))

    # Round dream tree with glowing fruit.
    for k in range(2):
        s = Sprite(20, 30, 10, 27)
        s.rect(9, 18, 3, 9, WOOD)
        s.rect(9, 18, 1, 9, WOOD_LIGHT)
        r = random.Random(20 + k)
        for (x, y, rad, c) in [(10, 13, 8, LEAF[2]), (9, 11, 7, LEAF[0]),
                               (8, 9, 5, LEAF[1]), (7, 8, 2, LEAF[3])]:
            s.d.ellipse([x - rad, y - rad, x + rad, y + rad - 2], fill=rgba(c))
        for _ in range(4 + k):
            x, y = r.randrange(4, 16), r.randrange(6, 17)
            if s.get(x, y)[3]:
                s.px(x, y, FLOWERS[(k + _) % 4])
        s.outline()
        add(f"tree{k}", s)

    # Pine.
    s = Sprite(16, 30, 8, 28)
    s.rect(7, 22, 2, 6, WOOD)
    for i, y in enumerate(range(4, 24, 5)):
        w = 3 + i * 2
        s.poly([(8, y - 4), (8 - w, y + 3), (8 + w, y + 3)], PINE[0])
        s.poly([(8, y - 4), (8 - w, y + 3), (8, y + 3)], PINE[1])
    s.px(8, 0, GLOW)
    s.outline()
    add("pine", s)

    # Bush with flowers.
    s = Sprite(14, 9, 7, 7)
    s.d.ellipse([1, 1, 12, 8], fill=rgba(LEAF[0]))
    s.d.ellipse([2, 1, 9, 5], fill=rgba(LEAF[1]))
    s.px(4, 3, FLOWERS[0])
    s.px(9, 4, FLOWERS[1])
    s.outline()
    add("bush", s)

    # Lamp post, lit.
    s = Sprite(7, 18, 3, 17)
    s.rect(3, 5, 1, 12, (70, 64, 110))
    s.rect(2, 16, 3, 1, (70, 64, 110))
    s.rect(1, 1, 5, 4, (70, 64, 110))
    s.rect(2, 2, 3, 2, GLOW)
    s.px(3, 0, (70, 64, 110))
    s.outline()
    add("lamp", s)

    # Lanterns on a short post (loom upgrade 1).
    s = Sprite(9, 12, 4, 11)
    s.rect(4, 3, 1, 8, WOOD_DARK)
    s.rect(1, 3, 7, 1, WOOD_DARK)
    for x in (1, 6):
        s.rect(x - 1, 4, 3, 3, GLOW_HOT)
        s.px(x, 5, WHITE)
    s.outline()
    add("lanterns", s)

    # Flower bed with a little fence (loom upgrade 2).
    s = Sprite(18, 10, 9, 8)
    diamond(s, 9, 6, 8, (86, 66, 92))
    r = random.Random(31)
    for _ in range(10):
        x, y = r.randrange(3, 15), r.randrange(4, 9)
        if s.get(x, y)[3]:
            s.px(x, y, r.choice(FLOWERS))
    for x in range(1, 17, 3):
        s.rect(x, 2 + abs(x - 9) // 2, 1, 3, WOOD_LIGHT)
    s.outline()
    add("flowerbed", s)

    # Golden banner on a pole (loom upgrade 3).
    s = Sprite(9, 20, 1, 19)
    s.rect(1, 1, 1, 18, GOLD_DARK)
    s.px(1, 0, GOLD)
    s.poly([(2, 2), (8, 2), (8, 10), (5, 8), (2, 10)], GOLD)
    s.rect(4, 4, 3, 2, WHITE)
    s.outline()
    add("banner", s)

    # Scaffold for the build animation.
    s = Sprite(36, 40, 18, 36)
    for x in (4, 18, 31):
        s.rect(x, 4, 2, 33, WOOD_LIGHT)
    for y in (8, 18, 28):
        s.rect(4, y, 29, 2, WOOD)
    for i in range(12):
        s.px(6 + i * 2, 10 + i * 1.5, WOOD_DARK)
    s.outline()
    add("scaffold", s)

    # For-sale sign on an empty plot.
    s = Sprite(12, 14, 6, 13)
    s.rect(5, 6, 2, 7, WOOD_DARK)
    s.rect(1, 1, 10, 6, WOOD_LIGHT)
    s.rect(2, 2, 8, 4, (240, 226, 196))
    s.rect(4, 3, 4, 1, (140, 110, 90))
    s.rect(3, 4, 6, 1, (140, 110, 90))
    s.outline()
    add("sign", s)

    # The dream well at the centre of the town, three frames of water.
    for f in range(3):
        s = Sprite(36, 32, 18, 24)
        box(s, 18, 24, 14, 5, (170, 160, 210), (130, 118, 180), (92, 82, 142))
        diamond(s, 18, 19, 11, WATER[2])
        r = random.Random(40 + f)
        for _ in range(9):
            x, y = r.randrange(10, 27), r.randrange(16, 23)
            p = s.get(x, y)
            if p[3] and p[:3] == WATER[2]:
                s.px(x, y, WATER[r.randrange(0, 2)])
        # Arch with a little moon on top.
        s.rect(6, 6, 2, 13, WOOD)
        s.rect(28, 6, 2, 13, shade(WOOD, 0.8))
        s.rect(5, 5, 26, 2, WOOD_LIGHT)
        s.rect(17, 0, 3, 4, GOLD)
        s.px(19, 1, CLEAR)
        s.px(17, 7, OUTLINE)
        s.rect(17, 7, 1, 5, (200, 200, 220))
        s.rect(16, 12, 3, 3, (140, 226, 255) if f == 1 else WATER[0])
        s.outline()
        add(f"well{f}", s)


# --------------------------------------------------------------- characters
def person(cap, body, facing_back, frame, kind="worker", flip=False):
    """An 8x13 person. Frame 0-3 is a walk cycle; kind 'sit' works a loom."""
    s = Sprite(9, 14, 4, 13)
    bob = 1 if frame in (1, 3) else 0
    y0 = 1 + bob
    # Legs
    legs = {0: (0, 0), 1: (1, -1), 2: (0, 0), 3: (-1, 1)}[frame]
    if kind == "sit":
        s.rect(2, 10, 5, 2, shade(body, 0.7))
        s.rect(2, 12, 2, 1, OUTLINE)
        s.rect(5, 12, 2, 1, OUTLINE)
    else:
        s.rect(3, 10 + bob, 1, 3 - bob + (1 if legs[0] < 0 else 0), shade(body, 0.7))
        s.rect(5, 10 + bob, 1, 3 - bob + (1 if legs[1] < 0 else 0), shade(body, 0.7))
    # Body (pyjamas)
    s.rect(2, y0 + 5, 5, 5, body)
    s.rect(2, y0 + 5, 1, 5, shade(body, 1.15))
    if kind == "walker":
        # Sleepwalker: arms held out in front.
        s.rect(1 if not facing_back else 2, y0 + 6, 7, 1, shade(body, 0.9))
        s.px(7, y0 + 6, SKIN)
        s.px(1, y0 + 6, SKIN)
    else:
        arm = 0 if kind != "sit" else (1 if frame % 2 else -1)
        s.px(1, y0 + 6 + (arm if arm > 0 else 0), shade(body, 0.9))
        s.px(7, y0 + 6 + (-arm if arm < 0 else 0), shade(body, 0.9))
        s.px(1, y0 + 7 + (arm if arm > 0 else 0), SKIN)
        s.px(7, y0 + 7 + (-arm if arm < 0 else 0), SKIN)
    # Head
    s.rect(2, y0 + 1, 5, 4, SKIN)
    s.rect(2, y0 + 4, 5, 1, SKIN_DARK)
    if not facing_back:
        if kind == "walker":
            s.rect(3, y0 + 3, 1, 1, OUTLINE)  # closed eyes
            s.rect(5, y0 + 3, 1, 1, OUTLINE)
        else:
            s.px(3, y0 + 2, OUTLINE)
            s.px(5, y0 + 2, OUTLINE)
            s.px(6, y0 + 3, (255, 160, 170))
    else:
        s.rect(2, y0 + 1, 5, 3, shade(cap, 0.75))
    # Nightcap with a pom-pom drooping to one side.
    s.rect(2, y0, 5, 2, cap)
    s.rect(3, y0 - 1, 3, 1, cap)
    s.px(6, y0 - 1, cap)
    s.px(7, y0, WHITE)
    s.rect(2, y0 + 1, 5, 1, shade(cap, 1.2))
    s.outline()
    return s.flipped() if flip else s


def make_characters():
    for i, (loom, color) in enumerate(LOOMS):
        body = tuple(round(a * 0.55 + b * 0.45) for a, b in zip(color, (70, 60, 120)))
        for back in (False, True):
            for f in range(4):
                spr = person(color, body, back, f)
                d = "b" if back else "f"
                add(f"worker{i}_{d}{f}", spr)
                add(f"worker{i}_{d}{f}x", spr.flipped())
        for f in range(2):
            add(f"helper{i}_{f}", person(color, body, False, f, kind="sit"))
    pj = [(150, 170, 255), (255, 170, 200), (180, 230, 190)]
    for k, c in enumerate(pj):
        for back in (False, True):
            for f in range(4):
                spr = person(shade(c, 1.1), c, back, f, kind="walker")
                d = "b" if back else "f"
                add(f"walker{k}_{d}{f}", spr)
                add(f"walker{k}_{d}{f}x", spr.flipped())
    # Dream sheep, two frames.
    for f in range(2):
        s = Sprite(12, 10, 6, 9)
        wool, woolsh = (236, 232, 250), (196, 190, 228)
        for (x, y, rr) in [(4, 4, 3), (7, 4, 3), (5, 3, 3), (6, 5, 3)]:
            s.d.ellipse([x - rr, y - rr + 1, x + rr, y + rr], fill=rgba(wool))
        s.rect(3, 6, 6, 1, woolsh)
        s.rect(8, 2, 3, 3, (90, 80, 120))
        s.px(10, 3, WHITE)
        legs = [(3, 8), (5, 8), (7, 8), (8, 8)]
        for k, (x, y) in enumerate(legs):
            s.rect(x, y - (1 if (k + f) % 2 else 0), 1, 2 if (k + f) % 2 else 1,
                   (90, 80, 120))
        s.outline()
        add(f"sheep{f}", s)
        add(f"sheep{f}x", s.flipped())


# ------------------------------------------------------------------ packing
def crop_all():
    """Trims empty rows and columns so sprite boxes hug the art."""
    for s in SPRITES.values():
        box = s.img.getbbox()
        if box is None:
            continue
        s.img = s.img.crop(box)
        s.d = ImageDraw.Draw(s.img)
        s.ax -= box[0]
        s.ay -= box[1]


def pack():
    names = sorted(SPRITES, key=lambda n: (-SPRITES[n].h, n))
    width = 512
    x = y = row_h = 0
    placed = {}
    for n in names:
        s = SPRITES[n]
        if x + s.w + 1 > width:
            x, y = 0, y + row_h + 1
            row_h = 0
        placed[n] = (x, y)
        x += s.w + 1
        row_h = max(row_h, s.h)
    height = y + row_h
    h2 = 1
    while h2 < height:
        h2 *= 2
    atlas = Image.new("RGBA", (width, h2), CLEAR)
    for n, (px_, py_) in placed.items():
        atlas.paste(SPRITES[n].img, (px_, py_))
    return atlas, placed


def main():
    make_tiles()
    make_buildings()
    make_props()
    make_characters()
    crop_all()
    atlas, placed = pack()
    os.makedirs(os.path.join(ROOT, "assets/sprites"), exist_ok=True)
    atlas.save(os.path.join(ROOT, "assets/sprites/town.png"), optimize=True)
    lines = [
        "// GENERATED by tool/gen_sprites.py. Do not edit by hand.",
        "// Each entry: x, y, width, height in the atlas, then the anchor",
        "// (the pixel that stands on the ground) relative to the sprite.",
        "",
        "/// Where each town sprite sits in assets/sprites/town.png.",
        "const Map<String, List<int>> townSprites = {",
    ]
    for n in sorted(placed):
        s = SPRITES[n]
        x, y = placed[n]
        lines.append(f"  '{n}': [{x}, {y}, {s.w}, {s.h}, {s.ax}, {s.ay}],")
    lines.append("};")
    lines.append("")
    os.makedirs(os.path.join(ROOT, "lib/ui/town"), exist_ok=True)
    with open(os.path.join(ROOT, "lib/ui/town/sprites.g.dart"), "w") as f:
        f.write("\n".join(lines))
    print(f"{len(placed)} sprites, atlas {atlas.width}x{atlas.height}")


if __name__ == "__main__":
    main()
