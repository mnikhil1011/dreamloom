"""The rest of Lantern Square: homes, the Lantern Workshop, the Request
Board, lamps, trees and the small things between them."""
from paper import *


def bend(pts, radii, mats, bands=9):
    "a knitted cap: fat bands along a bending line"
    P = [Vector(p) for p in pts]

    def at(t):
        k = t * (len(P) - 1)
        i = min(int(k), len(P) - 2)
        u = k - i
        a, b = P[max(i - 1, 0)], P[min(i + 2, len(P) - 1)]
        p, q = P[i], P[i + 1]
        m0, m1 = (q - a) / 2, (b - p) / 2
        u2, u3 = u * u, u * u * u
        r = radii[i] * (1 - u) + radii[i + 1] * u
        return p * (2 * u3 - 3 * u2 + 1) + m0 * (u3 - 2 * u2 + u) + q * (-2 * u3 + 3 * u2) + m1 * (u3 - u2), r
    for b in range(bands):
        t0, t1 = b / bands, (b + 1) / bands
        rows = []
        for j in range(7):
            t = t0 + (t1 - t0) * j / 6
            c, r = at(t)
            d = (at(min(1, t + .02))[0] - at(max(0, t - .02))[0]).normalized()
            q = d.to_track_quat('Z', 'Y')
            r *= .93 + .09 * math.sin(math.pi * j / 6)
            rows.append([c + q @ Vector((r * math.cos(TAU * i / 48), r * math.sin(TAU * i / 48), 0)) for i in range(49)])
        grid(lambda u, v: rows[round(v * 6)][round(u * 48)], 48, 6, mats[b % len(mats)])
    return at(1)[0]


def tree_lights(r, z, n, seed, h=.1):
    rnd = random.Random(seed)
    for i in range(n):
        a = R(rnd.uniform(-170, -10))
        c = rnd.choice([0xFFE2A0, 0xFFE2A0, 0xF7A8C0, 0x9FD4FF])
        sph(.05, M(c, .5, 2, c), (r * math.cos(a), r * math.sin(a), z + rnd.uniform(-h, h)))


# ------------------------------------------------------------------- Homes
def cottage_a():
    "a round paper house asleep in its nightcap"
    f = brass()
    plinth(1.04, .14, mat=M(0x6A548E, .7))
    wall(.88, .14, 1.0, paper(0xFBDDC0, .5, 0xF9B478), ribs=8, bulge=.12, rib=.04)
    door(-.28, -.98, .15, -16, w=.4, h=.62, mat=wood(0x7D5BC0))
    (x, y), tu = on_wall(.95, -48)
    lattice(.36, .38, x, y, .42, tu, arch=True, who='sleeper')
    (x, y), tu = on_wall(.95, -5)
    lattice(.3, .34, x, y, .42, tu, arch=True, nx=2, nz=2)
    v, c = paper(0xA98BEA, .3, 0x9470E8), paper(0xF7E9F6, .3, 0xF2CFE8)
    tor(.93, .15, M(0xFFF3E2, .95, .15, 0xFFE2C0), (0, 0, 1.06))
    tip = bend([(0, 0, 1.08), (.02, 0, 1.6), (.2, -.05, 2.05), (.68, -.16, 2.15), (.98, -.24, 1.78)], [.92, .72, .47, .27, .13], [v, c], 9)
    sph(.17, M(0xFFF3E2, .95, .5, 0xFFDFA0), tip)
    pixel_star(tip.x - .02, tip.y - .2, tip.z - .12, .2)
    for k in range(3):
        a = R(-120 + 38 * k)
        pixels('star', .2, (.80 * math.cos(a), .80 * math.sin(a), 1.36), M(0xFFE9A8, .6, .9, WARM), rot=(-18, 0, -120 + 38 * k + 90), depth=.03, gap=.05)
    small_lamp(-.72, -.92, .86, .11, hang=.2)
    pot(.62, -1.06, .13, seed=2)
    pot(.9, -.88, .1, col=0xFFE2A0, seed=4)
    step(-.3, -1.24, .5, .24, turn=-14)


def cottage_b():
    "a taller home with a round attic and washing on the line"
    f = brass()
    plinth(1.0, .16, mat=M(0x6A548E, .7))
    wall(.84, .16, .98, paper(0xFFE3C6, .5, 0xF9B478), ribs=8, bulge=.07)
    door(-.2, -.94, .17, -10, w=.42, h=.64, noren=M(0xC2557F, .8))
    (x, y), tu = on_wall(.88, -38)
    lattice(.32, .36, x, y, .42, tu, arch=True, who='cat')
    p = paper(0xEE9AB4, .28, 0xE76F95)
    roof(1.24, .26, p, .98, ribs=8, up=.1, top=.62, rib=.07, fringe=pale(.8))
    wall(.68, 1.2, 1.82, paper(0xF7D3CE, .5, 0xF59A88), ribs=8, bulge=.07)
    for a, w in ((-105, 'sleeper'), (-45, None)):
        (x, y), tu = on_wall(.72, a)
        lattice(.3, .32, x, y, 1.36, tu, nx=2, nz=2, arch=True, who=w)
    roof(1.06, .62, p, 1.82, ribs=8, up=.1, top=.24, rib=.08, belly=1.25, motif='heart', fringe=pale(.8))
    lamp(.2, .3, pale(), f, (0, 0, 2.66), ribs=6, w=.014)
    # a chimney with a curl of sleep
    for i, (x, z, s) in enumerate([(.74, 2.36, .1), (.84, 2.56, .13), (.78, 2.8, .16)]):
        sph(s, M(0xE9E2FF, .95, .2, 0xCFC0FF), (x, .1, z))
    cyl(.1, .09, .5, M(0x8A6AA8, .7), (.7, .1, 2.05), n=20)
    a, b = (-1.3, -.7, 1.0), (-.55, -.75, 1.12)
    tube([(-1.3, -.7, 0), a], .025, wood())
    tube([a, (-.92, -.74, .98), b], .009, ink())
    for x, c in ((-1.16, 0x9FD4FF), (-.95, 0xFFF3D8), (-.74, 0xF7A8C0)):
        box(.16, .02, .24, M(c, .85, .1, c), (x, -.74, .87), bevel=.01, rot=(0, 3, 0))
    small_lamp(.98, -.7, .72, .11, hang=.2)
    pot(.86, -.95, .13, col=0xB99CF0, seed=6)
    step(-.22, -1.2, .52, .24, turn=-8)


# -------------------------------------------------------- Lantern Workshop
def lantern_house(t):
    "t 1 to 3: a workshop under one enormous lantern"
    f = brass()
    r = .86 + .06 * t
    plinth(r * 1.18, .16, sq=5, mat=M(0x6A548E, .7))
    wall(r, .16, 1.02, paper(0xFBE0C2, .5, 0xF9B478), sq=5, ribs=4, w=.034)
    door(-r * .45, -r * 1.02, .17, 0, w=.44, h=.66, noren=M(0xD97A4E, .8))
    (x, y), tu = on_wall(r * 1.02, -62, 5)
    lattice(r * .62, .46, r * .46, -r * 1.02, .4, 0, nx=4, nz=3)
    (x, y), tu = on_wall(r * 1.02, 0, 5)
    lattice(r * .6, .46, x, y, .4, tu, who='cat')
    z = 1.02
    roof(r * 1.24, .3, tinted(), z, sq=4, ribs=8, up=.16, top=.62, fringe=pale(.9))
    z += .32
    if t >= 2:
        wall(r * .74, z, z + .62, paper(0xF7D3C4, .5, 0xF7A070), sq=5, ribs=4, w=.03)
        for s in (-1, 1):
            lattice(r * .42, .34, s * r * .34, -r * .76, z + .14, 0, nx=2, nz=2, arch=True)
        z += .62
        roof(r * 1.02, .26, tinted(), z, sq=4, ribs=8, up=.14, top=.56, fringe=pale(.9))
        z += .28
    q = .5 + .06 * t
    tor(q * .5, .07, f, (0, 0, z + .04))
    lamp(q, q * 1.5, paper(0xFFD98A, 1.0, 0xFFA83C), f, (0, 0, z + q * .8), ribs=10)
    pixels('moon', q * .62, (0, -q * 1.02, z + q * .5), M(0x9A4A3C, .8), rot=(0, 0, 12))
    pixel_star(0, 0, z + q * 1.62, .22)
    light('POINT', (0, -1.3, z + q), 10, WARM, .3)
    # the rack of new lanterns, each its own colour and shape
    cols = [(0xF9BFCF, 0xF58FAA), (0xBFE8F0, 0x6CC4E8), (0xFFE7B4, WARM), (0xD9C6FF, 0xA684FF), (0xC8F0D4, 0x7ADCA8)]
    x0, x1, yy = -r * 1.42, -r * .1, -r * 1.42
    tube([(x0, yy, 0), (x0, yy, 1.02)], .035, wood())
    tube([(x1 - .02, yy, 0), (x1 - .02, yy, 1.02)], .035, wood())
    tube([(x0 - .12, yy, 1.02), (x1 + .1, yy, 1.02)], .035, wood())
    n = 3 + (t > 1)
    for i in range(n):
        c = cols[i % 5]
        s = [.13, .11, .14, .11][i]
        small_lamp(x0 + (x1 - x0) * (i + .5) / n, yy, .74 - .07 * (i % 2), s, mat=paper(c[0], 1.1, c[1]), hang=.2 + .07 * (i % 2), glow=1.5)
    lamp(.2, .36, paper(cols[3][0], 1, cols[3][1]), f, (r * 1.2, -r * 1.15, .2), ribs=8, w=.014)
    lamp(.14, .24, paper(cols[1][0], 1, cols[1][1]), f, (r * 1.42, -r * .82, .14), ribs=8, w=.012)
    if t >= 3:
        for s in (-1, 1):
            x, y = s * r * 1.35, .1
            tube([(x, y, 0), (x, y, 1.9), (x - s * .02, y, 2.2), (x + s * .3, y, 2.3), (x + s * .36, y, 2.05)], .045, f)
            small_lamp(x + s * .36, y, 1.72, .22, mat=paper(*[cols[0], cols[4]][s > 0][:1], 1.1, [cols[0], cols[4]][s > 0][1]))
        string((-r * 1.35, .1, 2.1), (-r * .3, -.4, z - .1), n=5)
        string((r * .3, -.4, z - .1), (r * 1.35, .1, 2.1), n=5)


# ------------------------------------------------------------ Request Board
def request_board():
    f = brass()
    w = wood(0x8A5A66)
    for s in (-1, 1):
        cyl(.09, .075, 1.8, w, (s * .92, 0, .9), n=24)
        sph(.13, M(0x7C6CB8, .8), (s * .92, 0, .04), sc=(1.3, 1.3, .6))
        small_lamp(s * 1.12, -.3, 1.42, .15, hang=.2)
        tube([(s * .92, 0, 1.78), (s * 1.12, -.3, 1.76)], .025, f)
    plate([(-.86, .42), (.86, .42), (.86, 1.56), (-.86, 1.56)], .1, w, bevel=.04)
    plate([(-.78, .5), (.78, .5), (.78, 1.48), (-.78, 1.48)], .04, paper(0xFFE4B4, .45, WARM), (0, -.07, 0), bevel=.01)
    notes = [(-.5, 1.02, 0xFFFFFF, 'heart', -6), (0, 1.06, 0xFFF0C4, 'star', 3), (.5, 1.0, 0xFFFFFF, 'moon', 7),
             (-.46, .58, 0xD6ECFF, 'bun', 4), (.04, .6, 0xFFFFFF, 'cat', -4), (.5, .56, 0xFFDCE6, 'letter', -3)]
    ic = [0xD8506B, 0xE0963C, 0x5B7BE0, 0xC27A50, 0x5A4A8C, 0x2F9C98]
    for (x, z, c, what, tw), k in zip(notes, ic):
        p = empty((x, -.13, z), (0, tw, 0))
        box(.36, .015, .36, M(c, .85, .15, c), (0, 0, .18), bevel=.006, par=p)
        pixels(what, .2, (0, -.016, .07), M(k, .7), par=p, depth=.012)
        sph(.03, M(0xD8506B, .4, coat=.6), (0, -.03, .34), par=p)
    # a small folded roof
    v = paper(0xA98BEA, .3, 0x9470E8)
    for s in (-1, 1):
        grid(lambda u, q: (-1.22 + 2.44 * u, s * (q * .5), 2.1 - .36 * q ** .8 + .1 * abs(2 * u - 1) ** 3 * q), 28, 8, v, thick=.05)
        for i in range(9):
            u = i / 8
            tube([(-1.22 + 2.44 * u, s * q * .5, 2.13 - .36 * q ** .8 + .1 * abs(2 * u - 1) ** 3 * q) for q in (0, .25, .5, .75, 1)], .018, f)
    tube([(-1.24, 0, 2.12), (1.24, 0, 2.12)], .045, f)
    pixel_star(0, -.1, 2.16, .26)
    pot(-1.2, -.42, .13, seed=8)


def plot(b=None):
    "a plot waiting for a place to visit"
    f = brass()
    cob = [M(c, .85) for c in (0xC9A27A, 0xB98F6C, 0xD8B48E)]
    rnd = random.Random(5)
    shell([(0, .05), (1.3, .05), (1.36, .02), (1.38, 0)], M(0xA98768, .9), sq=5)
    for i in range(-6, 7):
        for j in range(-6, 7):
            x, y = i * .2 + (.1 if j % 2 else 0), j * .2
            if abs(x) < 1.22 and abs(y) < 1.22:
                box(.185, .185, .05, rnd.choice(cob), (x, y, .055 + rnd.uniform(0, .012)), bevel=.03)
    c = 1.24
    for x, y in ((-c, -c), (c, -c), (-c, c), (c, c)):
        cyl(.05, .04, .8, f, (x, y, .4), n=20)
        lamp(.13, .22, pale(), f, (x, y, .92), ribs=6, w=.012)
        light('POINT', (x, y - .2, .9), 1.5, WARM, .1)
    for a, b2 in (((-c, c), (-c, -c)), ((c, c), (-c, c)), ((c, -c), (c, c))):
        string((*a, .76), (*b2, .76), n=7, sag=.16)
    for k in range(3):
        for i in range(3 - k):
            tube([(-1.0, .35 + .17 * i + .085 * k, .16 + .15 * k), (-.1, .35 + .17 * i + .085 * k, .16 + .15 * k)], .075, wood(0xB07A56))
    for k in range(3):
        cyl(.24 - .02 * k, .24 - .02 * k, .1, paper([0xF6AFC4, 0xBFE8F0, 0xFFE7B4][k], .35, [0xF58FAA, 0x6CC4E8, WARM][k]), (.72, .6, .14 + .11 * k), n=32, bevel=.03)
    # the sign: a sleeping moon
    tube([(0, -.55, .05), (0, -.55, .9)], .05, wood())
    cyl(.4, .4, .1, f, (0, -.6, 1.1), rot=(90, 0, 0))
    cyl(.35, .35, .06, paper(0xFFE9B0, .8, WARM), (0, -.65, 1.1), rot=(90, 0, 0), bevel=.01)
    e = M(0x5A3A62, .7)
    for s in (-1, 1):
        tube([(s * .13 - .06, -.7, 1.15), (s * .13, -.7, 1.11), (s * .13 + .06, -.7, 1.15)], .014, e)
        sph(.04, M(0xF79AA8, .8, .3, 0xF79AA8), (s * .22, -.69, 1.03), sc=(1, .3, .7))
    tube([(-.06, -.7, 1.02), (0, -.7, .99), (.06, -.7, 1.02)], .014, e)


def luma_perch():
    "Luma's lookout: a cushion on a tall paper lantern"
    f = brass()
    plinth(.72, .16, mat=M(0x6A548E, .7))
    lamp(.5, 1.3, paper(0xD9C6FF, .7, 0xA684FF), f, (0, 0, .82), ribs=10, pw=2.8)
    pixels('moth', .42, (0, -.53, .66), M(0x5A3A72, .8), rot=(0, 0, 0))
    shell([(0, 1.5), (.62, 1.5), (.7, 1.56), (.66, 1.62), (0, 1.62)], f)
    lamp(.56, .3, M(0xF6AFC4, .85, .15, 0xF58FAA), M(0xC2557F, .7), (0, 0, 1.74), ribs=8, cap=False, pw=2.4)
    sph(.3, M(0xF6AFC4, .85, .15, 0xF58FAA), (0, 0, 1.84), sc=(1, 1, .28))
    tube([(.45, .3, 1.5), (.62, .4, 2.3), (.35, .25, 2.9), (-.1, 0, 2.85), (-.18, 0, 2.62)], .045, f, radii=[1.4, 1.1, 1, .8, .7])
    small_lamp(-.18, 0, 2.28, .2)
    pixel_star(.36, .2, 2.94, .2)
    for k in range(5):
        a = R(-160 + 35 * k)
        pot(.86 * math.cos(a), .86 * math.sin(a), .085, col=[0xF4B6C8, 0xFFE2A0, 0xB99CF0][k % 3], seed=k)


# ------------------------------------------------------------------- Lamps
def post_lamp(kind):
    f = brass()
    v = M(0x5B4AA0, .4, coat=.5)
    shell([(0, .2), (.2, .2), (.24, .14), (.3, .06), (.32, 0)], v)
    tor(.21, .025, f, (0, 0, .2))
    H = 2.05
    cyl(.06, .045, H, v, (0, 0, H / 2 + .1), n=24)
    for z in (.55, 1.55):
        tor(.066, .022, f, (0, 0, z))
    arms = (-1, 1) if kind == 'double' else (1,)
    for s in arms:
        tube([(0, 0, H - .1), (s * .06, 0, H + .28), (s * .38, 0, H + .32), (s * .5, 0, H + .08)], .035, f)
        c = pale(1.6) if s > 0 else paper(0xF9BFCF, 1.4, 0xF58FAA)
        small_lamp(s * .5, 0, H - .32, .24, mat=c, glow=4, hang=.14)
        sph(.05, M(0xD8506B, .6), (s * .5, 0, H - .64), sc=(1, 1, 1.6))
    if kind != 'double':
        moon(-.04, 0, H + .36, .15, em=1.2, tilt=20, frame=False)
    else:
        pixel_star(0, 0, H + .26, .24)
    if kind in ('pink', 'blue'):
        c = 0xEE8AAA if kind == 'pink' else 0x6FA8E8
        tube([(0, 0, 1.62), (-.5, -.05, 1.62)], .02, f)
        grid(lambda u, q: (-.46 + .38 * u, -.05 - .03 * math.sin(q * 4), 1.6 - q * (.72 - .16 * (1 - abs(2 * u - 1)))), 12, 10, M(c, .8, .18, c), thick=.02)
        pixels('star' if kind == 'pink' else 'moon', .2, (-.27, -.1, 1.2), M(0xFFF3D8, .7, .6, 0xFFE0A0))


def lamp_standing():
    f = brass()
    lamp(.24, .42, pale(1.4), f, (0, 0, .24), ribs=8, w=.016)
    tube([(-.1, 0, .45), (0, 0, .62), (.1, 0, .45)], .016, f)
    light('POINT', (0, -.5, .3), 2, WARM, .1)


# ------------------------------------------------------------------- Trees
def pine(h=1.9, tone=0, x=0, y=0, seed=1, lights=9):
    "folded green paper, layer on layer, with a few lights"
    cols = [(0x5DB6A0, 0x2A7E78, 0x1F5C72), (0x74C2A0, 0x34907C, 0x246A70), (0x55A8AC, 0x2A7488, 0x24507C)][tone]
    k = h / 1.9
    cyl(.1 * k, .08 * k, .4 * k, wood(0x8A5A52), (x, y, .18 * k), n=16)
    m = paper(cols[0], .16, cols[1], deep=cols[2])
    for i, (r, z, hh) in enumerate([(.66, .3, .62), (.54, .72, .58), (.4, 1.12, .54), (.26, 1.46, .48)]):
        pts = [(r * .55, .06), (r * .95, -.03), (r, .02)] + [(r * (1 - t / 10) ** 1.15 + .005, .04 + hh * t / 10) for t in range(1, 11)]
        shell([(a * k, b * k) for a, b in pts], m, (x, y, z * k), rib=.13, ribs=11, up=.05 * k, turn=i * 16 + seed * 9, n=176)
        if lights and i < 3:
            rnd = random.Random(seed * 10 + i)
            for q in range(4 - i):
                a = R(rnd.uniform(-165, -10))
                c = [0xFFE2A0, 0xF7A8C0, 0x9FD4FF][(q + i) % 3]
                sph(.045 * k, M(c, .5, 1.8, c), (x + r * .93 * k * math.cos(a), y + r * .93 * k * math.sin(a), (z + .06) * k))


def blossom():
    "a pink pom-pom tree, lanterns in its branches"
    w = wood(0x7D5468)
    tube([(0, 0, 0), (.04, 0, .45), (-.05, 0, .9), (.02, 0, 1.2)], .1, w, radii=[1.5, 1, .85, .5])
    tube([(.02, 0, .6), (.3, -.05, .95)], .05, w)
    ms = [paper(0xFBC0D6, .2, 0xF48CB4, deep=0xD678B4), paper(0xF7A9C8, .2, 0xEE76A6, deep=0xB968B8), paper(0xFFDCE8, .22, 0xF9A8C4, deep=0xE898C4)]
    rnd = random.Random(3)
    for i, (x, y, z, r) in enumerate([(0, 0, 1.35, .5), (-.42, -.05, 1.16, .36), (.44, -.02, 1.14, .37), (.12, -.3, 1.1, .33), (-.2, -.18, 1.6, .33), (.26, 0, 1.62, .32), (0, .3, 1.2, .36)]):
        shell([(a, b) for a, b in puff(r, r * 1.6, 2, neck=.02)], ms[i % 3], (x, y, z), rib=.1, ribs=9, turn=i * 23)
    for i in range(16):
        a, b = R(rnd.uniform(-170, -10)), rnd.uniform(-.4, .5)
        q = .62 * math.cos(b)
        c = rnd.choice([0xFFFFFF, 0xFFF0C4])
        box(.05, .05, .05, M(c, .6, .7, 0xFFE2D0), (q * math.cos(a), q * math.sin(a) * .8, 1.32 + .6 * math.sin(b)), rot=(0, 0, 20), bevel=.004)
    small_lamp(-.42, -.3, .72, .1, hang=.26)
    small_lamp(.42, -.38, .68, .1, mat=paper(0xBFE8F0, 1.2, 0x6CC4E8), hang=.3)
    for i in range(7):
        a = rnd.uniform(0, TAU)
        box(.06, .06, .015, M(0xF7A9C8, .8, .2, 0xF7A9C8), (.5 * math.cos(a), .5 * math.sin(a), .01), rot=(0, 0, 50 * i), bevel=.004)


def grove():
    for i, (x, y, h, t) in enumerate([(0, .75, 2.0, 2), (-.95, .3, 1.7, 0), (.95, .35, 1.8, 1), (-.4, -.35, 1.45, 1), (.5, -.55, 1.7, 0)]):
        pine(h, t, x, y, seed=i + 2)


# ------------------------------------------------------------- Small things
def flowerbox():
    box(.86, .3, .22, wood(0xA9685C), (0, 0, .13), bevel=.04)
    for z in (.06, .21):
        box(.9, .32, .025, brass(), (0, 0, z), bevel=.01)
    rnd = random.Random(2)
    for i in range(15):
        x, y, z = rnd.uniform(-.36, .36), rnd.uniform(-.1, .1), rnd.uniform(.32, .5)
        c = rnd.choice([0xF7A8C0, 0xFFE2A0, 0xB99CF0, 0xFFF3E2])
        tube([(x, y, .2), (x, y, z)], .01, M(0x4E9A84, .85))
        sph(.055, M(c, .7, .25, c), (x, y, z), sc=(1, 1, .7))
        sph(.022, M(0xFFC94D, .6, .6, WARM), (x, y - .03, z + .025))
    for i in range(9):
        sph(.09, M(0x4E9A84, .85), (rnd.uniform(-.36, .36), rnd.uniform(-.08, .08), .27))


def prop_lamp():
    f = brass()
    cyl(.16, .13, .1, M(0x5B4AA0, .4, coat=.5), (0, 0, .05), n=24)
    tube([(0, 0, .05), (0, 0, 1.05), (.06, 0, 1.24), (.24, 0, 1.24), (.3, 0, 1.1)], .032, f)
    small_lamp(.3, 0, .82, .17, glow=3)


def prop_flag():
    cyl(.15, .12, .1, M(0x5B4AA0, .4, coat=.5), (0, 0, .05), n=24)
    flag(0, 0, .05, 1.35, col=0x6FA8E8, what='moon', turn=0)


def bench():
    w = wood(0xB5765A)
    for i in range(3):
        box(1.05, .11, .05, w, (0, -.13 + .13 * i, .32), bevel=.02)
    for z in (.5, .64):
        box(1.05, .05, .1, w, (0, .2 + (z - .5) * .3, z), bevel=.02)
    for s in (-1, 1):
        tube([(s * .42, -.17, 0), (s * .42, -.17, .3)], .035, brass())
        tube([(s * .42, .16, 0), (s * .42, .17, .4), (s * .42, .27, .74)], .035, brass())
    lamp(.16, .13, M(0xF6AFC4, .85, .1, 0xF58FAA), M(0xC2557F, .7), (-.3, 0, .41), ribs=6, cap=False, w=.01)
    small = pixels('cat', .26, (.24, -.05, .34), M(0x4A3A78, .8), depth=.12, gap=.02)


def weathervane():
    f = brass()
    cyl(.15, .12, .1, M(0x5B4AA0, .4, coat=.5), (0, 0, .05), n=24)
    tube([(0, 0, .05), (0, 0, 1.3)], .03, f)
    tube([(-.4, 0, 1.12), (.42, 0, 1.12)], .025, f)
    plate([(.36, -.1), (.58, 0), (.36, .1)], .04, f, (0, 0, 1.12), bevel=.01)
    moon(-.42, 0, 1.12, .2, turn=0, em=1, frame=False)
    for a in range(4):
        sph(.045, f, (.2 * math.cos(TAU * a / 4 + .5), .2 * math.sin(TAU * a / 4 + .5), .86))
    pixel_star(0, 0, 1.3, .2)


def bunting(w=1.7, h=1.35, lamps=False):
    f = brass()
    for s in (-1, 1):
        cyl(.11, .08, .08, M(0x5B4AA0, .4, coat=.5), (s * w / 2, 0, .04), n=20)
        tube([(s * w / 2, 0, 0), (s * w / 2, 0, h)], .032, f)
        sph(.055, f, (s * w / 2, 0, h + .03))
    n = 9
    pt = lambda t: Vector((-w / 2 + w * t, 0, h - .06 - .8 * .32 * 4 * t * (1 - t) / 1.0))
    tube([pt(i / 12) for i in range(13)], .01, ink())
    cs = [0xF7A8C0, 0xFFE2A0, 0x9FD4FF, 0xBFF0D0, 0xC9B0FF]
    for i in range(n):
        p = pt((i + .5) / n)
        if lamps and i % 3 == 1:
            small_lamp(p.x, -.02, p.z - .26, .11, mat=paper([0xFFE7B4, 0xF9BFCF, 0xBFE8F0][i // 3], 1.3, [WARM, 0xF58FAA, 0x6CC4E8][i // 3]), hang=.08)
        else:
            c = cs[i % 5]
            plate([(-.075, 0), (.075, 0), (0, -.19)], .015, M(c, .8, .2, c), (p.x, 0, p.z), bevel=.005, rot=(0, (.5 - (i + .5) / n) * -38, 0))


def crates():
    for x, y, s, c in ((-.18, .05, .36, 0xB5765A), (.24, -.12, .26, 0xD8A878)):
        w = wood(c)
        box(s, s, s, w, (x, y, s / 2), bevel=.03, rot=(0, 0, 10))
        p = empty((x, y, 0), (0, 0, 10))
        for z in (.05, s - .05):
            box(s * 1.04, s * 1.04, .035, brass(), (0, 0, z), bevel=.01, par=p)
        pixels('star', s * .4, (0, -s * .52, s * .3), M(0xFFF3D8, .7, .4, WARM), par=p, depth=.02)
    lamp(.11, .2, pale(), brass(), (.0, -.34, .11), ribs=6, w=.01)


def rock():
    for x, y, r, c in ((-.06, .02, .27, 0x7C78B8), (.2, -.1, .17, 0x8E8AC8), (-.26, -.14, .12, 0x6E9AA8)):
        box(r * 2, r * 1.7, r * 1.7, M(c, .85), (x, y, r * .5), bevel=r * .6, seg=5, rot=(6, 4, 30 * x * 9), sub=1)
    for i in range(5):
        sph(.035, M(0x7CCFA8, .9, .1, 0x7CCFA8), (-.2 + .1 * i, -.24 + .02 * (i % 2), .05 + .02 * i))


def stones(seed):
    rnd = random.Random(seed)
    cs = [M(c, .85) for c in (0xEFDDBB, 0xE6D0AC, 0xF7EACD, 0xE6D0C2)]
    spots = []
    for i in range(400):
        a, q = rnd.uniform(0, TAU), rnd.random() ** .5
        x, y, r = .75 * q * math.cos(a), .6 * q * math.sin(a), rnd.uniform(.11, .2)
        if all((x - p) ** 2 + (y - o) ** 2 > (r + s) ** 2 * .82 for p, o, s in spots):
            spots.append((x, y, r))
            box(r * 1.75, r * 1.5, .07, rnd.choice(cs), (x, y, .02), bevel=.05, rot=(0, 0, rnd.uniform(0, 90)))


def jobs(job):
    P = dict(folder='props', group='prop', pool=0, samples=32)
    job('village_cottage_a', folder='village', group='cottage', size=(4.2, 4), mid=1.2, u=.8, pool_at=[(0, -.3, 1.6)])(cottage_a)
    job('village_cottage_b', folder='village', group='cottage', size=(4.4, 4.6), mid=1.5, u=.8, pool_at=[(0, -.3, 1.6)])(cottage_b)
    for t in (1, 2, 3):
        job(f'village_workshop_t{t + 1}', folder='village', group='workshop', roof=True, size=(4.8, 5.6), mid=1.9, u=.76 + .03 * t, pool_at=[(0, -.4, 1.9)])(lambda t=t: lantern_house(t))
    job('request_board', folder='market', group='district', size=(4.4, 4), mid=1.1, u=.6, pool_at=[(-.8, -.6, .9), (.9, -.6, .9)])(request_board)
    job('venue_plot', folder='venues', group='district', size=(4.6, 3.6), mid=.5, u=.72, pool_at=[(0, 0, 1.9)], pool_col=(255, 200, 140))(plot)
    job('street_plot', folder='venues', group='district', size=(4.6, 3.6), mid=.5, u=.72, pool_at=[(0, 0, 1.9)], pool_col=(255, 200, 140))(plot)
    job('luma_perch', folder='hill', group='district', size=(3.4, 4.6), mid=1.5, u=.62, pool_at=[(0, -.2, 1.2)], pool_col=(210, 170, 255))(luma_perch)
    for n, k in (('friendly', 'one'), ('double', 'double'), ('banner_pink', 'pink'), ('banner_blue', 'blue')):
        job(f'lamp_post_{n}', folder='boulevard', group='prop', size=(3.4, 4.4), mid=1.3, u=.62, samples=32,
            pool_at=[(.45, -.1, 1.2)] + ([(-.45, -.1, 1.2)] if k == 'double' else []))(lambda k=k: post_lamp(k))
    job('lamp_standing', folder='props', group='prop', size=(1.8, 1.8), mid=.3, u=.62, pool_at=[(0, -.05, .8)], samples=32)(lamp_standing)
    job('tree_pine', size=(2.4, 3.6), mid=1.1, u=.66, **P)(lambda: pine(2.0, 0, seed=1))
    job('tree_pine_small', size=(2.4, 3), mid=.9, u=.66, **P)(lambda: pine(1.5, 1, seed=4))
    job('tree_blossom', size=(2.8, 3.4), mid=1.1, u=.68, **P)(blossom)
    job('tree_grove', size=(4.6, 4.6), mid=1.1, u=.66, **P)(grove)
    job('prop_flowerbox', size=(1.8, 1.6), mid=.3, u=.62, **{**P, 'folder': 'showpieces'})(flowerbox)
    job('prop_lamp', folder='showpieces', group='prop', size=(2.2, 2.6), mid=.7, u=.62, samples=32, pool_at=[(.3, -.05, .8)])(prop_lamp)
    job('prop_flag', size=(2, 2.6), mid=.8, u=.62, **{**P, 'folder': 'showpieces'})(prop_flag)
    job('prop_bench', size=(2, 1.8), mid=.4, u=.62, **{**P, 'folder': 'showpieces'})(bench)
    job('prop_weathervane', size=(2, 2.6), mid=.8, u=.62, **{**P, 'folder': 'showpieces'})(weathervane)
    job('prop_bunting', size=(3, 2.6), mid=.7, u=.62, **{**P, 'folder': 'showpieces'})(bunting)
    job('bunting', folder='boulevard', group='prop', size=(4, 3.4), mid=.9, u=.72, samples=32, pool=.0)(lambda: bunting(2.6, 1.8, True))
    job('crates', size=(1.6, 1.6), mid=.25, u=.66, **P)(crates)
    job('rock', size=(1.6, 1.4), mid=.2, u=.7, **P)(rock)
    job('path_stones_a', size=(2.4, 1.6), mid=0, u=.72, **P)(lambda: stones(3))
    job('path_stones_b', size=(2.4, 1.6), mid=0, u=.66, **P)(lambda: stones(8))
