"""QA only: takes one piece of drawing out of the app, to find what crashes the emulator."""
import sys
v=sys.argv[1]
def sub(p,a,b):
    s=open(p).read(); assert a in s,(p,a); open(p,'w').write(s.replace(a,b))
M='lib/ui/islands/world_map.dart'; SC='lib/ui/islands/sea/sea_scene.dart'
if v=='notrans': sub(M,".push(MaterialPageRoute<void>(builder: (_) => const WorldMapPage()))",".push(PageRouteBuilder<void>(transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero, pageBuilder: (_, _, _) => const WorldMapPage()))")
elif v=='nopainter': sub(SC,"    final t = time.value;\n    final w = size.width;","    if (size.width > 0) return;\n    final t = time.value;\n    final w = size.width;")
elif v=='nosil': sub('lib/ui/islands/island_art.dart',"color: silhouette ? const Color(0xFF3A3570) : null,","color: null,"); sub('lib/ui/islands/island_art.dart',"colorBlendMode: silhouette ? BlendMode.srcIn : null,","")
elif v=='nosway': sub(SC,"        math.sin(t * 0.8 + phase) * 4,\n        math.sin(t * 1.2 + phase * 2) * 5,","        0,\n        0,")
elif v=='nomappics': sub('lib/ui/islands/island_art.dart',"    return Image.asset(","    if (name.startsWith('map_')) return SizedBox(height: height);\n    return Image.asset(")
elif v=='lowfilter': sub('lib/ui/islands/island_art.dart',"FilterQuality.medium","FilterQuality.low"); sub('lib/ui/islands/sea/sea_parts.dart',"FilterQuality.medium","FilterQuality.low")
elif v!='asis': raise SystemExit(v)
