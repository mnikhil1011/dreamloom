"""The first island's buildings as paper lanterns.

  bl/bin/python tool/blender/build.py REGEX [draft | FOLDER]

draft renders quickly into the game; a folder gets quick pictures only.

Names, anchors and layers are what the game already uses, so a new
picture needs no code."""
import os, re, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import *
from paper import *
import sprite

JOBS = {}
DONE = set()


def job(name, **k):
    def add(f):
        JOBS[name] = (f, k)
        return f
    return add


# ---------------------------------------------------------------- Moon Well
WELL = [  # bowl radius, height, moon, tone of the paper, its light
    (1.02, .82, .5, 0x7FB2EA, 0x4E93F0),
    (1.12, .95, .6, 0x74ABEA, 0x4A8FF0),
    (1.2, 1.05, .7, 0x6AA3EA, 0x458AF2),
    (1.3, 1.1, .82, 0x639CEC, 0x4486F5),
    (1.36, 1.15, .95, 0x6795F0, 0x4A80F8),
    (1.4, 1.2, 1.02, 0x7088F0, 0x5A78FA),
    (1.45, 1.2, 1.1, 0x7C84F2, 0x6A74FF),
]


def well_crank_at(t):
    r = WELL[t - 1][0]
    return (-r * 1.02, -.55, .55 + .1 * t * .5)


def well(t):
    r, h, mr, tone, shine = WELL[t - 1]
    br = brass() if t < 6 else silver()
    blue = paper(tone, .8, shine)
    base = .16
    if t >= 4:  # a second basin under the first
        plinth(r * 1.3, .3, mat=M(0x6C62B4, .6, coat=.2), trim=br)
        shell([(r * 1.24, .3), (r * 1.27, .4), (r * 1.2, .42), (r * 1.18, .33), (.1, .33)], M(0x8E86D6, .5, coat=.3))
        cyl(r * 1.17, r * 1.17, .03, M(0xBFE4FF, .15, 1.0, 0x7CC4FF), (0, 0, .345), bevel=0)
        base = .3
    else:
        plinth(r * 1.1, .15, mat=M([0x8A5A52, 0x5B5490, 0x5B5490][t - 1], .7), trim=br)
    z = base + h / 2 + .02
    n = 10 if t < 3 else 12
    lamp(r, h, blue, br, (0, 0, z), ribs=n, pw=2.6, cap=False, w=.028 if t > 1 else .034)
    tor(r * .7, .085, br, (0, 0, z + h * .47))
    top = z + h * .47
    cyl(r * .68, r * .68, .05, M(0xBFE6FF, .12, .9, 0x6FC0FF), (0, 0, top), bevel=0)
    for i, q in enumerate((.5, .32)):
        tor(r * q, .012, M(0xFFFFFF, .4, 2.6, 0xE4F6FF), (0, 0, top + .03))
    light('POINT', (0, 0, top + .5), 9, 0x9AD8FF, .4)
    if t < 3:  # the first wells: a little roof, a rope and a paper pail
        f = br if t > 1 else wood(0x9A6148)
        zr = top + 1.12 + .1 * t
        for q in (-1, 1):
            tube([(q * r * .84, .12, base + .2), (q * r * .9, .12, top + .2), (q * r * .8, .08, zr + .05)], .07, f)
            sph(.09, f, (q * r * .84, .12, base + .22))
        tube([(-r * .86, .1, top + .52), (r * .86, .1, top + .52)], .045, f)
        for k in range(5):
            tor(.075, .02, M(0xF2DDB8, .8), (-.1 + .05 * k, .1, top + .52), rot=(0, 90, 0))
        tube([(0, .05, top + .46), (0, 0, top + .2)], .012, M(0xF2DDB8, .8))
        lamp(.17, .24, pale(), f, (0, 0, top + .12), ribs=8, w=.014)
        if t > 1:
            roof(r * 1.12, .3, paper(0x6A8FF0, .5, 0x4A78F0), zr - .12, ribs=8, up=.1, top=.62, frame=f, fringe=pale(.9))
            zr += .2
        roof(r * (1.12 if t == 1 else .74), .5, paper(0x6A8FF0, .5, 0x4A78F0), zr - .12, ribs=8, up=.12, top=.16, frame=f, motif='star', fringe=pale(.9))
        moon(0, 0, zr + .62, .26 + .03 * t, em=.8, tilt=28)
        for q in (-1, 1)[2 - t:]:
            small_lamp(q * r * .72, -r * .78, top + .74, .12, glow=1.2, hang=.2)
    else:
        # The arm that carries the moon lantern.
        sx, H = r * .86, top + .35 + mr * 2.1
        arm = [(sx, .3, .1), (sx + .2, .32, top * .9), (sx + .05, .24, H * .8), (sx * .45, .1, H), (-.14, 0, H - .06), (-.26, 0, H - .3)]
        tube(arm, .075 if t > 1 else .085, br if t > 1 else wood(0x9A6148), radii=[1.5, 1.15, 1, .9, .75, .6])
        sph(.12, br, (sx, .3, .18))
        if True:  # a scroll and two more lanterns along the arm
            tube([(sx + .18, .32, top * .95), (sx + .55, .3, top + .25), (sx + .6, .28, top - .02), (sx + .42, .28, top - .02)], .035, br)
            small_lamp(sx + .5, .2, top - .34, .15)
        moon(-.22, 0, top + .28 + mr, mr, em=.55, tilt=28)
        light('POINT', (-.5, -.9, top + mr), 16, 0xFFD28A, .4)
    # Pails of moonlight, waiting to go to the looms.
    pails = [(-.72, -1.0, .24), (.86, -.95, .2), (-1.12, -.5, .19), (1.18, -.45, .2)][:1 + (t > 1) + (t > 3)]
    for x, y, s in pails:
        k = r * 1.13 if t < 4 else r * 1.3
        d = math.hypot(x, y)
        x, y = x / d * k, y / d * k
        lamp(s, s * 1.6, pale(), br, (x, y, s * .85), ribs=8, w=.015)
        tube([(x - s * .42, y, s * 1.6), (x, y, s * 2.4), (x + s * .42, y, s * 1.6)], .016, br)
        light('POINT', (x, y - .35, s), 3, WARM, .15)
    for i in range(4 + t):  # drops of light, some of them square
        a = i * 2.1
        q = r * .5
        s = .035 + .012 * (i % 3)
        m = M(0xFFF6DA, .5, 4, 0xFFE2A0) if i % 2 else M(0xE8F8FF, .5, 4, 0xB8E8FF)
        box(s * 1.6, s * 1.6, s * 1.6, m, (q * math.sin(a), .5 * q * math.cos(a), top + .16 + .14 * i), rot=(0, 0, 20), bevel=.004)
    if t == 1:
        for a in (200, 250, 300, 340):
            pot(1.3 * math.cos(R(a)), 1.3 * math.sin(R(a)), .1, col=0xB99CF0, seed=a)
    if t >= 4:  # paper lilies on the lower water
        for a in (215, 262, 318, 350):
            x, y = r * 1.09 * math.cos(R(a)), r * 1.09 * math.sin(R(a))
            for k in range(6):
                sph(.075, M(0xFBC4DA, .7, .5, 0xF7A0C4), (x + .06 * math.cos(TAU * k / 6), y + .06 * math.sin(TAU * k / 6), .4), sc=(1, .6, .7), rot=(0, 0, 60 * k))
            sph(.045, M(0xFFF0C0, .5, 3, WARM), (x, y, .44))
    if t >= 5:  # stars riding a ring round the moon
        c = Vector((-.22, 0, top + .28 + mr))
        k = 7
        pts = []
        for i in range(32):
            a = TAU * i / 32
            pts.append(c + Vector((math.cos(a) * mr * 1.5, math.sin(a) * mr * 1.5, math.sin(a) * .25 + math.cos(a) * .2)))
        tube(pts, .018, br, cyc=True)
        for i in range(k):
            p = pts[int(32 * i / k + 2) % 32]
            pixel_star(p.x, p.y, p.z - .1, .2)
    if t >= 6:
        for s in (-1, 1):
            tube([(s * r * 1.15, .35, .3), (s * r * 1.32, .3, 1.2), (s * r * 1.2, .2, 1.9)], .05, br)
            small_lamp(s * r * 1.2, .16, 1.62, .2, mat=paper(0xC9B6FF, 1.3, 0xA58AFF))
    if t >= 7:
        crown(top + .28 + mr * 1.86, .28, x=-.4, y=0)


def well_crank(t):
    "a little paper windmill that helps turn the water"
    x, y, z = well_crank_at(t)
    p = empty((x, y, z), FACE)
    s = .3 + .03 * t
    br = brass() if t < 6 else silver()
    for k in range(6):
        q = empty((0, 0, 0), (0, 60 * k, 0), p)
        c = [0xF6B8CB, 0xFFF0CF][k % 2]
        plate([(0, 0), (s * .16, s * .35), (s * .5, s * .92), (0, s)], .015, M(c, .7, .3, c), (0, -.02 * (k % 2), 0), bevel=.006, par=q)
    sph(s * .17, br, (0, -.05, 0), par=p)


for _t in range(1, 8):
    job(f'moon_well_t{_t}', folder='showpieces', group='showpiece', width=560 * (1 + .07 * (_t - 1)),
        size=(4.6, 5.2), mid=1.7, pool_at=[(0, -.2, 1.75 + .04 * _t)], pool_col=(150, 190, 255))(lambda t=_t: well(t))
    job(f'moon_well_t{_t}_crank', folder='showpieces', group='showpiece', like=f'moon_well_t{_t}',
        size=(4.6, 5.2), mid=1.7, pool=0, shadow=0, pivot=well_crank_at(_t), glow=.3)(lambda t=_t: well_crank(t))


# ------------------------------------------------------------ Loom workshop
def skein(x, y, z, r, turn=0):
    "a fat ball of dream thread, in the loom's colour"
    m = dyed(0xF2ECF6, .2)
    sph(r * .95, dyed(0xA898B8), (x, y, z))
    for k in range(16):
        a = (k * 53 % 180, k * 37 % 180, k * 71 % 180)
        tor(r * .955, r * .062, m if k % 3 else dyed(), (x, y, z), rot=a, n=40, m=8)


def loom_window(w, h, x, y, z, turn):
    "the big front window: lit threads and the cloth being woven"
    p = empty((x, y, z), (0, 0, turn))
    plate([(a * 1.13, b * 1.07 - .03) for a, b in archpts(w, h, top=.8)], .1, brass(), (0, .01, 0), bevel=.035, par=p)
    plate(archpts(w, h, top=.8), .04, M(0xFFE3AC, .8, 1.1, 0xFFB954), (0, -.05, 0), bevel=.006, par=p)
    n = 9
    for i in range(1, n):
        xx = -w / 2 + w * i / n
        top = h - w / 2 * .8 + w / 2 * .8 * math.sqrt(max(0, 1 - (2 * xx / w) ** 2))
        box(.014, .014, top - .05, M(0xA65E7E, .7), (xx, -.085, top / 2), bevel=.002, par=p)
    # woven so far: rows of pixels in the loom's colour
    s = w / 9
    for j in range(3):
        for i in range(9):
            if (i + j) % 3 != 2 or j == 0:
                box(s * .92, .03, s * .8, tinted(.5), (-w / 2 + s * (i + .5), -.1, .06 + s * .85 * (j + .4)), bevel=.008, par=p)
    # the cloth runs out over the sill
    cl = lambda a, b: grid(lambda u, v: (w * .32 * ((a + (b - a) * u) * 2 - 1), -.1 - .46 * v - .02 * math.sin(v * 9), .12 - .21 * min(1, v * 2.1) ** 1.4), 2, 24, None, thick=.035, par=p)
    for a, b, m in ((0, .12, dyed()), (.12, .3, dyed(0xF6F0FA, .2)), (.3, .42, dyed()), (.42, .58, M(0xFFF3D8, .8, .3, WARM)), (.58, .7, dyed()), (.7, .88, dyed(0xF6F0FA, .2)), (.88, 1, dyed())):
        cl(a, b).data.materials.append(m)


LOOM = [  # half width, storeys heights, roof
    (.86, [.86], 1.0), (.88, [.8, .66], 1.02), (.94, [.84, .7], 1.08),
    (.98, [.86, .72, .6], 1.12), (1.02, [.9, .76, .64], 1.18),
    (1.05, [.92, .78, .66], 1.22), (1.08, [.94, .8, .68], 1.26)]


def loom_wheel_at(t):
    r = LOOM[t - 1][0]
    return (r * 1.3, -r * .62, .52 + .035 * t)


def loom(t):
    r, st, rr = LOOM[t - 1]
    f = brass() if t < 6 else silver()
    skin = [(0xF2D6B8, 0xF0B078), (0xF1CDBB, 0xF0A07C), (0xEFC3C0, 0xEE9088), (0xEBBBD0, 0xE98AB0),
            (0xDDBBEA, 0xC58AEE), (0xC4BCF4, 0x9A8CF8), (0xCDBDF8, 0xA88CFF)][t - 1]
    body = paper(skin[0], .42, skin[1])
    sq = 5
    plinth(r * 1.16, .16, sq=sq, mat=M([0x8A5A52, 0x6A548E, 0x6A548E, 0x5F54A0, 0x5F54A0, 0x5058B0, 0x5058B0][t - 1], .7), trim=f)
    step(0, -r * 1.32, .8, .3)
    z = .16
    for i, h in enumerate(st):
        q = r * (1 - .16 * i)
        wall(q, z, z + h, body, sq=sq, ribs=4, frame=f, bulge=.05, w=.036)
        if i == 0:
            loom_window(r * 1.12, h * .84, 0, -q * 1.02, z + .02, 0)
            for a in (0,):
                (x, y), tu = on_wall(q * 1.03, a, sq)
                lattice(r * .5, h * .5, x, y, z + h * .3, tu, nx=3, nz=3, who='spool')
        else:
            for a, who in ((-90, 'cat' if i == 1 else 'moth'), (0, 'sleeper')):
                (x, y), tu = on_wall(q * 1.03, a, sq)
                if a == -90:
                    for s in (-1, 1) if t >= 3 else (0,):
                        lattice(q * .5, h * .52, x + s * q * .42, y, z + h * .22, tu, nx=3, nz=3, arch=True, who=who if s <= 0 else None)
                else:
                    lattice(q * .5, h * .5, x, y, z + h * .24, tu, nx=3, nz=3, arch=True, who=who)
            if t >= 3 and i == 1:  # a balcony with flowers
                box(q * 1.7, .2, .05, wood(0x7E5470), (0, -q * 1.1, z + .06), bevel=.02)
                for k in range(6):
                    sph(.075, M([0xF7A8C0, 0xFFE2A0, 0xB99CF0][k % 3], .7, .3, 0xF7A8C0), (-q * .7 + q * .28 * k, -q * 1.18, z + .15))
        z += h
        last = i == len(st) - 1
        hr = .62 + .04 * t if last else .26
        roof(rr * (1 - .15 * i) * 1.1, hr, tinted(), z, sq=4, ribs=8, up=.16, top=.42 if last else .74, frame=f, motif='star' if last else None, fringe=pale(.9))
        # little lanterns at the corners
        c = rr * (1 - .15 * i) * 1.1 * rim(math.pi / 4, 4) * .93
        for a in ((-135, -45, 45) if t >= 2 or last else ()):
            if i == 0 or t >= 4:
                small_lamp(c * math.cos(R(a)), c * math.sin(R(a)), z - .2, .1 + .008 * t, glow=1.2, hang=.14)
        z += hr if last else .2
    # the sign of the trade: a ball of thread on the roof
    q = .3 + .03 * t
    cyl(q * .75, q * .95, .1, f, (0, 0, z + .04), n=32)
    skein(0, 0, z + q * .9 + .05, q)
    tip = z + q * 1.9
    # needles through it
    for s in (-1, 1):
        a = Vector((-s * q * .9, -.1, z + q * .3))
        b = Vector((s * q * 1.35, -.18, z + q * 2.1))
        tube([a, b], .028, f if t > 1 else wood(0xC08A5A))
        sph(.07, M([0xF7A8C0, 0x9FD4FF][s > 0], .4, .4, 0xF7A8C0), b)
    pixel_star(0, -.1, tip + .03, .22 + .02 * t)
    # around the house
    (x, y), tu = on_wall(r * 1.05, 0, sq)
    if t == 1:
        pot(-.98, -1.12, .13, seed=3)
        pot(1.02, -1.2, .1, col=0xFFE2A0, seed=5)
    if t >= 2:
        pot(-r * 1.18, -r * 1.12, .15, seed=3)
        lamp(.17, .3, pale(), f, (-r * .82, -r * 1.42, .17), ribs=8, w=.014)
        light('POINT', (-r * .82, -r * 1.42 - .3, .2), 2, WARM, .1)
    if t >= 3:
        flag(-r * 1.2, -r * .9, .1, 1.5, col=0x7D6BD8, what='spool')
    if t >= 4:
        a = rr * 1.1 * rim(math.pi / 4, 4) * .7
        string((-a, -a, st[0] + .2), (a, -a, st[0] + .2), n=9, sag=.12)
    if t >= 5:  # ribbons of new dreams in the air
        for s in (-1, 1):
            tube([(s * .2, -.1, tip - .1), (s * .9, -.5, tip - .35), (s * 1.3, -.7, tip - 1.1), (s * 1.0, -1.0, tip - 1.7), (s * 1.35, -1.1, tip - 2.2)], .05, tinted(.7), radii=[.3, 1, 1, 1, .2])
    if t >= 6:
        for i in range(7):
            a = i * 2.4
            pixel_star(1.45 * math.cos(a), -.4 + .5 * math.sin(a), 1.2 + i * .42, .12, col=0xE8F4FF, emc=0xB8D8FF)
    if t >= 7:
        crown(tip - .06, .26)


def loom_wheel(t):
    "the spinning wheel at the house's side"
    p = empty(loom_wheel_at(t), FACE)
    s = .34 + .045 * t
    f = brass() if t < 6 else silver()
    wd = wood(0x9A5F4E) if t < 4 else M(0x8E6FD0, .5, coat=.4)
    tor(s, s * .1, wd, (0, 0, 0), rot=(90, 0, 0), par=p)
    tor(s * .88, s * .035, tinted(.9), (0, -s * .08, 0), rot=(90, 0, 0), par=p)
    for k in range(8):
        q = empty((0, 0, 0), (0, 45 * k, 0), p)
        cyl(s * .035, s * .05, s * .8, f, (0, 0, s * .48), n=12, bevel=.004, par=q)
        sph(s * .075, f, (0, 0, s * .62), par=q)
    sph(s * .17, f, (0, -s * .06, 0), par=p)
    plate(starpts(s * .15, s * .07), .02, M(0xFFF0C0, .5, 2.5, WARM), (0, -s * .24, 0), bevel=.004, par=p)


for _t in range(1, 8):
    job(f'loom_workshop_t{_t}', folder='showpieces', group='showpiece', width=540 * (1 + .07 * (_t - 1)), roof=True,
        size=(4.6, 6.6), mid=2.35, pool_at=[(0, -.5, 1.8 + .05 * _t)])(lambda t=_t: loom(t))
    job(f'loom_workshop_t{_t}_wheel', folder='showpieces', group='showpiece', like=f'loom_workshop_t{_t}',
        size=(4.6, 6.6), mid=2.35, pool=0, shadow=0, pivot=loom_wheel_at(_t), glow=.35)(lambda t=_t: loom_wheel(t))


# --------------------------------------------------------------- Dream Post
POST = [(.82, [.9]), (.86, [.86, .62]), (.9, [.9, .7]), (.94, [.92, .74, .6]), (.98, [.95, .78, .64]),
        (1.0, [.98, .8, .66]), (1.03, [1.0, .82, .68])]


def post(t):
    r, st = POST[t - 1]
    f = brass() if t < 6 else silver()
    teal = paper([0x5FC0B4, 0x55BDB4, 0x4CB9B4, 0x45B4B8, 0x44AEBE, 0x5AA8D0, 0x6AA4DA][t - 1], .42,
                 [0x2FA79C, 0x2AA39E, 0x26A0A2, 0x2399A8, 0x2494B4, 0x3A8CCB, 0x4A88D8][t - 1])
    cream = paper(0xFFEBC8, .6, 0xFFC87E)
    plinth(r * 1.22, .16, mat=M([0x8A5A52, 0x4A5C90, 0x4A5C90, 0x46589A, 0x46589A, 0x4858AA, 0x4858AA][t - 1], .7), trim=f)
    step(0, -r * 1.34, .62, .3)
    z = .16
    for i, h in enumerate(st):
        q = r * (1 - .17 * i)
        wall(q, z, z + h, cream if i % 2 == 0 else paper(0xF8D9C8, .5, 0xF7A888), ribs=8, frame=f, bulge=.07, rib=.04, w=.03)
        if i == 0:
            door(0, -q * 1.06, z, 0, w=.42, h=.68, noren=M(0x2F9C98, .8))
            for a in (-35, -145):
                (x, y), tu = on_wall(q * 1.05, a)
                lattice(.3, .36, x, y, z + .28, tu, nx=2, nz=3, arch=True, who='cat' if a == -35 else None)
        elif i == 1:
            if t >= 3:  # the clock that says when the letters leave
                p = empty((0, -q * 1.08, z + h * .5), (0, 0, 0))
                tor(.23, .045, f, (0, 0, 0), rot=(90, 0, 0), par=p)
                cyl(.22, .22, .04, M(0xFFF6DC, .7, 1.5, 0xFFD890), (0, 0, 0), rot=(90, 0, 0), bevel=0, par=p)
                box(.025, .02, .15, ink(), (0, -.035, .06), bevel=.004, par=p)
                box(.025, .02, .11, ink(), (.04, -.035, .0), rot=(0, 80, 0), bevel=.004, par=p)
                sd = (-30, -150)
            else:
                sd = (-90, -25)
            for a in sd:
                (x, y), tu = on_wall(q * 1.05, a)
                lattice(.28, .32, x, y, z + h * .25, tu, nx=2, nz=2, arch=True, who='sleeper' if a == -90 else None)
        else:
            for a in (-90, -30, -150):
                (x, y), tu = on_wall(q * 1.05, a)
                lattice(.24, .32, x, y, z + h * .22, tu, nx=2, nz=2, arch=True)
        z += h
        last = i == len(st) - 1
        hr = .6 + .03 * t if last else .28
        e = r * (1 - .15 * i) * 1.42
        roof(e, hr, teal, z, ribs=8, up=.1, top=.3 if last else .66, frame=f, rib=.07, belly=1.15 if last else 1, motif='heart' if last else None, fringe=pale(.9))
        if last or t >= 4:
            for a in (-157, -112, -67, -22):
                small_lamp(e * .9 * math.cos(R(a)), e * .9 * math.sin(R(a)), z - .16, .085 + .006 * t, glow=.8, hang=.12)
        z += hr if last else .22
    # the big letter that says what this is
    zz = .16 + st[0] + .06
    envelope(0, -r * 1.42, zz + (.02 if len(st) > 1 else .06), .66 + .05 * t, turn=0, tilt=-6, d=.07, em=.5)
    # sky lanterns carry the mail up
    tor(.13, .035, f, (0, 0, z + .03))
    sky = [(0, 0, z + .75, .36 + .02 * t), (-1.12, -.1, z + .1, .25), (1.2, .1, z - .2, .27), (-1.35, .1, z - 1.1, .22), (.85, -.2, z + .95, .2)]
    for i, (x, y, q, s) in enumerate(sky[:1 + (t > 1) + (t > 2) + (t > 3) + (t > 4)]):
        c = [(0xFFE7B4, WARM), (0xF9BFCF, 0xF58FAA), (0xFFE7B4, WARM), (0xBFE8F0, 0x7CCBE8), (0xD9C6FF, 0xB08CFF)][i]
        sky_lamp(x, y, q, s, paper(c[0], .9, c[1]))
        if i == 0:
            tube([(0, 0, z), (.03, 0, z + .16)], .012, f)
        else:
            tube([(x, y, q - s * 1.8), (x * .8, y - .1, q - s * 1.8 - .4), (x * .72, -.3, max(.2, q - 1.5))], .009, ink())
    # the pillar box
    if t >= 2:
        c = M(0xD8506B, .45, .12, 0xD8506B, coat=.5)
        x, y = r * 1.2, -r * 1.12
        cyl(.17, .17, .42, c, (x, y, .25), n=32, bevel=.02)
        sph(.19, c, (x, y, .46), sc=(1, 1, .6))
        box(.2, .05, .035, ink(), (x - .05, y - .16, .38), rot=(0, 0, 0), bevel=.008)
        envelope(x - .03, y - .2, .36, .17, tilt=14, d=.02)
    # parcels and sacks
    for i, (x, y, s, c) in enumerate([(-r * 1.2, -r * 1.05, .26, 0xD8A878), (-r * 1.38, -r * .8, .2, 0xE8C49A), (-r * 1.18, -r * 1.02, .17, 0xF4B6C8)][:1 + (t > 1) + (t > 2)]):
        zq = s / 2 + (.26 if i == 2 else 0)
        box(s, s, s * .9, M(c, .8), (x, y, zq), rot=(0, 0, 12 * i), bevel=.02)
        box(s * 1.02, s * .16, s * .92, M(0xD8506B, .6), (x, y, zq), rot=(0, 0, 12 * i), bevel=.004)
    if t >= 3:  # the chute the parcels slide down
        z2 = .16 + st[0] + .3
        ch = [(-r * .7, -.3, z2 + .1), (-r * 1.15, -.42, z2 + .02), (-r * 1.5, -.6, z2 - .45), (-r * 1.52, -.78, .55), (-r * 1.42, -.95, .4)]
        tube(ch, .15, paper(0xFFE3B0, .7, 0xFFC070))
        tor(.16, .035, f, ch[4], rot=(50, 0, 20))
        tor(.16, .035, f, ch[1], rot=(0, 80, 0))
    if t >= 4:
        flag(-r * 1.25, -r * .35, .1, 1.7, col=0xE77A6B, what='letter')
    if t >= 6:
        for i in range(8):
            a = i * 2.2
            pixel_star(1.5 * math.cos(a), -.3 + .4 * math.sin(a), 1.1 + i * .42, .12, col=0xE8F4FF, emc=0xB8D8FF)
    if t >= 7:
        crown(z + .75 + .36 + .1, .24)


for _t in range(1, 8):
    job(f'dream_post_t{_t}', folder='showpieces', group='showpiece', width=580 * (1 + .07 * (_t - 1)),
        size=(4.8, 7), mid=2.5, pool_at=[(0, -.4, 1.85 + .05 * _t)])(lambda t=_t: post(t))


# ------------------------------------------------------------------ Running
import ground  # noqa: E402
import square  # noqa: E402  the rest of the first island
def run(name, preview=None):
    f, k = JOBS[name]
    k = dict(k)
    like = k.pop('like', None)
    kit.reset()
    t0 = time.time()
    f()
    if preview == 'draft':  # quick, straight into the game
        k.update(samples=10, ppu=min(130, k.get('ppu', 200)))
        if like:
            k['scale'] = SCALES[like]
    elif preview:
        k.update(out=preview, samples=10, ppu=110)
        if like:
            k['scale'] = 1
    elif like:
        k['scale'] = SCALES[like]
    if 'u' in k:  # world units per model unit
        k['scale'] = 240 * k.pop('u') / k.get('ppu', 200)
    e = sprite.render(name, **k)
    SCALES[name] = e['_k']
    print(f"{name:26} {e['w']}x{e['h']} k={e['_k']:.2f} {time.time() - t0:.0f}s", flush=True)
    return e


SCALES = {}


def dress(mod):
    "cream walls, pixel stars on the roofs and a lit fringe under the eaves"
    lamp0, body0 = mod.lamp, mod.body

    def lamp1(r, h, mat, frame, loc=(0, 0, 0), ribs=8, par=None, pw=2.2, cap=True):
        o = lamp0(r, h, mat, frame, loc, ribs=ribs, par=par, pw=pw, cap=cap)
        if cap and par is None and r > .55 and h < r:
            x, y, z = loc
            n = max(5, round(r * 6))
            for k in range(n):
                a = R(-90 + 360 * (k + .5) / n)
                pixels('star', r * .15, (x + r * .84 * math.cos(a), y + r * .84 * math.sin(a), z + h * .32),
                       M(0xFFF0C4, .6, .9, WARM), rot=(-46, 0, math.degrees(a) + 90), depth=.03, gap=.05)
            for k in range(round(r * 26)):
                a = TAU * k / round(r * 26)
                sph(.034, M(0xFFE9BC, .6, 1.6, WARM), (x + r * .93 * math.cos(a), y + r * .93 * math.sin(a), z - h * .36), sc=(1, 1, 1.5))
        return o

    def body1(r0, r1, h, mat, m, **k):
        return body0(r0, r1, h, paper(0xFBDDC4, .5, 0xF9B07C) if r0 > .6 else mat, m, **k)
    mod.lamp, mod.body = lamp1, body1


def theirs(mod, skip=()):
    "models written for sprites.py, through this file's light and glow"
    dress(mod)
    for n, (fn, kw) in mod.SPRITES.items():
        if n in JOBS or n in skip or not getattr(mod, 'OPT', {}).get(n, {}).get('fit'):
            continue
        o = mod.OPT[n]
        sp = o.get('span', 5.8)
        k = dict(folder=o.get('dir', 'venues'), group=o.get('group', 'district'), size=(sp, sp), mid=o.get('mid', 1.42), az=-64, pool=.8)
        if n.startswith('fountain'):  # its water is nearly white already
            k['glow'] = .2
        first = kw if 'fitkw' not in o else o['fitkw']
        lead = next((q for q, (f, w) in mod.SPRITES.items() if f is fn and w == first), n)
        if lead == n:
            k['width'] = o['fit']
        else:
            k['like'] = lead
        job(n, **k)(lambda fn=fn, kw=kw: fn(**kw))


if __name__ == '__main__':
    square.jobs(job)
    ground.jobs(job)
    import landmarks
    landmarks.jobs(job)
    import late
    late.jobs(job)
    import districts
    districts.jobs(job, sys.modules[__name__])
    import isles
    isles.jobs(job)
    import menus
    menus.jobs(job)
    import boats
    boats.jobs(job)
    import goods
    goods.jobs(job)
    import places
    theirs(places)
    pre = sys.argv[2] if len(sys.argv) > 2 else None
    for n in JOBS:
        if re.fullmatch(sys.argv[1], n):
            like = JOBS[n][1].get('like')
            if like and like not in SCALES and pre in (None, 'draft'):
                run(like, pre)
                if re.fullmatch(sys.argv[1], like):
                    DONE.add(like)
            if n not in DONE:
                run(n, pre)
