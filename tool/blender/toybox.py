from kit import *
BLUE,BLUED,BLUEL=0x6FA8E8,0x4577C4,0xA9CDF7
ROSE,ROSED,ROSEL=0xF6BCCB,0xDB6E93,0xFFDDE6
GOLD,CREAM=0xF0B94A,0xFFF8EC
GLOW=dict(rough=.4,em=5,emc=0xFFC36A)
def moon_ball(r,loc,em=.9,**k): return sph(r,M(0xFFF2CC,.5,em,0xFFE9B0),loc,**k)
def well():
    ground('a'); s=M(BLUE,.42,coat=.35); d=M(BLUED,.42,coat=.35); l=M(BLUEL,.42,coat=.35); c=M(CREAM,.45,coat=.3)
    # a fat basin of three soft rings
    lathe([(0,0),(1.12,0),(1.24,.08),(1.26,.2),(1.2,.3),(.9,.32),(0,.32)],d)
    n=11
    for i in range(n):
        a=TAU*i/n; box(.56,.34,.5,l if i%2 else s,(math.cos(a)*.93,math.sin(a)*.93,.52),bevel=.15,seg=6,rot=(0,0,math.degrees(a)+90))
    tor(.95,.15,c,(0,0,.84)); cyl(.86,.86,.1,M(0x9FD8FF,.15,1.6,0x6FC4FF),(0,0,.74),bevel=0)
    # posts and a thick round roof
    for x in (-1.02,1.02):
        cyl(.15,.13,2.1,c,(x,0,1.65),bevel=.06); sph(.17,d,(x,0,.72)); 
    tube([(-1.02,0,2.4),(0,0,2.46),(1.02,0,2.4)],.085,M(GOLD,.35,coat=.4))
    lathe([(0,3.18),(.3,3.14),(.75,2.95),(1.12,2.66),(1.33,2.36),(1.38,2.2),(1.33,2.11),(1.2,2.12),(.8,2.36),(0,2.46)],s,(0,0,.4),rib=.045,ribs=10,n=160)
    tor(1.33,.095,c,(0,0,2.6))
    # the giant moon bucket
    b=empty((-.12,-.8,1.36),(10,-10,0),sc=1.08)
    lathe([(0,-.42),(.36,-.42),(.44,-.36),(.56,.2),(.53,.26),(.47,.22),(.4,-.1),(0,-.1)],c,par=b); tor(.545,.06,d,(0,0,.2),par=b); tor(.44,.05,M(GOLD,.35,coat=.4),(0,0,-.22),par=b)
    moon_ball(.42,(0,0,.26),par=b)
    tube([(-.53,0,.2),(-.4,0,.62),(0,0,.84),(.4,0,.62),(.53,0,.2)],.035,M(GOLD,.35,coat=.4),par=b)
    light('POINT',(0,-1.1,1.55),16,0xFFE2A0,.3)
    plate(moonpts(.36),.12,M(0xFFE9B0,.4,0.75,0xFFD98A),(.0,0,3.86),bevel=.05,rot=(0,35,20)); light('POINT',(0,0,1.0),25,0x7CCBFF,.4)
def curtain(x0,x1,y,z0,z1,mat,folds=5,gather=.55,side=1,amp=.06,par=None):
    "a drape hanging at side, swept to the outside at two thirds down"
    def f(u,v):
        z=z1+(z0-z1)*v; g=1-gather*math.sin(min(1,v/.68)*math.pi/2)**2*(1 if v<.68 else 1-.45*(v-.68)/.32)
        x=x0+(x1-x0)*u*g; return (x,y+amp*math.sin(u*folds*TAU)*(1-.3*g),z)
    return grid(f,90,36,mat,thick=.035,par=par)
def bulbs(pts,r=.055,par=None,em=6):
    for p in pts: sph(r,M(0xFFE0A0,.4,em,0xFFC060),p,par=par)
def theater():
    ground('a'); w=M(ROSE,.45,coat=.35); d=M(ROSED,.42,coat=.35); l=M(ROSEL,.45,coat=.3); c=M(CREAM,.45,coat=.3); g=M(GOLD,.32,coat=.5)
    for i,(q,z) in enumerate([(3.1,.12),(2.8,.32)]): box(q,2.3-i*.25,.24,c if i else M(0xE8D9EE,.5),(0,.1,z),bevel=.1,seg=6)
    # body: a thick arch
    body=[(-1.25,0),(1.25,0),(1.25,1.45)]+[(1.25*math.cos(math.pi*i/30),1.45+.62*math.sin(math.pi*i/30)) for i in range(1,30)]+[(-1.25,1.45)]
    hole=[(x,z+.06) for x,z in archpts(1.86,1.62,top=.62)]
    plate(body,1.0,w,(0,.55,.42),bevel=.1,holes=[]); plate(body,.34,l,(0,-.32,.42),bevel=.12,holes=[hole])
    # stage
    plate(archpts(2.0,1.66,top=.62),.02,M(0x4B3A8C,.7,.35,0x6A4FD0),(0,-.14,.46),bevel=0)
    box(2.0,.7,.16,M(0xC98A5A,.5,coat=.4),(0,-.6,.5),bevel=.06)
    curtain(-.98,.02,-.5,.6,2.12,d,side=-1); curtain(.98,-.02,-.5,.6,2.12,d)
    for i in range(5): sph(.235,d,(-.8+.4*i,-.56,2.0-.0*abs(i-2)),sc=(1,.5,.95))
    tube([(-1.02,-.6,2.13),(0,-.6,2.2),(1.02,-.6,2.13)],.055,g)
    for x in(-.66,.66): tor(.13,.035,g,(x*1.0,-.52,1.08),sc=(1.2,.8,1))
    # the star of the show
    cyl(.2,.24,.12,g,(0,-.5,.64)); plate(starpts(.36,.18),.16,M(0xFFD873,.4,.7,0xFFC94D),(0,-.52,1.08),bevel=.07,rot=(0,8,0)); light('POINT',(0,-.9,1.25),14,0xFFD28A,.3)
    # fat roof and its sign
    def roof(u,v):
        a=math.pi*(1.09*u-.045); return ((1.47)*math.cos(a),-.72+1.85*v,1.87+.86*math.sin(a))
    grid(roof,60,8,d,thick=.2,bevel=.0); 
    for v in(0,1): tube([roof(u/16,v) for u in range(17)],.125,g if v==0 else d)
    plate(moonpts(.4),.16,M(0xFFE9B0,.4,.75,0xFFD98A),(0,-.82,3.05),bevel=.06,rot=(0,-25,0))
    bulbs([(1.12*math.cos(math.pi*i/12),-.56,1.86+.55*math.sin(math.pi*i/12)) for i in range(13)])
    for x in(-1.24,1.24):
        cyl(.13,.13,1.5,c,(x,-.62,1.15)); sph(.17,g,(x,-.62,1.95)); sph(.17,g,(x,-.62,.5),sc=(1,1,.6))
    for x in(-1.0,1.0): box(.34,.3,.22,c,(x*.25,-1.18,.22),bevel=.08)
