"""The harbour's boats and dock, the dream boat, its cove, and three small
things of the town (1.9). A boat lies along x, its bow to the right."""
from landmarks import *


def hull(e, L, W, H, mat, trim, deck, up=.45, planks=0):
    "a round paper hull with a rim that rises to both ends"
    def half(t): return W * (1 - abs(t) ** 2.6) ** .75 + .02
    def rim_z(t): return H + up * abs(t) ** 2.2

    def side(u, v):
        t, a = 2 * u - 1, math.pi * v
        k = 1 - .42 * math.sin(a) ** 1.3
        return L * t * k, -half(t) * math.cos(a) * (1 - .1 * math.sin(a)), rim_z(t) * (1 - math.sin(a) ** .7)
    grid(side, 48, 24, mat, par=e)
    for v in (.16, .3):  # ribs of brass wire along the side we see
        tube([side(j / 24, v) for j in range(1, 24)], .016, trim, par=e)
    grid(lambda u, v: (L * (2 * u - 1) * .97, half(2 * u - 1) * (2 * v - 1) * .94, rim_z(2 * u - 1) - .1), 48, 4, deck, par=e)
    for s in (-1, 1):
        tube([(L * t, s * half(t), rim_z(t)) for t in (j / 14 - 1 for j in range(29))], .05, trim, par=e)
    return half, rim_z


def sail(e, x, z0, z1, w0, w1, cols, f, y=0, tilt=0):
    "a puffed paper sail with battens, a colour to each field"
    n = len(cols)
    q = empty((x, y, 0), (0, 0, tilt), e)
    for i, c in enumerate(cols):
        a, b = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n

        def g(u, v, a=a, b=b):
            z = a + (b - a) * v
            k = (z - z0) / (z1 - z0)
            w = w0 + (w1 - w0) * k
            return w * (u - .5), -.34 * math.sin(math.pi * u) - .1 * math.sin(math.pi * v), z
        grid(g, 20, 10, P(c, .75), thick=.03, par=q)
    for i in range(n + 1):
        k = i / n
        w = w0 + (w1 - w0) * k
        tube([(w * (u / 12 - .5), -.34 * math.sin(math.pi * u / 12) - .02, z0 + (z1 - z0) * k) for u in range(13)], .026, f, par=q)
    return q


def post_star(e, x, y, z, s, lit=True):
    pixels('star', s, (x, y, z), M(0xFFE9A8, .5, 2 if lit else .1, 0xFFC94D), par=e, depth=s / 5)


def dream_boat(e=None, moonlit=True):
    f = brass()
    e = e or empty((0, 0, 0), (0, 0, 10))
    half, rz = hull(e, 1.35, .56, .62, P((0x6E5BE8, 0x5A48F0), .4), f, wood(0xB8785A))
    for s in (-1, 1):  # curled ends, each with a lantern
        tube([(s * 1.33, 0, 1.0), (s * 1.6, 0, 1.2), (s * 1.66, 0, 1.55), (s * 1.45, 0, 1.72), (s * 1.32, 0, 1.58)], .075, P((0x8E78F5, 0x7058F0), .4), par=e, radii=[1.3, 1.1, .9, .7, .5])
        lamp(.13, .24, pale(1.7), f, (s * 1.32, 0, 1.36), par=e, w=.012)
    cyl(.06, .05, 2.7, wood(0xB06A4C), (0, 0, 1.85), bevel=.01, par=e)
    sail(e, 0, 1.12, 2.92, 1.75, 1.15, (CORAL, GOLDEN, ROSE, SKY_, LILAC), f, y=-.08)
    for x, z, w in ((-.4, 1.36, .24), (.36, 1.72, .22), (-.26, 2.1, .22), (.28, 2.44, .2)):
        pixels('star', w, (x, -.5, z), M(0xFFF6DC, .6, 1.0, WARM), par=e, depth=.04)
    for k in range(7):
        sph(.045, M(0xFFE9BC, .6, 1.6, WARM), (-.78 + .26 * k, -.5, .78), par=e)
    q = empty((.02, 0, 3.3), (0, 26, 0), e)
    plate(moonpts(.27), .1, M(0xFFEBB8, .5, 1.4, 0xFFD27A), bevel=.04, par=q)
    sph(.2, P(ROSE, .5), (-.72, -.1, .72), sc=(1.4, .8, .6), par=e)
    return e


def wreck(e=None):
    f = M(0x8A7AA8, .7)
    e = e or empty((0, 0, .1), (0, 14, 10))
    hull(e, 1.35, .56, .62, M(0x6E66A8, .8, .05), f, wood(0x7C5C6C))
    for s in (-1, 1):
        tube([(s * 1.33, 0, 1.0), (s * 1.6, 0, 1.2), (s * 1.66, 0, 1.55), (s * 1.45, 0, 1.72)], .075, M(0x857CC0, .8, .05), par=e, radii=[1.3, 1.1, .9, .6])
    cyl(.07, .06, .8, wood(0x7C5C6C), (0, 0, .95), bevel=.01, par=e)
    tube([(.1, -.1, .95), (-.95, -.2, 1.55)], .05, wood(0x7C5C6C), par=e)
    plate([(-.5, 0), (.45, 0), (.3, -.32), (.1, -.14), (-.1, -.4), (-.3, -.16)], .03, M(0xA79BD6, .8, .1), (-.35, -.18, 1.24), bevel=.01, rot=(0, 28, 0), par=e)
    for a, b in ((-.7, .3), (.25, .26), (.6, .42)):
        plate([(-.14, 0), (.16, .03), (.12, .16), (-.12, .15)], .04, wood(0xA98470), (a, -.56, b), bevel=.01, rot=(24, 12, 0), par=e)
    lamp(.13, .24, pale(1.6), brass(), (1.1, -.2, .98), par=e, w=.012)
    return e


def seaweed(at):
    for x, y, h in at:
        tube([(x, y, 0), (x + .07, y, h * .5), (x - .03, y, h)], .04, M(0x5CC4B0, .7, .2, 0x3FA898), radii=[1.2, 1, .3])


def cloudbank(rx, ry, n, r, seed=2, dip=0):
    c, d = M(0xE4DBFF, .95, .15, 0xC3B0FF), M(0xF6E4F6, .95, .15, 0xF0C4E8)
    rnd = random.Random(seed)
    for i in range(n):
        a = TAU * i / n
        k = r * rnd.uniform(.85, 1.15)
        sph(k, c if i % 3 else d, (rx * math.cos(a), ry * math.sin(a), k * .2 - dip), sc=(1.25, 1, .62))


def cove(whole):
    cyl(1, 1, .06, M(0x8FC4FF, .12, .55, 0x5CA8FF, coat=.8), (0, 0, .03), sc=(1.75, 1.35, 1), bevel=0)
    for r, y in ((.5, -.75), (.36, -.98), (.3, .85)):
        tube([(-r + 2 * r * i / 8 + (.5 if y > 0 else -.55), y, .075 + .0 * i) for i in range(9)], .014, M(0xFFFFFF, .5, .9, 0xDFF2FF))
    cloudbank(1.85, 1.45, 22, .42)
    if whole:
        e = empty((0, .1, .02), (0, 0, 10), sc=.72)
        dream_boat(e)
        w = wood(0x9A6250)
        p = empty((1.35, -.75, 0), (0, 0, 36))
        for i in range(5):
            box(.2, .5, .07, w, (.42 - .22 * i, 0, .3), bevel=.02, par=p)
        for x in (.5, -.48):
            for y in (-.26, .26):
                cyl(.045, .045, .62, w, (x, y, .24), bevel=.01, par=p)
        lamp(.13, .24, pale(1.7), brass(), (1.02, -1.18, .72), w=.012)
        post_star(empty((-1.55, -.85, .42), (0, 0, 12)), 0, 0, 0, .26)
    else:
        e = empty((-.12, .15, .1), (0, 14, 10), sc=.72)
        wreck(e)
        cloudbank(.75, .36, 9, .2, 5)
        seaweed(((-1.0, -.35, .6), (-.6, -.5, .45), (.95, -.3, .5)))
        sign(.55, -.95, .75)


def sign(x=0, y=0, k=1.0):
    w = wood(0xA9654A)
    e = empty((x, y, 0), (0, 0, 14), sc=k)
    cyl(.065, .075, 1.1, w, (0, .06, .55), bevel=.02, par=e)
    b = empty((0, 0, 1.12), (0, -6, 0), e)
    plate(slab_(.92, .72, .12), .1, P(LILAC, .5), bevel=.03, par=b)
    for r in (slab_(.94, .74, .12),):
        tube([(a, -.07, z) for a, z in r[::2]], .03, brass(), cyc=True, par=b)
    m = M(0xFFF3CF, .5, 1.5, WARM)
    tube([(-.15, -.1, .1), (-.1, -.1, .2), (.04, -.1, .22), (.14, -.1, .12), (.06, -.1, .0), (0, -.1, -.08)], .045, m, par=b)
    sph(.055, m, (0, -.1, -.21), par=b)


def slab_(w, h, r, n=6):
    q = []
    for sx, sy, a in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        q += [(sx * (w / 2 - r) + r * math.cos(R(a + 90 * i / n)), sy * (h / 2 - r) + r * math.sin(R(a + 90 * i / n))) for i in range(n + 1)]
    return q


def mist_sign():
    sign()
    cloudbank(.3, .16, 6, .16, 3)


def harbour_boat():
    f = brass()
    e = empty((0, 0, 0), (0, 0, 62))
    hull(e, 1.1, .42, .46, P(CORAL, .45), f, wood(0xC08A68), up=.3)
    cyl(.045, .035, 2.1, wood(0xB06A4C), (.05, 0, 1.4), bevel=.01, par=e)
    sail(e, .05, .85, 2.3, 1.15, .6, ((0xFFF0D4, 0xFFD9A0), CORAL, (0xFFF0D4, 0xFFD9A0)), f, y=-.05, tilt=-46)
    lamp(.12, .22, pale(1.7), f, (-.95, 0, 1.0), par=e, w=.012)


def harbour_boat_small():
    f = brass()
    e = empty((0, 0, 0), (0, 0, 14))
    hull(e, 1.0, .4, .4, P(SKY_, .45), f, wood(0xC08A68), up=.24)
    for x in (-.35, .25):
        box(.16, .72, .06, wood(0xA9654A), (x, 0, .42), bevel=.02, par=e)
    tube([(-.7, -.5, .75), (.35, .3, .5)], .03, wood(0xB06A4C), par=e)
    tube([(.93, 0, .6), (.93, 0, 1.02)], .025, f, par=e)
    lamp(.13, .24, pale(1.7), f, (.93, 0, 1.14), par=e, w=.012)


def harbour_dock():
    w, d = wood(0xA9654A), wood(0x8A5044)
    e = empty((0, 0, 0), (0, 0, 0))
    n = 15
    for i in range(n):
        box(.23, .98, .09, w if i % 3 else d, (-1.72 + 3.44 * i / (n - 1), 0, .5), bevel=.025, par=e)
    for y in (-.42, .42):
        box(3.6, .1, .1, d, (0, y, .42), bevel=.02, par=e)
        for k, x in enumerate((-1.6, -.53, .53, 1.6)):
            cyl(.08, .09, 1.25, d, (x, y * 1.18, .22), bevel=.02, par=e)
            if y < 0:
                tor(.09, .03, brass(), (x, y * 1.18, .78), par=e)
    string((-1.6, .5, 1.5), (1.6, .5, 1.5), n=9, sag=.3)
    for x in (-1.6, 1.6):
        cyl(.045, .045, 1.05, d, (x, .5, 1.0), bevel=.01, par=e)
        lamp(.15, .28, pale(1.6), brass(), (x, .5, 1.66), par=e, w=.012)
    tor(.17, .055, M(0xFF8F7C, .6, .2, 0xF2685A), (-1.05, -.25, .6), par=e)
    lamp(.2, .3, P(LAGOON, .6), brass(), (.95, -.2, .72), par=e, w=.014)


def merchant_cart():
    f = brass()
    e = empty((0, 0, 0), (0, 0, -24))
    box(1.5, .84, .36, P((0x6E5BE8, 0x5A48F0), .4), (0, 0, .62), bevel=.07, par=e)
    box(1.58, .92, .08, f, (0, 0, .8), bevel=.03, par=e)
    cols = (CORAL, (0xFFF0D4, 0xFFD9A0))
    n = 6
    for i in range(n):
        g = lambda u, v, i=i: (-.76 + 1.52 * (i + u) / n, -.47 * math.cos(math.pi * v) * (1 + .05 * math.sin(math.pi * u)), .82 + .82 * math.sin(math.pi * v) ** .8 * (1 + .05 * math.sin(math.pi * u)))
        grid(g, 6, 24, P(cols[i % 2], .7), thick=.03, par=e)
    for i in range(n + 1):
        x = -.76 + 1.52 * i / n
        tube([(x, -.48 * math.cos(math.pi * j / 14), .82 + .83 * math.sin(math.pi * j / 14) ** .8) for j in range(15)], .025, f, par=e)
    for x in (-.52, .52):
        for y in (-.5, .5):
            tor(.31, .05, f, (x, y, .33), rot=(90, 0, 0), par=e)
            sph(.08, f, (x, y * 1.04, .33), par=e)
            for k in range(3):
                tube([(x - .29 * math.cos(R(60 * k)), y, .33 - .29 * math.sin(R(60 * k))), (x + .29 * math.cos(R(60 * k)), y, .33 + .29 * math.sin(R(60 * k)))], .022, f, par=e)
    for y in (-.28, .28):
        tube([(.74, y, .55), (1.35, y, .3)], .035, wood(0xB06A4C), par=e)
    for x, y, c in ((.86, -.16, LAGOON), (.88, .14, ROSE)):
        lamp(.15, .26, P(c, .8), f, (x, y, 1.0), par=e, w=.012)
    lamp(.16, .3, pale(1.7), f, (-.62, -.62, 1.0), par=e, w=.012)
    pixels('star', .3, (0, -.52, 1.0), M(0xFFF0C4, .5, 1.4, WARM), par=e, depth=.05)


def opening_lantern():
    f = brass()
    plinth(.5, .16)
    cyl(.1, .13, 1.35, P((0x6E5BE8, 0x5A48F0), .35), (0, 0, .82), bevel=.03)
    for z in (.32, .85, 1.42):
        tor(.13, .035, f, (0, 0, z))
    lamp(.46, .86, paper(0xFFE3A0, 1.3, 0xFFBE50), f, (0, 0, 1.98), ribs=10, w=.02)
    roof(.52, .3, P(CORAL, .5), 2.36, ribs=8, up=.1, top=.2, frame=f)
    pixels('star', .36, (0, 0, 2.7), M(0xFFE9A8, .5, 2.4, 0xFFC94D), depth=.08, rot=(0, 0, 12))
    pixels('moth', .34, (0, -.5, 1.84), M(0x5A3A9A, .8), depth=.03, rot=(0, 0, 12))
    for s in (-1, 1):
        string((s * .1, 0, 1.36), (s * .85, -.1, 1.55), n=4, sag=.12, s=.06)
    for s in (-1, 1):
        small_lamp(s * .85, -.1, 1.5, .1)


def jobs(job):
    k = dict(pool=0, samples=32)
    job('dream_boat', folder='islands', group='islands', width=526, size=(4.4, 4.6), mid=1.7, az=-84, shadow=0, **k)(dream_boat)
    job('dream_boat_wreck', folder='islands', group='islands', width=538, size=(4.4, 3.8), mid=.8, az=-84, shadow=0, **k)(lambda: (wreck(), cloudbank(1.0, .5, 11, .3, 4), seaweed(((-1.1, -.55, .7), (.8, -.5, .55)))))
    job('cove_pier', folder='islands', group='islands', width=802, size=(5.2, 4.6), mid=1.0, az=-84, mppu=200, shadow=.4, **k)(lambda: cove(True))
    job('cove_wreck', folder='islands', group='islands', width=803, size=(5.2, 4), mid=.6, az=-84, mppu=200, shadow=.4, **k)(lambda: cove(False))
    job('harbour_boat', folder='harbour', group='prop', width=190, size=(3.4, 4.2), mid=1.3, az=-84, shadow=0, **k)(harbour_boat)
    job('harbour_boat_small', folder='harbour', group='prop', width=283, size=(3.2, 2.6), mid=.5, az=-84, shadow=0, **k)(harbour_boat_small)
    job('harbour_dock', folder='harbour', group='prop', width=797, size=(4.6, 3.6), mid=.8, az=-84, shadow=0, **k)(harbour_dock)
    job('moment_merchant_cart', folder='moments', group='moment', width=436, size=(4.6, 3.4), mid=.8, az=-70, **k)(merchant_cart)
    job('mist_sign', folder='props', group='prop', width=300, size=(3, 2.8), mid=.7, az=-78, **k)(mist_sign)
    job('opening_lantern', folder='islands', group='islands', width=300, size=(3, 4.4), mid=1.5, az=-84, mppu=200, shadow=0, **k)(opening_lantern)
