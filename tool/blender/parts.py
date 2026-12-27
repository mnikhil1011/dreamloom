"""Big pictures for the store's art and the loading mark (1.9), read by
tool/render3d/store_art.js:  python parts.py [name ...]  -> store/parts/"""
import os
import sys

import isles
import kit
import sprite
from paper import *

OUT = os.path.join(sprite.ROOT, 'store', 'parts')


def brand_moon():
    "a puffed crescent of pale lit paper, brass wires from tip to tip"
    e = empty((0, 0, 0), (-30, 24, 0))
    lit = paper(0xFFF6CF, 1.15, 0xFFE28A, deep=0xFFE9A6)
    br = M(0xF2BE55, .3, .25, 0xF2A93A, coat=.4, metal=.3)
    rr, cut, off = 1.5, 1.18, .52  # outer and inner circle, how far apart
    x = (rr * rr - cut * cut + off * off) / (2 * off)
    y = math.sqrt(rr * rr - x * x)
    a0, b0 = math.atan2(y, x), math.atan2(y, x - off)

    def at(t, b, k=1.0):
        p, q = a0 + (TAU - 2 * a0) * t, b0 + (TAU - 2 * b0) * t
        o, i = (rr * math.cos(p), rr * math.sin(p)), (off + cut * math.cos(q), cut * math.sin(q))
        c = ((o[0] + i[0]) / 2, (o[1] + i[1]) / 2)
        w = math.hypot(o[0] - i[0], o[1] - i[1]) / 2
        u = math.cos(b) * k
        return c[0] + (o[0] - c[0]) * u, .62 * w * k * math.sin(b), c[1] + (o[1] - c[1]) * u

    grid(lambda u, v: at(u, TAU * v, 1 + .03 * abs(math.sin(v * TAU * 2.5))), 160, 60, lit, par=e)
    for b in (0, -52, -90, -128, 180):
        tube([at(j / 40, R(b), 1.0) for j in range(41)], .021, br, par=e)
    for t in (0, 1):
        sph(.055, br, at(t, 0), par=e)


PARTS = dict(brand_moon=(brand_moon, dict(size=(4, 4), mid=0, az=-90, ppu=260)))


def main(names):
    jobs = {}
    isles.jobs(lambda n, **k: lambda f: jobs.setdefault(n, (f, k)))
    for n in ('map_town', 'map_sleepsea', 'map_stargarden', 'map_dunes'):
        f, k = jobs[n]
        k = {q: v for q, v in k.items() if q in ('size', 'mid', 'az')}
        PARTS[n] = (f, dict(k, ppu=900 / k['size'][0]))
    for n in names or PARTS:
        f, k = PARTS[n]
        kit.reset()
        f()
        e = sprite.render(n, folder='', group='', out=OUT, samples=48, pool=0, shadow=0, **k)
        print(n, e['w'], e['h'], flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
