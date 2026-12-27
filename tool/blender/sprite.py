"""One building -> the sprites the game draws: colour, glow, roof mask.

Same camera as tool/render3d (orthographic, 30 degrees down); the building
faces a little left of the viewer. One light for the whole town: warm key
from the top left, lilac rim from behind, a soft contact shadow.
"""
import fcntl, json, math, os
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter
from kit import R, lin, light, obj, bmm
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
PNG = os.path.join(ROOT, 'assets/3d/sprites')
WEBP = os.path.join(ROOT, 'assets/3d/webp')
AZ, EL = R(-90 + 20), R(30)
D = Vector((math.cos(AZ) * math.cos(EL), math.sin(AZ) * math.cos(EL), math.sin(EL)))
Q = (-D).to_track_quat('-Z', 'Y')
RIGHT, UP = Q @ Vector((1, 0, 0)), Q @ Vector((0, 1, 0))
# The turn that makes a flat thing in x,z (facing -y) look straight at us.
FACE = (-30, 0, 20)


def aim(az):
    "grounds are seen square on (-90); buildings a little from the side"
    global D, Q, RIGHT, UP
    a = R(az)
    D = Vector((math.cos(a) * math.cos(EL), math.sin(a) * math.cos(EL), math.sin(EL)))
    Q = (-D).to_track_quat('-Z', 'Y')
    RIGHT, UP = Q @ Vector((1, 0, 0)), Q @ Vector((0, 1, 0))


def project(p, ppu):
    "a world point to pixels right of and below the ground origin"
    p = Vector(p)
    return p.dot(RIGHT) * ppu, -p.dot(UP) * ppu


def _setup(samples):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    cy = sc.cycles
    cy.device = 'CPU'
    cy.samples = samples
    cy.use_denoising = True
    cy.max_bounces = 4
    cy.use_adaptive_sampling = True
    sc.render.use_persistent_data = True
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER' if False else 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = 'Khronos PBR Neutral'
    sc.view_settings.exposure = 0
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value = lin(0x8E84D8)
    bg.inputs[1].default_value = .75
    light('SUN', (-5, -5, 9), 3.0, 0xFFD9A8, 8, target=(0, 0, 0))
    light('AREA', (6, 7, 6), 520, 0xB79CFF, 5, target=(0, 0, 1.4))
    light('AREA', (6, -8, 3), 130, 0xE58FA8, 6, target=(0, 0, 1))
    return sc


def _shoot(sc, path):
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return Image.open(path).convert('RGBA')


def _flat(name, col):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    e = t.nodes.new('ShaderNodeEmission')
    e.inputs[0].default_value = col
    o = t.nodes.new('ShaderNodeOutputMaterial')
    t.links.new(e.outputs[0], o.inputs[0])
    return m


def _swap(pick):
    "every material becomes pick(material) for one pass; returns the undo"
    old = []
    for o in bpy.data.objects:
        if o.type not in ('MESH', 'CURVE'):
            continue
        for i, s in enumerate(o.data.materials):
            old.append((o.data, i, s))
            o.data.materials[i] = pick(s)

    def undo():
        for d, i, s in old:
            d.materials[i] = s
    return undo


def _emits(m):
    b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if m.get('em'):
        return b.inputs['Emission Color'].default_value[:], m['em']
    if b is None:
        return None
    s = b.inputs['Emission Strength'].default_value
    return (b.inputs['Emission Color'].default_value[:], s) if s > 0 else None


def render(name, folder, group, ppu=200, size=(5, 6.4), mid=2.0, samples=24,
           glow=.36, pool=1.0, pool_at=None, pool_col=(255, 176, 92), shadow=.5,
           roof=False, pivot=None, out=None, width=None, scale=None, extra=None, mppu=240, az=-70):
    """[ppu] pixels per model unit; [size] the view in model units, centred
    [mid] above the ground. [pool]: warm light on the grass round the foot,
    [pool_at] = its (x, y, radius) spots. [width]: the final sprite width
    (the game draws a tier at this many pixels). [mppu]: what the manifest
    says a world unit is."""
    aim(az)
    sc = _setup(samples)
    W, H = int(size[0] * ppu), int(size[1] * ppu)
    sc.render.resolution_x, sc.render.resolution_y = W, H
    cam = bpy.data.cameras.new('c')
    cam.type = 'ORTHO'
    cam.ortho_scale = max(size)
    co = bpy.data.objects.new('c', cam)
    sc.collection.objects.link(co)
    t = UP * mid * math.cos(EL)
    co.location = t + D * 30
    co.rotation_euler = Q.to_euler()
    sc.camera = co
    if os.environ.get('THREADS'):
        sc.render.threads_mode = 'FIXED'
        sc.render.threads = int(os.environ['THREADS'])
    ax, ay = W / 2, H / 2 + mid * math.cos(EL) * ppu
    tmp = out or os.path.join(PNG, folder)
    os.makedirs(tmp, exist_ok=True)
    raw = os.path.join(tmp, f'.{name}.png')
    col = _shoot(sc, raw)

    # What shines, flat: the game adds it on top, flickering.
    sc.cycles.samples = 12
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = 'Standard'
    black = _flat('k', (0, 0, 0, 1))
    seen = {}

    def lit(m):
        e = _emits(m)
        if e is None:
            return black
        if m.name not in seen:
            c, s = e
            k = min(.8, .1 + s * .3)
            if m.get('paper'):  # pale paper is near white already
                k *= 1.1 - .85 * min(1, .3 * c[0] + .6 * c[1] + .1 * c[2])
            f = _flat('e' + m.name, (c[0] * k, c[1] * k, c[2] * k, 1))
            if m.get('paper'):  # bright in the middle, as the paper is
                t = f.node_tree
                w = t.nodes.new('ShaderNodeLayerWeight')
                w.inputs[0].default_value = .5
                r = t.nodes.new('ShaderNodeMapRange')
                r.inputs['To Min'].default_value = 1.2
                r.inputs['To Max'].default_value = .1
                t.links.new(w.outputs['Facing'], r.inputs[0])
                t.links.new(r.outputs[0], next(n for n in t.nodes if n.type == 'EMISSION').inputs[1])
            seen[m.name] = f
        return seen[m.name]
    undo = _swap(lit)
    gl = _shoot(sc, raw)
    undo()
    mask = None
    if roof:
        white = _flat('w', (1, 1, 1, 1))
        undo = _swap(lambda m: white if m.get('tint') else black)
        mask = _shoot(sc, raw).split()[0]
        undo()

    # The soft shadow on the grass, on its own so it can be indigo.
    sh = None
    if shadow:
        sc.render.resolution_percentage = 50
        sc.cycles.samples = min(24, samples)
        sc.cycles.use_denoising = True
        for o in bpy.data.objects:
            if o.type == 'LIGHT' and o.data.type != 'SUN':
                o.hide_render = True
            elif o.type == 'LIGHT':  # higher up: short shadows
                o.rotation_euler = Vector((3, 2.4, -9)).to_track_quat('-Z', 'Y').to_euler()
        p = obj(bmm(lambda bm: bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=12)),
                _flat('g', (1, 1, 1, 1)))
        p.data.materials.clear()
        p.is_shadow_catcher = True
        sh = _shoot(sc, raw).split()[3].resize((W, H), Image.BICUBIC)
        sc.render.resolution_percentage = 100
    os.remove(raw)

    A = np.asarray(col).astype(np.float32) / 255
    a = A[..., 3:4]
    if sh is not None:
        s = np.asarray(sh.filter(ImageFilter.GaussianBlur(ppu * .02))).astype(np.float32)[..., None] / 255
        s = np.clip((s - .1) / .9, 0, 1) * shadow
        # Never cut off square where the picture ends.
        ex = np.minimum(np.arange(W), np.arange(W)[::-1]) / (ppu * .5)
        ey = np.minimum(np.arange(H), np.arange(H)[::-1]) / (ppu * .5)
        s = s * np.clip(ex, 0, 1)[None, :, None] * np.clip(ey, 0, 1)[:, None, None]
        s = s.astype(np.float32)
        ink = np.array([.075, .07, .2], np.float32)
        oa = a + s * (1 - a)
        rgb = np.where(oa > 0, (A[..., :3] * a + ink * s * (1 - a)) / np.maximum(oa, 1e-4), 0)
        A = np.concatenate([rgb, oa], -1)

    # Glow: the lit paper, a soft halo, and a pool of light on the grass.
    G = np.asarray(gl).astype(np.float32)[..., :3] * np.asarray(gl).astype(np.float32)[..., 3:4] / 255
    if mask is not None:  # the game's colour lies under this: keep it clean
        G = G * (1 - .8 * np.asarray(mask).astype(np.float32)[..., None] / 255)
    gi = Image.fromarray(G.clip(0, 255).astype(np.uint8))
    halo = np.asarray(gi.filter(ImageFilter.GaussianBlur(ppu * .1))).astype(np.float32)
    # What is nearly white already gets less, or it burns out.
    hot = (A[..., :3] * np.array([.3, .6, .1], np.float32)).sum(-1, keepdims=True)
    F = G * glow * (1 - .55 * np.clip((hot - .55) / .3, 0, 1)) + halo * .3
    if pool:
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        for (px, py, r) in (pool_at or [(0, -.2, 1.9)]):
            qx, qy = project((px, py, 0), ppu)
            d = np.hypot((xx - ax - qx) / (r * ppu), (yy - ay - qy) / (r * ppu * .5))
            k = np.clip(1 - d, 0, 1) ** 1.7 * .5 * pool
            F += k[..., None] * np.array(pool_col, np.float32) * (1 - a * .9)
    F = F.clip(0, 255)
    ga = F.max(-1, keepdims=True) / 255
    ga = np.where(ga < .02, 0, ga)
    Gs = np.concatenate([np.where(ga > 0, F / np.maximum(ga, 1e-3), 0) / 255, ga], -1)

    keep = np.maximum(A[..., 3], ga[..., 0]) > .025
    ys, xs = np.where(keep.any(1))[0], np.where(keep.any(0))[0]
    x0, x1, y0, y1 = xs[0], xs[-1] + 1, ys[0], ys[-1] + 1
    k = scale or (width / (x1 - x0) if width else 1)

    def save(arr, suffix, q):
        im = Image.fromarray((arr * 255).clip(0, 255).astype(np.uint8))
        im = im.crop((x0, y0, x1, y1))
        if k != 1:
            # Premultiplied, so soft edges stay clean.
            im = im.convert('RGBa').resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).convert('RGBA')
        im.save(os.path.join(tmp, name + suffix + '.png'))
        if out is None:
            os.makedirs(os.path.join(WEBP, folder), exist_ok=True)
            im.save(os.path.join(WEBP, folder, name + suffix + '.webp'), quality=q, method=6, alpha_quality=q)
        return im.size
    w, h = save(A, '', 90)
    save(Gs, '_glow', 78)
    if mask is not None:
        m = np.asarray(mask).astype(np.float32)[..., None] / 255
        save(np.concatenate([np.ones_like(A[..., :3]), m], -1), '_roof', 80)
    e = dict(file=f'{folder}/{name}.png', w=w, h=h, anchor=[round((ax - x0) * k), round((ay - y0) * k)],
             ppu=mppu, glow=True, roof=roof, group=group)
    if pivot:
        qx, qy = project(pivot, ppu)
        e['pivot'] = [round((ax + qx - x0) * k), round((ay + qy - y0) * k)]
    if extra:
        e.update(extra)
    e['_k'] = k
    if out is None:
        put(name, e)
    return e


def put(name, e):
    f = os.path.join(PNG, 'manifest.json')
    with open(f, 'r+') as h:  # several renders may finish together
        fcntl.flock(h, fcntl.LOCK_EX)
        m = json.load(h)
        m[name] = {k: v for k, v in e.items() if not k.startswith('_')}
        h.seek(0)
        h.truncate()
        json.dump(m, h, indent=1)
