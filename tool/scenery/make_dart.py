"""Writes lib/ui/islands/scene/scene_data.g.dart: the spots each scenery was
modelled with, and the size and foot of every islands picture.
Run after rendering: python3 tool/scenery/make_dart.py"""
import glob, json, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
out = ['// Written by tool/scenery/make_dart.py. Do not edit by hand.', '',
       '/// x and y as parts of the scenery, and how wide one metre is there.',
       'typedef Spot = (double x, double y, double unit);', '',
       'const Map<String, Map<String, List<Spot>>> scenerySpots = {']
for f in sorted(glob.glob(R + '/tool/scenery/spots/*.json')):
    out.append(f"  '{os.path.basename(f)[:-5]}': {{")
    for k, ps in json.load(open(f)).items():
        out.append(f"    '{k}': [")
        out += [f'      ({x}, {y}, {u}),' for x, y, u in ps]
        out.append('    ],')
    out.append('  },')
out += ['};', '', '/// Width, height and foot (x, y) of a picture, in metres.',
        'typedef PicSize = (double w, double h, double x, double y);', '',
        'const Map<String, PicSize> islandPics = {']
m = json.load(open(R + '/assets/3d/sprites/manifest.json'))
for n in sorted(m):
    if m[n].get('group') == 'islands':
        p = m[n]['ppu']; s = m[n]
        out.append(f"  '{n}': ({s['w']/p:.3f}, {s['h']/p:.3f}, {s['anchor'][0]/p:.3f}, {s['anchor'][1]/p:.3f}),")
out.append('};')
open(R + '/lib/ui/islands/scene/scene_data.g.dart', 'w').write('\n'.join(out) + '\n')
