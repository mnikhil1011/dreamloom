"""The menus' pictures and the dream chests (1.9): lit paper and brass, made
to read at 40 dp on the dark cards. Front is -y; `T` tips a flat thing up to
the viewer. menu_face, menu_cap and menu_brim stay: the game stacks and
colours them."""
from landmarks import *

INKY = 0x33276B
MINT_, GEMS = (0x7FE3B0, 0x3FC98A), (0xC77DFF, 0x8FC4FF, 0xFFA8DC)


def T(x=0, y=0, z=0, tilt=-18, lean=0, turn=12): return empty((x, y, z), (tilt, lean, turn))


def twinkle(*at):
    for x, z, s in at:
        plate(starpts(s, s * .32, 4), .05, M(0xFFF6D8, .4, 1.6, 0xFFE39A), (x, -.75, z), bevel=.015, rot=(-18, 0, 12))


def starp(p, x, y, z, r, c=GOLDEN, d=.1, em=.9):
    return plate(starpts(r, r * .55), d, M(0xFFDB7A, .35, em, 0xFFB63A, coat=.4), (x, y, z), bevel=r * .13, par=p)


def slab(w, h, r=.12, n=6):
    "a card's outline with round corners, middle at 0"
    q = []
    for sx, sy, a in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        q += [(sx * (w / 2 - r) + r * math.cos(R(a + 90 * i / n)), sy * (h / 2 - r) + r * math.sin(R(a + 90 * i / n))) for i in range(n + 1)]
    return q


def heartpts(s): return [(s * .062 * 16 * math.sin(t) ** 3, s * .062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (.32 + (math.pi - .5) * i / 19 for i in range(20))] + [(-s * .062 * 16 * math.sin(t) ** 3, s * .062 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (.32 + (math.pi - .5) * i / 19 for i in range(19, -1, -1))]


def gem(x, y, z, r, c, rot=(10, 12, 20), par=None):
    m = M(c, .12, .55, c, coat=1)
    o = empty((x, y, z), rot, par)
    for p in ([(r * .58, r * .42), (r, .08 * r)], [(r, .08 * r), (r * .02, -r * .95)]):
        lathe(p, m, n=6, smooth=False, par=o)
    cyl(r * .58, r * .58, .001, M(0xFFFFFF, .15, .5, c, coat=1), (0, 0, r * .42), n=6, bevel=0, smooth=False, par=o)
    return o


def smile(p, x, y, z, k=1, shut=True):
    i = M(INKY, .5)
    for s in (-1, 1):
        if shut:
            tube([(x + s * .12 * k - .055 * k, y, z + .02 * k), (x + s * .12 * k, y - .012, z - .025 * k), (x + s * .12 * k + .055 * k, y, z + .02 * k)], .014 * k, i, par=p)
        else:
            sph(.038 * k, i, (x + s * .12 * k, y, z), sc=(1, .5, 1.25), par=p)
        sph(.045 * k, M(0xFF9CBE, .9, .3, 0xFF8FB8), (x + s * .21 * k, y + .03, z - .075 * k), sc=(1.2, .4, .75), par=p)
    tube([(x - .035 * k, y - .01, z - .08 * k), (x, y - .015, z - .105 * k), (x + .035 * k, y - .01, z - .08 * k)], .011 * k, i, par=p)


# ---------------------------------------------------------------- chests
CHESTS = {  # paper, trim, crest, what shines inside
    'pillow': ((0xFFE9D2, 0xFFC48A), 0xC98A5A, 'pillow', 0xFFE2A8),
    'moon': ((0x8C8CF5, 0x6A70F5), None, 'moon', 0xBFD8FF),
    'star': ((0xFF8FB4, 0xF2608F), None, 'star', 0xFFD27A),
    'dream': ((0x7A4FE0, 0x7A3FF0), None, 'dream', 0xFFB0F0),
}


def chest(kind, open=False):
    c, trim, crest, shine = CHESTS[kind]
    br = M(trim, .7, coat=.2) if trim else brass()
    p, d = P(c, .5), M(c[1], .7, .15, c[1])
    e = empty((0, 0, 0), (0, 0, 14))
    w, dp, h = 1.7, 1.12, .78
    plate(slab(w + .14, .14, .06), dp + .14, br, (0, 0, .09), bevel=.03, par=e)
    box(w, dp, h, p, (0, 0, .12 + h / 2), bevel=.12, par=e)
    for x in (-.62, .62):
        box(.15, dp + .07, h + .02, br, (x, 0, .13 + h / 2), bevel=.035, par=e)
        for z in (.3, .72):
            sph(.035, M(0xFFF0C4, .4, .7, WARM), (x, -dp / 2 - .05, z), par=e)
    z0 = .12 + h
    box(w + .08, dp + .08, .1, br, (0, 0, z0), bevel=.035, par=e)
    lid = empty((0, dp / 2, z0 + .06), (-68 if open else 0, 0, 0), e)
    n = 20
    half = [(dp / 2 * math.cos(math.pi * i / n), .5 * math.sin(math.pi * i / n) ** .8) for i in range(n + 1)]

    def arc(x0, x1, k, mat):
        v = [(x, -dp / 2 + a * k, b * k) for x in (x0, x1) for a, b in half]
        m = n + 1
        fa = [(i, i + 1, m + i + 1, m + i) for i in range(n)] + [tuple(range(m))[::-1], tuple(range(m, 2 * m)), (0, m, 2 * m - 1, m - 1)]
        me = bpy.data.meshes.new('lid')
        me.from_pydata(v, [], fa)
        obj(me, mat, par=lid, bevel=.045)
    arc(-w / 2, w / 2, 1, p)
    for x in (-.62, .62):
        arc(x - .08, x + .08, 1.06, br)
    box(w + .08, dp + .06, .08, br, (0, -dp / 2, 0), bevel=.03, par=lid)
    gold = M(0xFFDB7A, .35, .9, 0xFFB63A, coat=.4)
    if kind == 'pillow':  # quilted, tied with a bow
        for i in range(4):
            for j in range(2):
                sph(.04, M(0xF6AFC4, .6, .3, 0xF58FAA), (-.36 + .24 * i, -dp / 2 - .01, .36 + .3 * j), par=e)
    if kind == 'dream':  # a night sky with a crown of light
        rnd = random.Random(3)
        for i in range(12):
            pixels('star', .12, (rnd.uniform(-.48, .48), -dp / 2 - .03, rnd.uniform(.2, .72)), M(0xFFF0C4, .5, 1.6, WARM), par=e, depth=.03)
    q = lid if not open else e
    y, z = (-dp - .09, -.02) if not open else (-dp / 2 - .1, z0 - .22)
    cyl(.24, .24, .09, br, (0, y, z), rot=(90, 0, 0), bevel=.03, par=q)
    if crest == 'moon':
        plate(moonpts(.17), .06, gold, (.02, y - .07, z), bevel=.02, rot=(0, 20, 0), par=q)
    elif crest in ('star', 'dream'):
        starp(q, 0, y - .07, z, .19)
    else:
        plate(heartpts(.17), .06, M(0xF2708F, .5, .5, 0xF2608F), (0, y - .07, z), bevel=.02, par=q)
    if kind == 'dream' and not open:
        for x in (-.4, 0, .4):
            starp(lid, x, -dp / 2, .62 + (.1 if not x else 0), .17 if x else .23)
        for s in (-1, 1):
            tube([(s * .86, -.2, .3), (s * 1.12, -.2, .5), (s * 1.02, -.2, .8)], .04, br, par=e)
            lamp(.12, .22, pale(1.6), br, (s * 1.02, -.2, .72), par=e)
    if open:
        cyl(.5, .5, .04, M(0xFFF6DC, .3, 3, shine), (0, 0, z0 + .03), sc=(1.45, .9, 1), bevel=0, par=e)
        light('POINT', (0, -.1, z0 + .6), 30, shine, .4)
        rnd = random.Random(5)
        for i in range(8):
            a = TAU * i / 8
            gem(.52 * math.cos(a), .26 * math.sin(a), z0 + .1 + .03 * (i % 3), .15, GEMS[i % 3], (rnd.uniform(-25, 25), rnd.uniform(-25, 25), 40 * i), e)
        starp(e, 0, -.1, z0 + .42, .3, em=1.4)
        for x, z, s in ((-.6, .5, .11), (.62, .62, .13), (.3, .95, .09), (-.3, .9, .1)):
            pixels('star', s * 1.8, (x, -.2, z0 + z), M(0xFFF0C4, .5, 2.2, WARM), par=e, depth=.04)
    elif kind == 'star':
        twinkle((-.75, 1.6, .16), (.85, 1.75, .2))


# ---------------------------------------------------------------- menu
def upgrade():
    e = T(-.42, 0, .85)
    plate([(-.24, -.62), (.24, -.62), (.24, .02), (.56, .02), (0, .66), (-.56, .02), (-.24, .02)], .18, M(MINT_[0], .5, .75, MINT_[1], coat=.4), bevel=.07, par=e)
    h = T(.52, -.1, .82, lean=32)
    cyl(.07, .09, 1.35, wood(0xB06A4C), (0, 0, -.2), bevel=.03, par=h)
    box(.86, .34, .4, brass(), (0, 0, .5), bevel=.09, par=h)
    for s in (-1, 1):
        box(.12, .4, .46, P(LILAC, .6), (s * .3, 0, .5), bevel=.04, par=h)


def cloud_(x, y, z, k, c=0xE9DEFF):
    m = M(c, .9, .22, 0xC9B4FF)
    for a, b, r in ((-.42, 0, .3), (0, .12, .42), (.42, 0, .32), (.12, -.1, .3), (-.2, -.08, .3)):
        sph(r * k, m, (x + a * k, y - .1 * k, z + b * k), sc=(1.1, .7, .85))


def dawn():
    e = T(0, .2, 1.05)
    lamp(.56, .98, paper(0xFFD070, 1.1, 0xFFA63A), brass(), (0, 0, 0), ribs=10, par=e)
    for i in range(9):
        a = R(-20 + 220 * i / 8)
        tube([(.78 * math.cos(a), 0, .78 * math.sin(a)), (1.0 * math.cos(a), 0, 1.0 * math.sin(a))], .055, M(0xFFE39A, .5, 1.2, 0xFFB63A), par=e)
    cloud_(-.6, -.5, .42, .95)
    cloud_(.66, -.55, .36, .85, 0xFFD9EC)


def shop():
    e = empty((0, 0, 0), (0, 0, 14))
    f = brass()
    plinth(1.0, .12, sq=6)
    box(1.62, .8, .55, P(CREAM_, .5), (0, -.1, .4), bevel=.06, par=e)
    box(1.76, .94, .1, wood(0x9A5A48), (0, -.1, .7), bevel=.04, par=e)
    for s in (-1, 1):
        cyl(.045, .045, .95, f, (s * .8, -.45, 1.1), bevel=.01, par=e)
    n = 7
    for i in range(n):
        c = CORAL if i % 2 == 0 else (0xFFF3E0, 0xFFD9A8)
        x = -.93 + 1.86 * (i + .5) / n
        w = 1.86 / n
        g = lambda u, v, x=x, w=w: (x + (u - .5) * w, .42 - 1.12 * v, 2.02 - .62 * v ** 1.5 + .05 * math.sin(math.pi * u))
        grid(g, 6, 14, None, thick=.05, par=e).data.materials.append(M(c[0], .75, .35, c[1]))
        cyl(w / 2, w / 2, .06, M(c[0], .75, .35, c[1]), (x, -.71, 1.4), rot=(90, 0, 0), bevel=.015, par=e)
    starp(e, -.45, -.4, .98, .24)
    gem(.02, -.35, .93, .25, GEMS[0], (0, 0, 10), e)
    lamp(.2, .36, P(LAGOON, .8), f, (.5, -.35, .95), par=e)
    plate(heartpts(.2), .05, M(0xF2708F, .5, .5, 0xF2608F), (0, -.56, .4), bevel=.02, par=e)


def missions():
    e = T(0, 0, .95)
    plate(slab(1.36, 1.66, .06), .06, M(0xFFF3DC, .8, .35, 0xFFDDA0), par=e, bevel=.02)
    for z in (.88, -.88):
        cyl(.13, .13, 1.6, M(0xFFE7C4, .8, .25, WARM), (0, 0, z), rot=(0, 90, 0), bevel=.02, par=e)
        for s in (-1, 1):
            sph(.15, brass(), (s * .84, 0, z), par=e)
    for i, z in enumerate((.48, 0, -.48)):
        done = i < 2
        plate(slab(.34, .34, .07), .06, M(MINT_[0] if done else 0xB9A4F2, .6, .4, MINT_[1] if done else 0x9A80E8), (-.42, -.06, z), bevel=.02, par=e)
        if done:
            tube([(-.52, -.14, z), (-.44, -.14, z - .09), (-.28, -.14, z + .13)], .035, M(0xFFFFFF, .5, .7, 0xFFFFFF), par=e)
        box(.72, .05, .12, M(0x8A74D8, .7, .15, 0x7A60D0), (.22, -.06, z), bevel=.03, par=e)


def letter(): 
    e = T(0, 0, .3)
    envelope(0, 0, 0, 1.75, turn=0, d=.12, par=e)
    twinkle((1.1, 1.75, .2), (-1.1, .5, .14))


def book():
    e = T(0, 0, .95, lean=-8, turn=20)
    plate(slab(1.26, 1.72, .1), .1, P(ROSE, .3), (0, .16, 0), bevel=.03, par=e)
    box(1.16, .28, 1.6, M(0xFFF3DC, .8, .2, WARM), (.02, 0, 0), bevel=.02, par=e)
    plate(slab(1.3, 1.76, .1), .1, M(0x7C5CF0, .55, .3, 0x6A48F0, coat=.3), (0, -.2, 0), bevel=.035, par=e)
    for x in (-1, 1):
        for z in (-1, 1):
            plate(slab(.26, .26, .05), .05, brass(), (x * .53, -.28, z * .76), bevel=.02, par=e)
    plate(moonpts(.4), .08, M(0xFFE39A, .4, .9, 0xFFB63A), (.04, -.3, 0), bevel=.035, rot=(0, 22, 0), par=e)
    starp(e, .26, -.3, .1, .13)
    box(.14, .04, .5, M(0xF2708F, .6, .4, 0xF2608F), (.3, 0, -.98), bevel=.01, par=e)


def sleepy(x, y, s, cap, coat, par=None):
    skin = M(0xFFDCC0, .7, .1, 0xFFC09A)
    o = empty((x, y, 0), (0, 0, 12), sc=s)
    lathe([(.01, 0), (.36, .02), (.41, .2), (.35, .62), (.2, .82), (.01, .86)], P(coat, .4), par=o)
    for a in (-1, 1):
        sph(.1, skin, (a * .38, -.12, .46), par=o)
    sph(.42, skin, (0, -.02, 1.12), sc=(1.05, .95, .95), par=o)
    smile(o, 0, -.4, 1.1, 1.25, shut=False)
    c, white = M(cap[0], .8, .3, cap[1]), M(0xFFFFFF, .95, .2, 0xFFFFFF)
    tor(.38, .1, white, (0, 0, 1.36), par=o)
    tube([(0, 0, 1.36), (.02, 0, 1.72), (.2, 0, 1.98), (.46, -.04, 1.86)], .22, c, par=o, radii=[1.7, 1.25, .75, .3])
    sph(.12, white, (.5, -.06, 1.78), par=o)
    return o


def friends():
    sleepy(-.36, .22, .95, LAGOON, SKY_)
    sleepy(.36, -.2, .95, CORAL, ROSE)
    plate(heartpts(.2), .08, M(0xFF7FA0, .4, .9, 0xF2608F, coat=.4), (-.08, -.6, 2.14), bevel=.04, rot=(-18, 0, 12))


def boost():
    e = T(0, 0, 1)
    plate([(.18, 1.0), (-.56, -.12), (-.08, -.12), (-.24, -1.0), (.56, .2), (.08, .2)], .22, M(0xFFDB5A, .35, 1.0, 0xFFA82E, coat=.5), bevel=.07, par=e)
    twinkle((-.75, 1.65, .24), (.85, .45, .2))


def settings():
    e = T(0, 0, .95)
    n = 8
    pts = []
    for i in range(n):
        for da, r in ((-15, .66), (-10, .92), (10, .92), (15, .66)):
            a = R(360 * i / n + da)
            pts.append((r * math.cos(a), r * math.sin(a)))
    plate(pts, .26, M(0xA892FA, .5, .4, 0x8468F0, coat=.3), bevel=.06, par=e, holes=([(.3 * math.cos(TAU * i / 32), .3 * math.sin(TAU * i / 32)) for i in range(32)],))
    tor(.34, .075, brass(), (0, -.17, 0), rot=(90, 0, 0), par=e)
    sph(.27, paper(0xFFE0A0, 1.3, WARM), (0, -.02, 0), sc=(1, .6, 1), par=e)
    for i in range(n):
        a = TAU * i / n
        sph(.045, M(0xFFF0C4, .4, .9, WARM), (.6 * math.cos(a + .39), -.2, .6 * math.sin(a + .39)), par=e)


def games():
    e = T(0, 0, .7)
    plate(slab(1.75, .86, .4, 10), .36, M(0xFF8F9E, .5, .4, 0xF2607F, coat=.4), bevel=.12, par=e)
    for s in (-1, 1):
        sph(.36, M(0xFF8F9E, .5, .4, 0xF2607F, coat=.4), (s * .78, 0, -.22), sc=(.95, .8, 1.2), par=e)
    for w, h in ((.46, .15), (.15, .46)):
        plate(slab(w, h, .04), .1, M(0xFFF3DC, .5, .5, WARM), (-.5, -.33, .06), bevel=.03, par=e)
    for a, c in ((0, 0xFFDB5A), (90, 0x8FE8C0), (180, 0x9CD0FF), (270, 0xD0A8FF)):
        sph(.1, M(c, .3, .7, c, coat=.5), (.5 + .2 * math.cos(R(a)), -.33, .06 + .2 * math.sin(R(a))), par=e)
    starp(e, 0, -.34, .08, .16)


def warp():
    e = T(0, 0, .92)
    cyl(.86, .86, .28, brass(), rot=(90, 0, 0), bevel=.08, par=e)
    cyl(.7, .7, .05, paper(0xFFF1D0, .9, WARM), (0, -.16, 0), rot=(90, 0, 0), bevel=.01, par=e)
    for i in range(12):
        a = TAU * i / 12
        sph(.045 if i % 3 else .07, M(0x7C5CF0, .5), (.55 * math.cos(a), -.2, .55 * math.sin(a)), sc=(1, .5, 1), par=e)
    i_ = M(INKY, .5)
    tube([(0, -.23, 0), (0, -.23, .42)], .045, i_, par=e)
    tube([(0, -.24, 0), (.28, -.24, .16)], .05, i_, par=e)
    sph(.08, i_, (0, -.24, 0), par=e)
    cyl(.1, .1, .16, brass(), (0, 0, .95), bevel=.03, par=e)
    tor(.17, .05, brass(), (0, 0, 1.16), rot=(90, 0, 0), par=e)
    for x in (.34, .74):
        plate([(-.2, -.26), (.24, 0), (-.2, .26)], .14, M(MINT_[0], .4, .9, MINT_[1], coat=.4), (x, -.42, -.62), bevel=.05, par=e)


def film():
    e = T(0, 0, .8)
    plate(slab(1.7, 1.12, .12), .2, M(0x6F62EE, .5, .35, 0x5A4AE8, coat=.3), (0, 0, -.12), bevel=.05, par=e)
    for i, (lean, z) in enumerate(((0, .58), (-14, .86))):
        q = empty((-.82, 0, z - .06), (0, lean, 0), e)
        for k in range(6):
            c = M(0xFFF3DC, .6, .4, WARM) if k % 2 else M(0x3D3190, .6)
            plate([(0, 0), (.28, 0), (.38, .2), (.1, .2)], .2, c, (.26 * k + .02, 0, 0), bevel=.02, par=q)
    plate([(-.24, -.32), (.36, 0), (-.24, .32)], .12, M(0xFFDB5A, .35, 1.1, 0xFFA82E, coat=.4), (0, -.17, -.14), bevel=.06, par=e)


def noads():
    e = T(0, 0, .82)
    box(1.7, .6, 1.2, P(CORAL, .4), (0, 0, 0), bevel=.16, par=e)
    plate(slab(1.12, .86, .14), .06, M(0x4A3FB8, .4, .5, 0x5A4AE0, coat=.5), (-.18, -.32, 0), bevel=.03, par=e)
    plate(moonpts(.17), .04, M(0xFFE39A, .4, 1.3, 0xFFB63A), (.1, -.4, .22), bevel=.015, rot=(0, 20, 0), par=e)
    for s in (-1, 1):
        tube([(-.2 + s * .2 - .1, -.39, -.08), (-.2 + s * .2, -.39, -.15), (-.2 + s * .2 + .1, -.39, -.08)], .026, M(0xFFF3DC, .5, .9, WARM), par=e)
        tube([(s * .08, 0, .6), (s * .42, 0, 1.12)], .03, brass(), par=e)
        sph(.075, M(0xFFE39A, .4, 1.2, 0xFFB63A), (s * .42, 0, 1.14), par=e)
        cyl(.05, .07, .2, brass(), (s * .55, 0, -.68), bevel=.02, par=e)
    for z in (.26, -.02, -.3):
        cyl(.09, .09, .1, brass(), (.62, -.32, z), rot=(90, 0, 0), bevel=.03, par=e)


def gift():
    e = empty((0, 0, 0), (0, 0, 24))
    r = M(0xFFDB7A, .4, .5, 0xFFB63A, coat=.4)
    box(1.36, 1.2, 1.0, P(ROSE, .5), (0, 0, .5), bevel=.08, par=e)
    box(1.52, 1.36, .34, P(CORAL, .5), (0, 0, 1.08), bevel=.08, par=e)
    for a in (box(.26, 1.24, 1.02, r, (0, 0, .5), bevel=.02, par=e), box(1.4, .26, 1.02, r, (0, 0, .5), bevel=.02, par=e),
              box(.28, 1.4, .36, r, (0, 0, 1.08), bevel=.03, par=e), box(1.56, .28, .36, r, (0, 0, 1.08), bevel=.03, par=e)):
        pass
    for s in (-1, 1):
        tor(.26, .08, r, (s * .28, 0, 1.44), rot=(90, s * 24, 0), sc=(1.25, .85, 1.1), par=e)
    sph(.14, r, (0, 0, 1.36), par=e)


def loom():
    e = empty((0, 0, 0), (0, 0, 14))
    w = wood(0xC07A54)
    for s in (-1, 1):
        cyl(.1, .1, 1.95, w, (s * .78, 0, 1.0), bevel=.03, par=e)
        sph(.16, brass(), (s * .78, 0, 2.0), par=e)
        box(.3, .7, .14, w, (s * .78, 0, .07), bevel=.04, par=e)
    for z in (1.68, .32):
        cyl(.1, .1, 1.6, brass(), (0, 0, z), rot=(0, 90, 0), bevel=.02, par=e)
    cols = (0xFF8F9E, 0xFFC36B, 0xFFE58A, 0x8FE8C0, 0x9CD0FF, 0xC9A8FF)
    for i in range(12):
        x = -.6 + 1.2 * i / 11
        tube([(x, -.1, 1.66), (x, -.1, .34)], .028, M(cols[i // 2], .5, .7, cols[i // 2]), par=e)
    for k in range(6):
        box(1.3, .1, .1, M(cols[k], .75, .45, cols[k]), (0, -.13, .45 + .1 * k), bevel=.03, par=e)
    starp(e, 0, -.24, .72, .22)


def rank():
    e = T(0, 0, .75)
    for s, c in ((-1, CORAL), (1, LAGOON)):
        q = empty((0, .1, .5), (0, s * 20, 0), e)
        plate([(-.2, 0), (.2, 0), (.2, 1.1), (-.2, 1.1)], .08, M(c[0], .7, .35, c[1]), bevel=.02, par=q)
    cyl(.72, .72, .22, brass(), rot=(90, 0, 0), bevel=.07, par=e)
    tor(.6, .05, M(0xFFF0C4, .4, .7, WARM), (0, -.12, 0), rot=(90, 0, 0), par=e)
    cyl(.55, .55, .05, M(0x7C5CF0, .5, .4, 0x6A48F0, coat=.4), (0, -.11, 0), rot=(90, 0, 0), bevel=.01, par=e)
    plate(moonpts(.36), .1, M(0xFFE39A, .4, 1.0, 0xFFB63A), (.03, -.2, 0), bevel=.035, rot=(0, 22, 0), par=e)


def news():
    e = T(-.15, 0, .8, lean=-14)
    lathe([(.12, 0), (.16, .3), (.3, .75), (.62, 1.15), (.66, 1.2), (.56, 1.15), (.1, .5)], M(0xFFC36B, .4, .45, 0xFF9A3A, coat=.4), (-.32, 0, 0), rot=(0, 90, 0), par=e)
    tor(.64, .05, brass(), (.88, 0, 0), rot=(0, 90, 0), par=e)
    cyl(.3, .24, .5, P(ROSE, .5), (-.5, 0, 0), rot=(0, 90, 0), bevel=.06, par=e)
    tube([(-.45, 0, -.2), (-.36, 0, -.62), (-.2, 0, -.72)], .09, M(0x7C5CF0, .5, .3, 0x6A48F0), par=e)
    for a in (-24, 0, 24):
        q = R(a)
        tube([(1.02 + .1 * math.cos(q), -.1, .62 * math.sin(q) * 1.5), (1.34 + .1 * math.cos(q), -.1, .9 * math.sin(q) * 1.5)], .05, M(0xFFF0C4, .5, 1.2, WARM), par=e)


def next_():
    e = T(0, 0, 1.25, lean=-24, turn=20)
    for x, r, l, c in ((-.62, .26, .5, LILAC), (-.12, .33, .6, ROSE), (.45, .4, .66, LILAC)):
        cyl(r, r + .03, l, P(c, .5), (x, 0, 0), rot=(0, 90, 0), bevel=.03, par=e)
        tor(r + .03, .06, brass(), (x + l / 2, 0, 0), rot=(0, 90, 0), par=e)
    sph(.4, M(0xBFE6FF, .1, .9, 0x8FD0FF, coat=1), (.8, 0, 0), sc=(.25, 1, 1), par=e)
    for a in (-100, 20, 140):
        tube([(0, 0, 1.05), (.5 * math.cos(R(a)), .5 * math.sin(R(a)), .05)], .05, wood(0xB06A4C))
    sph(.13, brass(), (0, 0, 1.02))
    starp(T(1.28, -.3, 2.1), 0, 0, 0, .27, em=1.2)
    twinkle((-.35, 2.15, .16),)


def pass_():
    e = T(0, 0, .75, lean=-8)
    n = 10
    cut = lambda s: [(s * .82 + -s * .12 * math.sin(math.pi * i / n), (-.12 + .24 * i / n) * 1.0) for i in range(n + 1)]
    pts = [(-.82, -.55), (.82, -.55)] + cut(1) + [(.82, .55), (-.82, .55)] + cut(-1)[::-1]
    plate([(a * 1.2, b) for a, b in pts], .12, brass(), (0, .05, 0), bevel=.05, par=e)
    plate([(a * 1.12, b * .87) for a, b in pts], .12, M(0x7C5CF0, .5, .45, 0x6A48F0, coat=.4), (0, -.03, 0), bevel=.03, par=e)
    plate(moonpts(.34), .08, M(0xFFE39A, .4, 1.1, 0xFFB63A), (-.38, -.15, 0), bevel=.03, rot=(0, 22, 0), par=e)
    for x, z, r in ((-.16, .2, .09), (-.06, -.18, .07)):
        starp(e, x, -.15, z, r)
    for i in range(5):
        sph(.035, M(0xFFF3DC, .5, .8, WARM), (.32, -.13, -.36 + .18 * i), par=e)
    starp(e, .64, -.15, 0, .2)
    twinkle((-.98, 1.45, .22), (1.02, .25, .16))


def rare():
    for x, y, z, r, c, k in ((-.5, 0, .55, .56, ROSE, 'star'), (.55, -.1, .62, .52, SKY_, 'moon'), (.0, .1, 1.42, .46, LILAC, 'dream')):
        lamp(r, r * 1.75, P(c, .75), brass(), (x, y, z), ribs=8, w=.018)
        q = T(x - .02, y - r - .02, z)
        if k == 'moon':
            plate(moonpts(r * .42), .06, M(0xFFF3DC, .5, 1.0, WARM), bevel=.02, rot=(0, 22, 0), par=q)
        else:
            starp(q, 0, 0, 0, r * (.46 if k == 'star' else .4))


def cards():
    for i, (lean, x, c) in enumerate(((-20, -.55, LAGOON), (20, .55, LILAC), (0, 0, CORAL))):
        e = T(x * .85, .12 - .2 * (i == 2), .85 - .1 * (i < 2), lean=lean)
        plate(slab(.98, 1.42, .12), .07, brass() if i == 2 else M(0xFFF3DC, .6, .3, WARM), bevel=.03, par=e)
        plate(slab(.84, 1.28, .1), .05, P(c, .6), (0, -.05, 0), bevel=.02, par=e)
        if i == 2:
            sph(.24, M(0xFFDCC0, .7, .15, 0xFFC09A), (0, -.14, -.06), sc=(1, .4, 1), par=e)
            smile(e, 0, -.245, -.06, .75, shut=False)
            plate([(-.27, 0), (.27, 0), (.06, .42), (.0, .46)], .08, M(0x7C5CF0, .6, .4, 0x6A48F0), (0, -.14, .1), bevel=.03, par=e)
            tube([(-.26, -.19, .1), (.26, -.19, .1)], .055, M(0xFFFFFF, .9, .3, 0xFFFFFF), par=e)
            sph(.07, M(0xFFFFFF, .9, .3, 0xFFFFFF), (.03, -.18, .56), par=e)
            for k in range(3):
                starp(e, -.22 + .22 * k, -.1, -.48, .1)
        else:
            starp(e, 0, -.1, 0, .22)


def tree():
    b = wood(0xA9654A)
    plinth(.72, .12)
    tube([(0, 0, .1), (.06, 0, .5), (0, 0, 1.0)], .15, b, radii=[1.6, 1, .8])
    for x, y, z, r, c in ((-.52, 0, 1.22, .46, LILAC), (.55, .05, 1.2, .46, ROSE), (0, .1, 1.72, .52, LILAC), (-.05, -.3, 1.2, .42, ROSE)):
        lamp(r, r * 1.5, P(c, .55), brass(), (x, y, z), ribs=8, w=.016)
    for x, y, z, r in ((-.62, -.55, 1.2, .15), (.55, -.5, 1.2, .16), (0, -.78, 1.22, .19), (.0, -.48, 1.78, .18)):
        starp(T(x, y, z), 0, 0, 0, r, em=1.2)


def trophy():
    g = M(0xFFD66B, .3, .35, 0xFFA82E, coat=.6, metal=.25)
    box(.95, .95, .3, P(LILAC, .5), (0, 0, .17), bevel=.07, rot=(0, 0, 12))
    lathe([(.01, .32), (.34, .33), (.3, .45), (.1, .55), (.1, .78), (.3, .92), (.62, 1.2), (.72, 1.7), (.76, 1.78), (.7, 1.8), (.64, 1.7), (.02, 1.3)], g)
    for s in (-1, 1):
        a = R(12)
        tube([(s * x * math.cos(a), s * x * math.sin(a), z) for x, z in ((.68, 1.62), (1.0, 1.66), (1.06, 1.32), (.8, 1.1), (.52, 1.06))], .065, g)
    starp(T(-.02, -.74, 1.38), 0, 0, 0, .32, em=1.3)
    cyl(.6, .6, .03, M(0xFFF6DC, .3, 1.6, WARM), (0, 0, 1.68), bevel=0)


def build():
    f = brass()
    plinth(1.0, .12, sq=6)
    wall(.52, .12, .82, P(CREAM_, .6), sq=5, ribs=4, frame=f, loc=(-.22, -.1))
    roof(.72, .62, P(LILAC, .5), .82, sq=4, ribs=8, up=.12, top=.2, frame=f, motif='star', loc=(-.22, -.1))
    door(-.2, -.66, .12, 0, .3, .46)
    tube([(.82, .2, .1), (.82, .2, 2.05)], .07, wood(0xC07A54))
    tube([(.98, .2, 1.95), (-.3, .1, 2.1)], .06, wood(0xC07A54))
    tube([(.82, .2, 1.5), (.35, .18, 1.98)], .04, wood(0xC07A54))
    tube([(-.2, .1, 2.08), (-.2, .1, 1.78)], .02, M(0xFFF3DC, .6, .4, WARM))
    starp(T(.62, -.75, .42), 0, 0, 0, .26)


def gems(k):
    if k == 0:
        for i, (x, z, r) in enumerate(((-.42, .42, .42), (.4, .36, .34), (.02, 1.0, .32))):
            gem(x, 0, z, r, GEMS[i], (14 + 8 * i, 10 - 14 * i, 20 * i))
        return
    if k == 1:
        for i, (x, z, r) in enumerate(((0, .95, .52), (-.66, .5, .32), (.62, .52, .34), (.02, .28, .28))):
            gem(x, -.05 * i, z, r, GEMS[i % 3], (14, 12 - 9 * i, 20 * i))
        twinkle((.75, 1.45, .2),)
        return
    if k == 2:
        p = P(ROSE, .5)
        lathe([(.01, .02), (.5, .03), (.74, .3), (.72, .62), (.42, .98), (.36, 1.08), (.52, 1.24), (.4, 1.2)], p, rib=.04, ribs=10)
        tor(.4, .06, brass(), (0, 0, 1.06))
        plate(moonpts(.26), .07, M(0xFFE39A, .4, 1.0, 0xFFB63A), (0, -.76, .5), bevel=.03, rot=(-10, 22, 12))
        for i, (x, y, z, r) in enumerate(((-.24, 0, 1.36, .25), (.24, .02, 1.36, .25), (0, -.06, 1.58, .27))):
            gem(x, y, z, r, GEMS[i], (14, 10 - 10 * i, 24 * i))
        return
    z0 = 0
    if k == 5:
        plinth(1.35, .2, mat=M(0x7C5CF0, .5, .2, 0x6A48F0), trim=brass(), steps=1)
        for a in (-150, -30, 30, 150):
            small_lamp(1.15 * math.cos(R(a)), 1.15 * math.sin(R(a)), .5, .14, glow=1.2)
        z0 = .2
    e = empty((0, 0, z0), (0, 0, 14))
    c = (CORAL, LAGOON, LILAC)[k - 3]
    box(1.6, 1.05, .8, P(c, .5), (0, 0, .42), bevel=.1, par=e)
    for x in (-.58, .58):
        box(.15, 1.12, .82, brass(), (x, 0, .42), bevel=.03, par=e)
    box(1.68, 1.12, .1, brass(), (0, 0, .84), bevel=.03, par=e)
    plate(moonpts(.22), .07, M(0xFFE39A, .4, 1.0, 0xFFB63A), (0, -.58, .44), bevel=.03, rot=(0, 22, 0), par=e)
    rnd = random.Random(k)
    i = 0
    for lv, (n, rr) in enumerate(((9, .55), (6, .36), (3, .16), (1, 0))[:k - 1 if k < 5 else 4]):
        for q in range(n):
            a = TAU * (q + .5 * lv) / n
            gem(rr * 1.2 * math.cos(a), rr * .75 * math.sin(a), .98 + .24 * lv, .23, GEMS[i % 3], (rnd.uniform(-20, 25), rnd.uniform(-20, 20), rnd.uniform(0, 60)), e)
            i += 1
    if k == 5:
        for x, y in ((-.95, -.75), (.9, -.85), (.1, -1.1)):
            gem(x, y, .38, .2, GEMS[i % 3], (20, 10, 30))
            i += 1
    if k > 3:
        twinkle((-.95, z0 + 1.55, .2), (.98, z0 + 1.7, .22))


MENU = dict(upgrade=(upgrade, 268), dawn=(dawn, 300), shop=(shop, 238), missions=(missions, 210), trophy=(trophy, 252), rare=(rare, 232), cards=(cards, 254),
            tree=(tree, 228), friends=(friends, 212), settings=(settings, 236), games=(games, 276), boost=(boost, 200), warp=(warp, 227), film=(film, 210),
            noads=(noads, 196), gift=(gift, 196), loom=(loom, 216), rank=(rank, 162), news=(news, 225), book=(book, 198), next=(next_, 252), **{'pass': (pass_, 260)},
            letter=(letter, 231), build=(build, 250), chest=(lambda: chest('moon'), 236))


def jobs(job):
    k = dict(folder='islands', group='islands', size=(3.4, 3.4), mid=1.0, az=-78, pool=0, shadow=0, mppu=200, samples=40)
    for n, (f, w) in MENU.items():
        job('menu_' + n, width=w, **k)(f)
    for i, w in enumerate((212, 240, 206, 216, 236, 330)):
        job(f'menu_gems_{i}', width=w, **k)(lambda i=i: gems(i))
    for n in CHESTS:
        job('chest_' + n, width=260, **k)(lambda n=n: chest(n))
        job('chest_' + n + '_open', like='chest_' + n, **{**k, 'size': (3.4, 4.2), 'mid': 1.3})(lambda n=n: chest(n, True))
