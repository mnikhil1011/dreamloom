import sys
v=sys.argv[1]
def e(p,a,b):
    s=open(p).read(); assert a in s,(p,a); open(p,'w').write(s.replace(a,b,1))
R='lib/ui/home/resources.dart'; W='lib/ui/home/world_home.dart'; C='lib/ui/widgets/common.dart'
def icon(): e(R,'r.iconWidget(size: 17)','Icon(r.iconData, size: 17, color: r.color)')
def merge(): e(W,'Listenable.merge([home, home.camera])','home.camera')
def seen(): e(W,'box.contains(p) || seen.contains(p)','box.contains(p)')
def raster():
  e(C,"import 'package:flutter_svg/flutter_svg.dart';\n","import 'package:flutter_svg/flutter_svg.dart';\nimport 'package:vector_graphics/vector_graphics_compat.dart' show RenderingStrategy;\n")
  e(C,"            width: size,\n            height: size,\n            semanticsLabel","            width: size,\n            height: size,\n            renderingStrategy: RenderingStrategy.raster,\n            semanticsLabel")
{'icon':[icon],'arrows':[merge,seen],'merge':[merge],'seen':[seen],'raster':[raster],'all':[icon,merge,seen]}[v]
for f in {'icon':[icon],'arrows':[merge,seen],'merge':[merge],'seen':[seen],'raster':[raster],'all':[icon,merge,seen]}[v]: f()
