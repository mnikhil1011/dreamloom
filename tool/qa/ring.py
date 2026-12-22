"""Finds Luma's guide circle (the gold ring) in a screenshot.

Prints "x y" of its centre, or nothing when there is no ring. The ring is
the largest patch of gold pixels; the pointing finger is mostly white,
so the bounding box of gold pixels above the finger's tip is the ring.
Usage: python3 ring.py shot.png
"""
import sys

from PIL import Image

im = Image.open(sys.argv[1]).convert("RGB")
w, h = im.size
small = im.resize((w // 4, h // 4))
px = small.load()
pts = []
# Skip the top bar and the bottom (Luma's bubble and the tabs).
for y in range(int(small.height * 0.08), int(small.height * 0.80)):
    for x in range(small.width):
        r, g, b = px[x, y]
        if r > 205 and 190 < g < 228 and 130 < b < 178 and r - b > 55:
            pts.append((x, y))
if len(pts) < 25:
    sys.exit(0)
# Densest column/row band: the ring is a circle, so take the median
# point, then the bounding box of gold pixels near it.
xs = sorted(p[0] for p in pts)
ys = sorted(p[1] for p in pts)
mx, my = xs[len(xs) // 2], ys[len(ys) // 2]
near = [p for p in pts if abs(p[0] - mx) < 60 and abs(p[1] - my) < 60]
x0 = min(p[0] for p in near)
x1 = max(p[0] for p in near)
y0 = min(p[1] for p in near)
# The finger hangs below the ring: use the width for the height.
cx = (x0 + x1) / 2
cy = y0 + (x1 - x0) / 2
print(int(cx * 4), int(cy * 4))
