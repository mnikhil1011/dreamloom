"""The small things of the town (1.9): what helpers carry, the signs over the
places people visit, the stars that wait for a tap, a kite, and the dunes'
caravan. Front is -y; models stand on the ground and are about 2 wide."""
from menus import *


def wire(pts, w, f, par):
    "a frame bent sharply at every corner"
    for a, b in zip(pts, pts[1:] + pts[:1]):
        tube([a, b], w, f, par=par)
        sph(w * 1.15, f, a, par=par)


# ---------------------------------------------------------------- goods
def dream():
    e = T(0, 0, .1, tilt=0)
    p, q = P(ROSE, .55), P(LILAC, .5)
    for x, y, z, r, m in ((-.72, .1, .36, .36, q), (.76, .1, .34, .34, q), (-.38, .02, .32, .34, p), (.36, .02, .32, .34, p),
                          (-.44, .14, .72, .42, p), (.12, .16, .92, .54, p), (.56, .14, .62, .38, q)):
        sph(r, m, (x, y, z), sc=(1, .8, 1), par=e)
    starp(e, .02, -.5, .5, .38, em=1.2, d=.14)


def essence():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    for x, y in ((-.36, -.05), (.36, -.05), (0, -.25)):
        sph(.17, M(0x5B4BD0, .5, .2, 0x5A48F0, coat=.3), (x, y, .15), par=e)
    lamp(.64, 1.06, P(LILAC, .7), f, (0, 0, .82), ribs=8, par=e, w=.02)
    sph(.12, M(0xFFE9BC, .5, 1.4, WARM), (.05, 0, 1.5), par=e)
    tube([(0, 0, 1.38), (.02, 0, 1.6), (.16, 0, 1.78), (.36, 0, 1.76)], .13, M(0x6E5BE8, .6, .35, 0x5A48F0), par=e, radii=[1.5, 1.2, .8, .25])
    smile(e, 0, -.64, .86, 1.5, shut=False)


def jar():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    lathe([(.02, .02), (.55, .03), (.64, .14), (.64, 1.0), (.5, 1.2), (.46, 1.24), (.02, 1.24)], P(ROSE, .8), par=e)
    for z in (.12, 1.02):
        tor(.645, .028, f, (0, 0, z), par=e)
    for k in range(6):
        a = TAU * (k + .5) / 6
        tube([(.65 * math.cos(a), .65 * math.sin(a), .12), (.65 * math.cos(a), .65 * math.sin(a), 1.02)], .018, f, par=e)
    lathe([(.02, 1.62), (.44, 1.6), (.5, 1.5), (.48, 1.3), (.66, 1.18), (.62, 1.13), (.4, 1.24)], P(LILAC, .5), rib=.1, ribs=9, par=e)
    tor(.49, .04, f, (0, 0, 1.31), par=e)
    starp(e, 0, -.7, .56, .36, em=1.3)


def letter():
    e = T(0, 0, .72, lean=8)
    w, h = 1.9, 1.24
    plate(slab(w + .1, h + .1, .12), .1, brass(), (0, .03, 0), bevel=.04, par=e)
    plate(slab(w, h, .1), .12, paper(0xFFF0DA, .75, 0xFFD49A), (0, -.02, 0), bevel=.03, par=e)
    flap = [(-w / 2 + .06, h / 2 - .05), (w / 2 - .06, h / 2 - .05), (.08, -.1), (-.08, -.1)]
    plate(flap, .06, P(ROSE, .55), (0, -.11, 0), bevel=.025, par=e)
    tube([(-w / 2 + .06, -.16, h / 2 - .06), (-.06, -.16, -.12), (.06, -.16, -.12), (w / 2 - .06, -.16, h / 2 - .06)], .02, brass(), par=e)
    for s in (-1, 1):
        tube([(s * (w / 2 - .07), -.1, -h / 2 + .07), (s * .3, -.1, -.06)], .014, M(0xE9BFA0, .7), par=e)
    cyl(.25, .27, .09, M(0xF2608F, .4, .45, 0xF2608F, coat=.6), (0, -.2, -.08), rot=(90, 0, 0), bevel=.035, par=e)
    plate(moonpts(.14), .04, M(0xFFE39A, .4, 1.0, 0xFFB63A), (.02, -.27, -.08), bevel=.014, rot=(0, 20, 0), par=e)


def coin(kind):
    e = T(0, 0, .8, tilt=-10)
    cyl(.78, .78, .2, brass(), rot=(90, 0, 0), bevel=.07, par=e)
    lit = kind == 'light'
    cyl(.64, .64, .05, paper(0xFFE7A8, 1.0, WARM) if lit else M(0x6E5BE8, .5, .45, 0x5A48F0, coat=.4), (0, -.1, 0), rot=(90, 0, 0), bevel=.01, par=e)
    for k in range(16):
        a = TAU * k / 16
        sph(.032, M(0xFFF3D2, .5, .9, WARM), (.71 * math.cos(a), -.11, .71 * math.sin(a)), par=e)
    if lit:
        plate(starpts(.42, .23), .09, M(0xFFC247, .35, .5, 0xFFA42E, coat=.5), (0, -.17, -.02), bevel=.04, par=e)
    else:
        starp(e, 0, -.17, -.02, .42, em=1.2)


def pail():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    lathe([(.02, .02), (.52, .03), (.56, .1), (.74, 1.08), (.7, 1.12), (.6, 1.0), (.02, .98)], P((0x6A8FF0, 0x4A78F0), .55), par=e)
    for z, r in ((.1, .57), (.55, .655), (1.1, .73)):
        tor(r, .04, f, (0, 0, z), par=e)
    for k in range(8):
        a = TAU * (k + .5) / 8
        tube([(.57 * math.cos(a), .57 * math.sin(a), .1), (.745 * math.cos(a), .745 * math.sin(a), 1.1)], .018, f, par=e)
    cyl(.68, .68, .05, M(0xDFF0FF, .2, 1.0, 0xA8D8FF), (0, 0, 1.06), bevel=0, par=e)
    plate(moonpts(.42), .14, M(0xFFE9B0, .4, 1.0, 0xFFC24A), (.04, 0, 1.34), bevel=.05, rot=(0, 24, 0), par=e)
    tube([(.74 * math.cos(R(a)), .05, 1.1 + .86 * math.sin(R(a))) for a in range(0, 181, 15)], .035, f, par=e)
    pixels('star', .3, (0, -.69, .44), M(0xFFF0C4, .5, 1.3, WARM), par=e, depth=.05)


def bigstar(p, r, z, col=0xFFD96A, emc=0xFFB43A, em=.75, y=0):
    "a puffed paper star: folds from the middle to every tip"
    n = 10
    pts = [(r * (1 if i % 2 == 0 else .56) * math.sin(TAU * i / n), r * (1 if i % 2 == 0 else .56) * math.cos(TAU * i / n)) for i in range(n)]
    v = [(0, y - r * .3, z), (0, y + r * .3, z)] + [(a, y, z + b) for a, b in pts]
    fa = [(0, 2 + (i + 1) % n, 2 + i) for i in range(n)] + [(1, 2 + i, 2 + (i + 1) % n) for i in range(n)]
    me = bpy.data.meshes.new('star')
    me.from_pydata(v, [], fa)
    obj(me, M(col, .5, em, emc, coat=.3), par=p, smooth=False, bevel=r * .05)
    f = brass()
    wire([(a * 1.0, y, z + b * 1.0) for a, b in pts], r * .034, f, p)
    for a, b in pts[::2]:
        sph(r * .06, f, (a * 1.02, y, z + b * 1.02), par=p)


def goods_star():
    bigstar(T(0, 0, .82, tilt=-8, lean=10), .95, 0)


def wings(e, up, c, f):
    "two paper wings a side, like Luma's"
    for s in (-1, 1):
        for a, l, w, z in ((18 if not up else 40, .92, .4, .12), (-22 if not up else -6, .6, .28, -.12)):
            q = empty((s * .34, .14, .82 + z), (0, -s * a, 0), e)
            o = [(s * (l * .5 + l * .5 * math.cos(t)), w * .5 * math.sin(t) * (1 + .25 * math.cos(t))) for t in (TAU * i / 28 for i in range(28))]
            plate(o, .05, P(c, .6), (0, 0, 0), bevel=.018, par=q)
            tube([(x, -.02, y) for x, y in o], .018, f, par=q, cyc=True)
            tube([(0, -.04, 0), (s * l * .85, -.04, 0)], .014, f, par=q)


def tapstar(gold, up):
    e = T(0, 0, 0, tilt=0, turn=10)
    f = brass() if gold else silver()
    wings(e, up, LILAC if gold else SKY_, f)
    bigstar(e, .78, .82, *((0xFFD25A, 0xFFAA2E, .85) if gold else (0xE6EEFF, 0xA8C8FF, .55)))
    smile(e, 0, -.27, .8, 1.5, shut=False)


# ------------------------------------------------- signs over the places
def bun():
    e = T(0, 0, 0, tilt=0)
    lathe([(.02, .03), (.75, .04), (.92, .22), (.9, .5), (.66, .8), (.3, .96), (.01, 1.0)], paper(0xF2B377, .5, 0xFF9A4A), par=e)
    g = [(.01, 1.05), (.32, 1.0), (.68, .83), (.86, .6), (.84, .54), (.6, .74), (.02, .92)]
    shell([(r, z) for r, z in g], M(0xFFF1E2, .5, .4, 0xFFD9B0, coat=.5), rib=.16, ribs=7, par=e)
    for i in range(12):
        a, r = i * 2.4, .16 + .045 * i
        c = (0xFF8FB4, 0x8FD0FF, 0xFFDB7A)[i % 3]
        tube([(r * math.cos(a) - .04, r * math.sin(a), 1.08 - r * r * .55), (r * math.cos(a) + .04, r * math.sin(a), 1.08 - r * r * .55)], .026, M(c, .5, .5, c), par=e)
    smile(e, 0, -.93, .36, 1.7)


def clock():
    e = T(0, 0, .84, tilt=-10)
    cyl(.82, .82, .3, P(LAGOON, .5), rot=(90, 0, 0), bevel=.1, par=e)
    tor(.74, .07, brass(), (0, -.15, 0), rot=(90, 0, 0), par=e)
    cyl(.7, .7, .05, paper(0xFFF1D0, .8, WARM), (0, -.14, 0), rot=(90, 0, 0), bevel=.01, par=e)
    for i in range(12):
        a = TAU * i / 12
        sph(.035 if i % 3 else .06, M(0x7C5CF0, .5), (.56 * math.cos(a), -.18, .56 * math.sin(a)), sc=(1, .5, 1), par=e)
    k = M(INKY, .5)
    tube([(0, -.21, 0), (0, -.21, .42)], .045, k, par=e)
    tube([(0, -.22, 0), (.3, -.22, .0)], .05, k, par=e)
    sph(.075, brass(), (0, -.23, 0), par=e)
    for s in (-1, 1):
        sph(.17, brass(), (s * .42, 0, .86), sc=(1, 1, .8), par=e)
        tube([(s * .4, 0, -.72), (s * .56, 0, -.9)], .06, brass(), par=e)


def critter(e, r, z, c, horn=True, laugh=True):
    "a round giggler: horns, blush and an open laugh"
    lamp(r, r * 1.66, P(c, .55), M(c[1], .6, .25, c[1]), (0, 0, z), ribs=9, par=e, cap=False, w=r * .02)
    sph(r * .46, P(c, .5), (0, 0, z + r * .66), sc=(1, 1, .5), par=e)
    for s in (-1, 1):
        if horn:
            tube([(s * r * .5, 0, z + r * .72), (s * r * .68, 0, z + r * 1.05), (s * r * .62, 0, z + r * 1.32)], r * .13, M(0xFFE9C0, .5, .5, WARM), par=e, radii=[1.3, .9, .2])
        tube([(s * r * .38 - r * .15, -r * .96, z + r * .1), (s * r * .38, -r * 1.02, z + r * .24), (s * r * .38 + r * .15, -r * .96, z + r * .1)], r * .045, M(INKY, .5), par=e)
        sph(r * .12, M(0xFF9CBE, .9, .4, 0xFF8FB8), (s * r * .66, -r * .8, z - r * .1), sc=(1.2, .5, .8), par=e)
    if laugh:
        plate([(r * .26 * math.cos(t), r * .3 * math.sin(t)) for t in (math.pi + math.pi * i / 16 for i in range(17))], r * .06, M(0x6B2358, .6), (0, -r * 1.02, z), bevel=r * .015, par=e)
        sph(r * .1, M(0xFF8FA8, .5, .3, 0xF2608F), (0, -r * 1.05, z - r * .2), sc=(1.2, .5, .6), par=e)


def giggle():
    e = T(0, 0, 0, tilt=0)
    for s in (-1, 1):
        sph(.24, M(0x6E40D0, .6, .3, 0x6A48F0), (s * .42, -.1, .18), par=e)
    critter(e, .78, .88, (0xA98CFF, 0x7C4FF5))


def carousel():
    e = T(0, 0, 0, tilt=0)
    tube([(0, 0, .3), (0, 0, 2.2)], .06, brass(), par=e)
    sph(.12, brass(), (0, 0, 2.22), par=e)
    for s in (-1, 1):
        sph(.2, M(0xF2684F, .6, .3, 0xF2684F), (s * .34, -.08, .2), par=e)
    critter(e, .64, .88, CORAL)
    box(.7, .62, .1, P(GOLDEN, .6), (0, 0, 1.46), bevel=.04, par=e)
    tor(.4, .045, brass(), (0, 0, 1.52), par=e)


def coaster():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    critter(e, .54, 1.12, SKY_)
    box(1.36, .98, .62, P(CORAL, .5), (0, 0, .58), bevel=.14, par=e)
    plate(slab(1.42, .13, .05), 1.04, f, (0, 0, .86), bevel=.03, par=e)
    pixels('star', .36, (0, -.53, .4), M(0xFFF0C4, .5, 1.3, WARM), par=e, depth=.05)
    for s in (-1, 1):
        cyl(.25, .25, .14, f, (s * .44, -.5, .25), rot=(90, 0, 0), bevel=.04, par=e)
        sph(.09, M(0xFFE9BC, .5, 1.2, WARM), (s * .44, -.58, .25), sc=(1, .5, 1), par=e)


def frog():
    e = T(0, 0, 0, tilt=0)
    g, d = P((0x7FE3B0, 0x3FC98A), .5), M(0x3FA886, .6, .25, 0x3FC98A)
    for s in (-1, 1):
        sph(.32, d, (s * .52, -.05, .26), sc=(1, 1.1, .8), par=e)
        sph(.14, d, (s * .3, -.55, .1), sc=(1.3, 1, .6), par=e)
    lathe([(.02, .02), (.6, .04), (.7, .3), (.62, .62), (.4, .8), (.01, .84)], g, par=e)
    sph(.42, paper(0xFFF6DC, .5, 0xFFE2A8), (0, -.36, .34), sc=(1, .75, .8), par=e)
    sph(.62, g, (0, -.02, 1.02), sc=(1.12, .92, .72), par=e)
    for s in (-1, 1):
        sph(.22, g, (s * .36, -.14, 1.42), par=e)
        sph(.16, M(0xFFFFFF, .3, .4, 0xFFFFFF, coat=.6), (s * .36, -.25, 1.44), par=e)
        sph(.085, M(INKY, .3, coat=1), (s * .35, -.38, 1.45), par=e)
        sph(.09, M(0xFF9CBE, .9, .4, 0xFF8FB8), (s * .5, -.47, .98), sc=(1.2, .5, .8), par=e)
    tube([(.3 * math.sin(R(a)), -.6 + .04 * abs(math.sin(R(a))), 1.0 - .14 * math.cos(R(a))) for a in range(-80, 81, 16)], .028, M(INKY, .5), par=e)
    q = empty((0, -.02, 1.44), (0, 0, 0), e)
    gold = M(0xFFD66B, .3, .5, 0xFFA82E, coat=.6, metal=.25)
    shell([(.2, 0), (.22, .06), (.2, .12)], gold, par=q)
    for k in range(5):
        a = TAU * k / 5 - math.pi / 2
        cyl(.075, .008, .24, gold, (.2 * math.cos(a), .2 * math.sin(a), .2), n=8, bevel=.004, par=q)
        sph(.04, M(0xFFF3CF, .4, 1.6, WARM), (.2 * math.cos(a), .2 * math.sin(a), .34), par=q)


def sgift():
    gift()


def keepsake():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    lathe([(.02, .02), (.68, .03), (.7, .16), (.6, .28), (.02, .3)], P(LILAC, .5), par=e)
    tor(.68, .04, f, (0, 0, .1), par=e)
    plate(moonpts(.42), .14, M(0xFFE9B0, .4, 1.0, 0xFFC24A), (.04, 0, .86), bevel=.05, rot=(0, 22, 0), par=e)
    tube([(0, 0, 1.24), (0, 0, 1.76)], .012, f, par=e)
    n = 8
    for k in range(n):
        a = TAU * (k + .5) / n
        tube([(r * math.cos(a), r * math.sin(a), z) for r, z in ((.62, .28), (.68, .8), (.62, 1.3), (.36, 1.66), (.05, 1.78))], .022, f, par=e)
    tor(.66, .02, f, (0, 0, .95), par=e)
    sph(.08, f, (0, 0, 1.8), par=e)
    tor(.13, .035, f, (0, 0, 1.97), rot=(90, 0, 0), par=e)


def lullaby():
    e = T(0, 0, 0, tilt=0)
    for x, z, k, c in ((-.44, .3, 1.1, GOLDEN), (.62, .62, .8, (0xFF9CC0, 0xF2608F))):
        m = P(c, .7)
        sph(.36 * k, m, (x, 0, z), sc=(1.2, .7, .86), rot=(0, -16, 0), par=e)
        tube([(x + .37 * k, 0, z + .08), (x + .37 * k, 0, z + 1.36 * k)], .06 * k, brass(), par=e)
        tube([(x + .37 * k, 0, z + 1.34 * k), (x + .6 * k, 0, z + 1.18 * k), (x + .8 * k, 0, z + .92 * k)], .11 * k, m, par=e, radii=[1.4, 1.1, .3])
    smile(e, -.46, -.3, .3, 1.1)


def shard():
    e = T(0, 0, 0, tilt=0)
    for x, y, h, r, lean, c in ((0, .05, 1.65, .36, 0, 0xB99CFF), (-.42, -.06, 1.1, .27, -20, 0x8FC4FF), (.44, -.06, 1.2, .28, 20, 0xFFA8DC), (.1, -.34, .7, .2, 7, 0x9FE8E0)):
        q = empty((x, y, 0), (0, lean, 8), e)
        m = M(c, .15, .45, c, coat=1)
        lathe([(.02, 0), (r * .8, 0), (r, h * .62), (.01, h)], m, n=6, smooth=False, par=q)
    plinth(.72, .14, trim=brass())


def tea():
    e = T(0, 0, 0, tilt=0)
    f = brass()
    lathe([(.02, .02), (1.0, .06), (1.05, .13), (.6, .14), (.02, .1)], P(LAGOON, .45), par=e)
    lathe([(.02, .12), (.36, .13), (.62, .42), (.74, .92), (.76, 1.0), (.7, 1.0), (.62, .86), (.02, .84)], P(ROSE, .6), par=e)
    tor(.745, .035, f, (0, 0, 1.0), par=e)
    cyl(.69, .69, .04, M(0xC98552, .3, .55, 0xE08A4A, coat=.5), (0, 0, .92), bevel=0, par=e)
    tube([(.68, 0, .86), (1.0, 0, .84), (1.05, 0, .56), (.8, 0, .4), (.58, 0, .42)], .075, P(ROSE, .5), par=e)
    plate(heartpts(.2), .05, M(0xF2608F, .5, .6, 0xF2608F), (0, -.68, .56), bevel=.02, rot=(16, 0, 0), par=e)
    for x, z, r in ((-.18, 1.3, .14), (.0, 1.54, .18), (.2, 1.8, .22)):
        sph(r, M(0xF4EEFF, .9, .4, 0xE0D4FF), (x, 0, z), par=e)


def wheel():
    e = T(0, 0, 1.0, tilt=-6)
    f = brass()
    for s in (-1, 1):
        tube([(0, .16, 0), (s * .52, .16, -.98)], .055, P(LILAC, .4), par=e)
    for r in (.72, .5):
        tor(r, .035, f, (0, 0, 0), rot=(90, 0, 0), par=e)
    cols = (CORAL, GOLDEN, (0x7FE3B0, 0x3FC98A), SKY_, LILAC, ROSE)
    for k in range(6):
        a = TAU * k / 6 + .26
        tube([(0, 0, 0), (.72 * math.cos(a), 0, .72 * math.sin(a))], .022, f, par=e)
        lamp(.2, .36, P(cols[k], .85), f, (.76 * math.cos(a), -.05, .76 * math.sin(a)), ribs=6, par=e, w=.012)
    starp(e, 0, -.1, 0, .24, em=1.2)


# --------------------------------------------------------- kite, caravan
def kite():
    e = empty((0, 0, 0), (-18, -8, 12))
    f = brass()
    v = [(0, -.12, 0), (0, 0, .62), (.42, 0, .08), (0, 0, -.72), (-.42, 0, .08)]
    for i, c in enumerate((ROSE, LILAC, SKY_, CORAL)):
        me = bpy.data.meshes.new('kite')
        me.from_pydata([v[0], v[1 + i], v[1 + (i + 1) % 4]], [], [(0, 1, 2)])
        obj(me, M(c[0], .7, .5, c[1]), par=e, smooth=False)
    wire(v[1:], .018, f, e)
    tube([v[1], v[0], v[3]], .014, f, par=e)
    tube([v[2], v[0], v[4]], .014, f, par=e)
    starp(e, 0, -.15, .06, .17, em=1.1, d=.04)
    path = [(.09 * math.sin(j * .75), .0, -.72 - .1 * j) for j in range(14)]
    tube(path, .011, f, par=e)
    for i, c in enumerate((0xFFDB7A, 0xFF9CC0, 0x9CD0FF, 0xC9A8FF)):
        x, y, z = path[2 + 3 * i]
        for s in (-1, 1):
            plate([(0, 0), (s * .13, .07), (s * .13, -.07)], .025, M(c, .7, .5, c), (x, y - .01, z), bevel=.006, par=e)


def caravan():
    f = brass()
    # the sledge
    for y in (-.36, .36):
        tube([(-2.15, y, .3), (-2.0, y, .08), (-1.0, y, .05), (0, y, .06), (.22, y, .22), (.2, y, .4)], .045, f)
    for x in (-1.6, -.3):
        for y in (-.36, .36):
            tube([(x, y, .06), (x, y, .36)], .035, f)
    box(1.95, .92, .36, P((0x6E5BE8, 0x5A48F0), .45), (-.95, 0, .5), bevel=.12)
    box(2.02, .98, .07, f, (-.95, 0, .68), bevel=.03)
    for i in range(5):
        pixels('star' if i % 2 else 'moon', .2, (-1.68 + .37 * i, -.48, .4), M(0xFFF0C4, .5, 1.2, WARM), depth=.04)
    # a sail like the dream boat's, and what it carries
    e = empty((0, 0, 0))
    cyl(.05, .04, 2.5, wood(0xB06A4C), (-1.0, .1, 1.85), bevel=.01)
    from boats import sail
    sail(e, -1.0, 1.35, 2.85, 1.7, .75, (CORAL, GOLDEN, ROSE, SKY_), f, y=-.02)
    plate(moonpts(.2), .07, M(0xFFE39A, .4, 1.3, 0xFFB63A), (-.98, .08, 3.2), bevel=.02, rot=(0, 22, 12))
    yarn(-1.55, -.12, .96, .28, ROSE)
    yarn(-1.02, -.2, .92, .24, LAGOON)
    lamp(.24, .4, pale(1.5), f, (-.48, -.18, .94), ribs=8, w=.014)
    # the camel: warm paper, a rug, a nightcap
    c, d = paper(0xF2C894, .4, 0xF2A860), M(0xC98F62, .7, .12, 0xE0A060)
    tube([(.1, -.2, .52), (.6, -.24, .62), (1.05, -.2, .8)], .018, f)
    o = empty((1.55, 0, 0), (0, 0, -4))
    for x in (-.4, .36):
        for y in (-.2, .2):
            tube([(x, y, .95), (x + .03, y, .5), (x, y, .1)], .1, c, par=o, radii=[1.3, .85, .9])
            sph(.12, d, (x + .03, y, .07), sc=(1.2, 1, .6), par=o)
    sph(.5, c, (0, 0, 1.12), sc=(1.4, .8, .8), par=o)
    sph(.3, c, (-.02, 0, 1.52), sc=(1.05, .8, .9), par=o)
    tube([(-.66, 0, 1.2), (-.82, 0, 1.0), (-.8, 0, .78)], .035, d, par=o)
    sph(.07, d, (-.8, 0, .75), par=o)
    tube([(.5, 0, 1.12), (.86, 0, 1.12), (1.0, 0, 1.5), (1.0, 0, 1.92)], .16, c, par=o, radii=[1.5, 1.05, .9, .95])
    sph(.25, c, (1.06, -.02, 2.06), par=o)
    sph(.18, c, (1.28, -.04, 1.98), sc=(1.25, .95, .85), par=o)
    for y in (-.24, .2):
        tube([(1.08, y, 2.1), (1.14, y - .015, 2.06), (1.2, y, 2.1)], .017, M(INKY, .5), par=o)
    sph(.05, M(0xFF9CBE, .9, .4, 0xFF8FB8), (1.18, -.24, 1.97), sc=(1.2, .5, .8), par=o)
    sph(.07, d, (.9, -.2, 2.22), sc=(.7, .6, 1.3), par=o)
    tor(.17, .055, M(0xFFFFFF, .9, .3, 0xFFFFFF), (1.02, 0, 2.27), par=o)
    tube([(1.02, 0, 2.27), (1.0, 0, 2.5), (.88, 0, 2.66), (.68, 0, 2.58)], .11, M(0x8C6CF5, .7, .4, 0x7A5CF8), par=o, radii=[1.5, 1.1, .7, .3])
    sph(.075, M(0xFFFFFF, .9, .3, 0xFFFFFF), (.66, 0, 2.54), par=o)
    for s in (-1, 1):  # the rug over its back
        grid(lambda u, v, s=s: (-.36 + .72 * u, s * (.1 + .36 * math.sin(math.pi / 2 * min(1, v * 1.4))), 1.62 - .78 * v ** 1.3), 6, 14, P(CORAL, .6), thick=.04, par=o)
        for k in range(5):
            sph(.04, M(0xFFDB7A, .5, .8, 0xFFB63A), (-.32 + .16 * k, s * .47, .82), par=o)
    pixels('star', .3, (0, -.5, .98), M(0xFFF0C4, .5, 1.2, WARM), par=o, depth=.03)
    cyl(.2, .22, .16, P(LILAC, .5), (-.02, 0, 1.78), bevel=.05, par=o)
    lamp(.12, .2, pale(1.6), f, (1.42, -.02, 1.52), ribs=6, w=.01, par=o)


SMALL = dict(goods_dream=(dream, 177), goods_essence=(essence, 116), goods_jar=(jar, 106), goods_light=(lambda: coin('light'), 136), goods_moon=(pail, 146), goods_star=(goods_star, 161),
             street_bun=(bun, 170), street_carousel=(carousel, 118), street_clock=(clock, 140), street_coaster=(coaster, 118), street_frog=(frog, 140), street_gift=(sgift, 126),
             street_giggle=(giggle, 146), street_keepsake=(keepsake, 118), street_lullaby=(lullaby, 146), street_shard=(shard, 125), street_tea=(tea, 170), street_wheel=(wheel, 150),
             street_wish=(lambda: coin('wish'), 136))


def jobs(job):
    # Half as big again as the old ones (160 to a unit), the same size in town.
    k = dict(folder='props', group='prop', size=(3.4, 3.6), mid=1.0, az=-78, pool=0, shadow=0, samples=40)
    for n, (f, w) in SMALL.items():
        job(n, width=round(w * 1.5), mppu=240, **k)(f)
    # The story shows this one over half the screen.
    job('goods_letter', width=588, mppu=640, **k)(letter)
    for n, g, w in (('gold_star', True, 345), ('drop_star', False, 345)):
        job(n + '_0', width=w, mppu=240, **k)(lambda g=g: tapstar(g, False))
        job(n + '_1', like=n + '_0', mppu=240, **k)(lambda g=g: tapstar(g, True))
    job('isles_kite', folder='isles', group='prop', width=140, size=(2.4, 4.4), mid=-.3, az=-78, pool=0, shadow=0, samples=40)(kite)
    job('dune_caravan', folder='islands', group='islands', width=560, size=(6.6, 4.6), mid=1.6, az=-82, mppu=225, pool=0, shadow=0, samples=40)(caravan)
