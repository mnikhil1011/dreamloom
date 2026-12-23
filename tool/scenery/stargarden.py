"""The Stargarden: a garden on a floating island, high over a sea of cloud,
under more stars than anyone ever counted."""
from kit import *

s = reset()
R = random.Random(11)
far, land, near = coll('far'), coll('land'), coll('near')
ALL = [far, land, near]
camera((0, -15.5, 9.8), (0, 9, 4.6), 31, mist=(15, 60))
sun((-0.55, 0.55, -0.8), 'CFD8FF', 2.6, soft=0.08)     # the moon, behind on the right
sun((0.5, 0.6, -0.6), 'FF9FD8', 0.45, soft=0.4)
ambient('5A50C0', 0.36)


def lawn(x, y):
    """Terraces of lavender grass; at the far side and the edges the island
    ends and falls away."""
    z = 0.0
    for edge, rise in ((1.2, 0.5), (5.4, 0.7), (10.0, 0.95), (15.5, 1.15), (20.5, 0.8)):
        e = edge + 0.9 * math.sin(x * 0.45 + edge * 2) + 0.7 * fbm(x, edge, 0.3, 6)
        z += rise * smooth(e - 0.35, e + 0.35, y)
    z += 0.10 * fbm(x, y, 0.45, 2) + 0.22 * fbm(x, y, 0.12, 4)
    z += 0.02 * max(0, abs(x) - 5) ** 2
    rim = 24.6 + 0.6 * math.sin(x * 0.7) + 1.2 * fbm(x, 3, 0.25, 8) + (1.6 if x < -2.5 else 0)
    return z - 9 * smooth(rim, rim + 1.6, y)


grass = mat('4A4796', rough=0.95, top='6FC2AE', scale=0.8, vary=0.16, bump=0.5)
ground(land, grass, lawn, x=(-17, 17), y=(-9, 29), step=0.1)
rock = mat('6A5AA8', rough=0.9, top='A79FE6', scale=1.5, bump=0.3)
stone = mat('A9A2DE', rough=0.8, top='D8D0FA', scale=2)

def path_x(y):
    return 1.0 + 2.0 * math.sin(y * 0.30 + 2.2) * (1 - y / 40)


# Dry walls hold the terraces.
for edge in (1.2, 5.4, 10.0, 15.5, 20.5):
    for i in range(190):
        x = -12 + i * 0.126 + R.uniform(-.03, .03)
        e = edge + 0.9 * math.sin(x * 0.45 + edge * 2) + 0.7 * fbm(x, edge, 0.3, 6)
        if abs(x - path_x(edge)) < 0.8:
            continue                                   # the path goes through
        k = R.uniform(0.11, 0.2)
        ball(land, stone, (x, e - 0.32, lawn(x, e - 0.35) + R.uniform(0.06, 0.3)), k, (1.2, .8, .8), rough=.2, seed=i, detail=2)


# A path of flat stones winds up to the greenhouse.
def path(t):
    y = -6 + 27.5 * t
    return Vector((path_x(y), y, 0))


for i in range(74):
    p = path(i / 73)
    for q in (0,):
        x, y = p.x + R.uniform(-.14, .14), p.y
        lathe(land, stone, (x, y, lawn(x, y) - 0.02), [(R.uniform(.30, .42), 0), (0.31, 0.06)], sides=7, wobble=.15, seed=i, rot=R.uniform(0, 6))

# Grass tufts and flowers that shine a little.
BLADES = [mat(c, rough=0.9) for c in ('5FB5A4', '4A93A0', '8AD6B4')]
FLOWERS = [mat(c, glow=0.35, vary=0) for c in ('FF9FD6', 'FFDF8E', 'BFE4FF', 'FFF4FA')]


def tuft(c, x, y, k, i):
    z = lawn(x, y)
    v, f = [], []
    r = random.Random(i)
    for j in range(7):
        a, h, w = r.uniform(0, 6.3), k * r.uniform(.5, 1), 0.035 * k * 2
        dx, dy = math.cos(a), math.sin(a)
        b = len(v)
        v += [(dx * .05 - dy * w, dy * .05 + dx * w, 0), (dx * .05 + dy * w, dy * .05 - dx * w, 0), (dx * h * .45, dy * h * .45, h)]
        f += [(b, b + 1, b + 2)]
    mesh('tuft', v, f, BLADES[i % 3], c, at=(x, y, z - 0.03))


for i in range(1300):
    x, y = R.uniform(-11, 11), R.uniform(-6.5, 24)
    if abs(x) < 4.8 and -3 < y < 20 and R.random() < 0.55:
        continue
    tuft(land, x, y, R.uniform(0.16, 0.42), i)
for i in range(460):
    x, y = R.gauss(0, 1) * 1.4 + R.choice((-1, 1)) * 5.4, R.uniform(-6, 24)
    if abs(x) < 3.4 + .07 * max(y, 0):
        continue
    h = R.uniform(0.18, 0.5)
    z = lawn(x, y)
    tube(land, BLADES[i % 3], [(x, y, z), (x + .03, y, z + h)], 0.018)
    m = FLOWERS[R.randrange(4)]
    k = R.uniform(0.06, 0.105)
    for a in range(5):
        an = a * 1.2566
        ball(land, m, (x + .03 + math.cos(an) * k * .8, y - .02, z + h + math.sin(an) * k * .8), k * .62, (1, .5, 1), detail=1)
    ball(land, mat('FFD86A', glow=.8, vary=0), (x + .03, y - .07, z + h), k * .5, detail=1)

# Bushes in blossom round the edges.
LEAF = [mat(c, rough=.9, top=t, scale=5, vary=.2, bump=.4) for c, t in (('5B4AA8', '9A7CE0'), ('7A4AA6', 'D58CE0'), ('4A5AB4', '86A4EE'))]


def bush(c, x, y, z, k, i, m=None):
    for j in range(6):
        ball(c, m or LEAF[i % 3], (x + R.uniform(-.6, .6) * k, y + R.uniform(-.4, .4) * k, z + R.uniform(.1, .55) * k), k * R.uniform(.35, .62), rough=.35, seed=i * 7 + j, freq=2.4)
    for j in range(5):
        ball(c, FLOWERS[(i + j) % 4], (x + R.uniform(-.8, .8) * k, y - .55 * k, z + R.uniform(.2, .9) * k), 0.06, detail=1)


for i in range(44):
    side = -1 if i % 2 else 1
    y = R.uniform(-5, 23.5)
    x = side * (R.uniform(4.6, 7.6) + .10 * max(y, 0))
    bush(land, x, y, lawn(x, y), R.uniform(.6, 1.15), i)

# The wishing tree: everyone who ever wished left a lantern in it.
tx, ty = -5.2, 22.6
tz = lawn(tx, ty)
bark = mat('6C4A8C', rough=.9, top='9A7CC0', bump=.6, scale=2.5)
tube(land, bark, [(tx - .4, ty, tz - .3), (tx + .15, ty, tz + 1.8), (tx - .25, ty, tz + 3.8), (tx + .3, ty, tz + 6.2)], .62, .45, sides=12)
for a, h, l in ((2.6, 2.7, 3.1), (0.3, 3.0, 3.3), (1.9, 4.2, 2.6), (0.9, 4.9, 2.6), (3.0, 5.0, 2.2), (-.3, 4.6, 2.4)):
    tube(land, bark, [(tx, ty, tz + h), (tx + math.cos(a) * l * .5, ty - .3, tz + h + .9 + .2 * math.sin(a)), (tx + math.cos(a) * l, ty - .5, tz + h + 1.7 + .4 * math.sin(a))], .24, .35)
for a in range(6):
    tube(land, bark, [(tx, ty, tz + .5), (tx + math.cos(a * 1.05) * 1.0, ty + math.sin(a * 1.05) * .8, tz + .12), (tx + math.cos(a * 1.05) * 1.7, ty + math.sin(a * 1.05) * 1.3, tz - .15)], .26, .3)
CROWN = [mat(c, rough=.95, top=t, scale=3.5, vary=.22, bump=.7, glow=.05) for c, t in (('8A4FB8', 'F0A0E4'), ('A45CC4', 'FFB9EA'), ('6F4AB4', 'C48CF0'))]
def crown(c, x, y, z, rx, ry, rz, n, k):
    # Clusters of blossom over a soft body.
    for i in range(int(n / 9)):
        a, d = R.uniform(0, 6.3), R.uniform(0, 1) ** .6
        ball(c, CROWN[2], (x + math.cos(a) * rx * .72 * d, y + .3 + math.sin(a) * ry * .6 * d, z + R.uniform(-.55, .55) * rz), k * 2.3, rough=.3, seed=i, detail=3)
    for i in range(n):
        u, a = R.uniform(-.8, 1), R.uniform(3.0, 6.4) if R.random() < .8 else R.uniform(0, 6.3)
        w = math.sqrt(1 - u * u)
        lump = 1 + .16 * math.sin(a * 3 + u * 5)
        ball(c, CROWN[0 if u < -.1 else (1 if R.random() < .72 else 0)], (x + math.cos(a) * w * rx * lump, y + math.sin(a) * w * ry, z + u * rz * lump), k * R.uniform(.55, 1.15), (1, 1, .8), rough=.45, seed=i % 40, detail=3, freq=2.6)


for dx, dz, rx, rz, n in ((-1.9, 5.7, 1.9, 1.25, 230), (2.1, 5.9, 1.9, 1.2, 230), (.2, 7.3, 2.3, 1.5, 300)):
    crown(land, tx + dx, ty, tz + dz, rx, 1.5, rz, n, .42)
warm = mat('FFD27A', glow=6, vary=0)
cap = mat('4A3A90')
for i, (dx, dz) in enumerate(((-3.2, 4.5), (-2.1, 3.7), (-1.1, 4.4), (1.1, 4.0), (2.2, 4.6), (3.1, 4.1), (.35, 3.1), (-2.7, 5.4), (2.7, 5.5))):
    x, y, z = tx + dx, ty - 1.9, tz + dz
    tube(land, cap, [(x, y, z + .2), (x, y, z + 1.7)], .018)
    ball(land, warm, (x, y, z), .2, (.85, .85, 1.1), detail=2)
    lathe(land, cap, (x, y, z + .16), [(.17, 0), (.05, .12)], sides=10)
    if i % 2 == 0:
        lamp((x, y - .5, z), 'FFC46B', 38, coll=land)

# A brook of light springs at the tree, crosses the garden and pours over
# the edge on the right.
glowing = mat('7FD4FF', glow=.8, vary=.05, rough=.2)
bed_ = [(tx + 1.5, ty - 1.0), (-1.6, 21.6), (1.4, 22.6), (4.4, 23.0), (7.6, 22.2), (10.5, 23.2), (12.5, 25.6)]


def brook(c, pts, w, material, lift=.05):
    # resample a catmull-rom line
    P = [Vector((*p, 0)) for p in pts]
    P = [P[0]] + P + [P[-1]]
    line = []
    for i in range(1, len(P) - 2):
        for t in np.linspace(0, 1, 14, endpoint=False):
            a, b, d, e = P[i - 1], P[i], P[i + 1], P[i + 2]
            line.append(.5 * ((2 * b) + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    v, f = [], []
    for i, p in enumerate(line):
        t = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        n = Vector((-t.y, t.x, 0)) * w * (1 + .25 * math.sin(i * .7))
        for q in (p - n, p + n):
            v.append((q.x, q.y, max(lawn(p.x, p.y), lawn(q.x, q.y)) + lift))
        if i:
            k = 2 * i
            f.append((k - 2, k - 1, k + 1, k))
    mesh('brook', v, f, material, c)
    for i in range(0, len(line) - 1, 1):
        for sgn in (-1, 1):
            p = line[i]
            t = (line[i + 1] - p).normalized()
            q = p + Vector((-t.y, t.x, 0)) * (w + .12) * sgn
            ball(c, stone, (q.x, q.y, lawn(q.x, q.y) + .02), R.uniform(.1, .2), (1, 1, .7), rough=.2, seed=i, detail=2)


brook(land, bed_, .38, glowing)
# A little bridge where the path meets it.
bw = mat('B48AD0', rough=.8, top='E8C8F4')
b0 = path(1.0)
for j in range(9):
    t = j / 8 - .5
    box(land, bw, (path_x(22) + t * 2.6, 22.2, lawn(path_x(22), 21.6) + .42 + .35 * math.cos(t * 3.1)), (.3, 1.1, .1), rot=0)

# A garden wall lamp here and there.
for x, y in ((-5.0, 3.0), (5.4, 6.0), (-5.9, 11.0), (6.6, 15.0), (4.3, -2.2), (-3.0, 20.4)):
    z = lawn(x, y)
    tube(land, cap, [(x, y, z), (x, y, z + 1.35), (x + .28 * (-1 if x > 0 else 1), y, z + 1.55), (x + .42 * (-1 if x > 0 else 1), y, z + 1.4)], .045)
    q = x + .42 * (-1 if x > 0 else 1)
    ball(land, warm, (q, y, z + 1.2), .16, detail=2)
    lathe(land, cap, (q, y, z + 1.28), [(.2, 0), (.04, .16)], sides=10)
    lamp((q, y - .3, z + 1.15), 'FFC46B', 26, coll=land)


# Islands far away, each with a tree or a roof and its own waterfall.
def isle(c, x, y, z, k, i):
    ball(c, rock, (x, y, z - .5 * k), 1, (1.5 * k, 1.1 * k, .55 * k), rough=.3, seed=i, detail=4)
    for j in range(7):
        a = j * .9
        d = R.uniform(.1, .8)
        lathe(c, rock, (x + math.cos(a) * d * k, y + math.sin(a) * d * .7 * k, z - .5 * k), [(.04, -R.uniform(1.4, 2.6) * k * (1.1 - d)), (.42 * k, -.2 * k), (.5 * k, 0)], sides=8, wobble=.25, seed=i + j)
    ball(c, grass, (x, y, z - .12 * k), 1, (1.42 * k, 1.02 * k, .26 * k), rough=.08, seed=i)
    if i % 2 == 0:
        tube(c, bark, [(x, y, z), (x + .1 * k, y, z + .9 * k)], .1 * k)
        crown(c, x, y, z + 1.45 * k, .85 * k, .6 * k, .6 * k, 70, .2 * k)
    else:
        house(c, (x, y, z), (.8 * k, .8 * k, .7 * k), R.uniform(-.4, .4), mat('CFC4F2'), mat('7A56C0', top='A884E4'), 'FFD489', seed=i, lamps=False)
    mesh('fall', [(x + .9 * k, y - .9 * k, z - .05 * k), (x + 1.02 * k, y - .85 * k, z - .05 * k), (x + 1.13 * k, y - .9 * k, z - 3.2 * k), (x + 1.0 * k, y - .95 * k, z - 3.2 * k)], [(0, 1, 2, 3)], mat('A6DCFF', glow=.5, vary=0), c)


for i, (x, y, z, k) in enumerate(((10.5, 40, 12.2, 1.7), (-13.5, 50, 10.4, 1.9), (-1.5, 58, 10.8, 1.5), (16.5, 62, 17.5, 1.6), (5.5, 70, 9.2, 1.5))):
    isle(far, x, y, z, k, i)

# The sea of cloud: banks, one behind the other.
puffs = [mat(c, rough=1, vary=0) for c in ('C9B4FF', 'E6D2FF', 'FFD9F2')]
for i in range(420):
    y = 30 + 40 * R.random() ** 1.3
    x = R.uniform(-1, 1) * (12 + .55 * y)
    z = -2.5 + .10 * (y - 30) + R.uniform(-.6, .9) + 1.1 * fbm(x, y, .12, 5)
    k = R.uniform(1.0, 2.5) * (1 + .012 * (y - 30))
    ball(far, puffs[i % 3], (x, y, z), k, (1.35, 1, .8), rough=.42, seed=i, detail=4, freq=1.9)

# Close to the eye: blossom boughs at the corners, out of focus.
db = [mat('3A2A78', rough=1), mat('6A3C96', rough=1), mat('8C4CA8', rough=1)]
for side in (-1, 1):
    for i in range(16):
        ball(near, db[1 + i % 2], (side * R.uniform(3.0, 4.9), -8.7 + R.uniform(-.3, .4), R.uniform(.6, 2.5) - .3), R.uniform(.24, .5), rough=.4, seed=i, freq=2.4)
    for i in range(12):
        x = side * R.uniform(2.6, 4.6)
        tube(near, db[0], [(x, -8.6, 1), (x + R.uniform(-.2, .2), -8.6, R.uniform(2.6, 3.9))], .04, .2)

P = [(0.41, 0.665), (0.60, 0.672), (0.50, 0.735), (0.33, 0.728),
     (0.69, 0.738), (0.50, 0.606), (0.68, 0.612), (0.30, 0.612),
     (0.21, 0.672), (0.79, 0.676), (0.41, 0.802), (0.61, 0.806),
     (0.21, 0.792), (0.80, 0.800), (0.40, 0.553), (0.58, 0.556),
     (0.75, 0.562), (0.86, 0.622), (0.14, 0.735), (0.87, 0.742),
     (0.47, 0.503), (0.61, 0.507), (0.13, 0.626), (0.335, 0.507)]
G = lambda x, y: on_ground(x, y, lawn)
spots('stargarden', {'plots': [G(x, y) for x, y in P], 'greenhouse': [(5.2, 21.0, lawn(5.2, 21.0))], 'barn': [(-6.9, 17.6, lawn(-6.9, 17.6))],
                     'pollinator': [(.2, 20.9, lawn(.2, 20.9))], 'crew': [(x, y, lawn(x, y)) for x, y in ((2.5, 20.4), (-1.6, 20.5), (-3.4, 19.4), (7.2, 18.6))],
                     'tree': [(tx, ty - 1.9, tz + 4)]})


def sky(x, y):
    c = ramp(y, [(0, '141243'), (.12, '241E66'), (.24, '4A3592'), (.36, '8A56B4'), (.46, 'D884C0'), (.55, 'F3B0C8'), (1, '7E60C0')])
    r = np.random.default_rng(5)
    h, w = x.shape
    # The river of stars, from the lower left to the upper right.
    band = np.exp(-(((y - .30 + .42 * (x - .1)) / .085) ** 2))
    from PIL import Image
    def noise_(n, seed):
        q = np.random.default_rng(seed).random((n, max(2, int(n * w / h))))
        return np.array(Image.fromarray((q * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255.0
    dust = .45 * noise_(9, 1) + .35 * noise_(22, 2) + .2 * noise_(60, 3)
    c = c + (band * np.clip(dust * 1.7 - .45, 0, 1))[..., None] * np.array(srgb('B79CFF')) * .42
    c = c + (band * np.clip(noise_(14, 7) * 1.8 - .9, 0, 1))[..., None] * np.array(srgb('FFB0E6')) * .3
    stars = np.zeros((h, w, 3))
    tint = np.array([srgb(t) for t in ('FFFFFF', 'FFE9B8', 'CFE2FF', 'FFD0F0')])
    n = int(1500 * w / W)
    for _ in range(n):
        px, py = r.random(), r.random() ** 1.5 * .5
        i, j = int(py * h), int(px * w)
        b = r.random() ** 7 * 1.5 + .10
        stars[i, j] += tint[r.integers(4)] * b * (1 + 2.5 * band[i, j])
    k = w / W
    g = blur(stars, .7 * k) * 4.4 + blur(np.where(stars > 1.0, stars, 0), 3.2 * k) * 4
    c = c + g * np.clip(1 - (y - .30) / .18, 0, 1)[..., None]
    # The moon: thin and very big.
    X, Y = x * W, y * H
    mx, my, mr = 846, 330, 118
    d = np.hypot(X - mx, Y - my)
    d2 = np.hypot(X - mx + 54, Y - my + 24)
    disc = np.clip((mr - d) / 1.6, 0, 1) * np.clip((d2 - mr * .93) / 1.6, 0, 1)
    c = c + (np.exp(-(d / 240) ** 2) * .34)[..., None] * np.array(srgb('FFE3C0'))
    c = c + (np.clip((mr - d) / 1.6, 0, 1) * .05)[..., None]
    c = c * (1 - disc[..., None]) + disc[..., None] * np.array(srgb('FFF3D2')) * 1.05
    return c


def compose():
    a, ma = render('garden_far', [far], ALL)
    x, y = grid(a.shape)
    col = sky(x, y)
    haze = ramp(y, [(0, '4A3592'), (.36, '9A62BC'), (.5, 'E698C8'), (1, 'C48CD8')])
    f = fog(a, np.clip(.04 + .66 * ma, 0, .74), haze)
    back = over(f, np.concatenate([col, np.ones_like(y)[..., None]], -1))
    back[..., 3] = 1
    save('stargarden_back', back, quality=86, alpha=False, width=1000)
    b, mb = render('garden_land', [land], ALL)
    f = fog(b, np.clip(mb, 0, 1) ** 1.2 * .5, haze)
    save('stargarden_land', bloom(f, .95, 16, .55), quality=84)
    c, mc = render('garden_near', [near], ALL)
    save('stargarden_near', blur(c, 6 * c.shape[1] / W), quality=70, width=600)


compose()
