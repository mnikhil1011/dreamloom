"""Whether anything shrank or vanished between save files, oldest first."""
import json, sys

FEWER_IS_FINE = ('dreamlight',)

def walk(o, p=''):
    if isinstance(o, dict):
        for k, v in o.items(): yield from walk(v, f'{p}.{k}')
    elif isinstance(o, list):
        yield p + '#', len(o)
        for i, v in enumerate(o): yield from walk(v, f'{p}[{i}]')
    else: yield p, o

saves = [json.load(open(f)) for f in sys.argv[1:]]
bad = 0
for a, b in zip(saves, saves[1:]):
    x, y = dict(walk(a)), dict(walk(b))
    print('schema', a.get('schemaVersion'), '->', b.get('schemaVersion'))
    for k, v in x.items():
        w = y.get(k)
        if k not in y: print('  gone   ', k, v)
        elif isinstance(v, (int, float)) and isinstance(w, (int, float)) and w < v: print('  smaller', k, v, '->', w)
        elif isinstance(v, (str, bool)) and w != v: print('  changed', k, v, '->', w)
    print('  new    ', sorted({k.split('.')[1].split('[')[0].rstrip('#') for k in y if k not in x}))
    print('  looms', [(l['level'], m['level']) for l, m in zip(a['looms'], b['looms'])], 'gems', a.get('stars'), b.get('stars'))
    for l, m in zip(a['looms'], b['looms']):
        if m['level'] < l['level']: bad = 1; print('FAIL: a loom lost levels')
    if b['stars'] < a['stars']: bad = 1; print('FAIL: gems lost')
    if float(b['totalEarned']) < float(a['totalEarned']): bad = 1; print('FAIL: earnings lost')
sys.exit(bad)
