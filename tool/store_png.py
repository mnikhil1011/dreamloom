#!/usr/bin/env python3
"""Turns the raw store pictures into 24-bit PNG files (no see-through), the
only PNG that Google Play takes, and checks every size it asks for.

    CAPTURE_SCREENSHOTS=1 flutter test test/screenshots/store_screenshots_test.dart
    python3 tool/store_png.py
"""
import glob
import os
import sys

from PIL import Image

STORE = os.path.join(os.path.dirname(__file__), '..', 'store')
SIZES = {'feature_graphic.png': (1024, 500), 'icon_512.png': (512, 512)}

for raw in glob.glob(os.path.join(STORE, 'screenshots', '*.rgba')):
    with open(raw, 'rb') as f:
        img = Image.frombytes('RGBA', (1080, 1920), f.read())
    img.convert('RGB').save(raw[:-5] + '.png', optimize=True)
    os.remove(raw)

bad = []
shots = sorted(glob.glob(os.path.join(STORE, 'screenshots', '*.png')))
if not 2 <= len(shots) <= 8:
    bad.append(f'{len(shots)} screenshots, not 2 to 8')
for path in shots + [os.path.join(STORE, n) for n in SIZES]:
    img, name = Image.open(path), os.path.basename(path)
    if img.mode != 'RGB':
        bad.append(f'{name}: {img.mode}, not 24-bit')
    if img.size != SIZES.get(name, (1080, 1920)):
        bad.append(f'{name}: {img.size}')
    if os.path.getsize(path) > 8 * 1024 * 1024:
        bad.append(f'{name}: over 8 MB')
print('\n'.join(bad) or f'{len(shots)} screenshots, the icon and the feature graphic are fine')
sys.exit(1 if bad else 0)
