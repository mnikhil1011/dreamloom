from kit import *
import toybox as a
BRASS=0xD9A441
def paper(col,em,emc): return M(col,.75,em,emc)
def lamp(r,h,mat,frame,loc=(0,0,0),ribs=8,par=None,pw=2.2,cap=True):
    "a round paper lantern: puffed panels between thin ribs"
    pts=[]; n=22
    for i in range(n+1):
        t=i/n*2-1; q=(1-abs(t)**pw)**(1/pw); pts.append((r*(.42+.58*q),t*h/2))
    o=lathe(pts,mat,loc,rib=.07,ribs=ribs,n=192,par=par)
    for k in range(ribs):
        an=TAU*k/ribs
        tube([((p[0]*.945+.012)*math.cos(an),(p[0]*.945+.012)*math.sin(an),p[1]) for p in pts[::2]],.022,frame,par=o)
    if cap:
        for s in(-1,1): tor(r*.42,.05,frame,(0,0,s*h/2),par=o)
        sph(r*.42,mat,(0,0,h/2-.02),sc=(1,1,.22),par=o)
    return o
def well():
    ground('b'); br=M(BRASS,.32,coat=.4,metal=.35); ink=M(0x2B2350,.5,coat=.3)
    blue=paper(0x6FA8E8,1.0,0x4E93F0); pale=paper(0xFFE7B4,1.5,0xFFC56B)
    cyl(1.25,1.18,.16,ink,(0,0,.08),bevel=.06); tor(1.2,.05,br,(0,0,.17))
    # the bowl of the well is a paper lantern holding moonlight
    lamp(1.32,1.25,blue,br,(0,0,.78),ribs=12,pw=2.6,cap=False)
    tor(.92,.11,br,(0,0,1.32)); cyl(.88,.88,.06,M(0xD6EFFF,.2,1.9,0x9AD8FF),(0,0,1.31),bevel=0); light('POINT',(0,0,1.75),30,0x9AD8FF,.4)
    # a curved arm carries a great moon lantern
    tube([(1.18,.25,.1),(1.42,.28,1.3),(1.28,.2,2.7),(.55,.1,3.5),(-.18,0,3.42),(-.34,0,3.12)],.085,br,radii=[1.5,1.15,1,.9,.75,.6]); sph(.13,br,(1.18,.25,.2))
    tube([(-.34,0,3.14),(-.34,0,2.96)],.02,br)
    m=empty((-.32,0,2.3),(0,28,12)); plate(moonpts(.74,.8,.38),.26,M(0xFFEBB8,.7,.6,0xFFD27A),(0,0,0),bevel=.1,par=m)
    for q in(.2,): 
        tube([(x*1.015,-.24,z*1.015) for x,z in moonpts(.74,.8,.38)[4:38:3]],.018,br,par=m)
    light('POINT',(-.5,-.8,2.3),40,0xFFD28A,.4)
    # small lantern pails that go down for the light
    for (x,y,z,s) in((-.95,-.95,.36,.34),(.98,-1.02,.32,.28)):
        lamp(s,s*1.7,pale,br,(x,y,z),ribs=8); tube([(x-s*.42,y,z+s*.85),(x,y,z+s*1.7),(x+s*.42,y,z+s*.85)],.022,br); light('POINT',(x,y-.4,z),3,0xFFC56B,.2)
    for i in range(6): sph(.045,M(0xFFF3CF,.5,5,0xFFD98A),(-.3+.28*math.sin(i*2.1),-.1+.2*math.cos(i*1.7),1.5+.13*i))
def theater():
    ground('b'); br=M(BRASS,.32,coat=.4,metal=.35); ink=M(0x2B2350,.5,coat=.3); shadow=M(0x3A1F55,.8)
    rose=paper(0xF6AFC4,.5,0xF58FAA); deep=paper(0xE58AA8,.4,0xE0668F); pale=paper(0xFFE7B4,1.5,0xFFC56B)
    cyl(1.62,1.55,.2,ink,(0,.1,.1),bevel=.07); tor(1.57,.05,br,(0,.1,.2))
    # a tent of rose paper, puffed between brass ribs
    n=12
    pts=[(1.42,.2),(1.47,.6),(1.46,1.1),(1.4,1.55)]
    lathe(pts,rose,(0,.1,0),rib=.05,ribs=n,n=240)
    for k in range(n):
        an=TAU*k/n; tube([(.965*p[0]*math.cos(an),.1+.965*p[0]*math.sin(an),p[1]) for p in pts],.03,br)
    # two lantern roofs, one on the other
    lamp(1.72,.95,deep,br,(0,.1,1.88),ribs=n,pw=1.9); lamp(1.02,.8,rose,br,(0,.1,2.66),ribs=n,pw=2); lamp(.42,.5,pale,br,(0,.1,3.27),ribs=8)
    tube([(0,.1,3.5),(0,.1,3.72)],.03,br); sph(.07,br,(0,.1,3.74))
    # the glowing screen with a shadow play on it
    y=-1.36
    plate(archpts(1.86,1.5,top=.8),.12,br,(0,y-.02,.2),bevel=.05); plate(archpts(1.62,1.36,top=.8),.05,M(0xFFF2D2,.8,1.7,0xFFCF82),(0,y-.13,.24),bevel=.01)
    f=y-.21
    plate([(-.8,0),(.8,0),(.8,.14),(.45,.22),(.1,.15),(-.3,.25),(-.8,.17)],.02,shadow,(0,f,.24),bevel=.005)
    plate(moonpts(.19),.02,shadow,(.36,f,1.18),bevel=.004,rot=(0,-20,0))
    # a fox on its hind legs and a dancing moth
    body=[(-.13,0),(.12,0),(.1,.22),(.06,.36),(.13,.44),(.05,.52),(.06,.64),(-.01,.55),(-.09,.55),(-.15,.64),(-.15,.5),(-.21,.42),(-.09,.36),(-.12,.2)]
    plate(body,.02,shadow,(-.26,f,.4),bevel=.004,sc=.95); plate([(0,0),(.2,.05),(.3,.22),(.22,.34),(.12,.2),(-.02,.12)],.02,shadow,(-.18,f,.46),bevel=.004)
    for s in(-1,1): plate([(0,0),(s*.14,.16),(s*.24,.1),(s*.2,-.03),(s*.12,-.06),(s*.14,-.17),(s*.04,-.13)],.02,shadow,(.3,f,.72),bevel=.004)
    plate([(-.02,-.14),(.02,-.14),(.025,.1),(-.025,.1)],.02,shadow,(.3,f,.72),bevel=.004)
    light('POINT',(0,y-.9,.9),22,0xFFCF82,.4)
    for x in(-1.12,1.12):
        a.curtain(x*.92,x*.5,y-.26,.22,1.5,M(0xC2557F,.7),folds=3,side=1,gather=.5,amp=.045)
    # hanging lanterns
    for x,z,s in((-1.62,1.35,.24),(1.62,1.35,.24)):
        lamp(s,s*1.8,pale,br,(x*.93,-.85,z-.32),ribs=8); tube([(x*.93,-.85,z-.1),(x*.93,-.85,z+.35)],.014,br); light('POINT',(x*.93,-1.25,z-.3),4,0xFFC56B,.2)
