"""QA only: takes one piece of drawing out of the app, to find what crashes the emulator."""
import sys
v=sys.argv[1].rstrip('0123456789')
def sub(p,a,b):
    s=open(p).read(); assert a in s,(p,a); open(p,'w').write(s.replace(a,b))
M='lib/ui/islands/world_map.dart'; SC='lib/ui/islands/sea/sea_scene.dart'
def cut(a,b):
    s=open(SC).read(); i=s.index(a); j=s.index(b,i); open(SC,'w').write(s[:i]+s[j:])
if v=='norays': cut('    // Rays that lean and breathe.','    // The sand, in two soft hills.')
elif v=='nowater': sub(SC,"""        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _top,
            Color.lerp(_top, deep, 0.75)!,
            Color.lerp(deep, Palette.skyTop, 0.35)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromLTRB(0, surface, w, h)),""","        ..color = _top,")
elif v=='noclip': sub(SC,'..clipPath(water)','..clipRect(Rect.fromLTRB(0, surface, w, h))')
elif v=='nosand': cut('    // The sand, in two soft hills.','    // Bubbles.')
elif v=='nostars': cut('    // Night above the waves.','    final water = Path()'); sub(SC,'    final water = Path()','    final p = Paint();\n    final water = Path()')
elif v=='nobubbles': cut('    // Bubbles.','    canvas.restore();')
elif v not in ('asis','stargarden','dunes'): raise SystemExit(v)
