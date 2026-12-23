"""The Sleepsea: moonlight falls through the water on a drowned town."""
from kit import *

s = reset()
R = random.Random(4)
far, land, near = coll('far'), coll('land'), coll('near')
ALL = [far, land, near]
camera((0, -15.5, 9.8), (0, 9, 4.5), 31, mist=(15, 60))
LIGHT = ('8FE6FF', 0.22)
SUN = sun((0.35, 0.45, -1), '9FD0FF', 1.35, soft=0.15)
ambient('2F55B8', 0.36)


def bed(x, y):
    """The sea floor: terraces that climb away from us round a clearing."""
    z = 0.0
    for edge, rise in ((1.0, 0.55), (5.2, 0.75), (9.8, 0.95), (15.5, 1.2)):
        e = edge + 0.9 * math.sin(x * 0.55 + edge) + 0.8 * fbm(x, edge, 0.35, 3)
        z += rise * smooth(e - 0.5, e + 0.5, y)
    z += 0.10 * fbm(x, y, 0.5, 1) + 0.25 * fbm(x, y, 0.12, 9)
    side = max(0, abs(x) - 5.8 - 0.05 * y)
    return z + 0.28 * side ** 1.35 * (0.8 + 0.5 * fbm(x, y, 0.3, 5))


sand = mat('6A5AB4', rough=0.95, top='D9C6DC', light=LIGHT, scale=0.8, bump=0.25)
ground(land, sand, bed, x=(-19, 19), y=(-9, 34), step=0.1)

rock = mat('5B4FA0', rough=0.9, top='7F9FD0', scale=1.4, light=('8FE6FF', 0.10), bump=0.3)


def rocks(c, n, area, size):
    for i in range(n):
        x, y = R.uniform(*area[0]), R.uniform(*area[1])
        if abs(x) < 4.4 and y < 17:
            continue
        k = R.uniform(*size)
        ball(c, rock, (x, y, bed(x, y) + k * 0.15), k, (1, R.uniform(.7, 1), R.uniform(.5, 1.1)), rough=0.35, seed=i, rot=R.uniform(0, 6))


rocks(land, 90, ((-12, 12), (-4, 24)), (0.25, 1.1))
pebble = mat('B7B4E6', rough=0.8, top='E6E3FF')
for i in range(170):
    x, y = R.uniform(-6.5, 6.5), R.uniform(-5, 17)
    k = R.uniform(0.04, 0.13)
    ball(land, pebble, (x, y, bed(x, y)), k, (1, 1, 0.6), detail=2)

GREENS = [mat(c, rough=0.6, glow=0.05) for c in ('2BB59A', '1F8F92', '58D6A6')]


def kelp(c, x, y, z, h, seed, thick=0.06, mats=GREENS):
    r = random.Random(seed)
    lean, ph = r.uniform(-0.25, 0.25), r.uniform(0, 6)
    m = mats[seed % len(mats)]
    pts = [(x + lean * t * h + 0.16 * h ** 0.5 * math.sin(ph + t * 5), y + 0.1 * math.cos(ph + t * 4), z + t * h) for t in np.linspace(0, 1, 7)]
    tube(c, m, pts, thick, 0.25)
    for t in np.linspace(0.12, 0.95, int(h * 3.2)):
        px = x + lean * t * h + 0.16 * h ** 0.5 * math.sin(ph + t * 5)
        side = 1 if int(t * 40) % 2 else -1
        L = 0.42 * (1.15 - t) * (0.8 + 0.5 * thick / 0.06 * 0.5)
        v = [(0, 0, 0), (side * L * 0.5, 0, L * 0.35), (side * L * 1.3, 0, L * 0.7), (side * L * 0.55, 0, -L * 0.02)]
        o = mesh('leaf', v, [(0, 3, 2, 1)], m, c, at=(px, y + 0.02, z + t * h))
        sub = o.modifiers.new('s', 'SUBSURF')
        sub.levels = sub.render_levels = 2


for i in range(64):
    side = R.choice((-1, 1))
    x, y = side * (R.uniform(3.6, 6.5) + 0.12 * i / 4), R.uniform(-3, 17)
    kelp(land, x, y, bed(x, y) - 0.1, R.uniform(0.9, 2.9), i, thick=0.075)

# Little things that live on the edges, some of them alight.
CORAL = ['FF8FB8', 'F7A6E0', 'FFB27A', '7FE6E0', 'B99BFF']
for i in range(150):
    side = R.choice((-1, 1))
    x, y = side * (3.7 + abs(R.gauss(0, 1.8))), R.uniform(-5.5, 19)
    z = bed(x, y)
    m = mat(R.choice(CORAL), rough=0.6, glow=0.16)
    kind, k = R.randrange(3), R.uniform(0.6, 1.3)
    if kind == 0:
        for j in range(R.randint(4, 7)):
            a, h = R.uniform(0, 6.3), R.uniform(0.3, 0.75) * k
            q = 0.22 * k
            tube(land, m, [(x, y, z), (x + math.cos(a) * q * .5, y + math.sin(a) * q * .5, z + h * .5), (x + math.cos(a) * q * 1.3, y + math.sin(a) * q * 1.3, z + h)], 0.065 * k, 0.8)
    elif kind == 1:
        for j in range(5):
            ball(land, m, (x + R.uniform(-.25, .25) * k, y + R.uniform(-.2, .2) * k, z + 0.1 * k), 0.22 * k * R.uniform(.6, 1.1), rough=0.12, seed=j, freq=4)
    else:
        lathe(land, m, (x, y, z), [(0.05, 0), (0.09 * k, .12), (0.34 * k, .34 * k), (0.36 * k, .38 * k), (0.12 * k, .33 * k)], sides=14, wobble=.12, seed=i)

# The drowned town climbs the slope behind the clearing.
WALLS = ['A99BD8', '8FA9DC', 'C4A6D6', '93C3D2']
ROOFS = ['5C4AA8', '3F6FB0', '8A4F9E', '2F8C93']


def home(c, x, y, k, lit, i):
    house(c, (x, y, bed(x, y) - 0.12), (1.5 * k, 1.5 * k, 1.35 * k), R.uniform(-0.5, 0.5),
          mat(WALLS[i % 4], top='9FC9C0', light=('8FE6FF', 0.08)), mat(ROOFS[i % 4], top='4E9C9C', light=('8FE6FF', 0.10)), 'FFD489' if lit else None, seed=i)


for i, (x, y, k, lit) in enumerate([
        (-5.4, 13.0, 1.25, 1), (-3.4, 16.6, 1.15, 0), (5.6, 13.6, 1.25, 0), (3.5, 17.2, 1.2, 1),
        (-6.9, 18.4, 1.3, 0), (6.9, 18.8, 1.35, 1), (-1.4, 20.0, 1.1, 0), (-8.6, 13.4, 1.2, 0), (8.8, 14.0, 1.2, 0)]):
    home(land, x, y, k, lit, i)

# The bell tower: one window is still lit, and someone rings.
tx, ty = 1.4, 23.5
tz = bed(tx, ty) - 0.3
stone, trim = mat('8C8BCB', top='A7D3CE', light=('8FE6FF', 0.08), bump=0.2), mat('D9CBEF')
tower = [(1.55, -0.6), (1.45, .4), (1.2, .7), (1.08, 5.4), (1.3, 5.6), (1.3, 5.9), (0.98, 6.0)]
lathe(land, stone, (tx, ty, tz), tower, sides=8, rot=0.39, smooth=False)
for a in range(8):
    an = a * math.pi / 4 + 0.39
    box(land, trim, (tx + math.cos(an) * 0.95, ty + math.sin(an) * 0.95, tz + 6.8), (0.2, 0.2, 1.7), rot=an)
lathe(land, trim, (tx, ty, tz), [(1.25, 7.6), (1.3, 7.85), (1.1, 7.9)], sides=8, rot=0.39, smooth=False)
lathe(land, mat('4B3F9A', top='3E8E94'), (tx, ty, tz), [(1.38, 7.85), (0.75, 9.0), (0.22, 10.3), (0.03, 11.2)], sides=8, rot=0.39, smooth=False)
gold = mat('FFC861', rough=0.3, glow=0.6)
ball(land, gold, (tx, ty, tz + 11.3), 0.2)
lathe(land, gold, (tx, ty, tz), [(0.62, 6.25), (0.5, 6.5), (0.36, 7.1), (0.1, 7.35)], sides=18)
box(land, mat('FFDF9A', glow=10, vary=0), (tx - 0.05, ty - 1.05, tz + 3.9), (0.55, 0.12, 0.9), bevel=0.06)
box(land, trim, (tx - 0.05, ty - 0.98, tz + 3.9), (0.8, 0.12, 1.15), bevel=0.06)
lamp((tx, ty - 1.9, tz + 3.9), 'FFC46B', 90, coll=land)
lamp((tx, ty - 1.4, tz + 6.8), 'FFC46B', 60, coll=land)

# The station's pier, from below: its legs stand on the slope, its deck is
# where the picture ends, and its lamps shine down.
wood, plank = mat('6B4A86', top='8FA9C8', bump=0.3), mat('8A6A9C', top='B79BBE', bump=0.3)
px, py, deck = -4.7, 12.5, 11.6
for dx, dy in ((-1.7, -1.2), (1.5, -1.2), (-1.7, 1.4), (1.5, 1.4)):
    x, y = px + dx, py + dy
    lathe(land, wood, (x, y, 0), [(0.27, bed(x, y) - 0.5), (0.2, deck + 6)], sides=9, wobble=0.08, seed=int(dx * 9))
for z in (deck,):
    for j in range(9):
        box(land, plank, (px - 2.3 + j * 0.55, py, z), (0.5, 3.9, 0.18), bevel=0.03)
    for dy in (-1.2, 1.4):
        box(land, wood, (px, py + dy, z - 0.22), (4.9, 0.24, 0.26))
tube(land, wood, [(px - 1.7, py - 1.2, 7.6), (px, py - 1.25, 9.6), (px + 1.5, py - 1.2, deck - 0.3)], 0.1)
for j in range(12):
    box(land, plank, (px + 2.35, py - 1.5, deck - 0.6 * j), (0.75, 0.09, 0.1), bevel=0.02)
for q in (-0.36, 0.36):
    tube(land, wood, [(px + 2.35 + q, py - 1.5, deck + 1), (px + 2.35 + q, py - 1.5, deck - 6.8)], 0.05)
for q, dz in ((-1.6, 1.3), (0.3, 1.9)):
    tube(land, wood, [(px + q, py - 1.9, deck), (px + q, py - 1.9, deck - dz)], 0.03)
    ball(land, mat('FFD98A', glow=7, vary=0), (px + q, py - 1.9, deck - dz - 0.25), 0.24)
    lathe(land, mat('3F3A86'), (px + q, py - 1.9, deck - dz - 0.1), [(0.32, 0), (0.08, 0.28)], sides=12)
    lamp((px + q, py - 2.4, deck - dz - 0.4), 'FFC46B', 55, coll=land)

# Far away: hills of roofs and a whale asleep.
hill = mat('4B6FB8')
for i in range(26):
    x, y = R.uniform(-24, 24), R.uniform(36, 48)
    k = R.uniform(1.4, 2.6)
    h = R.uniform(2, 6.5)
    box(far, hill, (x, y, h / 2 + 1), (k * 1.3, k, h + 4), rot=R.uniform(-.4, .4))
    lathe(far, hill, (x, y, h + 3), [(k * 1.05, 0), (0.05, k * R.uniform(1, 2.2))], sides=4, rot=0.78, smooth=False)
ground(far, hill, lambda x, y: 3.0 + 2.4 * fbm(x, y, 0.09, 2) + 0.08 * (y - 34), x=(-34, 34), y=(33, 56), step=0.7)
wh = mat('6C93D6', rough=0.5, top='8FC0EA')
wx, wy, wz = 9.5, 38.0, 15.4
ball(far, wh, (wx, wy, wz), 1, (6.0, 2.4, 2.35), detail=5)
tube(far, wh, [(wx - 4.6, wy, wz - .1), (wx - 7.4, wy, wz + .5), (wx - 9.6, wy, wz + 1.6)], 1.25, 0.25)
for sgn in (-1, 1):
    ball(far, wh, (wx - 10.1 + sgn * .5, wy, wz + 2.3), 1, (1.35, .6, .36), rot=0).rotation_euler = (0, -0.6 * sgn - 0.4, 0)
ball(far, wh, (wx - 1.2, wy - 2.2, wz - 1.8), 1, (1.9, .8, .3)).rotation_euler = (0.5, 0.5, 0)

# Close to the eye, dark and out of focus.
dark = [mat('123F66', rough=1), mat('17356B', rough=1), mat('0F4C68', rough=1)]
for i in range(20):
    side = -1 if i % 2 else 1
    x = side * R.uniform(2.6, 4.6)
    kelp(near, x, -8.6 + R.uniform(-.4, .5), 1.2, R.uniform(1.6, 3.9), 200 + i, thick=0.07, mats=dark)
for i, x in enumerate((-4.6, -3.4, 3.6, 4.7)):
    ball(near, dark[1], (x, -8.8, 1.6), 0.8, rough=.4, seed=i)

# Plots for the reef: 24, in the order they open, picked in the picture so
# that a phone shows them all above its buttons.
P = [(0.41, 0.665), (0.60, 0.672), (0.50, 0.735), (0.33, 0.728),
     (0.69, 0.738), (0.50, 0.606), (0.68, 0.612), (0.30, 0.612),
     (0.21, 0.672), (0.79, 0.676), (0.41, 0.802), (0.61, 0.806),
     (0.21, 0.792), (0.80, 0.800), (0.40, 0.553), (0.58, 0.556),
     (0.75, 0.562), (0.86, 0.622), (0.14, 0.735), (0.87, 0.742),
     (0.47, 0.503), (0.61, 0.507), (0.13, 0.626), (0.335, 0.507)]
spots('sleepsea', {'plots': [on_ground(x, y, bed) for x, y in P], 'pier': [(px + 0.4, py - 1.5, deck - 2.5)], 'tower': [(tx, ty, tz + 6.8)], 'whale': [(wx, wy, wz)]})

SURFACE = 0.235
deep = lambda x, y: ramp(y, [(SURFACE, '3FA3C6'), (0.34, '2B74B0'), (0.5, '274F98'), (0.75, '20357C'), (1, '18235E')])


def compose():
    a, ma = render('sea_far', [far], ALL)
    x, y = grid(a.shape)
    col = deep(x, y)
    shade = 1 + 0.10 * np.sin(x * 9 + 1)[..., None] * (1 - y[..., None])
    water = np.concatenate([col * shade, np.ones_like(y)[..., None]], -1)
    f = fog(a, np.clip(0.42 + 0.40 * ma, 0, 0.84), col)
    back = over(f, water)
    # Moonlight in the middle, darker sides.
    glow = np.exp(-(((x - 0.42) / 0.34) ** 2 + ((y - SURFACE) / 0.34) ** 2))[..., None]
    back[..., :3] += glow * np.array(srgb('8FE8F0')) * 0.22
    back[..., 3] = 1
    save('sleepsea_back', back, quality=84, alpha=False, width=900)

    b, mb = render('sea_land', [land], ALL)
    f = fog(b, np.clip(mb, 0, 1) ** 1.15 * 0.80, col)
    f[..., :3] += f[..., 3:4] * glow * np.array(srgb('6FD0E8')) * 0.10
    save('sleepsea_land', bloom(f, 0.95, 16, 0.55), quality=84)

    c, mc = render('sea_near', [near], ALL)
    save('sleepsea_near', blur(c, 5 * c.shape[1] / W), quality=70, width=600)


compose()
