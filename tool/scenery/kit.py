"""Shared parts for the island sceneries (docs/DIRECTION.md), in Blender.

    python3 -m venv v && v/bin/pip install bpy pillow numpy
    v/bin/python tool/scenery/sleepsea.py [quality]     # 1 = draft, 4 = final

Every scenery is rendered in layers that Flutter shifts against each other.
Everything here is modelled in code; no outside assets.
"""
import json, math, os, random, sys
import bpy
import numpy as np
from mathutils import Vector, noise
from bpy_extras.object_utils import world_to_camera_view

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
OUT = os.path.join(ROOT, 'assets/scenery')
SPOTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'spots')
RAW = os.environ.get('SCENERY_RAW', '/tmp/scenery')
W, H = 1200, 2000
Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


_mats, _smooth_balls = {}, {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    _smooth_balls.clear()
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = int(16 * Q)
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.render.film_transparent = True
    s.render.image_settings.file_format = 'OPEN_EXR'
    s.render.image_settings.color_mode = 'RGBA'
    s.view_settings.view_transform = 'Standard'
    k = 0.5 if Q <= 1 else 1
    s.render.resolution_x, s.render.resolution_y = int(W * k), int(H * k)
    w = bpy.data.worlds.new('w')
    s.world = w
    w.use_nodes = True
    s.view_layers[0].use_pass_mist = True
    return s


def ambient(color, strength):
    b = bpy.context.scene.world.node_tree.nodes['Background']
    b.inputs[0].default_value = (*srgb(color), 1)
    b.inputs[1].default_value = strength


def camera(at, look, lens, mist=(5, 60)):
    s = bpy.context.scene
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    s.collection.objects.link(cam)
    cam.location = at
    cam.rotation_euler = (Vector(look) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = lens
    cam.data.sensor_fit = 'VERTICAL'
    cam.data.clip_end = 500
    s.camera = cam
    s.world.mist_settings.start = mist[0]
    s.world.mist_settings.depth = mist[1] - mist[0]
    s.world.mist_settings.falloff = 'LINEAR'
    bpy.context.view_layer.update()
    return cam


def sun(direction, color, strength, soft=0.05):
    d = bpy.data.lights.new('sun', 'SUN')
    d.color, d.energy, d.angle = srgb(color), strength, soft
    o = bpy.data.objects.new('sun', d)
    o.rotation_euler = Vector(direction).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def lamp(at, color, watts, radius=0.15, coll=None):
    d = bpy.data.lights.new('lamp', 'POINT')
    d.color, d.energy, d.shadow_soft_size = srgb(color), watts, radius
    o = bpy.data.objects.new('lamp', d)
    o.location = at
    (coll or bpy.context.scene.collection).objects.link(o)
    return o


def mat(color, rough=0.75, glow=0.0, vary=0.10, scale=2.0, light=None, bump=0.0, top=None, light_scale=1.1, side=None):
    """A matte material with a little life: colour varies over the surface,
    [top] tints what faces up, [light] is a moving-water light pattern."""
    key = (color, rough, glow, vary, scale, light, bump, top, light_scale, side)
    if key in _mats:
        try:
            _mats[key].name
            return _mats[key]
        except ReferenceError:
            pass
    m = bpy.data.materials.new(color)
    m.use_nodes = True
    t = m.node_tree
    n, l = t.nodes, t.links
    p = n['Principled BSDF']
    p.inputs['Roughness'].default_value = rough
    base = n.new('ShaderNodeRGB')
    base.outputs[0].default_value = (*srgb(color), 1)
    out = base.outputs[0]
    geo = n.new('ShaderNodeNewGeometry')
    if vary:
        no = n.new('ShaderNodeTexNoise')
        no.inputs['Scale'].default_value = scale
        no.inputs['Detail'].default_value = 3
        l.new(geo.outputs['Position'], no.inputs['Vector'])
        hsv = n.new('ShaderNodeHueSaturation')
        r = n.new('ShaderNodeMapRange')
        r.inputs['From Min'].default_value, r.inputs['From Max'].default_value = 0.3, 0.7
        r.inputs['To Min'].default_value, r.inputs['To Max'].default_value = 1 - vary * 2, 1 + vary * 2
        l.new(no.outputs[0], r.inputs['Value'])
        l.new(r.outputs[0], hsv.inputs['Value'])
        l.new(out, hsv.inputs['Color'])
        out = hsv.outputs[0]
    up = n.new('ShaderNodeSeparateXYZ')
    l.new(geo.outputs['Normal'], up.inputs[0])
    if top:
        f = n.new('ShaderNodeMapRange')
        f.interpolation_type = 'SMOOTHSTEP'
        f.inputs['From Min'].default_value, f.inputs['From Max'].default_value = 0.45, 0.8
        l.new(up.outputs[2], f.inputs['Value'])
        mix = n.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        l.new(f.outputs[0], mix.inputs['Factor'])
        l.new(out, mix.inputs['A'])
        mix.inputs['B'].default_value = (*srgb(top), 1)
        out = mix.outputs['Result']
    l.new(out, p.inputs['Base Color'])
    if glow:
        l.new(out, p.inputs['Emission Color'])
        p.inputs['Emission Strength'].default_value = glow
    if light:
        # Ridges of a warped cell pattern, like light through waves.
        warp = n.new('ShaderNodeTexNoise')
        warp.inputs['Scale'].default_value = 0.6 * light_scale
        l.new(geo.outputs['Position'], warp.inputs['Vector'])
        add = n.new('ShaderNodeMix')
        add.data_type = 'RGBA'
        add.blend_type = 'ADD'
        add.inputs['Factor'].default_value = 0.8
        l.new(geo.outputs['Position'], add.inputs['A'])
        l.new(warp.outputs[1], add.inputs['B'])
        vor = n.new('ShaderNodeTexVoronoi')
        vor.feature = 'DISTANCE_TO_EDGE'
        vor.inputs['Scale'].default_value = light_scale
        l.new(add.outputs['Result'], vor.inputs['Vector'])
        r2 = n.new('ShaderNodeMapRange')
        r2.interpolation_type = 'SMOOTHERSTEP'
        r2.inputs['From Min'].default_value, r2.inputs['From Max'].default_value = 0.0, 0.2
        r2.inputs['To Min'].default_value, r2.inputs['To Max'].default_value = 1.0, 0.0
        l.new(vor.outputs['Distance'], r2.inputs['Value'])
        mul = n.new('ShaderNodeMath')
        mul.operation = 'MULTIPLY'
        mul.use_clamp = True
        l.new(r2.outputs[0], mul.inputs[0])
        l.new(up.outputs[2], mul.inputs[1])
        m2 = n.new('ShaderNodeMath')
        m2.operation = 'MULTIPLY'
        # In patches, never a net over everything.
        pn = n.new('ShaderNodeTexNoise')
        pn.inputs['Scale'].default_value = 0.35
        l.new(geo.outputs['Position'], pn.inputs['Vector'])
        pr = n.new('ShaderNodeMapRange')
        pr.interpolation_type = 'SMOOTHSTEP'
        pr.inputs['From Min'].default_value, pr.inputs['From Max'].default_value = 0.42, 0.68
        l.new(pn.outputs[0], pr.inputs['Value'])
        pm = n.new('ShaderNodeMath')
        pm.operation = 'MULTIPLY'
        l.new(mul.outputs[0], pm.inputs[0])
        l.new(pr.outputs[0], pm.inputs[1])
        l.new(pm.outputs[0], m2.inputs[0])
        m2.inputs[1].default_value = light[1]
        p.inputs['Emission Color'].default_value = (*srgb(light[0]), 1)
        l.new(m2.outputs[0], p.inputs['Emission Strength'])
    if bump:
        b = n.new('ShaderNodeBump')
        b.inputs['Strength'].default_value = bump
        bn = n.new('ShaderNodeTexNoise')
        bn.inputs['Scale'].default_value = scale * 4
        l.new(geo.outputs['Position'], bn.inputs['Vector'])
        l.new(bn.outputs[0], b.inputs['Height'])
        l.new(b.outputs[0], p.inputs['Normal'])
    _mats[key] = m
    return m


def coll(name):
    c = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c


def mesh(name, verts, faces, material, c, smooth=True, bevel=0.0, at=None, rot=0.0, scale=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    if smooth:
        me.shade_smooth()
    o = bpy.data.objects.new(name, me)
    if material:
        me.materials.append(material)
    c.objects.link(o)
    if at is not None:
        o.location = at
    o.rotation_euler = (0, 0, rot) if not isinstance(rot, tuple) else rot
    if scale is not None:
        o.scale = scale if isinstance(scale, tuple) else (scale,) * 3
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width, b.segments, b.limit_method = bevel, 3, 'ANGLE'
        b.harden_normals = False
    return o


def box(c, material, at, size, rot=0.0, bevel=0.04):
    x, y, z = (s / 2 for s in size)
    v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return mesh('box', v, f, material, c, smooth=False, bevel=min(bevel, min(size) * 0.45), at=at, rot=rot)


def lathe(c, material, at, profile, sides=20, rot=0.0, scale=None, smooth=True, wobble=0.0, seed=0):
    """Spins (radius, height) pairs round the z axis."""
    r = random.Random(seed)
    wob = [1 + r.uniform(-wobble, wobble) for _ in range(sides)]
    v, f = [], []
    for rad, z in profile:
        for i in range(sides):
            a = 2 * math.pi * i / sides
            v.append((rad * wob[i] * math.cos(a), rad * wob[i] * math.sin(a), z))
    for j in range(len(profile) - 1):
        for i in range(sides):
            k = (i + 1) % sides
            f.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
    f.append(tuple(range(sides - 1, -1, -1)))
    f.append(tuple((len(profile) - 1) * sides + i for i in range(sides)))
    return mesh('lathe', v, f, material, c, smooth=smooth, at=at, rot=rot, scale=scale)


_icos = {}


def ball(c, material, at, radius=1.0, scale=None, rough=0.0, seed=0, detail=3, rot=0.0, freq=1.0):
    if detail not in _icos:
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        bm.verts.ensure_lookup_table()
        _icos[detail] = ([tuple(v.co) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces])
        bm.free()
    vs, fs = _icos[detail]
    me = _smooth_balls.get((detail, material.name)) if not rough else None
    try:
        me = me and (me.name and me)
    except ReferenceError:
        me = None
    fresh = me is None
    if fresh:
        me = bpy.data.meshes.new('ball')
        if rough:
            off = Vector((seed * 7.3, seed * 1.7, 0))
            vs = [tuple(x * (1 + rough * noise.fractal(Vector(v) * freq + off, 1.0, 2.0, 3)) for x in v) for v in vs]
        me.from_pydata(vs, [], fs)
        if not rough:
            _smooth_balls[(detail, material.name)] = me
    o = bpy.data.objects.new('ball', me)
    if fresh:
        me.shade_smooth()
        me.materials.append(material)
    c.objects.link(o)
    s = scale or (1, 1, 1)
    o.scale = tuple(radius * x for x in s)
    o.location = at
    o.rotation_euler = (0, 0, rot)
    return o


def tube(c, material, points, radius, taper=1.0, sides=8):
    """A smooth pipe through [points], thinner to its end by [taper]."""
    cu = bpy.data.curves.new('tube', 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = radius
    cu.bevel_resolution = 3
    cu.use_fill_caps = True
    s = cu.splines.new('BEZIER')
    s.bezier_points.add(len(points) - 1)
    for i, (b, p) in enumerate(zip(s.bezier_points, points)):
        b.co = p
        b.handle_left_type = b.handle_right_type = 'AUTO'
        b.radius = 1 + (taper - 1) * i / max(1, len(points) - 1)
    cu.materials.append(material)
    o = bpy.data.objects.new('tube', cu)
    c.objects.link(o)
    return o


def ground(c, material, height, x=(-20, 20), y=(-6, 40), step=0.25):
    """A height field."""
    nx, ny = int((x[1] - x[0]) / step) + 1, int((y[1] - y[0]) / step) + 1
    v = [(x[0] + i * step, y[0] + j * step, height(x[0] + i * step, y[0] + j * step)) for j in range(ny) for i in range(nx)]
    f = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]
    return mesh('ground', v, f, material, c)


def fbm(x, y, freq=0.2, seed=0.0, octaves=4):
    return noise.fractal(Vector((x * freq, y * freq, seed)), 1.0, 2.0, octaves)


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def house(c, at, size, rot, wall, roof, lit=None, seed=0, trim='E9D9B8', lamps=True):
    """A toy cottage: walls, a steep roof, a door, windows that may glow."""
    r = random.Random(seed)
    w, d, h = size
    root = bpy.data.objects.new('house', None)
    c.objects.link(root)
    root.location, root.rotation_euler = at, (0, 0, rot)

    def put(o):
        o.parent = root
        return o
    put(box(c, wall, (0, 0, h / 2), (w, d, h), bevel=0.05))
    e, rh = 0.16 * w, w * r.uniform(0.62, 0.8)
    v = [(-w / 2 - e, -d / 2 - e, h - 0.08), (w / 2 + e, -d / 2 - e, h - 0.08), (0, -d / 2 - e, h + rh),
         (-w / 2 - e, d / 2 + e, h - 0.08), (w / 2 + e, d / 2 + e, h - 0.08), (0, d / 2 + e, h + rh)]
    f = [(0, 1, 2), (4, 3, 5), (1, 4, 5, 2), (3, 0, 2, 5), (0, 3, 4, 1)]
    put(mesh('roof', v, f, roof, c, smooth=False, bevel=0.07))
    tr = mat(trim)
    put(box(c, tr, (w * 0.25, d * 0.2, h + rh * 0.8), (0.16 * w, 0.16 * w, rh * 0.8)))
    win = mat(lit or '22305E', glow=6 if lit else 0, vary=0)
    dark = mat('2A2450')
    put(box(c, dark, (-w * 0.2, -d / 2, h * 0.27), (w * 0.24, 0.08, h * 0.52), bevel=0.05))
    for x, z in ((w * 0.2, h * 0.5), (0, h + rh * 0.3)):
        put(box(c, tr, (x, -d / 2 - (0 if z < h else e), z), (w * 0.27, 0.09, w * 0.29)))
        put(box(c, win, (x, -d / 2 - (0 if z < h else e) - 0.03, z), (w * 0.19, 0.09, w * 0.21)))
    for s in (-1, 1):
        put(box(c, win, (s * w / 2, 0, h * 0.55), (0.09, d * 0.22, w * 0.21)))
    if lit and lamps:
        put(lamp((w * 0.2, -d / 2 - 0.5, h * 0.55), 'FFC46B', 12 * w * w, coll=c))
    return root


# ------------------------------------------------------------------ output

def render(name, show, all_colls):
    """Renders only the collections in [show]; returns linear RGBA + mist."""
    from bpy import context
    s = context.scene
    for c in all_colls:
        c.hide_render = c not in show
    os.makedirs(RAW, exist_ok=True)
    s.render.use_compositing = False
    path = f'{RAW}/{name}.exr'
    s.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'
    s.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return read(path)


def read(path):
    import OpenImageIO as oiio
    i = oiio.ImageInput.open(path)
    parts, k = {}, 0
    while i.seek_subimage(k, 0):
        sp = i.spec()
        names = [n.split('.', 1)[1] for n in sp.channelnames]
        a = i.read_image(k, 0, 0, sp.nchannels, 'float').reshape(sp.height, sp.width, sp.nchannels)
        parts.update({n: a[..., j] for j, n in enumerate(names)})
        k += 1
    i.close()
    return np.stack([parts[f'Combined.{c}'] for c in 'RGBA'], -1), parts['Mist.Z']


def grid(shape):
    h, w = shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    return (x + 0.5) / w, (y + 0.5) / h


def ramp(t, stops):
    """Linear-light colour along [(pos, 'RRGGBB'), ...]."""
    p = [s[0] for s in stops]
    c = np.array([srgb(s[1]) for s in stops])
    return np.stack([np.interp(t, p, c[:, k]) for k in range(3)], -1)


def fog(img, mist, color, strength=1.0):
    """Premultiplied colour [img] sinks into [color] with distance."""
    a = img[..., 3:4]
    k = np.clip(mist, 0, 1)[..., None] * strength
    return np.concatenate([img[..., :3] * (1 - k) + color * a * k, a], -1)


def over(top, back):
    a = top[..., 3:4]
    ba = back[..., 3:4]
    return np.concatenate([top[..., :3] + back[..., :3] * (1 - a), a + ba * (1 - a)], -1)


def blur(img, px):
    from PIL import Image, ImageFilter
    chans = []
    for k in range(img.shape[-1]):
        im = Image.fromarray(img[..., k].astype('float32'), 'F')
        g = np.array(im)
        # Separable gaussian on floats.
        r = int(px * 3)
        x = np.arange(-r, r + 1)
        ker = np.exp(-x * x / (2 * px * px))
        ker /= ker.sum()
        g = np.pad(g, ((r, r), (0, 0)), 'edge')
        g = np.apply_along_axis(lambda v: np.convolve(v, ker, 'valid'), 0, g)
        g = np.pad(g, ((0, 0), (r, r)), 'edge')
        g = np.apply_along_axis(lambda v: np.convolve(v, ker, 'valid'), 1, g)
        chans.append(g)
    return np.stack(chans, -1)


def bloom(img, threshold=0.9, px=14, amount=0.5):
    lum = img[..., :3].max(-1, keepdims=True)
    hot = np.where(lum > threshold, img[..., :3], 0)
    g = blur(np.minimum(hot, 4), px * img.shape[1] / W)
    out = img.copy()
    out[..., :3] += g * amount
    out[..., 3] = np.clip(out[..., 3] + g.max(-1) * amount * 0.6, 0, 1)
    return out


def save(name, img, quality=86, alpha=True, width=None):
    from PIL import Image
    a = np.clip(img[..., 3:4], 0, 1) if img.shape[-1] == 4 else np.ones_like(img[..., :1])
    rgb = np.where(a > 1e-4, img[..., :3] / np.maximum(a, 1e-4), 0) if alpha else img[..., :3]
    rgb = np.clip(rgb, 0, None)
    # A soft shoulder keeps lamps from clipping to flat white.
    rgb = np.where(rgb > 0.8, 0.8 + 0.2 * (1 - np.exp(-(rgb - 0.8) / 0.2)), rgb)
    s = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(np.maximum(rgb, 1e-9), 1 / 2.4) - 0.055)
    # A little noise so that night gradients don't band.
    s = s + np.random.default_rng(1).uniform(-0.5, 0.5, s.shape[:2] + (1,)) / 255
    arr = (np.clip(np.concatenate([s, a], -1) if alpha else s, 0, 1) * 255 + 0.5).astype('uint8')
    im = Image.fromarray(arr)
    if width:
        im = im.resize((width, int(im.height * width / im.width)), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    im.save(f'{OUT}/{name}.webp', quality=quality, method=6)
    im.save(f'{RAW}/{name}.png')
    print('saved', name, im.size, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB')
    return im


def spots(name, points):
    """Where world points land in the picture: x, y (0..1) and how big one
    unit is there (as a part of the width)."""
    s, cam = bpy.context.scene, bpy.context.scene.camera
    right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
    out = {}
    for key, ps in points.items():
        out[key] = []
        for p in ps:
            a = world_to_camera_view(s, cam, Vector(p))
            b = world_to_camera_view(s, cam, Vector(p) + right)
            out[key].append([round(a.x, 4), round(1 - a.y, 4), round(b.x - a.x, 4)])
    os.makedirs(OUT, exist_ok=True)
    json.dump(out, open(f'{SPOTS}/{name}.json', 'w'), separators=(',', ':'))
    return out


def on_ground(x, y, height, far=60):
    """The point of the ground seen at (x, y) of the picture (0..1, from
    the top left)."""
    s, cam = bpy.context.scene, bpy.context.scene.camera
    fr = [cam.matrix_world @ v for v in cam.data.view_frame(scene=s)]  # tr, br, bl, tl
    tr, br, bl, tl = fr
    p = tl + (tr - tl) * x + (bl - tl) * y
    o = cam.matrix_world.translation
    d = (p - o).normalized()
    t = 2.0
    while t < far:
        q = o + d * t
        if q.z <= height(q.x, q.y):
            return (q.x, q.y, height(q.x, q.y))
        t += 0.02
    raise ValueError(f'no ground at {x}, {y}')
