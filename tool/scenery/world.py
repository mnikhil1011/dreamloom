"""The world map: one sea at dusk with every place in it. The town lies in
the middle, the Sleepsea under bright water in front, the Dunes on a warm
coast at the side and the Stargarden on a cloud in the sky."""
from kit import *

s = reset()
back, water, land, cloud, near = (coll(n) for n in ('back', 'water', 'land', 'cloud', 'near'))
ALL = [back, water, land, cloud, near]
cam = camera((0, -17, 10), (0, 7.5, 4.9), 40, mist=(30, 170))
R = random.Random(12)
sun((.75, .5, -.55), 'FFC9A8', 1.9, soft=.06)
sun((-.4, .7, -.8), '9FB4FF', .9, soft=.4)
ambient('5A62C8', .55)


def wave(x, y):
    k = max(.15, 1 - max(0, y) / 60)
    return k * (.16 * math.sin(x * .55 + .5 * math.sin(y * .33)) * math.sin(y * .62 + .3 * x) + .16 * fbm(x, y, .5, 4) + .07 * fbm(x, y, 1.7, 8))


sea_ = mat('1E5FA0', rough=.32, scale=.35, vary=.12, bump=.10, light=('6FE0F0', .05), light_scale=.8)
ground(water, sea_, wave, x=(-75, 75), y=(-4, 60), step=.3)
ground(water, sea_, lambda x, y: -.05, x=(-260, 260), y=(59, 420), step=8)

SEA = lambda x, y: on_ground(x, y, lambda a, b: 0, far=300)
P = {'town': SEA(.31, .53), 'station': SEA(.745, .585), 'sleepsea': SEA(.50, .765), 'dunes': SEA(.665, .425), 'boat': SEA(.52, .60)}

# The warm coast behind the Dunes.
sand = mat('E8AE6C', rough=.95, top='FFCF8E', scale=.5, bump=.15)
dx, dy, _ = P['dunes']
L = (dy + 17) * .54                                             # how wide the view is there


def coast(x, y):
    u, v = (x - dx) / L, (y - dy) / L
    d = math.hypot((u - .20) / .50, (v - .16) / .34) + .14 * fbm(x, y, 5 / L, 3)
    hills = .5 + .5 * math.sin(u * 17 + v * 6 + 1.2 * math.sin(v * 13))
    return L * (-.03 + .055 * smooth(1.02, .6, d) + .055 * smooth(.85, .2, d) * hills * smooth(-.02, .16, v))


ground(land, sand, coast, x=(dx - .5 * L, dx + .8 * L), y=(dy - .3 * L, dy + .55 * L), step=L / 260)
rock = mat('5A5AA0', rough=.9, top='A6A0DC', scale=1.2, vary=.16, bump=.5)
for i, (x, y, k) in enumerate(((.08, .40, .035), (.13, .405, .02), (.45, .345, .03), (.05, .66, .05), (.95, .72, .045), (.10, .86, .07), (.90, .90, .06), (.52, .50, .018), (.03, .335, .03), (.22, .325, .02))):
    x, y, _ = SEA(x, y)
    k *= (y + 17) * .54
    for j in range(5):
        ball(land, rock, (x + R.uniform(-1, 1) * k, y + R.uniform(-.6, .6) * k, .0), k * R.uniform(.35, .8), (1, .8, R.uniform(.7, 2.0)), rough=.5, seed=i * 5 + j, detail=4, freq=1.4 / max(k, .3))

# Clouds: banks on the horizon, one that carries the Stargarden, wisps.
puffs = [mat(c, rough=1, vary=.03, glow=.05) for c in ('D9C2FF', 'F2D6FF', 'FFD9E8')]


def bank(c, x, y, z, w, h, n, seed, k=1.0):
    r = random.Random(seed)
    for i in range(n):
        a = r.uniform(-1, 1)
        t = 1 - a * a
        ball(c, puffs[i % 3], (x + a * w, y + r.uniform(-1, 1) * w * .25, z + r.uniform(-.25, .75) * h * t), k * (.45 + .75 * t) * r.uniform(.75, 1.15), (1.15, 1, .78), rough=.35, seed=i + seed, detail=4, freq=1.5)


for i in range(17):
    bank(back, -110 + i * 14, 240 + 16 * math.sin(i * 2.2), 0, 15, 13 + 8 * math.sin(i * 1.7), 16, 100 + i, 8.0)
# The Stargarden's own cloud: its top is where it stands.
o = cam.matrix_world.translation
fr = [cam.matrix_world @ v for v in cam.data.view_frame(scene=bpy.context.scene)]
q = fr[3] + (fr[0] - fr[3]) * .30 + (fr[2] - fr[3]) * .235
G = o + (q - o).normalized() * 30
bank(cloud, G.x, G.y + .4, G.z - 1.05, 3.6, 1.0, 46, 7, 1.0)
bank(cloud, G.x + 6.6, G.y + 5, G.z - .6, 2.2, .7, 16, 9, .7)
bank(cloud, G.x - 4.0, G.y + 8, G.z + 2.2, 2.6, .8, 16, 11, .8)
for sx, z, k, sd in ((-6.0, 9.6, 1.0, 21), (6.4, 7.4, .9, 23)):
    bank(near, sx, -9, z - 4.0, 1.3, .35, 10, sd, .42)

out = {k: [v] for k, v in P.items()}
out['stargarden'] = [tuple(G)]
where = spots('world', out)


def sky(x, y):
    from PIL import Image
    h, w = x.shape

    def n_(nx, ny, seed):
        q_ = np.random.default_rng(seed).random((ny, nx))
        return np.array(Image.fromarray((q_ * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255.
    c = ramp(y, [(0, '1E1B5C'), (.06, '3C2F8C'), (.11, '7A4BAE'), (.155, 'D377B4'), (.185, 'FFB09A'), (.21, 'FFD9A8'), (1, 'FFD9A8')])
    st = np.clip((.6 * n_(5, 40, 1) + .4 * n_(12, 90, 2)) * 2.4 - 1.15, 0, 1) * np.exp(-((y - .17) / .08) ** 2)
    c = c * (1 - .5 * st[..., None]) + .5 * st[..., None] * np.array(srgb('FFC0C8'))
    r = np.random.default_rng(5)
    stars = np.zeros((h, w, 3))
    for _ in range(int(700 * w / W)):
        stars[int(r.random() ** 1.3 * .22 * h), int(r.random() * w)] += r.random() ** 5 * 1.6 + .12
    c = c + blur(stars, .7 * w / W) * 4.4 * np.clip(1 - y / .22, 0, 1)[..., None]
    X, Y = x * W, y * H
    mx, my, mr = 900, 215, 74
    d, d2 = np.hypot(X - mx, Y - my), np.hypot(X - mx + 42, Y - my + 20)
    disc = np.clip((mr - d) / 1.6, 0, 1) * np.clip((d2 - mr * .93) / 1.6, 0, 1)
    c = c + (np.exp(-(d / 210) ** 2) * .30)[..., None] * np.array(srgb('FFE3C0'))
    return c * (1 - disc[..., None]) + disc[..., None] * np.array(srgb('FFF3D2')) * 1.05


def compose():
    a, ma = render('world_far', [back], ALL)
    x, y = grid(a.shape)
    haze = ramp(y, [(0, '6A4AA8'), (.12, 'B26CC0'), (.18, 'FFA8A8'), (.215, 'FFC8A0'), (.30, 'D890B8'), (.42, 'A87CC8'), (1, 'FFC8A0')])
    f = fog(a, np.clip(.62 * np.clip(ma, 0, 1), 0, .7), haze)
    b = over(f, np.concatenate([sky(x, y), np.ones_like(y)[..., None]], -1))
    b[..., 3] = 1
    save('world_back', b, quality=86, alpha=False, width=1000)
    a, ma = render('world_sea', [water], ALL)
    x, y = grid(a.shape)
    # Bright shallows and rings of foam round every place in the water.
    rgb = a[..., :3]
    from PIL import Image
    h, w = x.shape
    q_ = np.random.default_rng(3).random((90, 54))
    no = np.array(Image.fromarray((q_ * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255.
    for k, u, flat in (('town', .155, .40), ('station', .115, .42), ('sleepsea', .215, .50)):
        px, py, _ = where[k][0]
        m = 1
        e = np.hypot((x - px) / u, (y - py) * (H / W) / u / flat) / m
        sh = np.exp(-(e / 1.0) ** 2.4)
        col = np.array(srgb('4FE0E0' if k == 'sleepsea' else '3FB4D8'))
        rgb = rgb * (1 - .62 * sh[..., None]) + .62 * sh[..., None] * col
        for at, wd, st in ((.98, .035, .85), (1.22, .022, .45), (1.46, .016, .25)):
            f = np.exp(-((e + (no - .5) * .22 - at) / wd) ** 2) * st * np.clip(no * 2.2 - .35, 0, 1)
            rgb = rgb * (1 - f[..., None]) + f[..., None] * np.array(srgb('F2FCFF'))
    # The low sun leaves a path of light under the coast.
    q_ = np.random.default_rng(6).random((int(300), 40))
    gl = np.array(Image.fromarray((q_ * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255.
    t = np.clip((y - .27) / .73, 0, 1)
    g = np.exp(-((x - .40) / (.05 + .22 * t)) ** 2) * np.exp(-t / .42) * np.clip(gl * 3.2 - 1.7, 0, 1) * (y > .2)
    rgb = rgb + g[..., None] * np.array(srgb('FFCFA0')) * .9
    g = np.exp(-t / .8) * np.clip(gl[:, ::-1] * 3.4 - 2.35, 0, 1) * (y > .2) * .35
    rgb = rgb + g[..., None] * np.array(srgb('BFD8FF'))
    a = np.concatenate([rgb, a[..., 3:4]], -1)
    a[..., :3] *= (a[..., 3:4] > .01)
    a = fog(a, np.clip(ma, 0, 1) ** 1.1 * .8, haze)
    # What lies under the water stays there.
    for o_ in water.objects:
        o_.is_holdout = True
    b, mb = render('world_isles', [land, water], ALL)
    for o_ in water.objects:
        o_.is_holdout = False
    a = over(fog(b, np.clip(mb, 0, 1) ** 1.1 * .5, haze), a)
    b, mb = render('world_cloud', [cloud], ALL)
    a = over(b, a)
    save('world_land', bloom(a, .95, 14, .4), quality=84)
    c, mc = render('world_near', [near], ALL)
    save('world_near', blur(c, 5 * c.shape[1] / W) * .8, quality=70, width=600)


compose()
