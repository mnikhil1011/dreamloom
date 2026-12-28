"""The late town's twenty buildings (1.9), as paper lanterns. t = look 1 to
3; on = it works, or has something to take."""
from paper import *
from landmarks import P, CORAL, LAGOON, SKY_, ROSE, LILAC, GOLDEN, MINT, NIGHT, CREAM_, paved, yarn, sparks
from places import monster, bear
from square import bend

BODY = (CREAM_, (0xF6D6E0, 0xF29AB8), (0xD6D2FA, 0x9A8CF8))
WHITE = (0xF6EFFF, 0xD8CCFF)


def B(i=0, em=.5): return P(BODY[i], em)
def star(m=1.6): return M(0xFFD66B, .5, m, 0xFFC24A)
def fluff(em=.22): return M(0xF3ECFF, .95, em, 0xCFC4FF)


def house(x, y, r, h, body, top, z=.18, rh=.55, win=(-125, -55), who=(None, 'cat'), ribs=8, motif=None, f=None, sq=0, over=1.32, topq=.2):
    "a round lantern room with lit windows and one roof; its top"
    f = f or brass()
    wall(r, z, z + h, body, sq=sq, ribs=ribs, frame=f, bulge=.07, rib=.04, w=.028, loc=(x, y))
    for a, w in zip(win, who):
        (u, v), tu = on_wall(r * 1.06, a, sq)
        lattice(min(.42, r * .5), min(.52, h * .55), x + u, y + v, z + h * .24, tu, nx=2, nz=3, arch=True, who=w)
    roof(r * over, rh, top, z + h, ribs=ribs, up=.1, top=topq, frame=f, rib=.07, motif=motif, fringe=pale(.9), loc=(x, y))
    return z + h + rh


def puffs(x, y, z, s, m=None):
    m = m or fluff()
    for dx, dy, dz, r in ((0, 0, 0, .34), (.34, .05, -.05, .25), (-.34, 0, -.06, .26), (.14, -.18, .12, .22), (-.16, -.12, .15, .24)):
        sph(r * s, m, (x + dx * s, y + dy * s, z + dz * s))


def cloudbed(r, z, h, n=14, y=0, m=None):
    "a round bank of cloud to stand on"
    m = m or fluff()
    cyl(r * .9, r * .9, h, m, (0, y, z + h / 2), bevel=.1)
    for i in range(n):
        a = TAU * i / n
        s = h * (.75 + .2 * math.sin(i * 2.7))
        sph(s, m, (r * .92 * math.cos(a), y + r * .92 * math.sin(a), z + h * .5))


def moth(x, y, z, s, turn=20, bag=True, col=ROSE):
    e = empty((x, y, z), (18, 0, turn), sc=s)
    a, b = M(0xFFF0C8, .7, .9, 0xFFC870), M(col[0], .7, .7, col[1])
    for k in (-1, 1):
        plate([(0, -.05), (k * .16, -.02), (k * .42, .12), (k * .46, .34), (k * .24, .36), (k * .04, .14)], .03, a, (0, 0, 0), bevel=.02, par=e)
        plate([(0, -.05), (k * .18, -.05), (k * .3, -.2), (k * .16, -.32), (k * .02, -.16)], .03, b, (0, 0, 0), bevel=.02, par=e)
    sph(.075, M(0x6B4A8C, .8), (0, -.04, .02), sc=(.8, .8, 2.2), par=e)
    if bag:
        sph(.12, M(0xD8A878, .8, .3, 0xFFB868), (0, -.1, -.34), par=e)


def posts(t, r=1.5, y=-.75):
    for i in range(max(0, t - 1)):
        s = (-1, 1)[i]
        tube([(s * r, y, .1), (s * r, y, 1.05)], .035, brass())
        small_lamp(s * r, y, .8, .15)


def balloon(x, y, z, s, c, c2=None):
    "a striped balloon with a basket"
    f = brass()
    lamp(s, s * 1.9, P(c, .8), f, (x, y, z), ribs=10, pw=2.1, w=.016)
    tor(s * .72, s * .1, P(c2 or GOLDEN, .8), (x, y, z - s * .62), n=40)
    for a in (45, 135, 225, 315):
        u, v = math.cos(R(a)), math.sin(R(a))
        tube([(x + s * .5 * u, y + s * .5 * v, z - s * .8), (x + s * .2 * u, y + s * .2 * v, z - s * 1.5)], .012, f)
    box(s * .48, s * .48, s * .36, M(0xB9805E, .8), (x, y, z - s * 1.62), bevel=.03)


# ------------------------------------------------------------------ homes
def lofts(t, on):
    f = brass()
    paved(1.6, .16)
    x, y, z = -.35, .3, .16
    n = 3 + t
    for i in range(n):  # the striped light tower
        q = .72 * (1 - .07 * i)
        wall(q, z, z + .56, P(CORAL if i % 2 else (0xFFF0DC, WARM), .55), ribs=8, frame=f, bulge=.03, rib=.02, w=.024, loc=(x, y))
        if i % 2 == 0:
            (u, v), tu = on_wall(q * 1.04, -75)
            lattice(.28, .34, x + u, y + v, z + .1, tu, nx=2, nz=2, arch=True, who=('cat', None, 'sleeper')[i // 2 % 3])
        z += .56
    tor(.72 * (1 - .07 * n) * 1.35, .06, f, (x, y, z + .03))
    lamp(.42, .56, paper(0xFFF2C0, 2.2, 0xFFCF60), f, (x, y, z + .34), ribs=8, cap=False)
    roof(.62, .42, P(NIGHT), z + .62, ribs=8, up=.08, top=.12, frame=f, motif=None, fringe=pale(.9), loc=(x, y))
    pixel_star(x, y, z + 1.16, .3)
    for k in range(9):
        a = TAU * k / 9
        sph(.05, M(0xFFF0C0, .4, 3, WARM), (x + .72 * math.cos(a), y + .72 * math.sin(a), z + .16))
    house(.78, -.35, .55, .8, B(0), P(LAGOON), rh=.46, who=(None, 'sleeper'))
    if t > 1:
        house(-1.05, -.6, .42, .62, B(1), P(GOLDEN), rh=.4, who=('cat', None))
    if t > 2:
        house(.7, .85, .5, 1.5, B(1), P(LILAC), rh=.46)
    pot(.05, -1.25, .14, seed=2)


def apartments(t, on):
    paved(1.55, .16)
    f = brass()
    z = .1
    who = ('cat', 'sleeper', 'moth', 'cat')
    for i in range(2 + t if t < 3 else 4):
        s = 1 - .13 * i
        cloudbed(1.32 * s, z, .42 * s, n=13)
        z += .4 * s
        r = .92 * s
        wall(r, z, z + .68, B(i % 2), ribs=8, frame=f, bulge=.08, rib=.04, w=.026)
        for a in (-140, -90, -40):
            (u, v), tu = on_wall(r * 1.06, a)
            lattice(.3 * s, .4 * s, u, v, z + .14, tu, nx=2, nz=3, arch=True, who=who[i] if a == -90 else None)
        z += .68
        roof(r * 1.25, .2, P((SKY_, ROSE, GOLDEN, LILAC)[i]), z, ribs=8, up=.08, top=.7, frame=f, fringe=pale(.9))
        z += .1
    puffs(0, 0, z + .3, 1.05)
    moon(0, 0, z + .82, .32, em=1)
    puffs(1.35, -.2, 1.9 + .3 * t, .55)
    if t > 1:
        puffs(-1.35, .1, 2.7, .6)
    posts(t, 1.42)


def towers(t, on):
    f = brass()
    paved(1.6, .16)
    T = [(-.62, .1, .5, 3 + t, SKY_), (.55, -.25, .46, 2 + t, ROSE), (.35, .8, .44, 4 + t, LILAC)][:2 + (t > 1)]
    for k, (x, y, r, n, c) in enumerate(T):
        z = .16
        for i in range(n):
            q = r * (1 - .035 * i)
            wall(q, z, z + .5, B((i + k) % 2), sq=5, ribs=4, frame=f, bulge=.03, w=.024, loc=(x, y))
            for a in (-90, 0):
                (u, v), tu = on_wall(q * 1.03, a, 5)
                lattice(q * 1.0, .28, x + u, y + v, z + .1, tu, nx=3, nz=1, who=None)
            z += .5
            tor(q * 1.12, .05, P(c, .6), (x, y, z), n=40)
        roof(r * 1.3, .5, P(c), z, sq=4, ribs=8, up=.12, top=.12, frame=f, motif=None, fringe=pale(.9), loc=(x, y))
        pixel_star(x, y, z + .66, .26)
    for h in (1.35, 2.35)[:1 + (t > 2)]:  # the sky bridge
        tube([(-.62, 0, h), (0, -.25, h + .1), (.55, -.3, h)], .13, P(GOLDEN, .8))
    pot(-1.2, -.8, .14, seed=4)
    posts(t, 1.45)


def palace(t, on):
    f = silver() if t == 3 else brass()
    paved(1.85, .2, mat=M(0x5B54AC, .7), trim=f)
    z = house(0, .25, 1.0, 1.15, B(0), P(LILAC), z=.2, rh=.5, win=(-140, -40), who=('sleeper', 'cat'), f=f, ribs=12, topq=.6)
    door(0, -.85, .2, 0, w=.55, h=.85, mat=M(0xFFF2D2, .8, 1.6, 0xFFCF82))
    z = house(0, .25, .62, .75, B(2), P(NIGHT), z=z - .08, rh=.8, win=(-120, -60), who=('moth', None), f=f, motif='star', topq=.1)
    moon(0, .25, z + .32, .36, em=1.1)
    for i, (x, y, h, c) in enumerate(((-1.18, -.3, 1.5, ROSE), (1.18, -.3, 1.5, SKY_), (-.95, .95, 2.3, SKY_), (.95, .95, 2.3, ROSE))[:4 if t > 1 else 2]):
        q = house(x, y, .38, h + .15 * t, B(1 if i % 2 else 0), P(c), z=.2, rh=.72, win=(-90,), who=(None,), f=f, topq=.06, over=1.45)
        pixel_star(x, y, q + .1, .24)
    for s in (-1, 1):
        lamp(.18, .32, pale(), f, (s * .5, -1.4, .38), ribs=8, w=.014)
    if t > 2:
        sparks(8, 1.6, 1.8, 4.2)
        string((-1.18, -.4, 1.9), (1.18, -.4, 1.9), n=11, sag=.3)


# ------------------------------------------------------------- light and shards
def couriers(t, on):
    f = brass()
    paved(1.5, .16)
    z = .16
    for i in range(1 + t):  # a hive of paper, with round doors
        r = .95 - .17 * i
        lamp(r, .8 - .06 * i, P(GOLDEN if i % 2 == 0 else (0xFFE3B0, 0xFFC070), .65), f, (0, .2, z + .4), ribs=12, pw=2.6, cap=False)
        for a in ((-90,) if i else ()) + (-140, -40):
            u, v = r * .97 * math.cos(R(a)), .2 + r * .97 * math.sin(R(a))
            sph(.15, M(0x5A3458, .9), (u, v, z + .4), sc=(1, 1, 1))
            tor(.16, .035, f, (u * 1.05, v - .03, z + .4), rot=(90, 0, a + 90))
        z += .72 - .06 * i
    roof(1.0 - .15 * t + .2, .55, P(CORAL), z - .05, ribs=10, up=.1, top=.1, frame=f, motif='star', fringe=pale(.9), loc=(0, .2))
    door(0, -.84, .16, 0, w=.36, h=.5)
    fly = ((-1.25, -.5, 1.5), (1.25, -.6, 1.9), (-.95, -.3, 2.6), (1.15, .1, 2.9), (0, -.9, 2.2))[:2 + t]
    if on:
        for i, (x, y, h) in enumerate(fly):
            moth(x, y, h, 1.15, 10 + 25 * (i % 2), col=(ROSE, SKY_, LILAC)[i % 3])
        sph(.3, M(0xFFE2A0, .5, 1.2, WARM), (.9, -1.0, .4))
        tor(.13, .05, f, (.9, -1.0, .7))
    else:
        moth(.95, -.95, .6, 1, 20)
    for k in range(t):
        envelope(-1.05 + .1 * k, -.95, .24 + .12 * k, .42, tilt=75, turn=20 + 25 * k)


def dairy(t, on):
    f = brass()
    paved(1.55, .16)
    z = house(-.3, .4, .82 + .04 * t, 1.0, B(1), P(SKY_), rh=.35, win=(-140,), who=('cat',), topq=.7, ribs=10)
    puffs(-.3, .4, z + .3, 1.5 + .1 * t)
    door(-.2, -.5, .16, 0, w=.4, h=.6, noren=M(0x6FA8F0, .8))
    # the cloud cow
    m = fluff(.35)
    e = empty((.78, -.6, .16), (0, 0, -18), sc=.95 + .08 * t)
    for p, r in (((0, .1, .5), .4), ((-.25, .15, .5), .3), ((.27, .2, .48), .3), ((.02, .2, .76), .27)):
        sph(r, m, p, par=e)
    for k in (-1, 1):
        for y in (-.05, .32):
            cyl(.07, .07, .3, M(0x8C6AA8, .8), (k * .2, y, .13), par=e, n=16)
        sph(.09, M(0xF6AFC4, .8), (k * .27, -.32, .78), par=e, sc=(1.4, .5, .7))
        sph(.04, M(0x2B2350, .4), (k * .1, -.5, .74), par=e)
        cyl(.05, .01, .14, M(0xFFE3A0, .6), (k * .13, -.28, .98), par=e, n=12, bevel=0)
    sph(.23, m, (0, -.3, .74), par=e)
    sph(.13, M(0xF9C4D2, .8), (0, -.48, .64), par=e, sc=(1.2, .7, .75))
    tor(.13, .02, M(0xE0508A, .6), (0, -.33, .52), par=e)
    sph(.06, f, (0, -.48, .46), par=e)
    for k in range(t + 1):  # pails
        x, y = ((-1.15, -.75), (-.75, -1.1), (-1.3, -.25), (.1, -1.32))[k]
        cyl(.19, .15, .32, M(0xCDD3F4, .3, metal=.4), (x, y, .32), n=24, bevel=.02)
        tor(.19, .02, f, (x, y, .48))
        if on:
            sph(.18, M(0xFFF6DC, .4, 1.8, 0xFFE0A0), (x, y, .5), sc=(1, 1, .55))
    if on:
        for i in range(3):
            pixel_star(-1.0 + .3 * i, -.9, 1.0 + .2 * i, .18)
    posts(t - 1, 1.45, .3)


def orchard(t, on):
    f = brass()
    paved(1.6, .14, cols=(0x5FA88C, 0x73BE9C, 0x4F9880), mat=M(0x3E7C86, .8))
    tr = [(-.6, .2, 1.5, .72), (.75, -.1, 1.15, .6), (.25, 1.0, 1.9, .66)][:1 + t if t < 3 else 3]
    for i, (x, y, h, r) in enumerate(tr):
        tube([(x - .1, y, .1), (x, y, h * .5), (x + .04, y, h)], .11, wood(0x8A5A58), radii=[1.8, 1, .8])
        c = P((MINT, LAGOON, MINT)[i], .45)
        lamp(r, r * 1.15, c, f, (x, y, h + r * .45), ribs=12, pw=2, w=.016)
        lamp(r * .66, r * .8, P((0xB4E8CC, 0x7ED8A8), .5), f, (x, y, h + r * 1.2), ribs=10, pw=2, w=.014)
        for k in range(6):  # dew fruit
            a = -170 + 32 * k
            u, v = r * 1.02 * math.cos(R(a)), r * 1.02 * math.sin(R(a))
            q = h + r * (.25 + .35 * (k % 2))
            tube([(x + u, y + v, q + .12), (x + u, y + v, q + .2)], .012, f)
            sph(.12 if on else .075, M((0xBFE6FF, 0xF7B4D0)[k % 2], .15, 1.6 if on else .35, (0x7FC4FF, 0xF07CB0)[k % 2], coat=.8), (x + u, y + v, q))
    # ladder and baskets
    for s in (-.1, .1):
        tube([(-1.0 + s, -1.0, .14), (-.75 + s, -.45, 1.5)], .025, wood(0xC9925E))
    for k in range(5):
        u = (k + .5) / 5
        tube([(-1.1 + .25 * u, -1.0 + .55 * u, .14 + 1.36 * u), (-.9 + .25 * u, -1.0 + .55 * u, .14 + 1.36 * u)], .02, wood(0xC9925E))
    for k in range(t):
        x, y = ((.2, -1.05), (.75, -1.0), (-.35, -1.25))[k]
        cyl(.24, .18, .24, M(0xC98F5C, .9), (x, y, .27), n=20, bevel=.02)
        for j in range(5 if on else 2):
            sph(.09, M((0xBFE6FF, 0xF7B4D0)[j % 2], .15, 1.5 if on else .4, (0x7FC4FF, 0xF07CB0)[j % 2], coat=.8), (x + .11 * math.cos(j * 1.3), y + .11 * math.sin(j * 1.3), .43))
    posts(t, 1.45)


def comets(t, on):
    f = brass() if t < 3 else silver()
    paved(1.55, .18, mat=M(0x46509A, .7), trim=f)
    lamp(1.08, .75, P(NIGHT, .6), f, (0, .1, .55), ribs=14, pw=2.8, cap=False)
    tor(.8, .07, f, (0, .1, .9))
    cyl(.78, .78, .05, M(0x8FB4FF, .15, 1.3 if on else .5, 0x5C86FF), (0, .1, .9), bevel=0)
    for s in (-1, 1):  # arms holding a ring to the sky
        tube([(s * 1.0, .1, .7), (s * 1.3, .1, 1.5), (s * .95, .1, 2.2 + .1 * t)], .07, f)
        small_lamp(s * 1.3, .05, 1.35, .13)
    for k in range(t):
        tor(.95 - .16 * k, .045, f, (0, .1, 2.2 + .1 * t), rot=(20 + 35 * k, 24 * k, 0), n=80)
    z = 2.2 + .1 * t
    if on:  # a comet, caught
        plate(starpts(.42, .21), .16, M(0xFFF0B0, .4, 2.6, 0xFFC94D), (0, 0, z), bevel=.07, rot=(0, 0, 12))
        for i, c in enumerate((GOLDEN, ROSE, SKY_, LILAC)):
            tube([(.1 + .05 * i, .06, z + .16 - .08 * i), (.65, .1, z + .62 - .1 * i), (1.45, .1, z + 1.0 - .13 * i)], .085, M(c[0], .6, 1.3, c[1]), radii=[1.3, .9, .1])
        for i in range(4):
            pixel_star(-.5 + .33 * i, -.35, 1.1 + .16 * (i % 2), .15)
    else:
        plate(starpts(.2, .1), .08, star(.9), (0, 0, 1.1), bevel=.03)
    for a in (230, 310):
        lamp(.18, .32, pale(), f, (1.42 * math.cos(R(a)), 1.42 * math.sin(R(a)), .36), ribs=8, w=.014)


def studio(t, on):
    f = brass()
    paved(1.6, .16)
    r = .9 + .04 * t
    z = .16
    wall(r, z, 1.2 + .1 * t, B(0), ribs=10, frame=f, bulge=.06, rib=.04, loc=(-.35, .35))
    z = 1.2 + .1 * t
    (u, v), tu = on_wall(r * 1.06, -130)
    lattice(.42, .6, -.35 + u, .35 + v, .5, tu, nx=3, nz=3, arch=True, who='cat')
    c = P(CORAL, .45)  # a painter's cap for a roof
    shell([(r * .96, z - .04), (r * 1.16, z + .1), (r * 1.24, z + .26), (r * 1.05, z + .46), (r * .55, z + .6), (0, z + .64)], c, (-.35, .35, 0), rib=.02, ribs=10)
    tor(r * 1.0, .07, f, (-.35, .35, z))
    tube([(-.35, .35, z + .6), (-.3, .35, z + .84)], .06, c)
    cols = (CORAL, GOLDEN, MINT, SKY_, LILAC, ROSE)
    for i in range(3 + 2 * t):  # splashes of paint
        a = i * 2.4 + 3.6
        sph(.15, M(cols[i % 6][0], .4, .6, cols[i % 6][1], coat=.5), (-.35 + r * .86 * math.cos(a), .35 + r * .86 * math.sin(a), z + .53), sc=(1, 1, .35))
    # the easel, and a picture out of squares
    e = empty((.62, -.95, .16), (-8, 0, 12))
    wd = wood(0xB9805E)
    for s in (-1, 1):
        tube([(s * .5, .02, 0), (s * .1, .05, 1.75)], .035, wd, par=e)
    n = 11
    q = 1.15 / n
    box(1.27, .06, 1.27, wd, (0, -.03, .95), par=e, bevel=.02)
    for i in range(n):
        for j in range(n):
            hill = j < 2.2 + 1.1 * math.sin(i * .8)
            mn = (i - 5) ** 2 + (j - 6.5) ** 2 < 9.5 and not (i - 6.6) ** 2 + (j - 7.4) ** 2 < 6.5
            if not on and j > 3:
                col, em = (0xFFF6E8, 0xFFE8C8), .3
            else:
                col, em = (GOLDEN, 1.6) if mn else (MINT, .7) if hill else ((ROSE, LILAC, SKY_, NIGHT)[min(3, max(0, (j - 2) // 2))], .8)
            box(q * .93, .04, q * .93, M(col[0], .7, em, col[1]), (-.575 + q * (i + .5), -.08, .375 + q * (j + .5)), par=e, bevel=.006)
    for k in range(t + 1):  # paint pots
        x, y = ((-.35, -1.15), (0, -1.3), (-.75, -.95), (-1.1, -.7))[k]
        cyl(.12, .12, .22, M(0xD9DCF5, .3, metal=.4), (x, y, .27), n=20, bevel=.01)
        sph(.11, M(cols[k][0], .3, 1, cols[k][1]), (x, y, .38), sc=(1, 1, .4))


def balloons(t, on):
    f = brass()
    paved(1.6, .16)
    z = house(-.2, .35, .72, .9, B(0), P(LAGOON), rh=.32, win=(-140,), who=('cat',), topq=.75)
    door(-.15, -.45, .16, 0, w=.38, h=.6)
    cyl(1.0, 1.0, .09, wood(0xB9805E), (-.2, .35, z), bevel=.03)
    tor(1.0, .035, f, (-.2, .35, z + .26))
    for k in range(10):
        a = TAU * k / 10
        tube([(-.2 + math.cos(a), .35 + math.sin(a), z), (-.2 + math.cos(a), .35 + math.sin(a), z + .27)], .02, f)
    spots = ((-.25, .3, z + 1.45, .68, CORAL), (1.15, -.35, 1.75, .5, SKY_), (-1.25, -.5, 1.55, .42, LILAC), (1.15, .5, 3.3, .42, GOLDEN))
    for i, (x, y, h, s, c) in enumerate(spots[:1 + t]):
        lift = (.0 if i == 0 else .35 if on else 0)
        balloon(x, y, h + lift, s, c, (GOLDEN, ROSE, MINT, SKY_)[i])
        tube([(x, y, h + lift - s * 1.8), (x + .12, y, max(.2, h + lift - s * 1.8 - .6))], .012, f)
    if on:
        for i in range(3):
            e = empty((.35 + .32 * i, -1.15 - .05 * i, .16), (0, 0, 20 * i), sc=.8 + .1 * (i % 2))
            m = M(0xB48CFF, .12, 1.2, 0x9A6CFF, coat=.8)
            cyl(.13, .17, .4, m, (0, 0, .2), n=6, bevel=.02, par=e)
            cyl(.17, .01, .26, m, (0, 0, .53), n=6, bevel=.01, par=e)
    posts(t - 1, 1.5, -.9)


def nightstage(t, on):
    "a tame nightmare for a theatre: the show plays in its mouth"
    f = brass()
    paved(1.65, .16, mat=M(0x3E2F7C, .7))
    c = P((0x8A62E6, 0x6E40F0), .4)
    s = 1.2 + .06 * t
    sph(s, c, (0, .35, 1.15), sc=(1.05, .85, .95))
    for k in (-1, 1):
        tube([(k * .62, .35, 1.95), (k * .95, .3, 2.4 + .1 * t), (k * .75, .25, 2.75 + .15 * t)], .2, P(GOLDEN, .7), radii=[1.2, .8, .1])
        sph(.29, M(0xFFF8EC, .4, .8, 0xFFF0D0), (k * .42, -.55, 1.78))
        sph(.15, M(0x2B2350, .3), (k * .38, -.8, 1.78))
        sph(.04, M(0xFFFFFF, .3, 2), (k * .34, -.94, 1.85))
    for i in range(9):  # paper spots
        a, b = R(-150 + 37 * i), R(28 + 24 * (i % 3))
        d = (1.05 * math.cos(b) * math.cos(a), .85 * math.cos(b) * math.sin(a), .95 * math.sin(b))
        sph(.12 + .04 * (i % 2), M(0xB79AFF, .7, .7, 0x9A70FF), (s * d[0], .35 + s * d[1], 1.15 + s * d[2]), sc=(1, 1, .5), rot=(0, 90 - b * 57.3, a * 57.3))
    a = 1.02
    plate(archpts(a * 1.7, 1.15, top=.6), .3, f, (0, -.62, .2), bevel=.07)
    plate(archpts(a * 1.5, 1.02, top=.6), .06, M(0xFFF0C4, .8, 1.7, 0xFFC86A) if on else M(0x5A2A5C, .9, .2, 0x8A3A7C), (0, -.8, .22), bevel=.01)
    for i in range(6):  # teeth
        cyl(.1, .01, .2, M(0xFFF6E8, .5, .3), (-.52 + .21 * i, -.88, 1.13 - .035 * abs(i - 2.5) ** 1.6), n=4, bevel=0, rot=(180, 0, 45))
    for k in (-1, 1):
        for i in range(2):
            tube([(k * (.68 - .13 * i), -.88, .24), (k * (.7 - .13 * i), -.9, .6), (k * (.6 - .13 * i), -.88, 1.02)], .075, M(0xD0476F, .75, .3, 0xE0507A))
    box(1.8, .5, .16, wood(0x9A6A5C), (0, -1.05, .24), bevel=.04)
    for i in range(7):
        sph(.055, M(0xFFF0C0, .4, 3 if on else .8, WARM), (-.75 + .25 * i, -1.31, .3))
    if on:
        for i in range(t):
            monster((0, -.42, .42)[i], -1.0, .32, .72, (0x35B5B0, 0xF2805A, 0x5C86F0)[i], rot=(0, 15, -10)[i])
    if t > 1:
        for k in (-1, 1):
            sph(.34, c, (k * 1.3, -.1, .75), sc=(.8, .8, 1.2))
            small_lamp(k * 1.42, -.45, .6, .16)
    if t > 2:
        crown(2.22, .42, 0, .35)


def maze(t, on):
    f = silver()
    paved(1.75, .16, sq=5, mat=M(0x4E4A9C, .7), trim=f)
    glass = M(0xCFE8FF, .06, .8 if on else .35, 0x9FC4FF, coat=1, metal=.5)
    wall_ = P(LILAC, .5)
    def pane(x, y, turn, w=.62, h=.95):
        e = empty((x, y, .16), (0, 0, turn))
        plate(archpts(w, h), .14, wall_, (0, 0, 0), bevel=.03, par=e)
        plate(archpts(w * .74, h * .84), .04, glass, (0, -.08, .05), bevel=.01, par=e)
        plate([(-.05, 0), (.04, 0), (.2, .5), (.11, .5)], .02, M(0xFFFFFF, .3, 1.2), (-.04, -.11, .2), bevel=.004, par=e)
        sph(.06, M(0xFFF0C0, .4, 2.6 if on else 1, WARM), (0, 0, h + .07), par=e)
    for i in range(5):  # outer walls, a way in at the front
        x = -1.3 + .65 * i
        pane(x, 1.35, 0, h=1.15)
        if i != 2:
            pane(x, -1.3, 0, h=.72)
        pane(1.45, -1.05 + .55 * i, 90, h=.85)
        pane(-1.45, -1.05 + .55 * i, 90, h=.85)
    for x, y, a in ((-.75, -.55, 0), (.75, -.55, 0), (-.95, .3, 90), (.95, .2, 90)):
        pane(x, y, a, h=.8)
    z = house(0, .45, .52 + .03 * t, 1.1 + .2 * t, glass if t == 9 else B(2), P(ROSE), rh=.7, win=(-90,), who=('cat',), f=f, motif='star', topq=.1)
    pixel_star(0, .45, z + .14, .32)
    if on:
        for i, (x, y) in enumerate(((-.35, -.95), (.4, -.9), (-1.1, -.95), (1.15, -.15))[:1 + t]):
            monster(x, y, .16, .62, (0xF2805A, 0x35B5B0, 0xE070B0, 0xF0B040)[i], rot=20 - 15 * i)
    if t > 1:
        for x, y in ((-1.45, 1.35), (1.45, 1.35), (-1.45, -1.3), (1.45, -1.3)):
            tube([(x, y, .16), (x, y, 1.35)], .05, f)
            lamp(.18, .3, pale(), f, (x, y, 1.45), ribs=8, w=.014)


def airship(t, on):
    f = brass()
    paved(1.55, .16)
    # the mooring mast
    for k in range(3):
        a = TAU * k / 3 + .4
        tube([(-.55 + .5 * math.cos(a), .3 + .5 * math.sin(a), .1), (-.55, .3, 2.0)], .05, f)
    for z in (.7, 1.3):
        tor(.42 - .2 * z / 1.3, .03, f, (-.55, .3, z))
    cyl(.5, .5, .08, wood(0xB9805E), (-.55, .3, 1.95), bevel=.03)
    house(.75, -.35, .52, .7, B(0), P(LAGOON), rh=.45, who=('cat', None))
    # the ship
    z = 2.9 + (.25 if on else 0)
    L = 1.35 + .1 * t
    e = empty((.05, .2, z), (0, 0, 16))
    n = 20
    pts = [(.62 * math.sin(math.pi * (.03 + .94 * i / n)) ** .7, -L + 2 * L * i / n) for i in range(n + 1)]
    b = empty((0, 0, 0), (0, 90, 0), par=e)
    shell([(0, -L)] + pts + [(0, L)], P(CORAL, .6), par=b, rib=.06, ribs=10)
    for k in range(10):
        tube(edge(pts, TAU * k / 10, rib=.06), .02, f, par=b)
    for q in (-.5, .5):
        tor(.6, .04, P(GOLDEN, .9), (q * L, 0, 0), rot=(0, 90, 0), par=e)
    for s in ((0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0)):  # tail fins
        tube([(L * .72, s[1] * .3, s[2] * .3), (L * .98, s[1] * .62, s[2] * .62), (L * 1.1, s[1] * .3, s[2] * .3)], .06, P(SKY_, .7), par=e)
    box(1.0, .34, .28, wood(0x9A6250), (-.1, 0, -.82), par=e, bevel=.07)
    for i in range(4):
        sph(.07, M(0xFFF0C0, .5, 2.4, WARM), (-.42 + .22 * i, -.18, -.8), par=e)
    for x in (-.45, .3):
        tube([(x, 0, -.55), (x, 0, -.72)], .025, f, par=e)
    pixel_star(-.3, -.55, z + .12, .34)
    if on:  # treasure let down
        tube([(.1, -.2, z - 1.0), (.1, -.4, 1.05)], .015, f)
        for i, (x, y) in enumerate(((.05, -.95), (-.5, -1.0), (-1.0, -.7))[:t]):
            box(.42, .34, .26, wood(0x9A5E4C), (x, y, .3), bevel=.03, rot=(0, 0, 15 * i))
            box(.44, .36, .06, f, (x, y, .42), bevel=.02, rot=(0, 0, 15 * i))
            sph(.13, M(0xFFE2A0, .4, 1.8, WARM), (x, y, .5))
    posts(t, 1.42, -.6)


def forge(t, on):
    f = brass()
    paved(1.6, .16, mat=M(0x54407E, .7))
    house(-.4, .45, .8, .95, B(0), P(LILAC), rh=.42, win=(-150,), who=('cat',), topq=.55, ribs=10)
    # chimney with stars for smoke: it grows stouter, not taller, or it
    # would hide the houses behind it
    q, top = .24 + .035 * t, 2.2 + .05 * t
    cyl(q + .06, q - .02, top - .9, M(0xB56A5A, .8), (-.75, .75, .9 + (top - .9) / 2), n=24, bevel=.03)
    for k in range(t):
        tor(q + .01 * k, .05, f, (-.75, .75, top - .27 * k))
    if on:
        for i in range(4):
            pixel_star(-.75 + .16 * math.sin(i * 2), .7, top + .14 + .18 * i, .17 + .02 * i)
    # the crucible of wishes
    lamp(.62, .72, P((0x6A5AB8, 0x8A62E6), .35), f, (.55, -.45, .62), ribs=10, pw=2.6, cap=False)
    tor(.46, .07, f, (.55, -.45, .96))
    cyl(.44, .44, .04, M(0xFFD27A, .3, 2.4 if on else .6, 0xFF9A4A), (.55, -.45, .96), bevel=0)
    if on:
        for i, (u, v, h, s) in enumerate(((0, 0, 1.35, .3), (-.3, -.05, 1.65, .18), (.3, 0, 1.75, .2))):
            plate(starpts(s, s * .5), .1, M(0xFFE08A, .4, 2.2, 0xFFC24A), (.55 + u, -.5 + v, h), bevel=.04, rot=(0, 15 * i, 15))
    # the anvil
    ik = M(0x6C70A8, .35, metal=.5, coat=.3)
    box(.3, .24, .26, ik, (-.55, -.85, .28), bevel=.04)
    box(.62, .26, .16, ik, (-.55, -.85, .48), bevel=.05)
    cyl(.1, .01, .3, ik, (-.98, -.85, .49), rot=(0, -90, 0), n=20, bevel=0)
    plate(starpts(.17, .085), .07, star(2.2 if on else .8), (-.5, -.9, .62), bevel=.03, rot=(-60, 0, 0))
    for k in range(t):
        x, y = ((.0, -1.25), (1.25, -.75), (1.15, .35))[k]
        e = empty((x, y, .16), (0, 0, 30 * k), sc=.8)
        m = M(0xB48CFF, .12, 1.1 if on else .5, 0x9A6CFF, coat=.8)
        for a, b, h in ((0, 0, .5), (.17, .05, .34), (-.15, .08, .3)):
            cyl(.1, .12, h, m, (a, b, h / 2), n=6, bevel=.02, par=e)
            cyl(.12, .01, .2, m, (a, b, h + .1), n=6, bevel=.01, par=e)
    posts(t - 1, 1.5, .4)


# ------------------------------------------------------------- works and wonders
def train(t, on):
    f = brass()
    paved(1.8, .14, sq=5)
    # the station: a clock roof over the platform
    for x in (-1.15, 1.15):
        house(x, .8, .5, 1.0, B(0), P(CORAL), z=.14, rh=.5, win=(-90,), who=('cat' if x < 0 else 'sleeper',))
    roof(1.35, .55, P(LAGOON), 1.5, sq=4, ribs=8, up=.12, top=.3, frame=f, motif='star', fringe=pale(.9), loc=(0, .8))
    wall(1.0, .14, 1.5, B(1), sq=5, ribs=4, frame=f, loc=(0, .8))
    lattice(1.1, .95, 0, -.23, .2, 0, nx=4, nz=3, arch=True, who='spool')
    cyl(.32, .32, .1, M(0xFFF3D8, .5, 1.6, WARM), (0, -.1, 1.72), rot=(90, 0, 0), bevel=.02)
    tor(.33, .045, f, (0, -.16, 1.72), rot=(90, 0, 0))
    tube([(0, -.2, 1.72), (0, -.2, 1.94)], .02, M(INK, .6))
    tube([(0, -.2, 1.72), (.13, -.2, 1.66)], .02, M(INK, .6))
    # rails
    for y in (-.72, -1.22):
        tube([(-2.0, y, .18), (2.0, y, .18)], .03, silver())
    for i in range(11):
        box(.12, .75, .06, wood(), (-1.9 + .38 * i, -.97, .15), bevel=.01)
    dx = -.25 if on else .1
    # the engine and its lantern coaches
    x = -1.0 + dx
    eng = P(NIGHT, .6)
    o = empty((x, -.97, .55), (0, 90, 0))
    cyl(.27, .27, .85, eng, (0, 0, 0), par=o, bevel=.05)
    for q in (-.25, .1):
        tor(.28, .03, f, (0, 0, q), par=o)
    sph(.13, M(0xFFF4C8, .4, 3.2 if on else 1.4, WARM), (x - .46, -.97, .58))
    cyl(.08, .13, .3, f, (x - .22, -.97, .93), bevel=.02)
    box(.36, .56, .66, eng, (x + .5, -.97, .62), bevel=.05)
    roof(.36, .16, P(GOLDEN), .95, sq=4, ribs=4, up=.05, top=.4, frame=f, loc=(x + .5, -.97))
    if on:
        puffs(x - .15, -.97, 1.35, .42)
        puffs(x + .15, -.97, 1.72, .55)
    for i in range(1 + (t > 1)):
        q = x + 1.12 + .82 * i
        box(.72, .52, .55, P((ROSE, SKY_)[i], .55), (q, -.97, .56), bevel=.07)
        for s in (-.19, .19):
            plate(archpts(.22, .3), .04, M(0xFFF2D2, .8, 2 if on else 1, 0xFFCF82), (q + s, -1.25, .42), bevel=.01)
        box(.78, .58, .07, f, (q, -.97, .87), bevel=.03)
    for i in range(9):
        q = x - .35 + .32 * i
        if q < x + 1.45 + .82 * (t > 1):
            cyl(.11, .11, .07, f, (q, -1.27, .27), rot=(90, 0, 0), n=20, bevel=.015)
    if t > 2:
        moon(0, .8, 2.45, .36, em=1.1)
    string((-1.6, -.45, 1.4), (1.6, -.45, 1.4), n=12, sag=.2)
    for s in (-1, 1):
        tube([(s * 1.6, -.45, .1), (s * 1.6, -.45, 1.45)], .035, f)


def pillows(t, on):
    f = brass()
    paved(1.6, .16)
    r = .95 + .04 * t
    z = house(-.1, .3, r, 1.0, B(1), P(SKY_), rh=.32, win=(-145, -30), who=('cat', None), topq=.72, ribs=12)
    door(-.05, -.75, .16, 0, w=.44, h=.66)
    for i in range(2 + t):  # pillows, one on the other
        c = (ROSE, GOLDEN, MINT, LILAC, SKY_)[i]
        s = .68 - .07 * i
        m = P(c, .5)
        box(s * 2, s * 1.7, .3, m, (-.1 + .05 * (-1) ** i, .3, z + .1), bevel=.14, rot=(4 * (-1) ** i, 3 * (-1) ** (i + 1), 14 * (-1) ** i))
        for a in (45, 135, 225, 315):
            sph(.07, M(0xFFF6E8, .8, .5), (-.1 + s * 1.15 * math.cos(R(a + 14 * (-1) ** i)), .3 + s * 1.0 * math.sin(R(a + 14 * (-1) ** i)), z + .1))
        z += .29
    sleeping = empty((-.05, .2, z + .22), (0, 0, 20))
    sph(.24, M(0xF3ECFF, .9, .3, 0xCFC4FF), (0, 0, 0), par=sleeping, sc=(1.3, 1, .85))
    for k in (-1, 1):
        tube([(k * .1 - .05, -.23, .02), (k * .1, -.245, -.02), (k * .1 + .05, -.23, .02)], .014, M(INK, .6), par=sleeping)
    # the feather pipe
    tube([(.75, .6, .9), (1.2, .5, 1.3), (1.25, .2, 1.9), (1.2, -.1, 2.0)], .15, f)
    for i in range(3 + t):
        x, y, h = 1.15 - .18 * i, -.35 - .12 * i, 2.0 - .3 * i
        tube([(x - .12, y, h), (x, y, h + .05), (x + .13, y, h - .02)], .055, M(0xFFFFFF, .9, .7, 0xE8E0FF), radii=[.2, 1, .1])
    for i in range(1 + t):
        x, y = ((.95, -.75), (.95, -.78), (.4, -1.15), (-.95, -.95))[i]
        box(.5, .4, .2, P((LILAC, CORAL, MINT, GOLDEN)[i], .5), (x, y, .28 + (.19 if i == 1 else 0)), bevel=.09, rot=(0, 0, 20 + 30 * i))


def moonmill(t, on):
    f = brass() if t < 3 else silver()
    paved(1.5, .16)
    z = .16
    for i in range(2 + (t > 1)):
        q = .88 - .13 * i
        wall(q, z, z + .74, B(i % 2), ribs=8, frame=f, bulge=.05, rib=.04, loc=(0, .3))
        for a in (-135, -45):
            (u, v), tu = on_wall(q * 1.05, a)
            lattice(.3, .4, u, .3 + v, z + .16, tu, nx=2, nz=3, arch=True, who='cat' if i == 0 and a == -45 else None)
        z += .74
        if i < 1 + (t > 1):
            tor(q * 1.05, .06, P(LILAC, .7), (0, .3, z))
    roof(.95 - .1 * (t > 1), .65, P(NIGHT), z, ribs=8, up=.1, top=.1, frame=f, motif='star', fringe=pale(.9), loc=(0, .3))
    door(0, -.62, .16, 0, w=.38, h=.58)
    h = z + .02
    e = empty((0, -.62, h), (0, 0, 10))
    tube([(0, 1.0, 0), (0, -.1, 0)], .07, f, par=e)
    for k in range(4):  # sails like half moons
        b = empty((0, -.12, 0), (0, 90 * k + 28, 0), par=e)
        tube([(0, 0, 0), (0, 0, 1.15 + .08 * t)], .035, f, par=b)
        plate([(p[0] * 1 + .18, p[1] + .72) for p in moonpts(.52 + .04 * t, .8, .38)], .06, P(GOLDEN if k % 2 == 0 else WHITE, 1.0), (0, 0, 0), bevel=.02, par=b)
    sph(.15, f, (0, -.2, 0), par=e)
    for i in range(t):
        yarn(((1.05, -.7), (-1.05, -.7), (.6, -1.1))[i][0], ((1.05, -.7), (-1.05, -.7), (.6, -1.1))[i][1], .38, .24, (GOLDEN, SKY_, LILAC)[i])


def aurora(t, on):
    f = silver()
    paved(1.7, .16, cols=(0x5FA88C, 0x73BE9C, 0x4F9880), mat=M(0x3A6E8C, .8), trim=f)
    cols = (MINT, SKY_, LILAC, ROSE)
    for i in range(1 + t):  # curtains of light, strip by strip
        n = 46
        for k in range(n):
            u = k / (n - 1)
            x = (-1.35 + 2.7 * u) * (1 - .1 * i)
            y = .55 + .3 * i + .26 * math.sin(u * 9 + i * 1.7)
            lo = .55 + .55 * i + .22 * math.sin(u * 6 + i)
            hi = lo + (.55 + .06 * t) * (1 + .5 * math.sin(u * 17 + 2 * i)) * math.sin(math.pi * (.08 + .84 * u)) ** .5
            for j, c in enumerate((cols[i % 4], cols[(i + 1) % 4])):
                m = (lo + hi) / 2
                p, q = ((lo, m), (m, hi))[j]
                tube([(x, y, p), (x, y, q)], .021, M(c[0], .6, (1.7, .9)[j], c[1]), radii=[1, 1 if j == 0 else .2])
    # the glass house
    r = .62 + .05 * t
    cyl(r, r, .3, B(2), (0, -.2, .3), bevel=.04)
    shell([(r * math.cos(R(a)), .45 + r * 1.05 * math.sin(R(a))) for a in range(0, 91, 9)], paper(0xC8F0E4, .7, 0x7FE0C0), (0, -.2, 0), rib=.03, ribs=10)
    for k in range(10):
        tube([((r + .01) * math.cos(R(a)) * math.cos(TAU * k / 10), -.2 + (r + .01) * math.cos(R(a)) * math.sin(TAU * k / 10), .45 + r * 1.05 * math.sin(R(a))) for a in range(0, 91, 15)], .022, f)
    pixel_star(0, -.2, .6 + r * 1.05 + .12, .28)
    door(0, -.23 - r, .16, 0, w=.34, h=.5)
    for i in range(6 + 3 * t):  # flowers of light
        a = 180 + 180 * (i + .5) / (6 + 3 * t)
        q = 1.38 - .22 * (i % 2)
        x, y = q * math.cos(R(a)), q * math.sin(R(a))
        if abs(x) < .3:
            continue
        c = cols[i % 4]
        h = .5 + .14 * (i % 3)
        tube([(x, y, .16), (x + .03, y, h)], .02, M(0x4FA080, .8))
        lamp(.14, .2, M(c[0], .6, 1.4, c[1]), f, (x + .03, y, h + .08), ribs=6, w=.008)


def archive(t, on):
    "a tower out of books"
    f = brass()
    paved(1.6, .16)
    z = .16
    cs = (CORAL, LAGOON, GOLDEN, LILAC, SKY_, ROSE)
    for i in range(3 + t):
        w = 1.95 - .17 * i
        d = 1.45 - .12 * i
        h = .5 if i % 2 == 0 else .4
        e = empty((.04 * (-1) ** i, .25, z), (0, 0, (8, -7, 5, -9, 6, -4)[i]))
        c = P(cs[i], .45)
        for q in (.03, h - .03):
            box(w, d, .07, c, (0, 0, q), par=e, bevel=.025)
        box(.1, d, h, c, (-w / 2 + .03, 0, h / 2), par=e, bevel=.035)
        box(w * .93, d * .93, h - .12, paper(0xFFF1D6, .7, 0xFFD090), (.02, 0, h / 2), par=e, bevel=.01)
        for k in range(3):
            tube([(-w * .45, -d * .47, .12 + (h - .22) * k / 2), (w * .47, -d * .47, .12 + (h - .22) * k / 2)], .008, M(0xD8A878, .8), par=e)
        for s in (-.27, .27) if i else (.3,):
            plate(archpts(.3, h * .62), .05, M(0xFFF2D2, .8, 1.8, 0xFFCF82), (s * w, -d * .5, h * .18), par=e, bevel=.015)
        z += h
    door(-.1, -.56, .16, 6, w=.36, h=.48)
    # an open book for a roof
    e = empty((0, .25, z + .1), (0, 0, 8))
    for s in (-1, 1):
        g = lambda u, v, s=s: (s * 1.05 * u, -.6 + 1.2 * v, .12 + .36 * math.sin(u * 2.3) * (1 - .25 * u))
        grid(g, 18, 4, None, thick=.09, par=e).data.materials.append(M(0xFFF4E0, .8, .5, 0xFFE0B0))
        g = lambda u, v, s=s: (s * 1.13 * u, -.67 + 1.34 * v, .0 + .36 * math.sin(u * 2.3) * (1 - .25 * u))
        grid(g, 18, 4, None, thick=.06, par=e).data.materials.append(P(CORAL, .45))
    for i in range(2 + 2 * t):  # what is written flies off
        what = ('moon', 'star', 'cat', 'heart', 'moth', 'note')[i % 6]
        c = (GOLDEN, ROSE, SKY_, MINT)[i % 4]
        pixels(what, .3, (-.7 + .45 * (i % 4), .1, z + .75 + .3 * (i // 2) + .12 * (i % 2)), M(c[0], .5, 1.8, c[1]), depth=.06, rot=(0, 0, 18))
    for s in (-1, 1)[:t]:
        lamp(.18, .32, pale(), f, (s * 1.2, -.85, .34), ribs=8, w=.014)


def bridge(t, on):
    "steps up to the stars"
    f = silver()
    paved(1.75, .16, mat=M(0x46509A, .7), trim=f)
    n = 15
    H = 1.75 + .2 * t
    A = lambda u: (-1.45 + 2.9 * u, .1 + .35 * math.sin(math.pi * u), .2 + H * math.sin(math.pi * u) ** .8)
    cols = (NIGHT, SKY_, LILAC, ROSE)
    for i in range(n + 1):
        u = i / n
        x, y, z = A(u)
        box(.24, .8, .12, P(cols[i % 4], .7), (x, y, z), bevel=.04)
        if i % 2 == 0:
            for s in (-1, 1):
                tube([(x, y + s * .36, z), (x, y + s * .36, z + .42)], .02, f)
                pixel_star(x, y + s * .36, z + .5, .15)
    for s in (-1, 1):
        tube([(A(i / 30)[0], A(i / 30)[1] + s * .36, A(i / 30)[2] + .3) for i in range(31)], .02, f)
        tube([(A(i / 30)[0], A(i / 30)[1] + s * .4, A(i / 30)[2] - .08) for i in range(31)], .045, f)
    for s in (-1, 1):  # gate lanterns at both ends
        house(s * 1.42, -.15, .3, .75 + .1 * t, B(0), P(NIGHT), rh=.42, win=(-90,), who=(None,), f=f, topq=.08)
    # the constellation it leads to
    st = [(-.95, 2.9), (-.35, 3.35), (.3, 3.1), (.9, 3.55), (1.35, 3.0), (.1, 3.95)][:3 + t]
    st = [(x, z + .15 * (t - 1)) for x, z in st]
    for a, b in zip(st, st[1:]):
        tube([(a[0], .3, a[1]), (b[0], .3, b[1])], .014, M(0xDCE8FF, .5, 1.6, 0xA8C4FF))
    for i, (x, z) in enumerate(st):
        plate(starpts(.19, .095), .08, M(0xFFF0B0, .4, 2.2, 0xFFC94D), (x, .25, z), bevel=.03, rot=(0, 20 * i, 16))
    moon(0, .1, 1.0, .42, em=1.1)
    for i in range(t):
        lamp(.17, .3, pale(), f, ((-.55, .55, 0)[i], -1.15 - .1 * (i == 2), .34), ribs=8, w=.014)


#              width  frame mid
ALL = dict(
    lofts=(lofts, 760, 7.6, 2.6, 0), couriers=(couriers, 780, 6.0, 1.8, 1), dairy=(dairy, 780, 5.8, 1.4, 1), train=(train, 880, 5.8, 1.3, 1),
    pillows=(pillows, 790, 6.4, 1.8, 0), apartments=(apartments, 760, 7.6, 2.5, 0), orchard=(orchard, 800, 6.0, 1.6, 1), balloons=(balloons, 800, 7.4, 2.4, 1),
    studio=(studio, 800, 5.8, 1.4, 1), nightstage=(nightstage, 820, 5.8, 1.5, 1), comets=(comets, 780, 6.2, 1.8, 1), maze=(maze, 860, 6.0, 1.5, 1),
    moonmill=(moonmill, 780, 6.8, 2.1, 0), towers=(towers, 760, 8.2, 2.9, 0), airship=(airship, 840, 6.8, 2.1, 1), palace=(palace, 860, 7.4, 2.5, 0),
    aurora=(aurora, 820, 6.0, 1.6, 0), archive=(archive, 800, 7.4, 2.4, 0), forge=(forge, 800, 6.8, 2.1, 1), bridge=(bridge, 840, 6.8, 2.2, 0))


def jobs(job):
    for n, (fn, w, h, mid, idles) in ALL.items():
        for t in (1, 2, 3):
            lead = f'{n}_{t}_on'
            for on in (True, False) if idles else (True,):
                k = dict(folder='venues', group='district', size=(6.0, h), mid=mid, pool=.8)
                k.update(dict(width=w + 30 * (t - 1)) if on else dict(like=lead))
                job(f'{n}_{t}_{"on" if on else "idle"}', **k)(lambda fn=fn, t=t, on=on: fn(t, on))
