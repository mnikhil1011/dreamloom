"""The islands' own buildings (1.9) as paper lanterns, and the small
pictures of each island on the world map."""
from paper import *
from landmarks import P, CORAL, LAGOON, SKY_, ROSE, LILAC, GOLDEN, MINT, NIGHT, CREAM_, paved, yarn, sparks
from places import monster
from late import house, puffs, cloudbed, B, fluff, star, balloon

CREAMY = (0xFFF0DC, WARM)


def dome(x, y, z, r, c, f, ribs=10, stars=0):
    pts = [(r * math.cos(R(a)), z + r * 1.05 * math.sin(R(a))) for a in range(0, 91, 9)]
    shell(pts, P(c, .75), (x, y, 0), rib=.04, ribs=ribs)
    for k in range(ribs):
        tube([(x + p[0], y + p[1], p[2]) for p in edge(pts, TAU * k / ribs, rib=.04)], .022, f)
    tor(r * 1.0, .04, f, (x, y, z))
    return z + r * 1.05


def greenhouse(k):
    f = brass()
    paved(1.55, .16, cols=(0x5FA88C, 0x73BE9C, 0x4F9880), mat=M(0x4A5AA8, .8), trim=f)
    r = .85
    wall(r, .16, .55, B(2), ribs=10, frame=f, bulge=.02, rib=.03)
    z = dome(0, 0, .55, r, (0xC8F4E8, 0x86E4CC), f)
    if k >= 3:
        wall(.4, z - .1, z + .3, B(0), ribs=8, frame=f, bulge=.03, rib=.03, w=.02)
        z = dome(0, 0, z + .3, .42, (0xC8F4E8, 0x86E4CC), f, ribs=8)
    pixel_star(0, 0, z + .16, .3)
    door(0, -r - .02, .16, 0, w=.4, h=.6)
    for i, (x, c) in enumerate(((1.02, ROSE), (-1.02, SKY_))[:k]):
        wall(.42, .16, .45, B(0), ribs=8, frame=f, bulge=.02, rib=.03, w=.02, loc=(x, -.3))
        q = dome(x, -.3, .45, .44, c, f, ribs=8)
        pixel_star(x, -.3, q + .1, .18)
    for i in range(7):  # star seedlings all round
        a = R(-165 + 25 * i)
        x, y = 1.36 * math.cos(a), 1.36 * math.sin(a)
        if abs(x) < .3:
            continue
        tube([(x, y, .16), (x + .02, y, .45)], .018, M(0x4FA080, .8))
        plate(starpts(.1, .05), .05, star(2), (x + .02, y, .5), bevel=.015, rot=(0, 0, 20))


def barn():
    f = brass()
    paved(1.4, .14, sq=5, cols=(0x5FA88C, 0x73BE9C, 0x4F9880), mat=M(0x4A5AA8, .8), trim=f)
    wall(1.0, .14, 1.1, P(CORAL, .5), sq=5, ribs=4, frame=f, bulge=.05, w=.036)
    plate(archpts(1.0, .86, top=.7), .1, f, (0, -1.02, .14), bevel=.03)
    plate(archpts(.86, .78, top=.7), .05, M(0xFFF0C4, .8, 1.7, 0xFFC86A), (0, -1.08, .14), bevel=.01)
    for s in (-1, 1):  # doors folded back
        e = empty((s * .5, -1.1, .14), (0, 0, s * 38))
        plate([(0, 0), (s * .44, 0), (s * .44, .72), (0, .72)], .06, P(ROSE, .5), (0, 0, 0), bevel=.02, par=e)
        for a, b in (((.04, .06), (.4, .66)), ((.4, .06), (.04, .66))):
            tube([(s * a[0], -.05, a[1]), (s * b[0], -.05, b[1])], .02, f, par=e)
    lattice(.5, .5, 1.04, 0, .4, 90, nx=3, nz=3, arch=True, who='cat')
    z = 1.1
    roof(1.32, .36, P(LILAC), z, sq=4, ribs=8, up=.14, top=.64, frame=f, fringe=pale(.9))
    roof(.92, .5, P(LILAC), z + .34, sq=4, ribs=8, up=.05, top=.2, frame=f, motif='star')
    pixel_star(0, 0, z + 1.05, .32)
    for x, y, h, s in ((-.25, -1.25, .24, .2), (.2, -1.3, .24, .22), (0, -1.2, .5, .2), (.75, -1.25, .22, .15)):
        plate(starpts(s, s * .52), .1, M(0xFFE08A, .5, 1.6, 0xFFC24A), (x, y, h), bevel=.04, rot=(-14, 0, 40 * x))


def bell(k):
    "the diving bell; its picture has no ground"
    f = brass()
    c = (LAGOON, SKY_, LILAC)[k - 1]
    lamp(.82, 1.5, P(c, .55), f, (0, 0, 1.05), ribs=12, pw=2.2, cap=False, w=.026)
    cyl(.36, .42, .16, f, (0, 0, 1.84), bevel=.04)
    dome(0, 0, 1.9, .3, CORAL, f, ribs=8)
    tor(.13, .035, f, (0, 0, 2.32), rot=(90, 0, 0))
    for r, y in ((.52, -.86), (.6, -.76)):
        tor(r, .07, f, (0, y, 1.05), rot=(90, 0, 0))
    cyl(.5, .5, .08, M(0xFFF2D2, .3, 1.5, 0xFFCF82, coat=.9), (0, -.88, 1.05), rot=(90, 0, 0), bevel=.02)
    cyl(.58, .58, .4, f, (0, -.62, 1.05), rot=(90, 0, 0), bevel=.03)
    pixels('cat', .5, (0, -.95, .82), M(INK, .6), depth=.02)
    for i in range(10):
        a = TAU * i / 10
        sph(.035, f, (.6 * math.cos(a), -.84, 1.05 + .6 * math.sin(a)))
    for s in (-1, 1)[:1 + (k > 1)]:
        tube([(s * .7, -.1, 1.35), (s * .95, -.25, 1.5)], .05, f)
        lamp(.18, .28, pale(2), f, (s * 1.02, -.3, 1.52), ribs=8, w=.014)
    for s in (-1, 1):
        tube([(s * .4, -.1, .42), (s * .5, -.15, .08)], .07, f)
        sph(.12, f, (s * .5, -.18, .06), sc=(1, 1.3, .5))
        tube([(s * .75, -.2, .75), (s * 1.05, -.4, .5), (s * .95, -.6, .3)], .05, P(GOLDEN, .5))
        for q in (-1, 1):
            tube([(s * .95, -.6, .3), (s * .95 + q * .12, -.65, .2), (s * .95 + q * .04, -.68, .08)], .03, f)
    if k > 2:
        crown(2.24, .26)
        for i in range(3):
            plate(starpts(.11, .055), .04, star(1.8), ((-.62, .62, .0)[i], (-.66, -.66, -.8)[i], (1.62, 1.62, 1.8)[i]), bevel=.015)


def station():
    f = brass()
    w = wood(0x9A6250)
    H = 1.0
    for x in (-1.3, 0, 1.3):
        for y in (-1.0, 1.0):
            cyl(.1, .1, H + .5, wood(0x7A4B52), (x, y, H / 2 - .15), n=16, bevel=.02)
    for i in range(10):
        box(.3, 2.3, .1, w, (-1.4 + .31 * i, 0, H), bevel=.03)
    tube([(-1.55, -1.17, H), (1.55, -1.17, H)], .05, f)
    z = H + .05
    for i in range(5):
        q = .56 * (1 - .07 * i)
        wall(q, z, z + .52, P(CORAL if i % 2 else CREAMY, .55), ribs=8, frame=f, bulge=.03, rib=.03, loc=(-.55, .3))
        if i % 2 == 0:
            (u, v), tu = on_wall(q * 1.04, -70)
            lattice(.24, .32, -.55 + u, .3 + v, z + .08, tu, nx=2, nz=2, arch=True, who='cat' if i == 2 else None)
        z += .52
    cyl(.5, .54, .08, w, (-.55, .3, z + .03), bevel=.03)
    lamp(.34, .5, paper(0xFFF2C0, 2.2, 0xFFCF60), f, (-.55, .3, z + .32), ribs=8, cap=False)
    roof(.55, .42, P(NIGHT), z + .56, ribs=8, up=.1, top=.1, frame=f, fringe=pale(.9), loc=(-.55, .3))
    moon(-.55, .3, z + 1.2, .22, em=1.2)
    house(.72, -.1, .58, .72, B(0), P(LAGOON), z=H + .05, rh=.5, win=(-125, -55), who=(None, 'sleeper'))
    for i in range(5):  # steps to the boats
        box(.6, .22, .07, w, (-.6, -1.3 - .2 * i, H - .16 - .18 * i), bevel=.02)
    for x in (-1.45, 1.45):
        tube([(x, -1.05, H), (x, -1.05, H + .9)], .035, f)
        small_lamp(x, -1.05, H + .66, .15)
    for x, c in ((.3, CORAL), (1.0, SKY_), (-1.35, GOLDEN)):
        tube([(x, -1.2, H), (x, -1.2, .55)], .015, f)
        sph(.14, P(c, .8), (x, -1.2, .45))


def glass(k):
    "the Great Hourglass, [k] of 4 full below"
    f = brass()
    paved(1.35, .16, mat=M(0xC98F5C, .8), cols=(0xF2C894, 0xE8B67C, 0xF7D8AC))
    cyl(1.0, 1.05, .22, P(LILAC, .4), (0, 0, .28), bevel=.06)
    tor(1.02, .045, f, (0, 0, .4))
    z0, h = .42, 2.5
    gl = M(0xCFE6FF, .08, .28, 0x9FC8FF, coat=1)
    prof = [(.06 + .62 * abs(math.cos(math.pi * i / 24)) ** .75, z0 + h * i / 24) for i in range(25)]
    # sand first, a little inside; the paper-thin glass only as ribs
    sand = M(0xFFDC96, .7, 1.2, 0xFFB94F)
    fill = k / 4
    def part(a, b):
        p = [(max(.02, q[0] - .03), q[1]) for q in prof if a <= q[1] <= b]
        if len(p) > 1:
            shell([(0, p[0][1])] + p + [(0, p[-1][1] + (.1 if b < z0 + h / 2 else -.05))], sand)
    part(z0, z0 + .05 + h * .43 * fill)
    part(z0 + h * .5, z0 + h * .5 + h * .43 * (1 - fill))
    empty_ = P((0xBFD8FF, 0x86B0FF), .35)
    part_ = [(q[0] - .05, q[1]) for q in prof]
    shell([(0, z0)] + part_ + [(0, z0 + h)], empty_)
    for i in range(12):
        tube([(q[0] * math.cos(TAU * i / 12), q[0] * math.sin(TAU * i / 12), q[1]) for q in prof], .014, f)
    if 0 < k < 4:
        tube([(0, 0, z0 + h * .5), (0, 0, z0 + .2)], .03, sand)
    for i in range(4):
        a = R(45 + 90 * i)
        tube([(.86 * math.cos(a), .86 * math.sin(a), .4), (.86 * math.cos(a), .86 * math.sin(a), z0 + h)], .06, f)
    z = z0 + h
    cyl(1.0, 1.0, .16, P(LILAC, .4), (0, 0, z + .06), bevel=.05)
    tor(1.0, .045, f, (0, 0, z))
    roof(1.15, .55, P(CORAL), z + .12, ribs=8, up=.1, top=.14, frame=f, motif='star', fringe=pale(.9))
    moon(0, 0, z + .95, .3, em=1.2)
    for a in (-135, -45):
        lamp(.18, .32, pale(), f, (1.15 * math.cos(R(a)), 1.15 * math.sin(R(a)), .34), ribs=8, w=.014)


def night_market():
    f = brass()
    paved(1.75, .14, mat=M(0xC98F5C, .8), cols=(0xF2C894, 0xE8B67C, 0xF7D8AC))
    n = 10
    for i in range(n):
        a = TAU * i / n
        tube([(1.05 * math.cos(a), 1.05 * math.sin(a), .1), (1.05 * math.cos(a), 1.05 * math.sin(a), 1.1)], .035, f)
    cyl(.8, .8, .9, M(0xFFE3B0, .8, 1.0, 0xFFC070), (0, .1, .55), bevel=.03)
    pr = [(1.42, 1.02), (1.3, 1.16), (.75, 1.6), (.3, 2.1), (.1, 2.4)]
    for i in range(12):  # a striped tent
        m = P(ROSE if i % 2 else CREAMY, .55)
        def g(u, v, i=i):
            t = v * (len(pr) - 1)
            j = min(int(t), len(pr) - 2)
            r = pr[j][0] + (pr[j + 1][0] - pr[j][0]) * (t - j)
            z = pr[j][1] + (pr[j + 1][1] - pr[j][1]) * (t - j)
            a = TAU * (i + u) / 12
            return (r * math.cos(a), r * math.sin(a), z + .06 * math.sin(math.pi * u) * (1 - v) - (.09 * math.sin(math.pi * u) if v < .02 else 0))
        grid(g, 8, 24, None, thick=.035).data.materials.append(m)
        a = TAU * i / 12
        small_lamp(1.36 * math.cos(a), 1.36 * math.sin(a), .8, .08, glow=1.2, hang=.12)
    moon(0, 0, 2.7, .28, em=1.2)
    for s, c in ((-1, SKY_), (1, GOLDEN)):
        e = empty((s * .72, -1.12, .14), (0, 0, s * 24))
        box(.85, .4, .42, wood(0x9A6250), (0, 0, .21), par=e, bevel=.04)
        box(.92, .46, .05, f, (0, 0, .44), par=e, bevel=.015)
        for i in range(4):
            q = (0x9FD4FF, 0xF7A8C0, 0xFFD98A, 0xC9B2FF)[i]
            sph(.09, M(q, .15, 1.2, q, coat=.8), (-.3 + .2 * i, -.05, .55), par=e)
        plate([(-.42, 0), (.42, 0), (.42, .3), (-.42, .3)], .03, P(c, .6), (0, -.22, .04), bevel=.01, par=e)
    yarn(0, -1.45, .32, .2, LILAC)


def sand_train():
    f = brass()
    for y in (-.3, .3):
        tube([(-1.75, y, .06), (1.75, y, .06)], .035, f)
    for i in range(12):
        box(.1, .85, .05, wood(0x9A6250), (-1.65 + .3 * i, 0, .02), bevel=.01)
    # the engine: an hourglass boiler
    x = .75
    o = empty((x + .15, 0, .55), (0, 90, 0))
    pts = [(.12 + .26 * abs(math.cos(math.pi * i / 16)) ** .8, -.5 + i / 16) for i in range(17)]
    shell([(0, -.5)] + pts + [(0, .5)], M(0xFFDC96, .4, 1.3, 0xFFB94F, coat=.6), par=o)
    for q in (-.5, 0, .5):
        tor(.4 if q else .16, .045, f, (0, 0, q), par=o)
    for i in range(4):
        a = R(45 + 90 * i)
        tube([(.39 * math.cos(a), .39 * math.sin(a), -.5), (.39 * math.cos(a), .39 * math.sin(a), .5)], .03, f, par=o)
    sph(.14, M(0xFFF4C8, .4, 3, WARM), (x + .78, 0, .58))
    cyl(.09, .14, .3, f, (x + .4, 0, 1.08), bevel=.02)
    wall(.38, .3, 1.12, P(NIGHT, .5), sq=5, ribs=4, frame=f, w=.026, loc=(x - .72, 0))
    lattice(.36, .4, x - .72, -.4, .58, 0, nx=2, nz=2, arch=True, who='cat')
    roof(.52, .3, P(CORAL), 1.12, sq=4, ribs=8, up=.1, top=.3, frame=f, loc=(x - .72, 0))
    x = -1.05
    wall(.62, .3, .98, P(ROSE, .5), sq=8, ribs=4, frame=f, w=.026, loc=(x, 0))
    for s in (-.36, 0, .36):
        lattice(.26, .36, x + s, -.64, .46, 0, nx=2, nz=2, arch=True, who='sleeper' if s == 0 else None)
    roof(.8, .26, P(SKY_), .98, sq=6, ribs=8, up=.06, top=.6, frame=f, fringe=pale(.9), loc=(x, 0))
    for q in (-1.4, -1.05, -.7, -.12, .2, .6, .95, 1.3):
        cyl(.17, .17, .08, f, (q, -.42 if q > -.5 else -.62, .2), rot=(90, 0, 0), n=24, bevel=.02)
        sph(.05, star(1.2), (q, -.48 if q > -.5 else -.68, .2))
    for i in range(4):
        sph(.13 + .035 * i, M(0xFFE9C0, .9, .5, 0xFFD090), (1.1 - .26 * i, 0, 1.4 + .16 * i))


# ------------------------------------------------------- on the world map
def isle(r, c=(0x5FA88C, 0x73BE9C, 0x4F9880), m=0x3E7C86):
    paved(r, .2, mat=M(m, .8), cols=c)
    shell([(0, -.75), (r * .45, -.52), (r * .9, -.15), (r * 1.02, .06), (r, .12)], P(LILAC, .3), rib=.05, ribs=10)


def map_town():
    isle(1.6)
    house(-.55, .35, .55, .75, B(0), P(CORAL), z=.2, rh=.5, win=(-120, -60), who=('cat', None), motif='star')
    house(.62, .3, .5, 1.15, B(1), P(LAGOON), z=.2, rh=.5, win=(-120, -60), who=(None, 'sleeper'))
    lamp(.45, .42, P(SKY_, .8), brass(), (.05, -.75, .45), ribs=10, cap=False)
    moon(.05, -.75, .95, .28, em=1.2)
    small_lamp(-1.1, -.65, .6, .14)
    small_lamp(1.15, -.6, .6, .14)


def map_sea():
    f = brass()
    plinth(1.65, .2, mat=M(0x3A6EA8, .7), trim=f)
    cyl(1.5, 1.5, .05, M(0x9FDCFF, .12, .8, 0x5CB8FF), (0, 0, .2), bevel=0)
    b = P((0x6C86F0, 0x5A78FF), .6)
    sph(.72, b, (.1, .1, .5), sc=(1.25, .95, .8))
    tube([(.75, .2, .6), (1.15, .25, .95), (1.2, .25, 1.35)], .2, b, radii=[1.4, .8, .5])
    for s in (-1, 1):
        sph(.2, b, (1.2 + s * .2, .25, 1.42), sc=(1.2, .6, .4), rot=(0, -s * 24, 0))
        tube([(-.25 + s * .22 - .08, -.56, .62), (-.25 + s * .22, -.6, .57), (-.25 + s * .22 + .08, -.56, .62)], .022, M(INK, .6))
    for i, h in enumerate((1.25, 1.5, 1.38)):
        sph(.08 + .02 * i, M(0xDFF4FF, .2, 1.6, 0x9FDCFF), (-.1 + .13 * i, .05, h))
    for i, c in enumerate((CORAL, GOLDEN, ROSE, LILAC, MINT)):
        a = R(-160 + 33 * i)
        for q in range(3):
            tube([(1.25 * math.cos(a) + .09 * (q - 1), 1.25 * math.sin(a), .15), (1.25 * math.cos(a) + .14 * (q - 1), 1.25 * math.sin(a), .42 + .08 * (q == 1))], .055, M(c[0], .6, 1, c[1]))


def map_garden():
    f = brass()
    cloudbed(1.55, 0, .34, n=15)
    paved(1.15, .36, cols=(0x5FA88C, 0x73BE9C, 0x4F9880), mat=M(0x3E7C86, .8))
    wall(.5, .36, .6, B(0), ribs=8, frame=f)
    dome(0, .1, .6, .55, (0xC8F4E8, 0x86E4CC), f, ribs=8)
    pixel_star(0, .1, 1.35, .26)
    for i in range(7):
        a = R(-175 + 28 * i)
        x, y = .92 * math.cos(a), .92 * math.sin(a)
        tube([(x, y, .36), (x, y, .75 + .1 * (i % 2))], .02, M(0x4FA080, .8))
        plate(starpts(.19, .1), .08, M(0xFFE08A, .5, 1.8, 0xFFC24A), (x, y, .85 + .1 * (i % 2)), bevel=.03, rot=(0, 0, 12))


def map_dunes():
    isle(1.6, (0xF2C894, 0xE8B67C, 0xF7D8AC), 0xC98F5C)
    for x, y, r in ((-.8, .5, .6), (.85, .6, .7), (1.0, -.4, .4)):
        sph(r, P((0xF7D0A0, 0xF2B070), .3), (x, y, .15), sc=(1.2, 1, .5))
    f = brass()
    prof = [(.05 + .3 * abs(math.cos(math.pi * i / 16)) ** .75, .35 + 1.25 * i / 16) for i in range(17)]
    shell([(0, .35)] + prof + [(0, 1.6)], M(0xFFDC96, .4, 1.4, 0xFFB94F))
    for z in (.33, 1.62):
        cyl(.46, .46, .09, P(LILAC, .5), (0, 0, z), bevel=.03)
        tor(.46, .03, f, (0, 0, z))
    for a in (45, 135, 225, 315):
        tube([(.41 * math.cos(R(a)), .41 * math.sin(R(a)), .33), (.41 * math.cos(R(a)), .41 * math.sin(R(a)), 1.62)], .03, f)
    roof(.55, .34, P(CORAL), 1.68, ribs=8, up=.08, top=.14, frame=f)
    cyl(.4, .4, .04, M(0x9FDCFF, .12, 1, 0x5CB8FF), (-.75, -.85, .24), bevel=0)
    tor(.4, .04, M(0x5FA88C, .8), (-.75, -.85, .24))
    tube([(.75, -.95, .2), (.82, -.95, .6), (.75, -.95, .95)], .05, wood(0x9A6250))
    for i in range(6):
        a = TAU * i / 6
        tube([(.75, -.95, .95), (.75 + .22 * math.cos(a), -.95 + .22 * math.sin(a), 1.05), (.75 + .42 * math.cos(a), -.95 + .42 * math.sin(a), .85)], .05, P(MINT, .5), radii=[.6, 1, .15])


def jobs(job):
    def add(n, fn, w, ppu, h=5.6, mid=1.3, **k):
        job(n, folder='islands', group='islands', size=(k.pop('wide', 5.0), h), mid=mid, mppu=ppu, pool=0, shadow=k.pop('shadow', .6),
            **({} if 'like' in k else dict(width=w)), **k)(fn)
    for k in range(4):
        add(f'greenhouse_{k}', lambda k=k: greenhouse(k), 320 if k < 3 else 340, 170)
    add('star_barn', barn, 290, 170)
    for k in (1, 2, 3):
        add(f'nautilus_bell_{k}', lambda k=k: bell(k), 330, 240, shadow=0)
    add('drift_station', station, 640, 240, 7.4, 2.2, shadow=0, extra=dict(anchor=[327, 799]))
    for k in range(5):
        add(f'great_glass_{k}', lambda k=k: glass(k), 400, 180, 6.6, 2.1, **({'like': 'great_glass_0'} if k else {}))
    add('dune_market', night_market, 450, 170)
    add('sand_train', sand_train, 460, 170, 4, .7, az=-78)
    # Stories and trips show these over half the screen.
    add('map_town', map_town, 640, 244, shadow=0, mid=.7)
    # These stand where the map's words leave room for them: a name must
    # not cover the pier.
    add('map_sleepsea', map_sea, 508, 200, shadow=0, mid=.6, extra=dict(anchor=[254, 246]))
    add('map_stargarden', map_garden, 560, 200, shadow=0, mid=.6)
    add('map_dunes', map_dunes, 524, 200, shadow=0, mid=.7, extra=dict(anchor=[246, 310]))
