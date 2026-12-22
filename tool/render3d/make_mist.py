"""Tileable mist overlay texture for locked districts (and a soft mist puff).

Soft lavender fog blobs drawn on a torus (wrapped at the edges) so the
texture tiles seamlessly. Output: assets/3d/sprites/fx/mist_tile.png
(512x512 RGBA, white-lavender with alpha) and fx/mist_puff.png.
"""
import os, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets', '3d', 'sprites', 'fx')
os.makedirs(OUT, exist_ok=True)

def tile(size=512, seed=7):
    rnd = random.Random(seed)
    a = Image.new('L', (size, size), 0)
    for layer, (n, rmin, rmax, val) in enumerate([(26, 60, 140, 70), (60, 25, 70, 60), (90, 10, 30, 40)]):
        L = Image.new('L', (size, size), 0); d = ImageDraw.Draw(L)
        for _ in range(n):
            x, y, r = rnd.uniform(0, size), rnd.uniform(0, size), rnd.uniform(rmin, rmax)
            v = int(val * rnd.uniform(0.6, 1.0))
            for dx in (-size, 0, size):
                for dy in (-size, 0, size):
                    d.ellipse([x + dx - r, y + dy - r * 0.6, x + dx + r, y + dy + r * 0.6], fill=v)
        # blur with wrap: blur a 3x3 mosaic and crop the centre
        big = Image.new('L', (size * 3, size * 3))
        for i in range(3):
            for j in range(3): big.paste(L, (i * size, j * size))
        big = big.filter(ImageFilter.GaussianBlur([28, 16, 8][layer]))
        L = big.crop((size, size, size * 2, size * 2))
        a = Image.fromarray(__import__('numpy').minimum(255, __import__('numpy').asarray(a, dtype='int32') + __import__('numpy').asarray(L, dtype='int32')).astype('uint8'))
    rgb = Image.new('RGB', (size, size), (226, 218, 255))
    img = rgb.copy(); img.putalpha(a)
    return img

def puff(size=384, seed=3):
    rnd = random.Random(seed)
    a = Image.new('L', (size, size), 0); d = ImageDraw.Draw(a)
    for _ in range(14):
        x, y = rnd.gauss(size / 2, size / 9), rnd.gauss(size * 0.55, size / 14); r = rnd.uniform(size * 0.12, size * 0.22)
        d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=110)
    a = a.filter(ImageFilter.GaussianBlur(size / 16))
    img = Image.new('RGB', (size, size), (226, 218, 255)); img.putalpha(a)
    return img

tile().save(os.path.join(OUT, 'mist_tile.png'))
puff().save(os.path.join(OUT, 'mist_puff.png'))
print('wrote fx/mist_tile.png, fx/mist_puff.png')
