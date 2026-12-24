"""Finds Luma's guide circle (a pale-gold ring) in a screenshot.

Prints "x y" of its centre, or nothing when there is no ring. Gold pixels
are grouped into connected patches; Luma's bubble border is gold too, but
it is a wide flat box, so the ring is the largest patch that is not much
wider than tall and is hollow. The pointing finger hangs below the ring,
so the centre uses the patch's top and width.
Usage: python3 ring.py shot.png
"""
import sys

from PIL import Image

S = 4
im = Image.open(sys.argv[1]).convert("RGB")
small = im.resize((im.width // S, im.height // S))
w, h = small.size
px = small.load()
top, bottom = int(h * 0.06), int(h * 0.90)
gold = set()
for y in range(top, bottom):
    for x in range(w):
        r, g, b = px[x, y]
        if r > 205 and 190 < g < 228 and 130 < b < 178 and r - b > 55:
            gold.add((x, y))
best = None
seen = set()
for p in gold:
    if p in seen:
        continue
    stack, patch = [p], []
    seen.add(p)
    while stack:
        x, y = stack.pop()
        patch.append((x, y))
        for dx in (-2, -1, 0, 1, 2):
            for dy in (-2, -1, 0, 1, 2):
                q = (x + dx, y + dy)
                if q in gold and q not in seen:
                    seen.add(q)
                    stack.append(q)
    if len(patch) < 25:
        continue
    x0 = min(q[0] for q in patch)
    x1 = max(q[0] for q in patch)
    y0 = min(q[1] for q in patch)
    y1 = max(q[1] for q in patch)
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    if bw > 2.6 * bh or bh > 2.6 * bw:
        continue  # a bubble border or a bar, not a ring
    if len(patch) > 0.5 * bw * bh:
        continue  # solid, not hollow
    if best is None or len(patch) > best[0]:
        best = (len(patch), x0, x1, y0, y1)
if best:
    _, x0, x1, y0, y1 = best
    cx = (x0 + x1) / 2
    cy = min((y0 + y1) / 2, y0 + (x1 - x0) / 2)
    print(int(cx * S), int(cy * S))
