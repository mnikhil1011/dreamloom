"""The town's other districts (1.9) as paper lanterns: the Loomworks, the
boulevard's floats, the market, the hill, the edge, the gate, and the
homes and workshops of the harbour and sky towns."""
from paper import *
from landmarks import P, CORAL, LAGOON, SKY_, ROSE, LILAC, GOLDEN, MINT, NIGHT, CREAM_, paved, yarn, cloth
from places import monster
from late import house, puffs, B, fluff, star
from square import bend

BRASSY = (0xF7C98A, 0xF2A24A)


# ------------------------------------------------------------- the Loomworks
def works_hall(t):
    f = brass()
    paved(1.9, .16, sq=5)
    wall(1.5, .16, 1.15, P(BRASSY, .45), sq=5, ribs=8, frame=f, bulge=.03, w=.036)
    for s in (-.95, 0, .95):
        lattice(.68, .74, s, -1.54, .22, 0, nx=3, nz=3, arch=True, who=('spool', None, 'cat')[round(s / .95) + 1])
    for s in (-.9, 0, .9):
        lattice(.6, .6, 1.54, s, .3, 90, nx=3, nz=3, arch=True)
    roof(1.86, .3, P(CORAL), 1.15, sq=4, ribs=8, up=.12, top=.76, frame=f, fringe=pale(.9))
    n = 2 + t if t < 3 else 4  # a row of lanterns for a roof
    for i in range(n):
        x = -1.05 + 2.1 * i / (n - 1)
        for j, y in enumerate((-.62, .3)):
            lamp(.95 / n + .13, .78 + .3 * j, P((GOLDEN, ROSE, SKY_, LILAC)[(i + 2 * j) % 4], .75), f, (x, y, 1.72 + .15 * j), ribs=10, pw=2.4)
    for i in range(t):  # chimneys breathing cloud
        x, y = ((1.1, .95), (-1.0, .95), (.1, 1.1))[i]
        cyl(.24, .17, 1.5 + .15 * t, M(0xB56A5A, .8), (x, y, 1.9), n=24, bevel=.03)
        tor(.2, .05, f, (x, y, 2.65 + .07 * t))
        puffs(x + .08, y, 2.95 + .07 * t, .5)
        puffs(x + .3, y, 3.35 + .07 * t, .34)
    # the great gear, half in the wall
    e = empty((-.05, -1.66, 1.32), (0, 0, 0))
    for r in (.34, .2):
        tor(r, .05, f, (0, 0, 0), par=e, rot=(90, 0, 0))
    for k in range(10):
        a = TAU * k / 10
        box(.11, .1, .13, f, (.42 * math.cos(a), 0, .42 * math.sin(a)), par=e, bevel=.02, rot=(0, 90 - a * 57.3, 0))
    plate(starpts(.17, .085), .06, star(1.8), (0, -.06, 0), bevel=.02, par=e)
    if t > 1:
        cloth(1.05, -1.5, .75, .5, .55, (CORAL, GOLDEN, SKY_), out=.36)
    if t > 2:
        for i, c in enumerate((SKY_, ROSE)):
            yarn(-1.6 + .5 * i, -1.62, .36, .2, c)


def machine(kind, t):
    f = brass()
    c = dict(polisher=LILAC, bottler=SKY_, ribboner=ROSE)[kind]
    plinth(.92, .14, sq=5, mat=M(0x5F54A0, .7), trim=f)
    wall(.74, .14, .92, P(c, .5), sq=5, ribs=4, frame=f, bulge=.05, w=.034)
    for a in (-90, 0):
        (x, y), tu = on_wall(.78, a, 5)
        e = empty((x, y, .54), (0, 0, tu))
        cyl(.27, .27, .05, M(0xFFF2D2, .8, 1.5, 0xFFCF82), (0, -.01, 0), par=e, rot=(90, 0, 0), bevel=.01)
        tor(.28, .045, f, (0, -.03, 0), par=e, rot=(90, 0, 0))
        for k in range(3):
            tube([(.26 * math.cos(R(60 * k)), -.05, .26 * math.sin(R(60 * k))), (-.26 * math.cos(R(60 * k)), -.05, -.26 * math.sin(R(60 * k)))], .014, f, par=e)
    roof(.98, .16, P(c), .92, sq=4, ribs=4, up=.08, top=.74, frame=f, fringe=pale(.8))
    z = 1.06
    if kind == 'polisher':  # a drum of soft brushes
        for k in range(3 + t):
            x = -.42 + .84 * k / (2 + t)
            cyl(.33, .33, .13, P((GOLDEN, (0xFFF0DC, WARM), ROSE)[k % 3], .7), (x, 0, z + .3), rot=(0, 90, 0), bevel=.045)
        tube([(-.6, 0, z + .3), (.6, 0, z + .3)], .06, f)
        for s in (-.56, .56):
            tube([(s, 0, z - .1), (s, 0, z + .32)], .05, f)
        pixel_star(.1, -.3, z + .78, .26)
    elif kind == 'bottler':
        for i in range(1 + t if t < 3 else 3):
            x, y, r = ((-.28, .1, .3), (.34, -.12, .24), (.2, .42, .2))[i]
            gl = M((0xBFE6FF, 0xFFD9A0, 0xF7B4D0)[i], .12, 1.2, (0x7FC4FF, 0xFFB050, 0xF07CB0)[i], coat=.9)
            shell([(0, 0), (r, .02), (r * 1.05, r * .8), (r * .8, r * 1.5), (r * .34, r * 1.9), (r * .34, r * 2.3)], gl, (x, y, z), ribs=0)
            tor(r * .36, .035, f, (x, y, z + r * 2.3))
            sph(r * .33, M(0xA86A4A, .8), (x, y, z + r * 2.4), sc=(1, 1, .8))
    else:  # ribbons off three reels
        for k in range(1 + t if t < 3 else 3):
            x = (-.36, .3, 0)[k]
            c2 = (CORAL, GOLDEN, SKY_)[k]
            q = z + (.26 if k < 2 else .72)
            for s in (-.13, .13):
                cyl(.3, .3, .04, f, (x, s, q), rot=(90, 0, 0), bevel=.01)
            cyl(.22, .22, .24, P(c2, .8), (x, 0, q), rot=(90, 0, 0), bevel=.01)
            tube([(x, -.02, q + .2), (x + .5, -.35, q + .25), (x + .55, -.75, z - .15), (x + .35, -.98, z - .5)], .045, M(c2[0], .6, .8, c2[1]), radii=[1, 1, 1, .3])
    if t > 1:
        tube([(-.55, .5, .9), (-.55, .5, 1.75)], .06, f)
        lamp(.17, .3, pale(), f, (-.55, .5, 1.9), ribs=8, w=.014)
    if t > 2:
        for a in (-135, -45, 45):
            q = .92 * rim(R(a), 5)
            lamp(.12, .22, pale(), f, (q * math.cos(R(a)), q * math.sin(R(a)), .27), ribs=6, w=.01)


def conveyor(load):
    "in world units, along x"
    f = brass()
    L = .94
    for y in (-.27, .27):
        tube([(-L, y, .42), (L, y, .42)], .045, f)
    box(2 * L, .5, .06, M(0x4A4590, .7), (0, 0, .4), bevel=.02)
    for i in range(12):
        cyl(.045, .045, .48, P(LILAC, .5), (-L + .085 + .17 * i, 0, .44), rot=(90, 0, 0), n=16, bevel=.008)
    for x in (-L + .08, 0, L - .08):
        for y in (-.25, .25):
            tube([(x, y, 0), (x, y, .4)], .04, wood())
        small_lamp(x, -.33, .2, .06, glow=1.4, hang=.08)
    for i in range(load):
        x = (-.62, .05, .68)[i] if load > 1 else 0
        if load == 2:
            yarn(x, 0, .66, .17, (CORAL, SKY_, GOLDEN)[i])
        elif load == 3:
            lamp(.17, .3, P((GOLDEN, ROSE, MINT)[i], 1.1), f, (x, 0, .66), ribs=8, w=.012)


# ------------------------------------------------------------- the boulevard
def float_(kind):
    f = brass()
    for y in (-.52, .52):
        for x in (-.72, .72):
            cyl(.24, .24, .09, P(GOLDEN, .6), (x, y, .25), rot=(90, 0, 0), bevel=.02)
            tor(.24, .035, f, (x, y + (.05 if y > 0 else -.05), .25), rot=(90, 0, 0))
    c = dict(moon=NIGHT, sheep=ROSE, star=LAGOON)[kind]
    box(2.1, 1.05, .3, P(c, .5), (0, 0, .5), bevel=.1)
    box(2.18, 1.13, .06, f, (0, 0, .66), bevel=.025)
    for i in range(11):
        sph(.06, M((0xFFE2A0, 0xF7A8C0, 0x9FD4FF)[i % 3], .5, 2, (0xFFE2A0, 0xF7A8C0, 0x9FD4FF)[i % 3]), (-.95 + .19 * i, -.58, .42 + .05 * math.cos(i * 1.6)))
    if kind == 'moon':
        moon(.05, 0, 1.42, .72, em=1.1)
        cap = bend([(-.18, 0, 2.05), (-.12, 0, 2.3), (.1, -.03, 2.5), (.35, -.06, 2.35)], [.24, .18, .11, .05], [P(CORAL), P((0xFFF0DC, WARM), .5)], 6)
        sph(.08, M(0xFFF3E2, .9, .5), cap)
    elif kind == 'sheep':
        m = fluff(.4)
        for p, r in (((0, 0, 1.2), .46), ((.36, 0, 1.18), .34), ((-.36, 0, 1.2), .34), ((.1, -.2, 1.42), .3), ((-.15, .1, 1.5), .3)):
            sph(r, m, p)
        sph(.23, M(0x4A3A7C, .8), (-.55, -.28, 1.28), sc=(1, 1, 1.1))
        for k in (-1, 1):
            sph(.09, M(0x4A3A7C, .8), (-.55 + k * .24, -.22, 1.4), sc=(1.5, .6, .7))
            tube([(-.55 + k * .09 - .04, -.5, 1.31), (-.55 + k * .09, -.51, 1.28), (-.55 + k * .09 + .04, -.5, 1.31)], .012, M(0xFFF3E2, .8, 1))
        for x in (-.3, .3):
            for y in (-.15, .2):
                cyl(.07, .07, .3, M(0x4A3A7C, .8), (x, y, .8), n=16)
        sph(.16, P(LILAC, .8), (-.45, -.12, 1.62))
    else:
        plate(starpts(.8, .42), .3, M(0xFFE08A, .6, 1.0, 0xFFC24A), (0, 0, 1.42), bevel=.13, rot=(0, 0, 8))
        for k in (-1, 1):
            tube([(k * .17 - .07, -.33, 1.46), (k * .17, -.33, 1.41), (k * .17 + .07, -.33, 1.46)], .02, M(INK, .6))
            sph(.06, M(0xF79C9C, .8, .3), (k * .27, -.29, 1.33), sc=(1.2, .5, .7))
        tube([(-.05, -.33, 1.31), (0, -.33, 1.28), (.05, -.33, 1.31)], .018, M(INK, .6))
    for s in (-1, 1):
        tube([(s * .92, -.4, .66), (s * .92, -.4, 1.3)], .025, f)
        lamp(.13, .24, pale(), f, (s * .92, -.4, 1.42), ribs=8, w=.012)


# ---------------------------------------------------------------- the market
def stall(t, awning=False):
    f = brass()
    c = (ROSE, SKY_, GOLDEN)[t - 1] if not awning else MINT
    if not awning:
        plinth(.98, .1, sq=5, mat=M(0x5F54A0, .7), trim=f)
        box(1.5, .55, .5, wood(0x9A6250), (0, -.42, .36), bevel=.05)
        for i in range(5):
            box(.24, .03, .36, P((CREAM_, c)[i % 2], .5), (-.56 + .28 * i, -.71, .35), bevel=.015)
        box(1.62, .66, .06, f, (0, -.42, .62), bevel=.02)
        for i in range(4 + t):
            x = -.62 + 1.24 * i / (3 + t)
            q = (0xF7A8C0, 0x9FD4FF, 0xFFD98A, 0xBFF0D0, 0xC9B2FF)[i % 5]
            if t == 1:
                lamp(.12, .22, M(q, .5, 1, q), f, (x, -.45, .77), ribs=6, w=.01)
            elif t == 2:
                yarn(x, -.45, .77, .12, (CORAL, LAGOON, GOLDEN, LILAC, ROSE)[i % 5])
            else:
                cyl(.08, .09, .2, M(q, .12, 1.1, q, coat=.8), (x, -.45, .75), n=20, bevel=.02)
                sph(.05, M(0xA86A4A, .8), (x, -.45, .88))
    w = .82
    for x in (-w, w):
        for y in ((-.68, .55) if not awning else (-.55, .5)):
            tube([(x, y, .05), (x, y, 1.42)], .04, f)
    n = 8
    for i in range(n):  # a puffed striped awning, scalloped at the front
        m = P(c, .55) if i % 2 == 0 else paper(0xFFF0DC, .6, WARM)
        x0, x1 = -1.0 + 2.0 * i / n, -1.0 + 2.0 * (i + 1) / n
        def g(u, v, x0=x0, x1=x1):
            return (x0 + (x1 - x0) * u, .75 - 1.75 * v, 1.98 - .62 * v ** 1.5 + .06 * math.sin(math.pi * u) - (.1 * math.sin(math.pi * u) if v > .98 else 0))
        grid(g, 10, 14, None, thick=.04).data.materials.append(m)
        cyl(.125, .125, .035, m, ((x0 + x1) / 2, -1.0, 1.35), rot=(90, 0, 0), bevel=.01)
    tube([(-1.0, .75, 2.0), (1.0, .75, 2.0)], .045, f)
    for x in (-.8, .8) if not awning else (0,):
        small_lamp(x, -.98, 1.02, .13)
    if t > 1 and not awning:
        pixels(('star', 'moon', 'heart')[t - 1], .42, (0, .1, 2.05), M(0xFFE9A8, .5, 1.8, WARM), depth=.08)
    if t > 2 and not awning:
        string((-.98, -.9, 1.28), (.98, -.9, 1.28), n=9, sag=.16)


# ------------------------------------------------------------------ the hill
def observatory(open_):
    f = brass()
    paved(1.45, .18, mat=M(0x46509A, .7))
    wall(1.02, .18, 1.0, B(2), ribs=10, frame=f, bulge=.06, rib=.04)
    door(-.2, -1.09, .18, -8, w=.42, h=.64)
    for a, w in ((-140, 'cat'), (-50, 'moth'), (-15, None)):
        (x, y), tu = on_wall(1.08, a)
        lattice(.34, .42, x, y, .38, tu, nx=2, nz=3, arch=True, who=w)
    roof(1.4, .2, P(LILAC), 1.0, ribs=10, up=.08, top=.76, frame=f, fringe=pale(.9))
    z = 1.2
    dome = [(1.02 * math.cos(R(a)), z + 1.0 * math.sin(R(a))) for a in range(0, 91, 6)]
    shell(dome, P(NIGHT, .5), rib=.03, ribs=12)
    for k in range(12):
        tube(edge(dome, TAU * k / 12, rib=.03), .022, f)
    tor(1.04, .06, f, (0, 0, z))
    rnd = random.Random(4)
    for i in range(12):  # stars pricked in the dome
        a, b = R(-165 + 28 * i), R(20 + 40 * rnd.random())
        x, y, q = 1.05 * math.cos(b) * math.cos(a), 1.05 * math.cos(b) * math.sin(a), z + 1.03 * math.sin(b)
        sph(.035 + .02 * (i % 2), M(0xFFF0C0, .4, 3, WARM), (x, y, q))
    if open_:
        e = empty((0, 0, z + .3), (0, 0, 10))
        g = lambda u, v: ((u - .5) * .52, -1.06 * math.cos(R(12 + 66 * v)), 1.04 * math.sin(R(12 + 66 * v)) - .3)
        grid(g, 4, 14, None, thick=.03, par=e).data.materials.append(M(0xFFE9A8, .6, 1.5, WARM))
        o = empty((.05, -.55, z + .75), (48, 0, 12))
        cyl(.2, .25, 1.1, f, (0, 0, .3), par=o, bevel=.03)
        cyl(.27, .27, .16, P(CORAL, .7), (0, 0, .85), par=o, bevel=.03)
        cyl(.22, .22, .03, M(0xDFF2FF, .05, 1.6, 0x9FD0FF), (0, 0, .94), par=o, bevel=0)
        pixel_star(.35, -1.3, z + 1.75, .28)
    else:
        moon(0, 0, z + 1.32, .3, em=1.1)
    for s in (-1, 1):
        lamp(.18, .32, pale(), f, (s * 1.12, -.85, .36), ribs=8, w=.014)


def telescope():
    f = brass()
    for a in (100, 220, 340):
        tube([(.36 * math.cos(R(a)), .36 * math.sin(R(a)), 0), (0, 0, .85)], .035, wood(0x9A6250))
    sph(.09, f, (0, 0, .87))
    o = empty((0, 0, .92), (52, 0, 35))
    cyl(.1, .14, .8, P(CORAL, .6), (0, 0, .12), par=o, bevel=.02)
    for q, r in ((-.28, .115), (.05, .13), (.5, .165)):
        tor(r, .025, f, (0, 0, q), par=o)
    cyl(.13, .13, .03, M(0xDFF2FF, .05, 1.6, 0x9FD0FF), (0, 0, .53), par=o, bevel=0)


# ------------------------------------------------------------------ the edge
def watchtower(t):
    f = brass()
    paved(1.05, .16)
    z = .16
    for i in range(2 + t):
        q = .72 * (1 - .06 * i)
        wall(q, z, z + .62, P(LILAC if i % 2 == 0 else NIGHT, .45), ribs=8, frame=f, bulge=.05, rib=.04, loc=(0, 0))
        if i:
            (u, v), tu = on_wall(q * 1.05, (-120, -60)[i % 2])
            lattice(.28, .36, u, v, z + .12, tu, nx=2, nz=2, arch=True, who=(None, 'cat', None, 'moth', None)[i])
        z += .62
        tor(q * 1.04, .045, f, (0, 0, z))
    door(0, -.76, .16, 0, w=.38, h=.52)
    q = .72 * (1 - .06 * (2 + t))
    cyl(q * 1.35, q * 1.6, .1, wood(0x9A6250), (0, 0, z + .05), bevel=.03)
    tor(q * 1.55, .035, f, (0, 0, z + .32))
    for k in range(12):
        a = TAU * k / 12
        tube([(q * 1.55 * math.cos(a), q * 1.55 * math.sin(a), z + .08), (q * 1.55 * math.cos(a), q * 1.55 * math.sin(a), z + .32)], .018, f)
    lamp(q * .92, .7, paper(0xFFF0B8, 1.9, 0xFFCF60), f, (0, 0, z + .46), ribs=8, cap=False)
    roof(q * 1.6, .62, P(CORAL), z + .8, ribs=8, up=.1, top=.1, frame=f, motif='star', fringe=pale(.9))
    pixel_star(0, 0, z + 1.56, .28)
    if t > 1:
        for s in (-1, 1):
            tube([(s * .85, -.55, .16), (s * .85, -.55, .9)], .03, f)
            small_lamp(s * .85, -.55, .66, .13)
    if t > 2:
        flag(q * 1.5, 0, z + .3, .7, col=0xE0508A, what='moon', turn=0)


def lab(t):
    f = brass()
    paved(1.3, .16, sq=5, mat=M(0x3E2F7C, .7))
    wall(.9, .16, 1.05, P((0xC9B2FF, 0x9A6CFF), .45), sq=5, ribs=4, frame=f, bulge=.05, w=.034, loc=(-.1, .1))
    door(-.45, -.86, .16, 0, w=.4, h=.62, mat=wood(0x7D3BC0))
    lattice(.62, .5, .3, -.86, .36, 0, nx=4, nz=3, who='moth')
    roof(1.24, .75, P((0x9B6AF0, 0x7E4AF5), .45), 1.05, sq=4, ribs=8, up=.16, top=.16, frame=f, fringe=pale(.9), loc=(-.1, .1))
    for k in (-1, 1):  # two horns and sleepy eyes: a tame one
        tube([(-.1 + k * .5, .0, 1.62), (-.1 + k * .72, -.02, 1.95), (-.1 + k * .6, -.05, 2.25)], .13, P(GOLDEN, .7), radii=[1.2, .8, .1])
        tube([(-.1 + k * .3 - .12, -.83, 1.42), (-.1 + k * .3, -.87, 1.35), (-.1 + k * .3 + .12, -.83, 1.42)], .028, M(INK, .6))
    tube([(.45, .6, 1.2), (.5, .6, 2.0), (.72, .6, 2.25), (.62, .6, 2.6)], .11, f)
    for i, r in enumerate((.12, .16, .13)):
        sph(r, M(0xB8F0D8, .3, 1.2, 0x7FE8C0), (.62 + .12 * (i % 2), .6, 2.82 + .26 * i))
    for i in range(2 + 2 * t):  # bottled nightmares
        a = -1.05 + .3 * i
        x, y, z = (a, -1.12, .16) if i < 4 else (1.1, -.75 + .32 * (i - 4), .16)
        c = (0x7FE8C0, 0xF2805A, 0x8FC0F2, 0xE070B0)[i % 4]
        cyl(.12, .12, .28, M(c, .1, 1.1, c, coat=.9), (x, y, z + .14), n=24, bevel=.03)
        sph(.075, M(0xA86A4A, .8), (x, y, z + .31), sc=(1, 1, .7))
        for k in (-1, 1):
            sph(.022, M(INK, .3), (x + k * .045, y - .115, z + .17))


def nook():
    "where the small friends sleep: a mound of cushions under a paper dome"
    f = brass()
    plinth(1.35, .1, mat=M(0x3E7C86, .8), trim=f)
    dome = [(1.12 * math.cos(R(a)), .1 + .98 * math.sin(R(a))) for a in range(0, 91, 6)]
    shell(dome, P(MINT, .45), rib=.06, ribs=12)
    for k in range(12):
        tube(edge(dome, TAU * k / 12, rib=.06), .024, f)
    for i in range(9):
        a, b = R(-170 + 37 * i), R(28 + 22 * (i % 3))
        pixel_star(1.14 * math.cos(b) * math.cos(a), 1.14 * math.cos(b) * math.sin(a), .12 + 1.0 * math.sin(b), .15)
    plate(archpts(.78, .68), .3, f, (0, -1.0, .1), bevel=.05)
    plate(archpts(.62, .58), .05, M(0xFFE9B8, .8, 1.5, 0xFFC86A), (0, -1.18, .1), bevel=.01)
    for k in (-1, 1):  # ears
        plate([(-.2, 0), (.2, 0), (.06 * k, .42)], .16, P(MINT, .5), (k * .5, 0, .92), bevel=.06, rot=(0, k * 14, 0))
    for i, (x, y, c) in enumerate(((-.85, -.95, ROSE), (.85, -.95, LILAC), (1.2, -.35, GOLDEN))):
        sph(.24, P(c, .5), (x, y, .2), sc=(1, 1, .5))
        tor(.17, .04, f, (x, y, .3))
    monster(.05, -1.3, .1, .5, 0xF2A05A, rot=0)
    small_lamp(-1.1, -.55, .62, .13)
    tube([(-1.1, -.55, .1), (-1.1, -.55, .85)], .03, f)


def ward():
    f = brass()
    for s in (-1, 1):
        z = house(s * .98, 0, .26, .82, P(LILAC, .45), P(NIGHT), z=0, rh=.36, win=(-90,), who=('moon' if s < 0 else 'star',), f=f, topq=.1)
        pixel_star(s * .98, 0, z + .1, .18)
    for i in range(5):  # screens of paper between them
        x = -.6 + .3 * i
        plate(archpts(.29, .62), .1, P((SKY_, LILAC)[i % 2], .5), (x, 0, 0), bevel=.025)
        plate(starpts(.09, .045), .03, star(1.7), (x, -.08, .36), bevel=.01)
    tube([(-.75, 0, .04), (.75, 0, .04)], .05, f)
    tube([(-.75, -.02, .72), (0, -.02, .62), (.75, -.02, .72)], .02, f)


def gate(p):
    "p 0: asleep; 1 to 3: the way to Dawn opens"
    f = silver()
    paved(1.75, .18, sq=5, mat=M(0x46509A, .7), trim=f)
    H = 2.55
    for s in (-1, 1):
        z = .18
        for i in range(3):
            wall(.34, z, z + .5, P((LILAC, NIGHT, LILAC)[i], .45), ribs=8, frame=f, bulge=.05, rib=.05, loc=(s * 1.05, 0))
            z += .5
            tor(.36, .05, f, (s * 1.05, 0, z))
    n = 9
    for i in range(n):  # an arch of lanterns
        a = math.pi * (i + .5) / n
        x, z = 1.05 * math.cos(a), 1.75 + 1.0 * math.sin(a)
        lamp(.25, .4, P((ROSE, GOLDEN, SKY_)[i % 3] if p else (LILAC, NIGHT)[i % 2], .9 if p else .35), f, (x, 0, z), ribs=8, w=.016)
    moon(0, -.05, 3.25, .42 + .04 * p, em=1.2 if p else .4)
    if p:  # light inside, brighter and with more colours every time
        cols = ((0xBFD4FF, 0x7FA8FF), (0xD9C2FF, 0xA88AFF), (0xFFD0E4, 0xF79CC4), (0xFFE6B0, 0xFFC25A))
        k = p + 1
        for j in range(k):
            q = 1 - j / k
            c = cols[j if p == 3 else j + (3 - p) * (j > 0)] if j < 4 else cols[-1]
            plate(archpts(1.42 * q + .02, 2.3 * q, top=1), .03, M(c[0], .8, .9 + .25 * p * j / k, c[1]), (0, .1 - .05 * j, .18), bevel=.01)
        for i in range(3 * p):
            a = i * 2.4
            pixel_star(.45 * math.cos(a), -.25 - .1 * (i % 2), .75 + 1.7 * i / (3 * p), .14)
    for s in (-1, 1):
        lamp(.2, .36, pale(1.4 if p else .5), f, (s * .75, -1.05, .38), ribs=8, w=.014)
    for i in range(2):
        box(1.0 - .2 * i, .3, .08, M(0x9A8BD6, .8), (0, -1.2 + .28 * i, .2 + .07 * i), bevel=.03)


# --------------------------------------------------- harbour and sky homes
def home(where, k):
    f = brass()
    sea = where == 'harbour'
    a, b = (SKY_, CORAL) if sea else (MINT, LILAC)
    if sea:
        plinth(1.05, .14, mat=wood(0x9A6250))
        for i in range(8):
            q = R(45 * i + 20)
            cyl(.07, .07, .24, wood(0x7A4B52), (1.05 * math.cos(q), 1.05 * math.sin(q), .1), n=14)
    else:
        for i in range(12):
            q = TAU * i / 12
            sph(.27 + .05 * (i % 2), fluff(.25), (.92 * math.cos(q), .92 * math.sin(q), .1), sc=(1, 1, .75))
        cyl(.95, .95, .2, fluff(.2), (0, 0, .08), bevel=.06)
    if k == 'a':
        z = house(0, 0, .82, .82, B(0), P(b if sea else a), z=.14, rh=.75, win=(-140, -40), who=(None, 'sleeper'), f=f, motif='star', topq=.14)
        door(-.1, -.88, .15, -5, w=.4, h=.6)
    else:
        z = house(0, 0, .8, .8, B(0), P(a if sea else b), z=.14, rh=.22, win=(-140, -40), who=(None, 'cat'), f=f, topq=.68)
        door(-.1, -.86, .15, -5, w=.4, h=.6, noren=M(0x4F84D8 if sea else 0x9A6CE0, .8))
        z = house(0, 0, .6, .62, B(1), P(a if sea else b), z=z - .04, rh=.62, win=(-110, -50), who=('sleeper', None), f=f, motif='moon', topq=.14)
    if sea:  # a lifebelt, a fish on the vane
        for i in range(8):
            q = TAU * i / 8
            tube([(.8 + .17 * math.cos(q + .4 * j) * .85, -.9 + .17 * math.cos(q + .4 * j) * .5, .37 + .17 * math.sin(q + .4 * j)) for j in range(3)], .055, P(CORAL if i % 2 else (0xFFF0DC, WARM), .7))
        e = empty((0, 0, z + .28), (0, 0, 20))
        tube([(0, 0, -.35), (0, 0, .02)], .022, f, par=e)
        sph(.16, P(GOLDEN, 1), (0, 0, 0), par=e, sc=(1.4, .5, .8))
        plate([(0, 0), (.2, .14), (.2, -.14)], .05, P(GOLDEN, 1), (.16, 0, 0), bevel=.02, par=e)
    else:  # a kite
        tube([(.1, 0, z), (.5, -.1, z + .35), (.78, -.1, z + .75)], .01, f)
        plate([(0, -.3), (.2, 0), (0, .24), (-.2, 0)], .04, P(ROSE, .9), (.85, -.1, z + .95), bevel=.01, rot=(0, 25, 10))
        for i in range(3):
            sph(.04, P(GOLDEN, 1.2), (.76 - .09 * i, -.1, z + .62 - .12 * i))
    small_lamp(-.78, -.82, .72, .12, hang=.2)


def lighthouse():
    f = brass()
    paved(1.3, .2, mat=M(0x4A6AA8, .8))
    z = .2
    for i in range(5):
        q = .78 * (1 - .09 * i)
        wall(q, z, z + .58, P(CORAL if i % 2 else (0xFFF0DC, WARM), .55), ribs=8, frame=f, bulge=.03, rib=.03)
        if i % 2 == 0:
            (u, v), tu = on_wall(q * 1.04, -65)
            lattice(.26, .34, u, v, z + .1, tu, nx=2, nz=2, arch=True, who='cat' if i == 2 else None)
        z += .58
    cyl(.6, .66, .1, wood(0x9A6250), (0, 0, z + .04), bevel=.03)
    lamp(.42, .6, paper(0xFFF2C0, 2.2, 0xFFCF60), f, (0, 0, z + .4), ribs=8, cap=False)
    roof(.66, .5, P(LAGOON), z + .7, ribs=8, up=.1, top=.1, frame=f, fringe=pale(.9))
    pixel_star(0, 0, z + 1.32, .26)


def workshop(where, t):
    "a loom house by the sea or in the sky; the game dyes its roofs"
    f = brass()
    sea = where == 'harbour'
    r = .86 + .05 * t
    if sea:
        plinth(r * 1.3, .16, sq=5, mat=wood(0x9A6250), trim=f)
        for a in range(0, 360, 45):
            q = r * 1.28 * rim(R(a), 5)
            cyl(.08, .08, .3, wood(0x7A4B52), (q * math.cos(R(a)), q * math.sin(R(a)), .12), n=14)
    else:  # an island of paper under it
        shell([(0, -1.0), (r * .35, -.72), (r * .85, -.38), (r * 1.32, -.04), (r * 1.34, .1), (0, .16)], P(LILAC, .35), rib=.06, ribs=10)
        tor(r * 1.33, .05, f, (0, 0, .1))
        for i in range(9):
            q = TAU * i / 9
            sph(.24 + .06 * (i % 2), fluff(.25), (r * 1.22 * math.cos(q), r * 1.22 * math.sin(q), .0), sc=(1, 1, .7))
        for i, (x, y, z) in enumerate(((-.35, -.5, -.75), (.4, -.4, -.7), (0, -.2, -1.15))):
            small_lamp(x, y, z, .11, hang=.2)
    z = .16
    for i in range(1 + (t > 1) + (t > 3)):
        q = r * (1 - .17 * i)
        h = .86 - .1 * i
        wall(q, z, z + h, B(0 if i % 2 == 0 else 1), sq=5, ribs=4, frame=f, bulge=.05, w=.034)
        if i == 0:
            lattice(q * 1.15, h * .82, 0, -q * 1.03, z + .02, 0, nx=6, nz=4, arch=True, who='spool')
        else:
            for s in (-.4, .4):
                lattice(q * .5, h * .6, s * q, -q * 1.03, z + h * .2, 0, nx=2, nz=3, arch=True, who='cat' if s < 0 else None)
        lattice(q * .8, h * .6, q * 1.04, 0, z + h * .2, 90, nx=3, nz=3, arch=True)
        z += h
        last = i == (t > 1) + (t > 3)
        roof(q * 1.3, .66 if last else .22, tinted(), z, sq=4, ribs=8, up=.16, top=.3 if last else .74, frame=f, motif='star' if last else None, fringe=pale(.9))
        z += .66 if last else .16
    yarn_at = z + .18
    sph(.24, dyed(0xE8DDF2, .3), (0, 0, yarn_at))
    for k in range(9):
        tor(.235, .02, tinted(.4), (0, 0, yarn_at), rot=(k * 53 % 180, k * 37 % 180, 0), n=32, m=6)
    if sea:  # the water wheel, and a sail
        e = empty((-r * 1.28, -.25, .62), (0, 0, 90))
        for y in (-.09, .09):
            tor(.48, .035, f, (0, y, 0), par=e, rot=(90, 0, 0))
        for k in range(8):
            a = TAU * k / 8
            tube([(0, 0, 0), (.48 * math.cos(a), 0, .48 * math.sin(a))], .02, f, par=e)
            box(.05, .24, .2, P(SKY_, .8), (.48 * math.cos(a), 0, .48 * math.sin(a)), par=e, bevel=.01, rot=(0, -a * 57.3, 0))
        if t > 2:
            tube([(r * 1.12, .5, .1), (r * 1.12, .5, 2.7)], .04, f)
            plate([(0, 0), (.62, .12), (0, 1.4)], .04, paper(0xFFF0DC, .6, WARM), (r * 1.14, .5, 1.15), bevel=.01)
    else:  # a kite and little propellers
        tube([(0, 0, z + .3), (.5, 0, z + .6), (.85, 0, z + .95)], .012, f)
        plate([(0, -.34), (.24, 0), (0, .27), (-.24, 0)], .04, P(ROSE, .9), (.92, 0, z + 1.2), bevel=.01, rot=(0, 25, 10))
        for s in (-1, 1)[:1 + (t > 2)]:
            e = empty((s * r * 1.2, -.55, .95), (0, 0, 0))
            tube([(0, 0, -.8), (0, 0, 0)], .035, f, par=e)
            for k in range(3):
                b = empty((0, -.05, 0), (0, 120 * k, 0), par=e)
                sph(.1, P((GOLDEN, ROSE, SKY_)[k], .9), (0, 0, .22), par=b, sc=(.8, .25, 1.9))
            sph(.06, f, (0, -.08, 0), par=e)


def jobs(job, build):
    I = -45  # what must follow the streets
    def add(n, folder, fn, w, h=5.6, mid=1.4, **k):
        job(n, folder=folder, group='district', size=(k.pop('wide', 5.6), h), mid=mid, pool=k.pop('pool', .8), **({} if 'like' in k or 'u' in k else dict(width=w)), **k)(fn)
    for t in (1, 2, 3):
        add(f'loomworks_hall_{t}', 'loomworks', lambda t=t: works_hall(t), 760 + 50 * t, 6.2, 1.7, az=-62)
        for m in ('polisher', 'bottler', 'ribboner'):
            add(f'machine_{m}_{t}', 'loomworks', lambda m=m, t=t: machine(m, t), 380 + 14 * t, 4.4, 1, az=-58, wide=4.4)
        add(f'conveyor_x_{t}', 'loomworks', lambda t=t: conveyor({1: 0, 2: 2, 3: 3}[t]), 0, 3.2, .4, az=I, wide=3.6, u=1, pool=.4)
        add(f'market_stall_{t}', 'market', lambda t=t: stall(t), 470 + 20 * t, 4.4, 1, az=-60, wide=4.4)
        add(f'watchtower_{t}', 'edge', lambda t=t: watchtower(t), 440 + 20 * t, 7.6, 2.5, wide=4.6)
        add(f'nightmare_lab_{t}', 'edge', lambda t=t: lab(t), 560 + 25 * t, 5.8, 1.5)
    add('market_awning', 'market', lambda: stall(1, True), 440, 4.4, 1, az=-60, wide=4.4)
    add('observatory_closed', 'hill', lambda: observatory(False), 640)
    add('observatory_open', 'hill', lambda: observatory(True), 0, like='observatory_closed')
    add('telescope', 'hill', telescope, 210, 3.2, .7, wide=3.2, pool=.4)
    add('companion_nook', 'edge', nook, 600, 4.6, .8)
    add('ward_wall', 'edge', ward, 500, 4, .7, az=-60, wide=4)
    for p in range(4):
        add(f'moon_gate_{p}', 'showpieces', lambda p=p: gate(p), 760, 6.2, 1.8, az=-60, **({'like': 'moon_gate_0'} if p else {}))
    for k in ('moon', 'sheep', 'star'):
        add(f'parade_float_{k}', 'boulevard', lambda k=k: float_(k), 440, 4.4, 1.2, az=I, wide=4.4)
    for w in ('harbour', 'isles'):
        for k in 'ab':
            add(f'{w}_cottage_{k}', w, lambda w=w, k=k: home(w, k), 400, 5.4, 1.4, wide=4.6)
        for t in (1, 2, 3, 4):
            add(f'{w}_workshop_t{t}', w, lambda w=w, t=t: workshop(w, t), 480 + 50 * t, 6.4, 1.5, roof=True)
    add('harbour_lighthouse', 'harbour', lighthouse, 520, 6.8, 2.2)
    # the ones a town shows before its own looks are there
    def both(a, b):
        return lambda: (a(), b())
    add('moon_well', 'showpieces', both(lambda: build.well(4), lambda: build.well_crank(4)), 600, 5.2, 1.7)
    add('moon_well_basic', 'showpieces', both(lambda: build.well(2), lambda: build.well_crank(2)), 560, 5.2, 1.7)
    add('dream_post', 'showpieces', lambda: build.post(3), 620, 6.6, 2.2)
    for t in (1, 2, 3, 4):
        add(f'loom_workshop_{t}', 'showpieces', both(lambda t=t: build.loom(t), lambda t=t: build.loom_wheel(t)), 480 + 50 * t, 6.6, 2.1, roof=True)
