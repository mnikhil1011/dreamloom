"""The Paper lanterns look: walls of lit paper between brass ribs, puffed
roofs with turned-up eaves, lattice windows, little pixel stars."""
from kit import *
import kit
from sprite import FACE

BRASS, INK, CREAM = 0xD9A441, 0x2B2350, 0xFFE7B4
WARM = 0xFFC56B


def brass(): return M(BRASS, .3, coat=.4, metal=.4)
def silver(): return M(0xD9DCF5, .25, coat=.5, metal=.45)
def ink(): return M(INK, .5, coat=.3)
def wood(c=0x7A4B52): return M(c, .7, coat=.15)

def paper(col, em, emc, deep=None, sheen=.72):
    """lit paper: brightest where we look straight at the flame, deeper in
    colour towards the top and the edges, with a little fibre in it"""
    key = ('paper', col, em, emc, deep, sheen)
    if key in kit._m:
        return kit._m[key]
    m = bpy.data.materials.new(str(key))
    m.use_nodes = True
    t = m.node_tree
    N, L = t.nodes, t.links
    b = next(n for n in N if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = sheen
    b.inputs['Sheen Weight'].default_value = .25
    co = N.new('ShaderNodeTexCoord')
    sep = N.new('ShaderNodeSeparateXYZ')
    L.new(co.outputs['Generated'], sep.inputs[0])
    noise = N.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 9
    noise.inputs['Detail'].default_value = 5
    st = N.new('ShaderNodeVectorMath')
    st.operation = 'MULTIPLY'
    st.inputs[1].default_value = (1, 1, .22)
    L.new(co.outputs['Object'], st.inputs[0])
    L.new(st.outputs[0], noise.inputs['Vector'])
    add = N.new('ShaderNodeMath')
    add.operation = 'MULTIPLY_ADD'
    add.inputs[1].default_value = .34
    L.new(noise.outputs[0], add.inputs[0])
    L.new(sep.outputs['Z'], add.inputs[2])
    ramp = N.new('ShaderNodeValToRGB')
    c = lin(col)
    d = lin(deep) if deep else tuple(x * y for x, y in zip(c[:3], (.62, .52, .74))) + (1,)
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = .2, c
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 1.2 if False else 1, d
    L.new(add.outputs[0], ramp.inputs[0])
    L.new(ramp.outputs[0], b.inputs['Base Color'])
    b.inputs['Emission Color'].default_value = lin(emc)
    face = N.new('ShaderNodeLayerWeight')
    face.inputs[0].default_value = .5
    mr = N.new('ShaderNodeMapRange')
    mr.inputs['From Max'].default_value = .85
    mr.inputs['To Min'].default_value = 1.35
    mr.inputs['To Max'].default_value = .3
    L.new(face.outputs['Facing'], mr.inputs[0])
    low = N.new('ShaderNodeMapRange')
    low.inputs['To Min'].default_value = 1.25
    low.inputs['To Max'].default_value = .5
    L.new(sep.outputs['Z'], low.inputs[0])
    k = N.new('ShaderNodeMath')
    k.operation = 'MULTIPLY'
    L.new(mr.outputs[0], k.inputs[0])
    L.new(low.outputs[0], k.inputs[1])
    k2 = N.new('ShaderNodeMath')
    k2.operation = 'MULTIPLY'
    k2.inputs[1].default_value = em
    L.new(k.outputs[0], k2.inputs[0])
    L.new(k2.outputs[0], b.inputs['Emission Strength'])
    b.inputs['Emission Strength'].default_value = em
    m['em'] = em
    m['paper'] = 1
    kit._m[key] = m
    return m
def pale(k=1.4): return paper(CREAM, k, WARM)


def tinted(em=.22):
    "roof paper the game colours: near white, told apart by a mark"
    m = paper(0xFBF7FC, em, 0xEFE8F6, deep=0xB9AECB)
    m['tint'] = 1
    return m


def dyed(col=0xCFC2D8, em=.1):
    "a darker shade of the game's colour, for thread and trim"
    m = M(col, .8, em, col)
    m['tint'] = 1
    return m


def rim(an, sq):
    "how far the edge is at angle an: 0 round, 4+ a soft square"
    if not sq:
        return 1
    return (abs(math.cos(an)) ** sq + abs(math.sin(an)) ** sq) ** (-1 / sq)


def shell(pts, mat, loc=(0, 0, 0), sq=0, rib=0, ribs=0, up=0, n=192, par=None, turn=0):
    """pts (radius, z) taken round; [rib] deep lobes between [ribs]; [up]
    lifts the corners where the radius is widest (turned-up eaves)"""
    v, fa, m = [], [], len(pts)
    top = max(p[0] for p in pts)
    for i in range(n):
        an = TAU * i / n
        lobe = 1 - rib * (1 - abs(math.sin(an * ribs / 2))) if rib else 1
        c = rim(an, sq)
        cor = (c - 1) / .42 if sq else (1 - abs(math.sin(an * ribs / 2))) if ribs else 0
        for r, z in pts:
            q = r * c * lobe
            v.append((q * math.cos(an), q * math.sin(an), z + up * max(0, cor) * (r / top) ** 4))
        for j in range(m - 1):
            fa.append((i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + j + 1, i * m + j + 1))
    me = bpy.data.meshes.new('s')
    me.from_pydata(v, [], fa)
    me.validate()
    return obj(me, mat, loc, rot=(0, 0, turn), par=par)


def edge(pts, an, sq=0, rib=0, up=0, out=.012, corner=True):
    "one rib of a shell at angle an"
    top = max(p[0] for p in pts)
    c = rim(an, sq)
    cor = (c - 1) / .42 if sq else 1
    return [((r * c * (1 - rib) + out) * math.cos(an), (r * c * (1 - rib) + out) * math.sin(an),
             z + up * max(0, cor) * (r / top) ** 4) for r, z in pts]


def ring(r, z, w, mat, sq=0, up=0, n=48, loc=(0, 0, 0), ribs=0):
    p = []
    for i in range(n):
        an = TAU * i / n
        c = rim(an, sq)
        cor = (c - 1) / .42 if sq else ((1 - abs(math.sin(an * ribs / 2))) if ribs else 0)
        p.append((r * c * math.cos(an), r * c * math.sin(an), z + up * max(0, cor)))
    return tube(p, w, mat, cyc=True, loc=loc)


def puff(r, h, pw=2.2, neck=.42, n=22):
    out = []
    for i in range(n + 1):
        t = i / n * 2 - 1
        q = max(0, 1 - abs(t) ** pw) ** (1 / pw)
        out.append((r * (neck + (1 - neck) * q), t * h / 2))
    return out


def lamp(r, h, mat, frame, loc=(0, 0, 0), ribs=8, par=None, pw=2.2, cap=True, sq=0, w=.022):
    pts = puff(r, h, pw)
    o = shell(pts, mat, loc, sq=sq, rib=.07, ribs=ribs, par=par, n=ribs * 16)
    for k in range(ribs):
        tube(edge(pts[::2], TAU * k / ribs, sq=sq, rib=.07), w, frame, par=o)
    if cap:
        for s in (-1, 1):
            tor(r * .42, max(.018, r * .06), frame, (0, 0, s * h / 2), par=o)
    return o


def small_lamp(x, y, z, s=.16, mat=None, glow=2, hang=.16):
    "a hanging lantern with its light"
    f = brass()
    lamp(s, s * 1.7, mat or pale(), f, (x, y, z), ribs=6, w=.014)
    tube([(x, y, z + s * .85), (x, y, z + s * .85 + hang)], .01, f)
    sph(s * .16, f, (x, y, z - s * .98))
    if glow:
        light('POINT', (x, y - s * 1.6, z), glow, WARM, .1)


def roof(r, h, mat, z, sq=0, ribs=12, up=.12, top=.3, frame=None, rib=.05, belly=1.0, loc=(0, 0), motif=None, fringe=None):
    "a puffed roof with turned-up eaves"
    n = 18
    pts = [(r * .8, -.05), (r * .93, -.07), (r, -.03)]
    for i in range(n + 1):
        t = i / n
        q = r * (top + (1 - top) * (1 - t) ** (1.25 / belly))
        pts.append((q, .02 + h * (t ** .82)))
    loc = (loc[0], loc[1], z)
    shell(pts, mat, loc, sq=sq, rib=rib, ribs=ribs, up=up)
    f = frame or brass()
    for k in range(ribs):
        an = TAU * k / ribs + (TAU / ribs / 2 if sq else 0)
        tube([(x + loc[0], y + loc[1], q + z) for x, y, q in edge(pts[2::2], an, sq=sq, rib=rib if not sq else .02, up=up)], .024, f)
    cyl(r * top, r * top * .98, .05, f, (loc[0], loc[1], z + h + .01), n=32, bevel=0)
    if motif:
        c = M(0xFFF3D8, .7, .5, 0xFFE0A0)
        i = 9
        (r0, z0), (r1, z1) = pts[i], pts[i + 1]
        slope = math.degrees(math.atan2(z0 - z1, r1 - r0))
        for k in range(ribs):
            an = TAU * (k + .5) / ribs + (TAU / ribs / 2 if sq else 0)
            q = r0 * rim(an, sq) + .012
            e = empty((loc[0] + q * math.cos(an), loc[1] + q * math.sin(an), z + z0), (0, 0, math.degrees(an) + 90))
            e2 = empty((0, 0, 0), (-(180 - slope) if False else -math.degrees(math.atan2(r0 - r1, z1 - z0)), 0, 0), e)
            pixels(motif, r * .17, (0, 0, -r * .08), c, par=e2, depth=.03, gap=.05)
    if fringe:  # small tassels under the eaves
        m2 = fringe
        nn = ribs * 4
        for k in range(nn):
            an = TAU * (k + .5) / nn
            c0 = rim(an, sq)
            cor = max(0, (c0 - 1) / .42) if sq else (1 - abs(math.sin(an * ribs / 2)))
            q = r * .955 * c0 * (1 if sq else 1 - rib * (1 - abs(math.sin(an * ribs / 2))))
            sph(r * .035, m2, (loc[0] + q * math.cos(an), loc[1] + q * math.sin(an), z - .1 + up * cor), sc=(1, 1, 1.7))
    ring(r * top * 1.02, z + h + .03, .04, f, sq=sq * .6 if sq else 0, loc=(loc[0], loc[1], 0))
    if not sq:
        for k in range(ribs):
            an = TAU * k / ribs
            sph(.05, f, (loc[0] + r * .97 * math.cos(an), loc[1] + r * .97 * math.sin(an), z - .03 + up))
    return pts


def wall(r, z0, z1, mat, sq=0, ribs=12, bulge=.04, frame=None, rib=.03, loc=(0, 0), w=.026):
    n = 10
    pts = [(r * (1 + bulge * math.sin(math.pi * i / n)), z0 + (z1 - z0) * i / n) for i in range(n + 1)]
    shell(pts, mat, (loc[0], loc[1], 0), sq=sq, rib=rib, ribs=ribs)
    f = frame or brass()
    for k in range(ribs):
        an = TAU * k / ribs + (TAU / ribs / 2 if sq else 0)
        tube([(x + loc[0], y + loc[1], z) for x, y, z in edge(pts[::2], an, sq=sq, rib=rib if not sq else .01)], w, f)
    ring(r * 1.01, z0 + .02, w * 1.7, f, sq=sq, loc=(loc[0], loc[1], 0))
    ring(r * 1.01, z1, w * 1.4, f, sq=sq, loc=(loc[0], loc[1], 0))


def on_wall(r, an, sq=0, out=.03):
    "a place on a wall at angle an (degrees, -90 = front), and its turn"
    a = R(an)
    q = r * rim(a, sq) + out
    return (q * math.cos(a), q * math.sin(a)), an + 90


def lattice(w, h, x, y, z, turn=0, nx=3, nz=3, arch=False, lit=1.8, who=None, frame=None, col=None):
    "a window of small lit squares; [who]: a pixel shadow behind the paper"
    p = empty((x, y, z), (0, 0, turn))
    f = frame or M(0xA8683C, .5, coat=.3)
    g = M(col or 0xFFDF9E, .8, lit * .62, 0xFFB648)
    if who:
        nx = nz = 1
    out = archpts(w, h, top=.9) if arch else [(-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)]
    k = 1.0
    plate([(a * 1.16, b * 1.08 - h * .04) for a, b in out], .05, f, (0, .02, 0), bevel=.02, par=p)
    plate(out, .03, g, (0, -.03, 0), bevel=.004, par=p)
    for i in range(1, nx):
        xx = -w / 2 + w * i / nx
        top = h if not arch else h - w / 2 * .9 + w / 2 * .9 * math.sqrt(max(0, 1 - (2 * xx / w) ** 2))
        box(.018, .02, top, f, (xx, -.062, top / 2), bevel=.003, par=p)
    for i in range(1, nz):
        zz = h * i / nz
        box(w * .98, .02, .018, f, (0, -.062, zz), bevel=.003, par=p)
    if who:
        pixels(who, w * .66, (0, -.052, h * .05), M(0x5A2F62, .9), par=p)
        box(w * 1.3, .1, .05, f, (0, -.05, -.03), bevel=.015, par=p)
    return p


PIX = {
    'cat': ['..1...1..', '..11.11..', '..11111..', '..11111..', '...111..1', '..11111.1', '.11111111', '.1111111.'],
    'sleeper': ['..........', '..111.....', '.11111....', '1111111111', '1111111111', '1111111111'],
    'moon': ['..111..', '.11....', '11.....', '11.....', '11...1.', '.11111.', '..111..'],
    'star': ['...1...', '...1...', '1111111', '.11111.', '..111..', '.11.11.', '.1...1.'],
    'plus': ['.1.', '111', '.1.'],
    'spool': ['1111111', '.11111.', '..111..', '..111..', '.11111.', '1111111'],
    'letter': ['1111111', '1.111.1', '11.1.11', '111.111', '1111111'],
    'moth': ['11...11', '111.111', '1111111', '.11111.', '.11.11.'],
    'heart': ['.11.11.', '1111111', '1111111', '.11111.', '..111..', '...1...'],
    'bun': ['..111..', '.11111.', '1111111', '1111111'],
    'note': ['..111', '..1.1', '..1..', '111..', '111..'],
}


def pixels(what, w, loc, mat, par=None, depth=.02, rot=(0, 0, 0), gap=.0):
    "a picture out of little squares: the pixel touch"
    rows = PIX[what]
    s = w / len(rows[0])
    p = empty(loc, rot, par)
    for j, row in enumerate(reversed(rows)):
        for i, c in enumerate(row):
            if c == '1':
                box(s * (1 - gap), depth, s * (1 - gap), mat, ((i - (len(row) - 1) / 2) * s, 0, (j + .5) * s),
                    bevel=s * .1 if gap else .001, par=p)
    return p


def pixel_star(x, y, z, w, em=2.4, col=0xFFE9A8, emc=0xFFC94D):
    "a chunky star of cubes, looking at us"
    return pixels('star', w, (x, y, z), M(col, .5, em, emc), depth=w / 5, rot=(0, 0, 20), gap=.02)


def moon(x, y, z, r, turn=20, tilt=28, em=.8, col=0xFFEBB8, emc=0xFFD27A, frame=True):
    m = empty((x, y, z), (0, tilt, turn))
    plate(moonpts(r, .8, .38), r * .34, M(col, .7, em, emc), (0, 0, 0), bevel=r * .13, par=m)
    if frame:
        tube([(a * 1.01, -r * .32, b * 1.01) for a, b in moonpts(r, .8, .38)[4:38:3]], r * .025, brass(), par=m)
    return m


def door(x, y, z, turn, w=.42, h=.66, mat=None, noren=None):
    p = empty((x, y, z), (0, 0, turn))
    plate(archpts(w * 1.3, h * 1.13), .1, brass(), (0, 0, 0), bevel=.025, par=p)
    if noren:
        plate(archpts(w, h), .06, M(0xFFE2A8, .8, 1.5, 0xFFB75A), (0, -.05, 0), bevel=.004, par=p)
        for s in (-1, 1):
            plate([(-w * .24, 0), (w * .24, 0), (w * .22, h * .42), (-w * .22, h * .42)], .02, noren,
                  (s * w * .25, -.1, h * .5), bevel=.008, par=p, rot=(0, s * 3, 0))
        pixels('moon', w * .26, (0, -.125, h * .6), M(0xFFF3D2, .7, .6, 0xFFE2A8), par=p)
    else:
        plate(archpts(w, h), .06, mat or wood(), (0, -.05, 0), bevel=.012, par=p)
        sph(.035, brass(), (w * .28, -.11, h * .42), par=p)
        plate(starpts(.09, .04), .02, M(0xFFE9A8, .6, 1.5, WARM), (0, -.1, h * .68), bevel=.004, par=p)


def pot(x, y, s=.14, col=0xF4B6C8, z=0, seed=1):
    rnd = random.Random(seed)
    cyl(s * .75, s, s * 1.1, M(0xB56A5A, .8), (x, y, z + s * .55), n=20, bevel=.015)
    sph(s * .95, M(0x4E9A84, .85), (x, y, z + s * 1.35), sc=(1, 1, .75))
    for i in range(9):
        a, q = rnd.uniform(0, TAU), rnd.uniform(.2, .95)
        sph(s * .24, M(col, .6, .12, col), (x + s * q * math.cos(a), y + s * q * math.sin(a), z + s * (2.05 - q * .7)))


def plinth(r, h=.16, sq=0, mat=None, trim=None, steps=1):
    m = mat or M(0x5B4A86, .7, coat=.15)
    shell([(0, h), (r * .97, h), (r, h - .035), (r * 1.03, .02), (r * 1.03, 0)], m, sq=sq)
    ring(r * .985, h, .022, trim or brass(), sq=sq)


def step(x, y, w=.6, d=.26, h=.08, turn=0):
    m = M(0xC9A27A, .8)
    p = empty((x, y, 0), (0, 0, turn))
    box(w, d, h * 2, m, (0, 0, 0), bevel=.04, par=p)


def string(a, b, n=7, sag=.25, s=.055, cols=(0xFFE2A0, 0xF7A8C0, 0x9FD4FF, 0xBFF0D0)):
    "a string of small lights from a to b"
    a, b = Vector(a), Vector(b)
    pt = lambda t: a.lerp(b, t) - Vector((0, 0, sag * 4 * t * (1 - t)))
    tube([pt(i / 10) for i in range(11)], .009, ink())
    for i in range(n):
        p = pt((i + .5) / n)
        c = cols[i % len(cols)]
        sph(s, M(c, .6, 1.6, c), (p.x, p.y, p.z - s * .8), sc=(1, 1, 1.25))


def flag(x, y, z, h=.7, col=0xE77A6B, what='moon', turn=20):
    p = empty((x, y, z), (0, 0, turn))
    tube([(0, 0, 0), (0, 0, h)], .022, brass(), par=p)
    sph(.045, brass(), (0, 0, h + .03), par=p)
    grid(lambda u, v: (.05 + u * .42, -.05 * math.sin(u * 5), h - .04 - v * .34 * (1 - .25 * u)), 10, 3, M(col, .75, .1, col), thick=.015, par=p)
    pixels(what, .15, (.24, -.07, h - .29), M(0xFFF3D2, .7, .5, 0xFFE2A8), par=p)


def crown(z, r, x=0, y=0, mat=None, n=6):
    "the last look's crown"
    g = mat or M(0xF2C14E, .22, .12, 0xFFC94D, coat=.6, metal=.55)
    shell([(r, 0), (r * 1.04, .06), (r, .13), (r * 1.06, .2)], g, (x, y, z))
    for k in range(n):
        a = TAU * k / n - math.pi / 2
        px, py = r * 1.06 * math.cos(a), r * 1.06 * math.sin(a)
        cyl(r * .3, .01, r * .85, g, (x + px, y + py, z + .16 + r * .42), n=4, bevel=.006)
        sph(r * .15, M(0xFFF3CF, .4, 2, 0xFFE2A0), (x + px, y + py, z + .2 + r * .88))


def sky_lamp(x, y, z, s=.3, mat=None, bag=True):
    "a lantern that flies: open below, with a letter basket"
    f = brass()
    pts = [(s * .5, -s * .8), (s * .8, -s * .3), (s, s * .2), (s * .93, s * .6), (s * .6, s * .92), (.001, s * 1.03)]
    shell(pts, mat or pale(.9), (x, y, z), rib=.06, ribs=8)
    for k in range(8):
        tube([(px + x, py + y, pz + z) for px, py, pz in edge(pts, TAU * k / 8, rib=.06)], .012, f)
    tor(s * .5, .02, f, (x, y, z - s * .8))
    sph(s * .2, M(0xFFF0C0, .5, 4, 0xFFB347), (x, y, z - s * .72))
    if bag:
        for k in range(4):
            a = TAU * k / 4 + .4
            tube([(x + s * .5 * math.cos(a), y + s * .5 * math.sin(a), z - s * .8), (x + s * .3 * math.cos(a), y + s * .3 * math.sin(a), z - s * 1.5)], .008, f)
        cyl(s * .26, s * .34, s * .34, wood(0x9A6148), (x, y, z - s * 1.65), n=24, bevel=.02)
        envelope(x, y - .02, z - s * 1.55, s * .5, tilt=12)
    light('POINT', (x, y - s * 1.7, z - s * .4), 3, WARM, .1)


def envelope(x, y, z, w, tilt=0, turn=20, d=.05, em=.25, par=None):
    p = empty((x, y, z), (0, tilt, turn), par)
    h = w * .66
    plate([(-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)], d, M(0xFFF6E4, .7, em, 0xFFE2B0), (0, 0, 0), bevel=w * .03, par=p)
    s = M(0xE9BFA0, .7)
    tube([(-w * .48, -d * .5 - w * .035, h * .97), (0, -d * .5 - w * .04, h * .42), (w * .48, -d * .5 - w * .035, h * .97)], w * .02, s, par=p)
    c = M(0xD8506B, .45, .25, 0xD8506B, coat=.5)
    plate([(a * w * .17, b * w * .17) for a, b in [(0, -.6), (.75, .2), (.62, .72), (.3, .8), (0, .5), (-.3, .8), (-.62, .72), (-.75, .2)]], .03, c, (0, -d * .5 - w * .05, h * .45), bevel=w * .015, par=p)
    return p
