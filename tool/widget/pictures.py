"""The home-screen widget's pictures, from the game's own art.

  node tool/widget/render.js /tmp/jar && python3 tool/widget/pictures.py /tmp/jar

Run again when map_town changes. Needs Pillow.
"""
import sys

from PIL import Image, ImageDraw

RES = 'android/app/src/main/res/drawable-nodpi/'
jar = Image.open(f'{sys.argv[1]}/widget_jar.png').convert('RGBA')
light = Image.open(f'{sys.argv[1]}/widget_jar_light.png').convert('RGBA')
jar.save(RES + 'widget_jar.webp', quality=90, method=6)
light.save(RES + 'widget_jar_light.webp', quality=90, method=6)

town = Image.open('assets/3d/webp/islands/map_town.webp').convert('RGBA')
town = town.crop(town.getbbox())
small = town.copy()
small.thumbnail((440, 440), Image.LANCZOS)
small.save(RES + 'widget_town.webp', quality=86, method=6)

# What the phone's list of widgets shows: the jar a little over half full.
size = 400
sky = [(0x2F, 0x24, 0x68), (0x5A, 0x3F, 0x9E), (0xB0, 0x70, 0x9F)]
card = Image.new('RGBA', (size, size))
draw = ImageDraw.Draw(card)
for y in range(size):
    f = 2 * y / (size - 1)
    a, b = (sky[0], sky[1]) if f < 1 else (sky[1], sky[2])
    f = f if f < 1 else f - 1
    draw.line((0, y, size, y), fill=tuple(round(p + (q - p) * f) for p, q in zip(a, b)) + (255,))
wide = town.resize((300, round(300 * town.height / town.width)), Image.LANCZOS)
card.alpha_composite(wide, (25, 45))
light.paste((0, 0, 0, 0), (0, 0, light.width, round(light.height * 0.45)))
jar.alpha_composite(light)
card.alpha_composite(jar.resize((150, 150), Image.LANCZOS), (225, 215))
mask = Image.new('L', card.size)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), 50, fill=255)
card.putalpha(mask)
card.save(RES + 'widget_preview.webp', quality=86, method=6)
