"""The eight landmarks (1.9): finished buildings merged into something
grand. t = look 1 to 3."""
from paper import *

CORAL, LAGOON, SKY_, ROSE, LILAC, GOLDEN, MINT, NIGHT = (
    (0xF08A78, 0xF2685A), (0x4CB9B4, 0x26A0A2), (0x6FA8F0, 0x4A8FF5), (0xF6AFC4, 0xF58FAA),
    (0xB39AF0, 0x9470E8), (0xFFD08A, 0xFFB050), (0x8FD8BC, 0x5CC49C), (0x5B62D0, 0x5A6CF5))
CREAM_ = (0xFBDDC4, 0xF9B07C)


def P(c, em=.45): return paper(c[0], em, c[1])


def paved(r, h, sq=0, mat=None, trim=None, cols=(0x8478C4, 0x9A8BD6, 0x7466B2), inner=0):
    "a base with round paving stones, ring by ring"
    plinth(r, h, sq=sq, mat=mat, trim=trim)
    rnd = random.Random(5)
    st = [M(c, .85) for c in cols]
    q = r - .2
    while q > inner:
        n = max(3, int(TAU * q / .33))
        for i in range(n):
            a = TAU * (i + rnd.uniform(-.12, .12)) / n
            k = q * rim(a, sq)
            sph(.145, rnd.choice(st), (k * math.cos(a), k * math.sin(a), h), sc=(rnd.uniform(.85, 1.05), rnd.uniform(.8, 1), .2), rot=(0, 0, a * 57.3))
        q -= .3


def yarn(x, y, z, r, c):
    "a fat ball of thread"
    a, b = M(c[0], .8, .25, c[1]), M(c[1], .8, .2, c[1])
    sph(r * .95, b, (x, y, z))
    for k in range(16):
        tor(r * .955, r * .062, a if k % 3 else b, (x, y, z), rot=(k * 53 % 180, k * 37 % 180, k * 71 % 180), n=40, m=8)


def cloth(x, y, z, w, drop, cols, out=.5, turn=0):
    "woven cloth running down and out, in stripes of its colours"
    p = empty((x, y, z), (0, 0, turn))
    n = len(cols)
    for i, c in enumerate(cols):
        g = lambda u, v, i=i: (w * ((i + u) / n - .5), -out * v ** .8 - .025 * math.sin(v * 11), -drop * min(1, v * 1.25) ** 1.15)
        grid(g, 2, 26, None, thick=.035, par=p).data.materials.append(M(c[0], .8, .45, c[1]))
        for k in range(4):  # woven squares
            v = .16 + .2 * k + .07 * (i % 2)
            q = g(.5, v)
            box(w / n * .34, .03, w / n * .34, M(0xFFF3D8, .8, .7, WARM), (q[0], q[1] - .03, q[2]), bevel=.004, par=p)


def bay(x, y, r, st, body, top, f, rh=.7, who=('cat', 'sleeper'), motif='star', sq=5, big=True, corner=True):
    "one tower of a hall: a lit front, windows, a roof on every floor"
    z = .18
    for i, h in enumerate(st):
        q = r * (1 - .14 * i)
        wall(q, z, z + h, body, sq=sq, ribs=4, frame=f, bulge=.05, w=.034, loc=(x, y))
        for a in (-90, 0):
            (u, v), tu = on_wall(q * 1.03, a, sq)
            if i == 0 and a == -90 and big:
                lattice(q * 1.1, h * .82, x + u, y + v, z + .02, tu, nx=5, nz=4, arch=True, who='spool')
            else:
                lattice(q * .55, h * .52, x + u, y + v, z + h * .24, tu, nx=3, nz=3, arch=True, who=who[i % 2] if a == -90 else None)
        z += h
        last = i == len(st) - 1
        hr = rh if last else .24
        e = r * 1.24 * (1 - .13 * i)
        roof(e, hr, top, z, sq=4, ribs=8, up=.15, top=.36 if last else .74, frame=f, motif=motif if last else None, fringe=pale(.9), loc=(x, y))
        if corner:
            c = e * rim(math.pi / 4, 4) * .92
            for a in (-135, -45, 45):
                small_lamp(x + c * math.cos(R(a)), y + c * math.sin(R(a)), z - .2, .1, glow=1.1, hang=.14)
        z += hr if last else .18
    return z


def sparks(n, r, z0, z1, col=0xFFE9A8, emc=0xFFC94D, y=-.4):
    for i in range(n):
        a = i * 2.4
        pixel_star(r * math.cos(a), y + .5 * math.sin(a), z0 + (z1 - z0) * i / n, .13, col=col, emc=emc)


def hall(k, t):
    "k = 1: two roofs; 2: a rainbow of three; 3: three under the stars"
    f = silver() if k == 3 else brass()
    paved(1.95, .18, sq=5, mat=M((0x6A4A86, 0x5F54A0, 0x3E4496)[k - 1], .7), trim=f)
    body = paper(*((0xFBDDC4, .45, 0xF9B07C), (0xFBE3D4, .45, 0xF6B0A8), (0xC9C2F6, .45, 0x9A8CF8))[k - 1])
    cs = ((CORAL, LAGOON), (CORAL, GOLDEN, LAGOON), (NIGHT, LILAC, SKY_))[k - 1]
    lo, hi = [.82], [.92, .72]
    if t >= 2:
        lo = [.82, .6]
    if t >= 3:
        hi = [.95, .76, .6]
    if k == 1:
        z = bay(.35, .5, 1.05, hi, body, P(cs[0]), f)
        yarn(.35, .5, z + .32, .36, cs[0])
        pixel_star(.35, .4, z + .72, .3)
        q = bay(-.72, -.62, .82, lo, body, P(cs[1]), f, rh=.56, who=('moth', 'cat'))
        yarn(-.72, -.62, q + .24, .27, cs[1])
        cloth(.78, -.6, 1.02, .8, .85, cs[::-1] * 2, out=.95)
        tops = [(.35, .5, z), (-.72, -.62, q)]
    else:
        z = bay(0, .55, 1.08, hi, body, P(cs[1]), f)
        yarn(0, .55, z + .32, .36, cs[1])
        a = bay(-1.05, -.5, .72, lo, body, P(cs[0]), f, rh=.52, who=('moth', 'cat'))
        yarn(-1.05, -.5, a + .2, .24, cs[0])
        b = bay(1.05, -.5, .72, lo, body, P(cs[2]), f, rh=.52, who=('sleeper', 'moth'))
        yarn(1.05, -.5, b + .2, .24, cs[2])
        band = (CORAL, GOLDEN, MINT, SKY_, LILAC, ROSE) if k == 2 else (NIGHT, SKY_, LILAC, NIGHT, SKY_, LILAC)
        cloth(0, -.62, 1.02, 1.0, .85, band, out=1.0)
        tops = [(0, .55, z), (-1.05, -.5, a), (1.05, -.5, b)]
        if k == 2:  # ribbons of every colour from roof to roof
            for i, c in enumerate(band):
                tube([(-1.05, -.55, a + .42 + .05 * i), (-.55, .0, z + .5 + .07 * i), (0, .4, z + .78 + .075 * i), (.55, .0, z + .5 + .07 * i), (1.05, -.55, b + .42 + .05 * i)], .034, M(c[0], .6, .9, c[1]))
        else:
            moon(0, .5, z + .95, .4 + .06 * t, em=1)
            for i in range(9 + 3 * t):  # thread made of stars
                u = i / (8 + 3 * t)
                x = -1.05 + 2.1 * u
                pixel_star(x, -.2, a + .55 + (z - a + .35) * math.sin(math.pi * u) * .8, .15)
        if k == 2:
            pixel_star(0, .4, z + 1.35, .34)
    if t >= 2:
        string((-1.7, -1.3, .95), (1.7, -1.3, .95), n=13, sag=.2)
        for s in (-1, 1):
            tube([(s * 1.7, -1.3, .1), (s * 1.7, -1.3, 1.05)], .035, f)
            small_lamp(s * 1.7, -1.3, .8, .13)
    if t >= 3:
        x, y, q = tops[0]
        for s in (-1, 1):
            sky_lamp(s * 1.75, .6, q + .1, .26, P((ROSE, SKY_)[s > 0], .9))
        sparks(8, 1.7, 1.4, 4.2)


def spring(t):
    "both wells in one: water falling from bowl to bowl under the moon"
    f = brass() if t < 3 else silver()
    blue, deep = paper(0x74ABEA, .8, 0x4A8FF0), paper(0x7C84F2, .7, 0x6A74FF)
    water = M(0xBFE6FF, .12, .9, 0x6FC0FF)
    paved(1.95, .22, mat=M(0x5B54AC, .6, coat=.2), trim=f)
    lamp(1.7, .8, blue, f, (0, 0, .58), ribs=16, pw=2.8, cap=False, w=.028)
    tor(1.24, .085, f, (0, 0, .95))
    cyl(1.22, 1.22, .05, water, (0, 0, .95), bevel=0)
    z = .95
    for i, q in enumerate((.82, .54, .36)[:t + 1 if t < 3 else 3]):
        cyl(.12, .16, .55, f, (0, .15, z + .27))
        z += .68
        lamp(q, .4, (deep, blue, deep)[i], f, (0, .15, z), ribs=12, pw=2.4, cap=False)
        tor(q * .72, .05, f, (0, .15, z + .19))
        cyl(q * .7, q * .7, .04, water, (0, .15, z + .19), bevel=0)
        for k in range(9):  # falls
            a = TAU * k / 9 + i * .3
            c, s = math.cos(a), math.sin(a)
            tube([(q * .7 * c, .15 + q * .7 * s, z + .2), (q * 1.08 * c, .15 + q * 1.08 * s, z + .1), (q * 1.16 * c, .15 + q * 1.16 * s, z - .52)], .035, M(0xE4F5FF, .2, 1.3, 0xA8DAFF))
    mr = .62 + .1 * t
    moon(0, .15, z + .25 + mr, mr, em=.6, tilt=28)
    light('POINT', (-.4, -1.2, z + mr), 14, 0xFFD28A, .4)
    if t >= 2:
        for s in (-1, 1):
            tube([(s * 1.72, .3, .2), (s * 1.95, .28, 1.5), (s * 1.7, .24, 2.35), (s * 1.42, .2, 2.2)], .055, f)
            small_lamp(s * 1.42, .2, 1.95, .2, mat=paper(0xC9B6FF, 1.3, 0xA58AFF))
    for a in (205, 238, 300, 335):  # lilies and lamps on the water
        x, y = 1.0 * math.cos(R(a)), 1.0 * math.sin(R(a))
        for k in range(6):
            sph(.08, M(0xFBC4DA, .7, .5, 0xF7A0C4), (x + .07 * math.cos(TAU * k / 6), y + .07 * math.sin(TAU * k / 6), 1.02), sc=(1, .6, .7), rot=(0, 0, 60 * k))
        sph(.05, M(0xFFF0C0, .5, 3, WARM), (x, y, 1.07))
    for a in (225, 268, 315):
        x, y = 1.85 * math.cos(R(a)), 1.85 * math.sin(R(a))
        lamp(.2, .34, pale(), f, (x, y, .36), ribs=8, w=.014)
    if t >= 3:
        pts = [(2.0 * math.cos(TAU * i / 40) * .75, .15 + 2.0 * math.sin(TAU * i / 40) * .75, z + .7 + .4 * math.cos(TAU * i / 40)) for i in range(40)]
        tube(pts, .022, f, cyc=True)
        for i in range(8):
            q = pts[i * 5 + 2]
            pixel_star(q[0], q[1], q[2] - .1, .2)


def tower(t):
    "both posts in one: floor on floor, and lanterns leaving all night"
    f = brass() if t < 3 else silver()
    teal, cream, rosy = P(LAGOON, .42), paper(0xFFEBC8, .6, 0xFFC87E), paper(0xF8D9C8, .5, 0xF7A888)
    paved(1.62, .18, mat=M(0x46589A, .7), trim=f)
    z, r = .18, 1.18
    for i in range(3 + t):
        h = .86 - .06 * i
        q = r * (1 - .115 * i)
        wall(q, z, z + h, cream if i % 2 == 0 else rosy, ribs=8, frame=f, bulge=.07, rib=.04, w=.03)
        for a in ((-90,) if i else ()) + (-35, -145):
            (x, y), tu = on_wall(q * 1.05, a)
            lattice(.3 * (1 - .07 * i), .36, x, y, z + h * .24, tu, nx=2, nz=3, arch=True, who=('cat', None, 'sleeper', None, 'moth', None)[i] if a != -145 else None)
        if i == 0:
            door(0, -q * 1.06, z, 0, w=.46, h=.7, noren=M(0x2F9C98, .8))
        z += h
        last = i == 2 + t
        hr = .62 if last else .24
        e = q * 1.36
        roof(e, hr, teal, z, ribs=8, up=.1, top=.3 if last else .7, frame=f, rib=.07, motif='heart' if last else None, fringe=pale(.9))
        for a in (-157, -112, -67, -22):
            small_lamp(e * .9 * math.cos(R(a)), e * .9 * math.sin(R(a)), z - .15, .085, glow=.9, hang=.12)
        z += hr if last else .18
    envelope(0, -1.62, 1.12, 1.0, turn=0, tilt=-6, d=.08, em=.5)
    for i in range(3):  # calls going out
        tor(.2 + .16 * i, .022, M(0xFFF0C0, .5, 2.6, WARM), (0, 0, z + .24 + .2 * i))
    cyl(.03, .05, .9, f, (0, 0, z + .4))
    pixel_star(0, 0, z + .82, .34)
    for s, y, h in ((-1, -.2, 1.55), (1, -.2, 1.35)):  # chutes to both sides
        ch = [(s * .8, -.2, h), (s * 1.35, -.35, h - .05), (s * 1.62, -.55, h - .55), (s * 1.6, -.85, .45)]
        tube(ch, .17, paper(0xFFE3B0, .7, 0xFFC070))
        tor(.18, .035, f, ch[-1], rot=(40, 0, 0))
        box(.3, .3, .26, M(0xD8A878, .8), (s * 1.6, -1.12, .3), bevel=.02)
        box(.31, .05, .27, M(0xD8506B, .6), (s * 1.6, -1.12, .3), bevel=.004)
    sky = [(-1.5, 0, z - .2, .3, ROSE), (1.55, .1, z - .6, .32, GOLDEN), (-1.75, .1, z - 1.7, .26, SKY_), (1.8, 0, z - 2.1, .26, LILAC), (-.95, .2, z + .75, .24, GOLDEN), (1.05, .2, z + .6, .24, MINT)]
    for x, y, q, s, c in sky[:2 * t]:
        sky_lamp(x, y, q, s, P(c, .9))


def spire(t):
    "three homes stacked up to the clouds, under one nightcap"
    f = brass() if t < 3 else silver()
    paved(1.6, .18, mat=M(0x6A548E, .7), trim=f)
    z = .18
    cols = (GOLDEN, SKY_, ROSE, LILAC, MINT, CORAL)
    n = 3 + t
    who = ('cat', 'sleeper', 'moth', 'sleeper', 'cat', 'sleeper')
    white = M(0xF3ECFF, .95, .22, 0xCFC4FF)
    for i in range(n):
        q = 1.12 * (1 - .085 * i)
        ox = (.1, -.12, .1, -.08, .06, 0)[i]
        h = .74
        wall(q, z, z + h, paper(*(CREAM_[0], .5, CREAM_[1])) if i % 2 == 0 else paper(0xF6D6E0, .5, 0xF29AB8), ribs=8, frame=f, bulge=.08, rib=.04, w=.03, loc=(ox, 0))
        for a in (-112, -62, -15) if i else (-35, -145):
            (x, y), tu = on_wall(q * 1.06, a)
            lattice(.3, .36, ox + x, y, z + .2, tu, nx=2, nz=3, arch=True, who=who[i] if a in (-62, -35) else None)
        if i == 0:
            door(ox, -q * 1.07, z, 0, w=.42, h=.62, mat=wood(0x7D5BC0))
        z += h
        if i < n - 1:
            roof(q * 1.3, .26, P(cols[i]), z, ribs=8, up=.1, top=.74, frame=f, fringe=pale(.9), loc=(ox, 0))
            for a in (-150, -30):
                small_lamp(ox + q * 1.2 * math.cos(R(a)), q * 1.2 * math.sin(R(a)), z - .16, .1, glow=1.1, hang=.13)
            z += .2
    # the nightcap
    q = 1.12 * (1 - .085 * (n - 1))
    tor(q * 1.05, .16, M(0xFFF3E2, .95, .15, 0xFFE2C0), (0, 0, z + .05))
    c1, c2 = P(NIGHT, .4), P(LILAC, .4)
    path = [(0, 0, z + .05), (.03, 0, z + .7), (.22, -.05, z + 1.2), (.72, -.16, z + 1.32), (1.05, -.24, z + .9)]
    prev = None
    m = 11
    from square import bend
    tip = bend(path, [q * 1.02, q * .8, q * .52, .28, .13], [c1, c2], 9)
    sph(.19, M(0xFFF3E2, .95, .5, 0xFFDFA0), tip)
    # clouds about the upper floors
    for k, (x, y, h, s) in enumerate([(-1.25, -.35, z - .7, .9), (1.3, -.2, z - 1.5, 1), (-1.35, -.1, z - 2.4, .8), (1.25, -.5, z - .1, .7)][:1 + t]):
        for dx, dy, dz, r in ((0, 0, 0, .34), (.32, .05, -.05, .25), (-.32, 0, -.06, .26), (.12, -.18, .12, .22), (-.14, -.12, .15, .24)):
            sph(r * s, white, (x + dx * s, y + dy * s, h + dz * s))
    pot(-1.2, -1.0, .15, seed=3)
    pot(1.22, -1.02, .15, col=0xFFE2A0, seed=5)
    if t >= 2:
        moon(-1.0, .1, z + .85, .3, em=1.1)
    if t >= 3:
        sparks(9, 1.5, 1.6, z + 1)


def carnival(t):
    "theatre, rides and tame nightmares in one place"
    import places
    f = brass()
    paved(2.1, .18, mat=M(0x4A3A8C, .7), trim=f)
    # the wheel behind
    W, zc = 1.18 + .1 * t, 2.05 + .12 * t
    e = empty((.55, .95, zc), (0, 0, 20))
    for y in (-.12, .12):
        tor(W, .05, f, (0, y, 0), par=e, rot=(90, 0, 0), n=90)
    for k in range(10):
        a = TAU * k / 10
        x, z = W * math.cos(a), W * math.sin(a)
        c = (ROSE, SKY_, GOLDEN, MINT, LILAC)[k % 5]
        tube([(0, 0, 0), (x, 0, z)], .024, f, par=e)
        lamp(.22, .34, paper(c[0], .9, c[1]), f, (x, 0, z - .22), ribs=6, par=e)
        sph(.055, M(0xFFF3CF, .5, 3.5, WARM), (x * 1.03, -.17, z * 1.03), par=e)
    plate(starpts(.34, .17), .1, M(0xFFD66B, .5, 2, 0xFFC24A), (0, -.2, 0), bevel=.05, par=e)
    for s in (-1, 1):
        tube([(s * .75, -.22, .2 - zc), (0, -.18, 0)], .055, f, par=e)
    # the big top
    x, y, r = -.62, -.35, 1.08
    stripes = [P(ROSE, .5), paper(0xFFF0DC, .6, WARM)]
    wall(r, .18, 1.2, paper(CREAM_[0], .5, CREAM_[1]), ribs=12, frame=f, bulge=.05, rib=.04, loc=(x, y))
    roof(r * 1.28, .85, stripes[0], 1.2, ribs=12, up=.1, top=.3, frame=f, rib=.07, motif='star', fringe=pale(.9), loc=(x, y))
    z = 2.05
    if t >= 2:
        lamp(.42, .5, stripes[1], f, (x, y, z + .25), ribs=10)
        z += .5
    flag(x, y, z, .75, col=0xE0508A, what='star', turn=0)
    p = plate(archpts(1.0, .95, top=.8), .1, f, (x, y - r * 1.06, .2), bevel=.04)
    plate(archpts(.84, .84, top=.8), .05, M(0xFFF2D2, .8, 1.6, 0xFFCF82), (x, y - r * 1.06 - .08, .22), bevel=.01)
    for s in (-1, 1):
        for k in range(2):
            tube([(x + s * (.38 - .1 * k), y - r * 1.06 - .13, .24), (x + s * (.4 - .1 * k), y - r * 1.06 - .15, .6), (x + s * (.36 - .1 * k), y - r * 1.06 - .13, .95 - .06 * (1 - k))], .06, M(0xD0476F, .75, .3, 0xE0507A))
    places.monster(x, y - r * 1.06 - .22, .22, .8, 0x9B6AF0, rot=0)
    # tame nightmares in line, and a small merry-go-round
    for k, (a, b, c) in enumerate([(.62, -1.55, 0x35B5B0), (1.12, -1.35, 0xF2805A), (-1.72, -1.0, 0x5C86F0)][:t + 1 if t < 3 else 3]):
        places.monster(a, b, .18, .75, c, rot=10 - 14 * k)
    cx, cy = 1.28, -.42
    cyl(.6, .6, .14, M(LILAC[1], .6), (cx, cy, .25), bevel=.04)
    cyl(.07, .07, .9, f, (cx, cy, .7))
    roof(.76, .42, P(LILAC, .5), 1.12, ribs=10, up=.08, top=.16, frame=f, fringe=pale(.9), loc=(cx, cy))
    for k in range(4):
        a = TAU * k / 4 - .6
        tube([(cx + .42 * math.cos(a), cy + .42 * math.sin(a), .32), (cx + .42 * math.cos(a), cy + .42 * math.sin(a), 1.1)], .015, f)
        places.monster(cx + .42 * math.cos(a), cy + .42 * math.sin(a), .36, .5, (0xF0B040, 0xE070B0, 0x5C86F0, 0x35B5B0)[k], rot=a * 57 + 90)
    if t >= 2:
        string((x, y - .3, 1.95), (1.9, -1.0, 1.0), n=12, sag=.25)
    for s, q in ((-1.75, -.2), (1.9, -1.0)):
        tube([(s, q, .1), (s, q, 1.0)], .035, f)
        small_lamp(s, q, .75, .16)
    if t >= 3:
        for a, b, h, c in ((-1.7, .5, 3.0, GOLDEN), (-1.1, .7, 3.7, SKY_), (1.95, .4, 3.0, ROSE)):
            sky_lamp(a, b, h, .28, P(c, .9))


def great(t):
    "the Dreamloom: warp of light, a river of cloth, the moon for a bobbin"
    f = brass() if t < 3 else silver()
    plinth(2.15, .2, sq=5, mat=M(0x3E4496, .7), trim=f)
    paved(1.75, .34, sq=5, mat=M(0x5B54AC, .7), trim=f)
    H, W = 3.3 + .25 * t, 1.3
    body = paper(0xE6D0F6, .45, 0xC08AF0)
    for s in (-1, 1):  # two lantern towers carry the beam
        x = s * W
        z = .34
        for i, h in enumerate([.8] * (3 + (t > 1))):
            q = .5 * (1 - .06 * i)
            wall(q, z, z + h, paper(CREAM_[0], .5, CREAM_[1]) if i % 2 == 0 else body, ribs=8, frame=f, bulge=.07, rib=.04, w=.026, loc=(x, .3))
            (u, v), tu = on_wall(q * 1.06, -90)
            lattice(.3, .42, x + u, .3 + v, z + .2, tu, nx=2, nz=3, arch=True, who=('cat', 'moth', 'sleeper', 'moon')[(i + (s > 0)) % 4])
            z += h
            roof(q * 1.42, .2, P((CORAL, LILAC, SKY_, ROSE)[i % 4]), z, ribs=8, up=.1, top=.72, frame=f, fringe=pale(.9), loc=(x, .3))
            z += .15
        roof(.6, .6, P(NIGHT if s < 0 else CORAL), z, ribs=8, up=.12, top=.14, frame=f, motif='star', fringe=pale(.9), loc=(x, .3))
        pixel_star(x, .2, z + .62, .3)
    top = H - .3
    for z in (top, 1.0):  # beams
        tube([(-W, .2, z), (W, .2, z)], .12, f)
        for s in (-1, -.5, 0, .5, 1):
            tor(.14, .03, M(0xFFF0C0, .4, 1.5, WARM), (s * W * .8, .2, z), rot=(0, 90, 0))
    cols = (CORAL, GOLDEN, MINT, SKY_, LILAC, ROSE)
    n = 24
    for i in range(n):  # the warp
        x = -.78 + 1.56 * i / (n - 1)
        c = cols[i * 6 // n]
        tube([(x, .12, 1.0), (x, .12, top)], .012, M(c[0], .5, 1.6, c[1]))
    s = 1.56 / 18
    for j in range(5 + 3 * t):  # a picture grows in squares
        for i in range(18):
            c = cols[(i + j) // 3 % 6]
            on = (i - 9) ** 2 + (j - 5) ** 2 < 17 and not (i - 11) ** 2 + (j - 6) ** 2 < 11
            box(s * .94, .05, s * .94, M(0xFFF0C4, .6, 1.6, WARM) if on else M(c[0], .7, .55, c[1]), (-.78 + s * (i + .5), .06, 1.12 + s * (j + .5)), bevel=.008)
    cloth(0, 0, 1.02, 1.56, .86, cols, out=1.95)
    yarn(0, .2, top + .55, .46, LILAC if t < 3 else GOLDEN)
    moon(.05, .1, top + 1.0 + .1 * t, .85 + .1 * t, em=.9, tilt=28)
    for s_, c in ((-1, CORAL), (1, SKY_)):
        yarn(s_ * 1.62, -1.15, .5, .28, c)
        lamp(.2, .34, pale(), f, (s_ * 1.15, -1.55, .36), ribs=8, w=.014)
    if t >= 2:
        for s_ in (-1, 1):
            for k in range(2):
                c = cols[k + (s_ > 0) * 3]
                tube([(s_ * .3, .1, top + .5), (s_ * 1.2, -.2, top + .9 + .3 * k), (s_ * 1.95, -.4, top + .1 + .3 * k), (s_ * 1.7, -.6, top - .9 + .2 * k), (s_ * 2.05, -.7, top - 1.6)], .05, M(c[0], .6, .8, c[1]), radii=[.3, 1, 1, 1, .2])
    if t >= 3:
        sparks(10, 1.9, 1.6, top + 1.4)


ALL = dict(hall_1=(lambda t: hall(1, t), 840, 6.6, 2.3), hall_2=(lambda t: hall(2, t), 880, 6.6, 2.4), hall_3=(lambda t: hall(3, t), 920, 6.6, 2.5),
           spring=(spring, 820, 6.2, 2.0), tower=(tower, 780, 8.2, 3.2), spire=(spire, 740, 8.0, 3.1), carnival=(carnival, 940, 6.6, 2.1), great=(great, 1040, 7.6, 2.9))


def jobs(job):
    for n, (fn, w, h, mid) in ALL.items():
        for t in (1, 2, 3):
            job(f'landmark_{n}_{t}', folder='landmarks', group='district', size=(6.2, h), mid=mid, width=w, mppu=324,
                pool_at=[(0, -.5, 2.6)], pool=.9)(lambda fn=fn, t=t: fn(t))
