"""What one phone downloads of an app bundle, and whether that stays small.

The bundle holds the code for every kind of phone and debug symbols for the
Play Console; a phone gets the shared part and its own code.

    python3 tool/bundle_size.py app-release.aab 70
"""
import sys
import zipfile

path, limit = sys.argv[1], float(sys.argv[2])
shared, code = 0, {}
for e in zipfile.ZipFile(path).infolist():
    parts = e.filename.split('/')
    if parts[0] in ('BUNDLE-METADATA', 'META-INF'):
        continue
    if len(parts) > 2 and parts[1] == 'lib':
        code[parts[2]] = code.get(parts[2], 0) + e.compress_size
    else:
        shared += e.compress_size
if not code:
    sys.exit('No code found: is this an app bundle?')
worst = 0
for abi, size in sorted(code.items()):
    mb = (shared + size) / 1e6
    worst = max(worst, mb)
    print(f'{abi}: {mb:.1f} MB ({shared / 1e6:.1f} shared)')
if worst >= limit:
    sys.exit(f'Too big: {worst:.1f} MB, at most {limit:.0f} MB')
