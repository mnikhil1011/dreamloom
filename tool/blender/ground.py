"""The ground of each district: only what lies on the meadow (paths of
warm cobble, tufts, flowers), so the game's own grass shows between.

Placed in the game's units: X across the screen, Y away from us."""
from paper import *

S = math.sqrt(.5)


def at(x, z):
    "a world point of TownMap, seen from the front"
    return ((x - z) * S, -(x + z) * S)


def hexp(q, r):
    return at(2 * q + r, math.sqrt(3) * r)


def scatter(kind, spots, mats, seed=1):
    "one mesh per colour out of many small stones, blades or petals"
    rnd = random.Random(seed)
    V, F = [[] for _ in mats], [[] for _ in mats]
    for (x, y, s, *rest) in spots:
        m = rnd.randrange(len(mats)) if not rest else rest[0] % len(mats)
        v, f = V[m], F[m]
        b = len(v)
        if kind == 'stone':
            n = 7
            t = rnd.uniform(0, TAU)
            sq = rnd.uniform(.72, 1)
            rad = [s * rnd.uniform(.86, 1.06) for _ in range(n)]
            for q, z in ((1, 0), (.96, .018), (.84, .028)):
                for i in range(n):
                    a = TAU * i / n
                    px, py = rad[i] * q * math.cos(a), rad[i] * q * sq * math.sin(a)
                    v.append((x + px * math.cos(t) - py * math.sin(t), y + px * math.sin(t) + py * math.cos(t), z))
            for l in range(2):
                for i in range(n):
                    j = (i + 1) % n
                    f.append((b + l * n + i, b + l * n + j, b + (l + 1) * n + j, b + (l + 1) * n + i))
            f.append(tuple(b + 2 * n + i for i in range(n)))
        elif kind == 'tuft':
            for k in range(5):
                b = len(v)
                a = rnd.uniform(0, TAU)
                dx, dy = s * .5 * math.cos(a), s * .5 * math.sin(a)
                h = s * rnd.uniform(1, 1.7)
                w = s * .16
                v += [(x + dx * .4 - w, y + dy * .4, 0), (x + dx * .4 + w, y + dy * .4, 0), (x + dx * 1.5, y + dy * 1.5, h)]
                f.append((b, b + 1, b + 2))
        elif kind == 'petal':
            for k in range(4):  # square petals: a pixel flower
                b = len(v)
                ox, oy = ((1, 0), (-1, 0), (0, 1), (0, -1))[k]
                q = s * .5
                c = (x + ox * s, y + oy * s)
                v += [(c[0] - q, c[1] - q, .09), (c[0] + q, c[1] - q, .09), (c[0] + q, c[1] + q, .09), (c[0] - q, c[1] + q, .09)]
                f.append((b, b + 1, b + 2, b + 3))
        elif kind == 'dot':
            q = s * .5
            v += [(x - q, y - q, .095), (x + q, y - q, .095), (x + q, y + q, .095), (x - q, y + q, .095)]
            f.append((b, b + 1, b + 2, b + 3))
    for v, f, m in zip(V, F, mats):
        if v:
            me = bpy.data.meshes.new('sc')
            me.from_pydata(v, [], f)
            obj(me, m, smooth=False)


def pave(inside, box_, r=(.06, .155), seed=1, keep=1.0):
    "cobbles packed wherever inside(x, y) > 0; thinner towards the edge"
    rnd = random.Random(seed)
    cell, out = {}, []
    x0, y0, x1, y1 = box_
    g = r[1] * 2
    N = int((x1 - x0) * (y1 - y0) * 900)
    for n_ in range(int((x1 - x0) * (y1 - y0) * 900)):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        k = inside(x, y)
        if k <= 0 or rnd.random() > k * keep:
            continue
        s = r[1] - (r[1] - r[0]) * min(1, n_ / N * 1.6) * rnd.uniform(.7, 1)  # big stones first
        c = (int(x // g), int(y // g))
        if any((x - p) ** 2 + (y - q) ** 2 < ((s + t) * .9) ** 2
               for i in (-1, 0, 1) for j in (-1, 0, 1) for p, q, t in cell.get((c[0] + i, c[1] + j), ())):
            continue
        cell.setdefault(c, []).append((x, y, s))
        out.append((x, y, s))
    return out


def seg(x, y, a, b, bow=0):
    "distance to a softly bent road"
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    L = math.hypot(dx, dy)
    t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (L * L)))
    o = bow * math.sin(math.pi * t)
    return math.hypot(x - ax - t * dx + dy / L * o, y - ay - t * dy - dx / L * o)


COBBLE = (0xEFDDBB, 0xE6D0AC, 0xF7EACD, 0xE6D0C2)


def bed(inside, box_, col, cell=.075):
    "the sand under the stones, its edge in little squares"
    x0, y0, x1, y1 = box_
    v, f = [], []
    for i in range(int((x1 - x0) / cell)):
        for j in range(int((y1 - y0) / cell)):
            x, y = x0 + i * cell, y0 + j * cell
            if inside(x + cell / 2, y + cell / 2) > .3:
                b = len(v)
                v += [(x, y, .004), (x + cell, y, .004), (x + cell, y + cell, .004), (x, y + cell, .004)]
                f.append((b, b + 1, b + 2, b + 3))
    me = bpy.data.meshes.new('bed')
    me.from_pydata(v, [], f)
    obj(me, M(col, .95), smooth=False)


def life(free, box_, n, seed, blooms=(0xF7A8C0, 0xFFE2A0, 0xE9E0FF, 0x9FD4FF)):
    "tufts and pixel flowers in clumps where nothing is paved"
    rnd = random.Random(seed)
    x0, y0, x1, y1 = box_
    tufts, petals, dots = [], [], []
    for i in range(n):
        cx, cy = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        if not free(cx, cy):
            continue
        c = rnd.randrange(len(blooms))
        flower = rnd.random() < .45
        for k in range(rnd.randint(4, 9)):
            x, y = cx + rnd.gauss(0, .2), cy + rnd.gauss(0, .2)
            if not free(x, y):
                continue
            tufts.append((x, y, rnd.uniform(.05, .1)))
            if flower and k < 6:
                x, y = x + .06, y - .05
                petals.append((x, y, .03, c))
                dots.append((x, y, .032, 0))
    scatter('tuft', tufts, [M(c, .9, .16, c) for c in (0x5FAE9C, 0x55A598, 0x7CC4A8)], seed)
    scatter('petal', petals, [M(c, .7, .25, c) for c in blooms], seed)
    scatter('dot', dots, [M(0xFFC94D, .6, 1, WARM)], seed)


def ringed(r0, r1, w, x, y):
    d = math.hypot(x, y)
    return r0 < d < r1 and abs(((d - r0) / w) % 1 - .5) < .3


def square():
    "Lantern Square: a round plaza and a lane to every door"
    looms = [hexp(-1, -1), at(1.15, -2.55), hexp(-1, 2), hexp(2, 0), hexp(-2, 1), at(-5.6, 1.3), hexp(-2, 2), hexp(3, -2)]
    ends = [(p[0], p[1] - .55) for p in looms] + [hexp(0, -2.6), at(-5, -1.4)]
    ends[8] = (ends[8][0], ends[8][1] - .6)
    wide = [.36] * 8 + [.42, .34]
    far = [at(8, 0), at(-8, 0), at(0, 8), at(0, -8), at(5.4, 5.4), at(-5.4, -5.4), at(6, -6), at(-6, 6)]

    def d(x, y):
        a = math.hypot(x, y)
        if a < 1.85:
            return 1
        best = 0
        for i, e in enumerate(ends):
            q = seg(x, y, (0, 0), e, .32 * (1 if i % 2 else -1))
            best = max(best, 1 if q < wide[i] else (wide[i] + .16 - q) / .16 * .35)
            q = math.hypot(x - e[0], (y - e[1]) * 1.15)
            best = max(best, 1 if q < .8 else (1.0 - q) / .2 * .4)
        return best
    B = (-6.2, -5.6, 6.2, 5.6)
    bed(d, B, 0xCDB490)
    out = pave(d, B)
    stones, trim = [], []
    for s in out:
        (trim if 1.62 < math.hypot(s[0], s[1]) < 1.85 or 1.02 < math.hypot(s[0], s[1]) < 1.2 else stones).append(s)
    scatter('stone', stones, [M(c, .85) for c in COBBLE], 1)
    scatter('stone', trim, [M(c, .7) for c in (0x9C86D8, 0xB9A4E8, 0xE8C7D6)], 2)
    life(lambda x, y: d(x, y) <= 0 and (x / 6.1) ** 2 + (y / 5.5) ** 2 < 1, B, 190, 3)


def round_(cols, trim, seed, blooms=(0xF7A8C0, 0xFFE2A0, 0xE9E0FF, 0x9FD4FF), extra=None, r=3.0):
    B = (-3.3, -3.3, 3.3, 3.3)

    def d(x, y):
        q = math.hypot(x, y) + .16 * math.sin(math.atan2(y, x) * 5 + seed)
        return 1 if q < r * .86 else max(0, (r - q) / (r * .14)) * .5
    bed(d, B, {5: 0xA08A8C, 6: 0xC29CA2, 7: 0xCDB490, 8: 0x6A64A4, 9: 0x574A88}[seed])
    a, b = [], []
    for s in pave(d, B, seed=seed):
        q = math.hypot(s[0], s[1])
        (b if (extra(s[0], s[1]) if extra else 2.1 < q < 2.35) else a).append(s)
    scatter('stone', a, [M(c, .85) for c in cols], seed)
    scatter('stone', b, [M(c, .7) for c in trim], seed + 1)
    life(lambda x, y: d(x, y) <= 0 and math.hypot(x, y) < 3.25, B, 90, seed + 2, blooms)


def star(x, y):
    "a five-pointed star laid in the stones"
    a = math.atan2(x, y)
    k = abs(((a / TAU * 5) % 1) - .5) * 2
    return math.hypot(x, y) < .85 + 1.35 * k ** 1.6


def jobs(job):
    G = dict(folder='ground', group='plaza', ppu=130, scale=1, mppu=130, az=-90, mid=0, samples=32, shadow=.35, glow=.3)
    warm = dict(pool_col=(255, 180, 100))
    job('ground_meadow', size=(12.8, 6.4), pool=.5, pool_at=[(0, 0, 3)], **warm, **G)(square)
    P = dict(size=(6.8, 3.6), pool=.5, pool_at=[(0, 0, 2.6)], **G)
    job('ground_loomworks', **warm, **P)(lambda: round_((0xBDA594, 0xAC9488, 0xCCB6A0), (0xE0AE52, 0xD9A441), 5, extra=lambda x, y: (int((x + 9) / .75) + int((y + 9) / .75)) % 2))
    job('ground_boulevard', **warm, **P)(lambda: round_((0xD8B4B0, 0xCAA2A4, 0xE4C6BC), (0xF6D0DA, 0xEFA9C0), 6, extra=lambda x, y: abs(y) < .16 or 1.2 < abs(y) < 1.42))
    job('ground_market', **warm, **P)(lambda: round_(COBBLE, (0xF7A8C0, 0xFFE2A0, 0x9FD4FF, 0xBFF0D0), 7, extra=lambda x, y: abs((abs(x) + abs(y)) % 1.1 - .55) < .12))
    job('ground_hill', pool_col=(170, 160, 255), **P)(lambda: round_((0x8D84C8, 0x7E78BC, 0xA097D8), (0xFFE9B8, 0xF3D9F0), 8, extra=star))
    job('ground_edge', pool_col=(190, 130, 255), **P)(lambda: round_((0x7A6AA8, 0x6C5C9C, 0x8C7ABA), (0xC9A2F0, 0x9FD4FF), 9, blooms=(0xC9B0FF, 0x9FD4FF, 0xF3D9F0, 0xB8F0E0), extra=lambda x, y: ringed(.7, 2.6, .62, x, y)))
