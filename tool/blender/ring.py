"""The trade ring (1.9): its four goods and the Great Loom in the clouds.
python sprites.py ring 'trade|loom'; then python3 tool/scenery/make_dart.py"""
from kit import *
from town import mats,star,cloud,face,motes
from lanterns import paper,lamp
def thread():
    m=mats(); e=empty((0,0,.66),(0,-24,20))
    for z in(-.5,.5): cyl(.42,.42,.13,m['br'],(0,0,z),par=e,bevel=.05); cyl(.3,.3,.15,m['ink'],(0,0,z),par=e,bevel=.04)
    cols=[M(c,.6,.8,g) for c,g in((0xB99CF0,0x8F6BFF),(0xF6AFC4,0xFF7FA8),(0xFFE09A,0xFFC24A))]
    for i in range(9): z=-.38+.095*i; tor(.3+.075*math.sin(math.pi*(i+.5)/9),.062,cols[i//3],(0,0,z),par=e)
    tube([(.36,-.1,-.2),(.6,-.3,-.35),(.62,-.34,-.62),(.86,-.4,-.62)],.035,cols[0],par=e); star(.62,-.62,.3,.13)
def pearl():
    p=M(0xE6F3FF,.12,.55,0x9FD8FF,coat=1); sph(.42,p,(0,0,.62)); face(-.03,-.42,.6,1.25)
    sh=M(0x7FD6D8,.5,.25,0x4FC0C8); r=M(0xF6AFC4,.6,.2)
    for s,z,t in((-1,.2,0),(1,.2,0)): pass
    grid(lambda u,v:(.78*v*math.cos(math.pi*(u*1.0)),.18-.5*v*math.sin(math.pi*u)*.9+.12,.12+.26*v*v+.025*math.cos(u*math.pi*14)*v),84,10,sh,thick=.07)
    grid(lambda u,v:(.8*v*math.cos(math.pi*u),.34+.12*v,.24+.98*v*math.sin(math.pi*u)*.92+.03*math.cos(u*math.pi*14)*v),84,10,r,thick=.07)
    sph(.07,M(0xFFFFFF,.2,1.8),(-.2,-.33,.82),sc=(1,.5,1.2))
def starlight():
    m=mats(); g=M(0xCDBBFF,.08,.35,0xB08CFF,coat=1,trans=0); 
    lathe([(.01,.05),(.44,.05),(.52,.2),(.52,.72),(.38,.92),(.26,.98)],paper(0xA98BFF,.75,0x8F6BFF)); tor(.28,.06,m['br'],(0,0,1.0)); cyl(.2,.24,.2,M(0xC9935E,.8),(0,0,1.1),bevel=.05)
    star(-.05,-.52,.5,.34,em=2.2); face(-.09,-.62,.47,.8)
    for x,y,z,s in((.34,-.46,.78,.09),(-.4,-.42,.8,.08),(.36,-.44,.26,.07)): star(x,y,z,s,em=2.6)
    motes(m,[(.55,-.3,1.15),(-.5,-.2,1.2),(.1,-.2,1.42)],r=.05)
def sand():
    m=mats(); e=empty((0,0,.7),(0,14,0)); gl=paper(0xFFE3B0,.55,0xFFC05A); s=M(0xFFC24A,.7,1.1,0xFFA92E)
    for z in(-.56,.56): cyl(.46,.46,.12,m['ink'],(0,0,z),par=e,bevel=.05); tor(.44,.035,m['br'],(0,0,z*1.0),par=e)
    lathe([(.01,-.5),(.36,-.48),(.38,-.3),(.09,0),(.38,.3),(.36,.48),(.01,.5)],gl,par=e)
    lathe([(.01,-.49),(.4,-.47),(.415,-.3),(.3,-.2),(.01,-.1)],s,par=e); lathe([(.01,.02),(.12,.03),(.3,.2),(.32,.24),(.01,.26)],s,par=e)
    for a in range(3): t=TAU*a/3+.5; cyl(.035,.035,1.05,m['br'],(.42*math.cos(t),.42*math.sin(t),0),par=e)
    star(.02,-.52,.86,.12)
def loom(k):
    "0 frayed, 1 half mended, 2 whole"
    m=mats(); rnd=random.Random(5); puff=[M(c,.95,.12,0xB79CFF) for c in(0xD9C2FF,0xF2D6FF,0xFFD9E8)]
    for i in range(26):
        a=rnd.uniform(-1,1); sph(rnd.uniform(.26,.5)*(1.15-.5*abs(a)),puff[i%3],(a*1.9,rnd.uniform(-.55,.6),rnd.uniform(-.12,.16)),sc=(1.2,1,.75))
    w=M(0x5B3F9E,.55,.1); gold=m['br']
    # two carved posts that lean together under a moon
    for s in(-1,1):
        tube([(s*1.35,0,.1),(s*1.42,0,1.2),(s*1.2,0,2.3),(s*.55,0,2.95)],.15,w,radii=[1.35,1,1,.75]); sph(.2,gold,(s*1.4,0,1.25),sc=(1.05,1.05,.7)); sph(.24,gold,(s*1.36,0,.28),sc=(1.1,1.1,.6))
        lamp(.17,.32,paper(0xFFD98A,1.6,0xFFB84A),gold,(s*1.72,-.25,1.35))
    for z in(.62,2.42): cyl(.1,.1,2.75 if z<1 else 2.3,w,(0,0,z),rot=(0,90,0)); 
    plate(moonpts(.52),.14,M(0xFFEBB8,.5,1.7,0xFFD27A),(0,-.05,3.18),bevel=.04,rot=(0,18,8))
    cols=[0xB99CF0,0x8FC0F2,0xF6AFC4,0xFFE09A]; n=15
    for i in range(n):
        x=-1.0+2.0*i/(n-1); c=cols[i%4]; mt=M(c,.5,1.0 if k else .55,c)
        whole=k==2 or (k==1 and i%5!=3) or (k==0 and i in(2,7,11))
        if whole: tube([(x*.92,-.06,2.4),(x,-.06,.64)],.022,mt)
        else:
            l=rnd.uniform(.3,.9); d=rnd.uniform(-.14,.14); tube([(x*.92,-.06,2.4),(x*.95+d*.3,-.1,2.4-l*.6),(x*.95+d,-.16,2.4-l)],.022,mt)
    top={0:.86,1:1.45,2:2.28}[k]
    def cloth(u,v):
        x=-1.08+2.16*u; wav=.035*math.sin(u*11+v*5); return(x*(1-.05*v),-.11+wav,.66+(top-.66)*v+(.09*math.sin(u*9+1) if k<2 else 0)*v)
    grid(cloth,60,20,M(0x3B2FA0,.7,.55,0x4A3AD0),thick=.05)
    for i in range({0:3,1:9,2:20}[k]): star(rnd.uniform(-.95,.95),-.22,.74+rnd.random()*max(.05,top-.95),rnd.choice((.05,.07,.1)),rot=0,em=2.4)
    if k==2: plate(moonpts(.26),.04,M(0xFFF3CF,.5,2,0xFFE09A),(.42,-.22,1.75),bevel=.015,rot=(0,18,0))
    tube([(-1.0,-.12,.66),(-1.3,-.6,.3),(-.7,-.8,.12),(-1.5,-.9,-.1)],.035,M(0xB99CF0,.5,1,0xB99CF0))
G=dict(dir='islands',span=2.2,mid=.72,shadow=False,ppu=160,group='islands',samples=32,size=1)
L=dict(dir='islands',span=5.4,mid=1.65,az=0,shadow=False,ppu=110,group='islands',samples=48,size=1)
SPRITES={'trade_thread':(thread,{}),'trade_pearl':(pearl,{}),'trade_starlight':(starlight,{}),'trade_sand':(sand,{})}
SPRITES.update({f'great_loom_{k}':(loom,{'k':k}) for k in range(3)})
OPT={n:(L if 'loom' in n else G) for n in SPRITES}
