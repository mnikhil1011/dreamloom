"""The Hourglass Dunes: sundown over an endless desert. The land is made of
strips, one for every ring and one for the market, which lie in front of
each other like paper hills; the map grows upwards ring by ring."""
from kit import *
import kit

NAMES = ['home', '0', '1', '2', '3', '4', '5']
#        sand in the light, sand in the shade, haze over it
TONES = [('FFC878', 'C9703F', 'FFB36B'), ('FFC275', 'C4683F', 'FFA766'), ('FFB56E', 'B65A48', 'FF9C6E'), ('FFA474', 'A24F5C', 'FF8F7E'),
         ('F2917F', '884A74', 'F08296'), ('D980A0', '6A4488', 'D478AC'), ('B27AC8', '4E3E92', 'A874C8')]
only = sys.argv[2].split(',') if len(sys.argv) > 2 else NAMES + ['sky']
BW, BH = 1200, 1000


def strip(n, name):
    light, shade, haze = TONES[n]
    s = reset()
    k = .5 if Q <= 1 else 1
    # The market's ground goes on under the buttons.
    kit.H = 1500 if name == 'home' else BH
    s.render.resolution_x, s.render.resolution_y = int(BW * k), int(kit.H * k)
    R = random.Random(40 + n)
    c = coll('land')
    cam = camera((0, -17, 10.5), (0, 1.5, 0), 30, mist=(14, 34))
    cam.data.sensor_fit = 'HORIZONTAL'
    cam.data.lens = 34
    if name == 'home':
        cam.data.shift_y = -250 / BW
    sun((.95, .55, -.42), 'FFD9A0', 3.4, soft=.03)                 # low, from the left
    sun((-.5, .8, -.6), 'FF8FB0', .5, soft=.5)
    ambient('8A5AB8', .55)

    def height(x, y):
        # Long ridges with one soft and one steep side.
        z = 0
        for i, (at, amp, fr, ph) in enumerate(((8.8, 2.3, .22, n * 1.9), (2.6, .8, .30, n * 2.7 + 1), (-3.6, .7, .26, n * 1.3 + 3))):
            line = at + 1.5 * math.sin(x * fr + ph) + .7 * math.sin(x * fr * 2.3 + ph * 2)
            d = y - line
            a = amp * (.62 + .38 * math.sin(x * .19 + ph * 1.7))
            z += a * (math.exp(-(d / 3.4) ** 2) if d < 0 else math.exp(-(d / .95) ** 2))
        z += .10 * fbm(x, y, .4, n)
        z += .018 * math.sin((y * 1.0 + .6 * math.sin(x * .5 + n) + .35 * fbm(x, y, .5, 5)) * 10.5)      # ripples
        return z

    m = mat(light, rough=.95, scale=.5, vary=.05, bump=.12)
    ground(c, m, height, x=(-15, 15), y=(-14.5 if name == 'home' else -9.5, 13), step=.08)
    G = lambda x, y: (x, y, height(x, y))
    rock = mat(shade, rough=.95, top=light, scale=1.4, vary=.16, bump=.5)
    bone = mat('F6E6CE', rough=.8, top='FFF6E2', scale=3)
    violet = mat('6A4A98', rough=.8, top='9A78C4', scale=3, bump=.3)
    gold = mat('F6C75A', rough=.35, glow=.25)
    warm = mat('FFD27A', glow=4, vary=0)

    def rocks(x, y, k, count=4):
        for i in range(count):
            a, d = R.uniform(0, 6.3), R.uniform(0, .8) * k
            q = R.uniform(.35, .9) * k
            ball(c, rock, (x + math.cos(a) * d, y + math.sin(a) * d * .7, height(x, y) + q * .2), q, (1, .8, R.uniform(.6, 1.5)), rough=.4, seed=i + n * 9, detail=4, freq=1.8)

    def cactus(x, y, k):
        g = mat('4E9A86', rough=.8, top='8FD0A4', scale=4)
        z = height(x, y)
        lathe(c, g, (x, y, z - .1), [(.16 * k, 0), (.19 * k, .4 * k), (.18 * k, 1.1 * k), (.12 * k, 1.35 * k), (.02, 1.42 * k)], sides=12)
        for sgn, h in ((-1, .45), (1, .65)):
            tube(c, g, [(x, y, z + h * k), (x + sgn * .36 * k, y, z + (h + .03) * k), (x + sgn * .42 * k, y, z + (h + .5) * k)], .1 * k, .8)
        ball(c, mat('FF8FC0', glow=.4), (x, y, z + 1.42 * k), .1 * k, detail=2)

    def palm(x, y, k):
        z = height(x, y)
        lean = R.uniform(-.5, .5) * k
        tube(c, mat('9A6A56', top='C89A78', bump=.5), [(x, y, z - .1), (x + lean * .4, y, z + 1.0 * k), (x + lean, y, z + 1.95 * k)], .11 * k, .7)
        lf = mat('3F8F7C', rough=.8, top='7CCB92')
        for i in range(8):
            a = i * .785 + R.uniform(-.2, .2)
            v, f = [], []
            for j in range(7):
                t = j / 6
                r, d, w = t * 1.15 * k, .28 * k * math.sin(t * 2.0) - .75 * k * t * t, .17 * k * math.sin(.35 + t * 2.75)
                q = Vector((math.cos(a) * r, math.sin(a) * r, d))
                p = Vector((-math.sin(a), math.cos(a), 0)) * w
                v += [tuple(q - p), tuple(q + p)]
                if j:
                    b = 2 * j
                    f.append((b - 2, b - 1, b + 1, b))
            o = mesh('frond', v, f, lf, c, at=(x + lean, y, z + 1.95 * k))
            o.modifiers.new('t', 'SOLIDIFY').thickness = .02

    def tent(x, y, k, col, i):
        z = height(x, y) - .05
        for a in range(8):
            t0, t1 = a * math.pi / 4, (a + 1) * math.pi / 4
            r = .95 * k
            v = [(math.cos(t0) * r, math.sin(t0) * r, .55 * k), (math.cos(t1) * r, math.sin(t1) * r, .55 * k), (0, 0, 1.5 * k),
                 (math.cos(t0) * r * .92, math.sin(t0) * r * .92, 0), (math.cos(t1) * r * .92, math.sin(t1) * r * .92, 0)]
            mesh('tent', v, [(0, 1, 2), (3, 4, 1, 0)], mat(col if a % 2 else 'FFF0DC', rough=.8), c, smooth=False, at=(x, y, z), rot=.39)
        box(c, warm, (x, y - .9 * k, z + .28 * k), (.36 * k, .1, .5 * k))
        lamp((x, y - 1.3 * k, z + .4 * k), 'FFB85C', 9 * k, coll=c)
        ball(c, gold, (x, y, z + 1.55 * k), .08 * k, detail=2)

    def pillar(x, y, k, h, broken=True):
        z = height(x, y) - .2
        lathe(c, bone, (x, y, z), [(.36 * k, 0), (.36 * k, .2 * k), (.25 * k, .3 * k), (.22 * k, h * k), (.33 * k, (h + .12) * k), (.33 * k, (h + .3) * k)], sides=14, wobble=.03, seed=n)

    # Every strip has its own finds, always at the sides.
    if name == 'home':
        # A paved place for the market, with tents, palms and lamps on strings.
        pave = mat('E9C9A0', rough=.9, top='FFE6BE', scale=3)
        for j in range(1, 17):                                   # rings of flat stones
            for i in range(int(6.3 * j)):
                a = i / int(6.3 * j) * 2 * math.pi + j * .4
                x, y = math.cos(a) * j * .40 + R.uniform(-.03, .03), -5.6 + math.sin(a) * j * .40
                if j < 13 or R.random() < 1.0 - (j - 12) * .22:
                    lathe(c, pave, (x, y, height(x, y) - .02), [(R.uniform(.17, .20), 0), (.15, .045)], sides=7, wobble=.10, seed=i + j, rot=R.uniform(0, 6))
        tent(-5.9, 1.2, 1.25, 'E86A7C', 0)
        tent(5.6, 1.9, 1.35, '5A7CD8', 1)
        tent(-3.4, 3.4, 1.0, 'F2A33E', 2)
        palm(-7.2, -.6, 1.7); palm(7.3, -.2, 1.8); palm(3.4, 3.5, 1.35)
        for i, (x, y) in enumerate(((-6.6, -3.2), (-2.4, 2.0), (2.6, 2.2), (6.5, -2.4))):
            z = height(x, y)
            tube(c, violet, [(x, y, z), (x, y, z + 2.0)], .06)
        pts = [(-6.6, -3.2), (-2.4, 2.0), (2.6, 2.2), (6.5, -2.4)]
        for a, b in zip(pts, pts[1:]):
            line = []
            for j in range(9):
                t = j / 8
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                z = (height(*a) * (1 - t) + height(*b) * t) + 2.0 - 1.4 * t * (1 - t)
                line.append((x, y, z))
                if 0 < j < 8:
                    ball(c, warm, (x, y - .02, z - .12), .11, detail=2)
            tube(c, violet, line, .02)
        for x, y in ((-2, 1.4), (2.4, 1.6), (-5.5, -2.5), (5.4, -2.2)):
            lamp((x, y, height(x, y) + 1.6), 'FFB85C', 26, coll=c)
        rocks(7.8, 4.5, 1.1)
    elif n == 1:
        palm(-7.4, 5.2, 1.5); palm(-6.6, 6.0, 1.1); cactus(7.0, 4.6, 1.2); cactus(6.2, -4.6, 1.0); rocks(8.0, 3.0, 1.0); rocks(-8.2, -3.5, 1.1)
        for j in range(5):                                       # a fence, half gone
            x = -7.6 + j * .7
            box(c, violet, (x, -6.0, height(x, -6.0) + .3), (.12, .1, .9), rot=.1 * j)
    elif n == 2:
        # The ribs of something huge.
        for j in range(6):
            x, y = -8.2 + j * .85, 5.6 - .25 * j
            z = height(x, y)
            h = 2.3 * math.sin(.6 + j * .42)
            tube(c, bone, [(x, y, z - .2), (x + .15, y - .25, z + h * .7), (x + .6, y - .8, z + h)], .15, .3)
        rocks(7.7, 5.0, 1.4); cactus(6.4, 5.8, 1.0); cactus(-7.0, -4.4, 1.2); rocks(8.3, -4.0, .8)
    elif n == 3:
        for x, y, h in ((-7.9, 5.0, 2.4), (-6.7, 5.7, 1.5), (-5.6, 6.0, 2.9), (7.4, 5.2, 2.6), (6.2, 6.0, 1.2)):
            pillar(x, y, 1.0, h)
        box(c, bone, (-6.8, 5.35, height(-6.8, 5.35) + 2.75), (2.9, .5, .32), bevel=.06)
        rocks(8.2, -3.0, 1.0); cactus(-7.6, -4.0, 1.0)
    elif n == 4:
        # A clock that fell into the sand a long time ago.
        x, y = 6.6, 5.3
        z = height(x, y) + .75
        o = lathe(c, mat('7A5AB0', top='A98CE0'), (x, y, z), [(1.55, 0), (1.62, .1), (1.62, .42), (1.5, .5)], sides=36, rot=(1.25, .32, .2))
        o2 = lathe(c, mat('FFF1D8', glow=.25), (x + .02, y - .06, z + .02), [(1.36, .46), (1.36, .54)], sides=36, rot=(1.25, .32, .2))
        import mathutils
        rm = mathutils.Euler((1.25, .32, .2)).to_matrix()
        for a in range(12):
            q = rm @ Vector((math.cos(a * .5236) * 1.12, math.sin(a * .5236) * 1.12, .56))
            ball(c, violet, (x + q.x, y + q.y, z + q.z), .085, detail=2)
        for a, L in ((1.9, .9), (.5, .6)):
            q0, q1 = rm @ Vector((0, 0, .6)), rm @ Vector((math.cos(a) * L, math.sin(a) * L, .6))
            tube(c, violet, [(x + q0.x, y + q0.y, z + q0.z), (x + q1.x, y + q1.y, z + q1.z)], .06)
        rocks(-7.8, 5.0, 1.5); cactus(-6.2, 5.9, 1.1); rocks(-8.2, -4.2, 1.0)
    elif n == 5:
        # Tall needles of rock, and glass that lightning made.
        for x, y, h in ((-7.8, 5.6, 3.4), (-6.7, 6.3, 2.4), (7.6, 5.8, 3.8), (6.6, 6.4, 2.2)):
            lathe(c, rock, (x, y, height(x, y) - .3), [(.75, 0), (.55, h * .4), (.62, h * .55), (.35, h * .85), (.08, h)], sides=9, wobble=.2, seed=int(h * 9))
        gl = mat('B8E4FF', rough=.1, glow=.8)
        for x, y in ((8.0, -3.4), (-8.0, -3.8), (-7.3, 3.4)):
            for j in range(5):
                a = R.uniform(-.5, .5)
                z = height(x, y)
                tube(c, gl, [(x + j * .16 - .3, y, z - .1), (x + j * .16 - .3 + a, y, z + R.uniform(.5, 1.1))], .08, .1, sides=5)
            lamp((x, y - .5, height(x, y) + .5), '8FD0FF', 25, coll=c)
    else:
        # Under the violet sky: a gate to nowhere and stars that fell.
        for sgn in (-1, 1):
            lathe(c, violet, (6.9 + sgn * .95, 5.7, height(6.9 + sgn * .95, 5.7) - .2), [(.36, 0), (.3, .3), (.27, 2.7), (.38, 2.9)], sides=12)
        tube(c, violet, [(5.95, 5.7, height(5.95, 5.7) + 2.6), (6.9, 5.7, height(6.9, 5.7) + 3.7), (7.85, 5.7, height(7.85, 5.7) + 2.6)], .24)
        st = mat('FFE9A6', glow=3, vary=0)
        for x, y, k in ((-7.6, 5.0, .34), (-6.5, 5.8, .22), (-8.0, -3.5, .3), (7.9, -4.2, .26), (4.9, 6.6, .18)):
            ball(c, st, (x, y, height(x, y) + k * .6), k, detail=1)
            lamp((x, y - .5, height(x, y) + .6), 'FFD98A', 22, coll=c)
        rocks(-8.4, 3.0, 1.2)
    for i in range(70):                                          # pebbles
        x, y = R.uniform(-9, 9), R.uniform(-8, 8)
        ball(c, rock, (x, y, height(x, y)), R.uniform(.03, .1), (1, 1, .6), detail=2)

    img, mist = render('dunes_' + name, [c], [c])
    x, y = grid(img.shape)
    # The farther ridge drowns in warm haze; the foot stays rich.
    col = np.broadcast_to(np.array(srgb(haze)), img.shape[:2] + (3,))
    f = fog(img, np.clip(mist, 0, 1) ** 1.4 * .62, col)
    save('dunes_' + name, bloom(f, .97, 12, .4), quality=84, width=1000)


def sky():
    """The sky of the desert, with a sun as big as a hill, and an hourglass
    that someone must have forgotten there."""
    kit.H = 900
    s = reset()
    s.render.resolution_x, s.render.resolution_y = int(BW * (.5 if Q <= 1 else 1)), int(kit.H * (.5 if Q <= 1 else 1))
    c = coll('far')
    cam = camera((0, -15.5, 6), (0, 24.5, 9.2), 34, mist=(20, 95))
    cam.data.sensor_fit = 'HORIZONTAL'
    sun((.4, -.8, -.3), 'FFC08A', 1.2, soft=.2)
    ambient('E07AA8', .7)
    R = random.Random(2)
    mesa = mat('B0607E', rough=1, top='F09A86', scale=.3, bump=.3)
    for i in range(16):
        x, y = R.uniform(-34, 34), R.uniform(40, 70)
        h, k = R.uniform(2.5, 8), R.uniform(2, 5)
        lathe(c, mesa, (x, y, 1), [(k * 1.35, 0), (k * 1.1, h * .45), (k, h * .5), (k * .92, h), (k * .8, h * 1.02)], sides=11, wobble=.12, seed=i)
    ground(c, mat('D9837C', rough=1, top='FFB88C'), lambda x, y: 2.2 + 1.7 * math.sin(x * .12 + y * .1) + 1.2 * fbm(x, y, .08, 3), x=(-45, 45), y=(-13, 80), step=.7)
    # The great hourglass.
    gx, gy = -5.2, 40
    br = mat('9A5A6E', rough=.5, top='FFCF8A')
    gl = mat('FFD9C0', rough=.15, glow=.35)
    sd = mat('FFC25E', glow=.7)
    for z in (4.2, 15.2):
        lathe(c, br, (gx, gy, z), [(3.4, 0), (3.6, .3), (3.6, .8), (3.2, 1.1)], sides=28)
    for a in range(5):
        an = a * 1.2566 + .3
        tube(c, br, [(gx + math.cos(an) * 3.1, gy + math.sin(an) * 3.1, 5), (gx + math.cos(an) * 3.1, gy + math.sin(an) * 3.1, 15.6)], .22)
    lathe(c, gl, (gx, gy, 0), [(2.4, 5.3), (2.6, 6.6), (2.0, 8.6), (.45, 10.1), (.45, 10.5), (2.0, 12), (2.6, 14), (2.4, 15.2)], sides=28)
    lathe(c, sd, (gx, gy - .3, 0), [(2.6, 5.4), (2.55, 6.2), (.3, 7.9)], sides=28)
    a, ma = render('dunes_far', [c], [c])
    x, y = grid(a.shape)
    W_, H_ = kit.W, kit.H
    X, Y = x * W_, y * H_
    col = ramp(y, [(0, '4A2F86'), (.16, '7E439A'), (.34, 'CE5C92'), (.48, 'FF8672'), (.60, 'FFBA70'), (.70, 'FFE0A0'), (1, 'FFC890')])
    sx, sy, sr = 800, 545, 118
    d = np.hypot(X - sx, Y - sy)
    col = col + (np.exp(-(d / 400) ** 2) * .5)[..., None] * np.array(srgb('FFC27A')) + (np.exp(-(d / 175) ** 2) * .35)[..., None] * np.array(srgb('FFF0C8'))
    disc = np.clip((sr - d) / 2, 0, 1)[..., None]
    col = col * (1 - disc) + disc * (np.array(srgb('FFF4CF')) * 1.02)
    from PIL import Image
    h, w = x.shape

    def n_(nx, ny, seed):
        q = np.random.default_rng(seed).random((ny, nx))
        return np.array(Image.fromarray((q * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255.
    # Streaks of cloud, lit from below.
    st = .5 * n_(5, 44, 1) + .3 * n_(11, 90, 2) + .2 * n_(26, 160, 3)
    st = np.clip(st * 2.6 - 1.28, 0, 1) * np.exp(-((y - .33) / .18) ** 2)
    col = col * (1 - .75 * st[..., None]) + .75 * st[..., None] * ramp(y, [(0, 'B07AC8'), (.3, 'FFA9A0'), (.52, 'FFE0A8')])
    r = np.random.default_rng(4)
    stars = np.zeros((h, w, 3))
    for _ in range(int(260 * w / W_)):
        stars[int(r.random() ** 1.4 * .2 * h), int(r.random() * w)] += r.random() ** 3 * 2 + .2
    col = col + blur(stars, .8 * w / W_) * 4 * np.clip(1 - y / .2, 0, 1)[..., None]
    haze = ramp(y, [(0, 'C05C98'), (.45, 'FF9078'), (.66, 'FFC488'), (1, 'FFB878')])
    f = fog(a, np.clip(.16 + .6 * ma, 0, .74), haze)
    back = over(f, np.concatenate([col, np.ones_like(y)[..., None]], -1))
    # It lies over the map and melts into the nearest dunes.
    m = 1 - np.clip((y - .72) / .26, 0, 1) ** 1.5
    save('dunes_sky', back[..., :4] * m[..., None], quality=86, width=1000)


for n, name in enumerate(NAMES):
    if name in only:
        strip(n, name)
if 'sky' in only:
    sky()
