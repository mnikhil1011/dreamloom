"""The paper-lantern town (1.9). Every building is a lantern lit from inside:
paper panels between brass ribs, on an ink-blue base. t = its look, 1 to 3;
on = it works, or has something to take."""
from kit import *
from lanterns import paper,lamp,BRASS
import toybox as a
def mats():
    return dict(br=M(BRASS,.32,coat=.4,metal=.35),ink=M(0x2B2350,.5,coat=.3),pale=paper(0xFFE7B4,1.5,0xFFC56B),cream=paper(0xFFF1D6,.35,0xFFD9A0),wood=M(0x8A5A48,.7),dark=M(0x3A1F55,.8),white=M(0xFFF8EC,.8,.25,0xCFE4FF))
HUE={'gather':((0x6FA8E8,0x4E93F0),(0x4F84D8,0x3A74E0)),'weave':((0xEE8674,0xF2685A),(0xD9604F,0xE04C3C)),'deliver':((0x52BDB4,0x2FB0A6),(0x3A9C98,0x1F9088)),
 'fun':((0xF6AFC4,0xF58FAA),(0xE58AA8,0xE0668F)),'help':((0xA886EA,0x8A62E6),(0x855CD6,0x6E40D0)),'home':((0xFFCFA0,0xFFB070),(0xF2A878,0xF08A50))}
def hue(k,e=.55): return [paper(c,e,g) for c,g in HUE[k]]
def base(r,m,y=0,h=.18):
    cyl(r+.08,r,h,m['ink'],(0,y,h/2),bevel=.06); tor(r+.02,.045,m['br'],(0,y,h))
    if r>1.38:
        # round paving stones, ring by ring
        rnd=random.Random(3); st=[M(c,.85) for c in(0x8478C4,0x9387D2,0x7569B4)]
        for k,q in enumerate((.32,.62,.92,1.22,1.5)):
            if q>r-.12: continue
            n=int(TAU*q/.34)
            for i in range(n): an=TAU*(i+.5*(k%2))/n; sph(.165,rnd.choice(st),(q*math.cos(an),y+q*math.sin(an),h),sc=(rnd.uniform(.85,1),rnd.uniform(.85,1),.16))
def body(r0,r1,h,mat,m,z=.18,x=0,y=0,ribs=10):
    pts=[(r0*(1+(.05*math.sin(math.pi*i/8)))*(1-i/8)+r1*(1+(.05*math.sin(math.pi*i/8)))*(i/8),z+h*i/8) for i in range(9)]
    lathe(pts,mat,(x,y,0),rib=.05,ribs=ribs,n=ribs*20)
    for k in range(ribs):
        an=TAU*k/ribs; tube([(x+.97*p[0]*math.cos(an),y+.97*p[0]*math.sin(an),p[1]) for p in pts[::2]],.026,m['br'])
def fin(x,y,z,m,s=1,moon=False):
    tube([(x,y,z-.05),(x,y,z+.16*s)],.028*s,m['br'])
    if moon: plate(moonpts(.22*s),.07,M(0xFFEBB8,.6,1.6,0xFFD27A),(x,y,z+.38*s),bevel=.03,rot=(0,20,26))
    else: sph(.065*s,m['br'],(x,y,z+.18*s))
def door(m,y,w=.62,h=.9,z=.18,x=0,em=1.7,rot=0):
    e=empty((x,y,z),(0,0,rot)); plate(archpts(w+.16,h+.09),.1,m['br'],(0,0,0),bevel=.03,par=e); plate(archpts(w,h),.05,M(0xFFF2D2,.8,em,0xFFCF82),(0,-.07,.02),bevel=.01,par=e)
    plate([(-.02,0),(.02,0),(.02,h-.05),(-.02,h-.05)],.03,m['br'],(0,-.11,.02),bevel=.004,par=e); return e
def hang(m,x,y,z,s=.22,drop=.3,mat=None):
    lamp(s,s*1.8,mat or m['pale'],m['br'],(x,y,z),ribs=8); tube([(x,y,z+s*.85),(x,y,z+s*.85+drop)],.013,m['br'])
def post(m,x,y,h=1.5,s=.22,side=1,mat=None):
    tube([(x,y,0),(x,y,h*.8),(x+.1*side,y,h),(x+.32*side,y,h-.02)],.04,m['br']); hang(m,x+.32*side,y,h-.02-s*1.35,s,s*.3,mat)
def sign(m,x,y,z,pts,mat,rot=26,depth=.08,r=.36):
    e=empty((x,y,z),(0,0,rot)); cyl(r,r,.08,m['ink'],(0,0,0),par=e,rot=(90,0,0),bevel=.02); tor(r,.035,m['br'],(0,-.03,0),par=e,rot=(90,0,0)); plate(pts,depth,mat,(0,-.07,0),bevel=.02,par=e)
def motes(m,pts,r=.05,col=0xFFF3CF,emc=0xFFD98A):
    for p in pts: sph(r,M(col,.5,4,emc),p)
def cloud(x,y,z,s,mat):
    for dx,dy,dz,r in((0,0,0,.34),(.32,.05,-.05,.25),(-.32,0,-.06,.26),(.12,-.18,.12,.22),(-.14,-.12,.15,.24)): sph(r*s,mat,(x+dx*s,y+dy*s,z+dz*s))
def star(x,y,z,s,m=None,rot=26,em=1.6): plate(starpts(s,s*.5),.12*s,M(0xFFD66B,.5,em,0xFFC24A),(x,y,z),bevel=.12*s,rot=(0,0,rot))
def face(x,y,z,s,col=0x2B2350,sleep=True,rot=26):
    "closed eyes and a small smile"
    e=empty((x,y,z),(0,0,rot),sc=s); mt=M(col,.6)
    for sx in(-1,1): tube([(sx*.12-.05,0,0),(sx*.12,0,-.035),(sx*.12+.05,0,0)],.014,mt,par=e)
    tube([(-.035,0,-.1),(0,0,-.12),(.035,0,-.1)],.012,mt,par=e)
def cap(x,y,z,s,col,m,lean=1,par=None):
    "a nightcap"
    e=empty((x,y,z),(0,0,0),sc=s,par=par); mt=M(col,.8); tor(.2,.06,m['white'],(0,0,0),par=e); tube([(0,0,0),(.02*lean,0,.18),(.16*lean,0,.3),(.32*lean,0,.2)],.1,mt,par=e,radii=[2,1.5,.9,.4]); sph(.07,m['white'],(.35*lean,0,.16),par=e)
def sleeper(x,y,z,s,m,capcol,skin=0xFFD9BC,rot=0):
    e=empty((x,y,z),(0,0,rot),sc=s); sph(.24,M(skin,.7,.12,0xFFB080),(0,0,0),par=e); cap(0,.02,.13,1.05,capcol,m,par=e)
    mt=M(0x4A2B4A,.6)
    for sx in(-1,1): tube([(sx*.09-.04,-.225,.0),(sx*.09,-.235,-.03),(sx*.09+.04,-.225,0)],.012,mt,par=e)
    for sx in(-1,1): sph(.035,M(0xF79C9C,.8),(sx*.15,-.185,-.06),par=e)
# ------------------------------------------------------------- the second well
def well2(v='sky',t=1,on=False):
    m=mats(); r=1.0+.1*t
    if v=='sky': p=paper(0xFFE3A6,.7,0xFFC060); w=M(0xFFF6DA,.2,2.4,0xFFE09A)
    elif v=='water': p=hue('gather',.8)[0]; w=M(0xD6EFFF,.2,1.9,0x9AD8FF)
    else: p=paper(0x9FA2E6,.6,0x8478E8); w=M(0xE2D8FF,.2,1.6,0xB49CFF)
    base(r,m); lamp(r+.06,1.0+.08*t,p,m['br'],(0,0,.68+.03*t),ribs=12,pw=2.6,cap=False); z=1.2+.07*t
    tor(r*.7,.09,m['br'],(0,0,z)); cyl(r*.67,r*.67,.06,w,(0,0,z-.01),bevel=0)
    if v=='sky':
        for q,s in((.0,.75),(2.1,.62),(3.9,.7))[:1+t]: cloud(r*.72*math.cos(q-1.1),r*.72*math.sin(q-1.1),z+.1,s*1.05,m['white'])
        tube([(r*.8,.3,.2),(r*1.05,.35,1.6),(r*.6,.2,2.6+.15*t),(0,.05,2.75+.15*t)],.07,m['br'],radii=[1.5,1.1,.8,.6]); tube([(0,.05,2.75+.15*t),(0,.05,2.45+.15*t)],.015,m['br']); star(0,.05,2.05+.15*t,.42+.03*t,em=2.2 if on else 1)
        if on: motes(m,[(.5*math.sin(i*2.1),-.2+.4*math.cos(i*1.7),z+.35+.16*i) for i in range(7)],.055)
    elif v=='water':
        for sx in(-1,1): tube([(sx*r*.86,0,.3),(sx*r*.86,0,2.2)],.07,m['br'])
        lamp(r*.95,.62,hue('gather')[1],m['br'],(0,0,2.5),ribs=12,pw=1.9); 
        if t>1: lamp(r*.55,.46,p,m['br'],(0,0,2.98),ribs=10,pw=2)
        fin(0,0,2.85 if t==1 else 3.25,m,1.2,t==3); tube([(-r*.86,0,1.95),(r*.86,0,1.95)],.05,m['wood']); tube([(0,-.05,1.95),(0,-.05,1.62)],.018,m['cream'])
        cyl(.18,.24,.32,m['wood'],(0,-.05,1.48),bevel=.02); tor(.235,.025,m['br'],(0,-.05,1.6)); 
        sph(.2,w,(0,-.05,1.6),sc=(1,1,.5))
    else:
        for i in range(3+2*t):
            q=i*2.4; cloud(r*(.55+.5*(i%2))*math.cos(q),r*(.55+.5*(i%2))*math.sin(q),z+.12-.42*(i%2),.5+.07*(i%3),M(0xD9D2F7,.9,.3,0xB49CFF))
        # little nightmares peep over the rim
        for i,(x,y) in enumerate(((-.42,-.55),(.5,-.42),(.05,.5))[:1+t] if on else ((-.42,-.55),)):
            b=M(0x5B3F9C,.7,.15,0x7A5AE0); sph(.25,b,(x,y,z+.22)); 
            for sx in(-1,1): sph(.06,M(0xFFF3CF,.4,2.5,0xFFE09A),(x+sx*.09-.1,y-.2,z+.27)); cyl(.07,.005,.2,b,(x+sx*.14,y,z+.46),n=12,bevel=0)
        tube([(r*.82,.2,.2),(r*1.0,.25,1.7),(r*.8,.2,2.5),(r*.45,.1,2.65)],.06,m['br']); hang(m,r*.45,.1,2.1,.3,.25,paper(0xD9CCFF,1.4,0xA98CFF))
    for i in range(t-1): x=(-1,1)[i]; s=.24; lamp(s,s*1.7,m['pale'],m['br'],(x*(r+.12),-.75,.3),ribs=8)
# ------------------------------------------------------------- the second post
def envelope(x,y,z,s,m,rot=(0,0,26),par=None):
    e=empty((x,y,z),rot,sc=s,par=par); box(1,.12,.68,m['cream'],bevel=.05,par=e); tube([(-.46,-.075,.3),(0,-.085,-.04),(.46,-.075,.3)],.022,m['br'],par=e); sph(.1,M(0xE0525F,.5,.3,0xE0525F),(0,-.08,-.02),par=e,sc=(1,.5,1))
def post2(v='cards',t=1,on=False):
    m=mats(); p,d=hue('deliver'); r=.98+.07*t; h=1.2+.08*t; base(r+.1,m); body(r,r*.93,h,p,m); door(m,-r-.03,.58,.86)
    z=.18+h; lamp(r*1.24,.7,d,m['br'],(0,0,z+.24),ribs=10,pw=1.9)
    if t>1: lamp(r*.75,.56,p,m['br'],(0,0,z+.78),ribs=10,pw=2)
    top=z+(.62 if t==1 else 1.08)
    if v=='cards':
        fin(0,0,top,m,1,t==3)
        # a rack of postcards, more when they are ready
        e=empty((1.02,-.95,.1),(0,0,30)); 
        for q in range(2+t//3): 
            for k in range(3): box(.3,.03,.22,M([0xF6AFC4,0xFFE7B4,0x9AD0FF,0xBFE6B0,0xFFB08A][(q*3+k)%5],.7,.5 if on else .1),(-.34+k*.34,-.05,.38+.3*q),bevel=.02,par=e,rot=(-12,0,0))
        box(1.14,.06,.06,m['br'],(0,0,.24),par=e,bevel=.02)
        for sx in(-1,1): tube([(sx*.55,0,0),(sx*.55,.0,1.0+.3*(t//3))],.03,m['br'],par=e)
        if on:
            for i,(x,y,zz) in enumerate(((-.75,-.9,1.9),(-.2,-1.1,2.35),(.7,-.8,2.2))): box(.34,.03,.24,M([0xFFE7B4,0xF6AFC4,0x9AD0FF][i],.6,.9),(x,y,zz),bevel=.02,rot=(15*i-10,20-20*i,20+12*i))
    elif v=='letters':
        envelope(0,-.1,top+.42,.95+.05*t,m,(10,-8,26)); tube([(0,0,top-.1),(0,0,top+.15)],.04,m['br'])
        # the parcel chute
        for k in range(3 if on else 1): 
            e=empty((-1.02+.1*k,-.95-.03*k,.22+.34*k),(0,0,18+22*k)); box(.42-.05*k,.4-.05*k,.32,M([0xD9A074,0xF6AFC4,0x9AD0FF][k],.75,.2),bevel=.04,par=e); box(.07,.42-.05*k,.335,m['br'],par=e,bevel=.01)
    else:
        fin(0,0,top-.05,m,1)
        tube([(0,0,top),(0,-.02,top+.28),(-.12,-.18,top+.5),(-.24,-.34,top+.62)],.09,m['br'],radii=[.7,.8,1,1.3])
        e=empty((-.24,-.34,top+.62),(58,0,-32)); lathe([(.08,0),(.13,.18),(.22,.34),(.38,.48),(.6,.58),(.62,.6),(.55,.56),(.34,.44),(.05,.1)],paper(0xFFD9A0,.9 if on else .35,0xFFB860),par=e,rib=.06,ribs=10,n=160); tor(.61,.035,m['br'],(0,0,.6),par=e)
        if on:
            for i,(x,y,zz) in enumerate(((-1.15,-.9,top+.75),(-1.45,-.8,top+1.15),(-.85,-1.1,top+1.35))): 
                sph(.1,M(0xFFE7B4,.5,2,0xFFC56B),(x,y,zz),sc=(1.2,1,.85)); tube([(x+.09,y,zz),(x+.09,y,zz+.34),(x+.22,y,zz+.26)],.02,M(0xFFE7B4,.5,2,0xFFC56B))
    for i in range(t): x,y=((-1.12,-.62),(1.2,-.3),(-1.2,.4))[i]; hang(m,x*(1+.06*t),y,z-.1,.2,.2)
# ------------------------------------------------------------- the dye house
def dyes(v='dusk',t=1,on=False):
    m=mats(); p,d=hue('weave'); r=.86+.06*t; base(1.5,m); body(r,r*.94,1.1+.08*t,p,m,y=.3); z=1.28+.08*t; lamp(r*1.25,.66,d,m['br'],(0,.3,z+.22),ribs=10,pw=1.9)
    if t>1: lamp(r*.72,.5,p,m['br'],(0,.3,z+.7),ribs=10,pw=2)
    fin(0,.3,z+(.55 if t==1 else .95),m,1.1,t==3); door(m,.3-r-.03,.52,.8)
    cs=([0x7B5CFF,0xD85CC8,0x3E6BFF] if v=='dusk' else [0xFFC24A,0xFF8A5C,0xFFE59A])
    for i,(x,y) in enumerate(((-1.02,-.72),(1.05,-.62),(.05,-1.28))[:max(2,t)]):
        cyl(.36,.4,.46,m['wood'],(x,y,.38),bevel=.03); tor(.4,.035,m['br'],(x,y,.56)); cyl(.35,.35,.05,M(cs[i],.25,2.2 if on else .9),(x,y,.6),bevel=0)
        if on: motes(m,[(x+.12*math.sin(k*2+i),y,.75+.2*k) for k in range(3)],.05,cs[i],cs[i])
    # cloths drying on a line
    tube([(-1.35,.5,0),(-1.35,.5,1.95)],.04,m['br']); tube([(1.35,.5,0),(1.35,.5,1.95)],.04,m['br'])
    for sx in(-1,1):
        x0,x1=sorted((sx*1.35,sx*.8)); a.curtain(x0,x1,.42,.95,1.85,M(cs[(sx+1)//2],.7,.35),folds=2.5,gather=.0,amp=.05); tube([(sx*1.35,.45,1.86),(sx*.75,.45,1.88)],.018,m['cream'])
# ------------------------------------------------------------- homes
def hammocks(t=1,on=True):
    m=mats(); base(1.55,m,h=.12); n=1+t; hs=[(-.02,-.62),(-.02,.12),(-.02,.82)]
    ph=1.55
    for x in(-1.25,1.25): 
        for y in(-.62,.82): tube([(x,y,.1),(x*1.02,y,ph)],.055,m['br']); sph(.08,m['br'],(x*1.02,y,ph+.04))
    cols=(0xFFB48A,0x8FC0F2,0xF2A0BE); caps=(0x6E58D8,0xE0607A,0x3A9C98)
    for i in range(min(n,3)):
        y,z=(-.62,.62) if i==0 else ((.82,.62) if i==1 else (.1,1.05)); 
        def f(u,v,y=y,z=z):
            x=-1.2+2.4*u; s=math.sin(u*math.pi); return (x,y+(v-.5)*.72*(.25+.75*s),z+.55*(1-s)**1.2+.22*(abs(v-.5)*2)**2*s)
        grid(f,40,12,M(cols[i],.85,.18),thick=.04); sleeper(-.5,y-.02,z+.3,1.15,m,caps[i],rot=16); sph(.38,M(cols[(i+1)%3],.9,.12),(.18,y,z+.2),sc=(1.35,.68,.55))
    # the canopy: one long paper roof with lamps under it
    p,d=hue('home',.6)
    lamp(1.62,.6,d,m['br'],(0,.1,ph+.42),ribs=14,pw=1.9); 
    if t>1: lamp(1.0,.5,p,m['br'],(0,.1,ph+.84),ribs=12,pw=2)
    if t>2: lamp(.5,.42,m['pale'],m['br'],(0,.1,ph+1.22),ribs=8)
    fin(0,.1,ph+(.72,1.1,1.46)[t-1],m,1); 
    for x in(-1.3,1.3): hang(m,x,-.95,ph-.1,.19,.2)
def houses(t=1,on=True):
    m=mats(); base(1.62,m,h=.12); hs=[(-.78,-.1,.56,1.5,0xFFCFA0,0xFFB070,0x6E58D8),(.42,-.45,.6,1.15,0xF7B6A8,0xF58A78,0xE0607A),(.72,.62,.52,2.05,0xFFE0A8,0xFFC070,0x3A9C98),(-.25,.85,.5,2.5,0xF2C4D8,0xF09CC0,0x4F84D8)][:1+t]
    for x,y,r,h,c,e,cp in hs:
        h+=.12*t; body(r,r*.92,h,paper(c,.5,e),m,z=.12,x=x,y=y,ribs=8)
        # a nightcap for a roof
        mt=paper(cp,.35,cp); zz=.12+h; tor(r*1.02,.1,m['white'],(x,y,zz)); tube([(x,y,zz+.02),(x+.03,y,zz+.42),(x+.28,y-.05,zz+.78),(x+.62,y-.1,zz+.6)],r*.5,mt,radii=[1.95,1.45,.8,.3]); sph(.13,m['white'],(x+.68,y-.1,zz+.5))
        for k in range(1+int(h>1.7)): plate(archpts(.26,.36),.05,M(0xFFF2D2,.8,1.8,0xFFCF82),(x-.18,y-r-.0,.95+.62*k),bevel=.02,rot=(0,0,-14))
        for k in range(1): plate(archpts(.3,.5),.06,m['ink'],(x+.12,y-r-.02,.13),bevel=.02,rot=(0,0,10))
    if t>1: post(m,-1.35,-.85,1.3,.19)
    if t>2: post(m,1.42,-.75,1.3,.19,-1)
# ------------------------------------------------------------- the moth lantern grove
def moth(x,y,z,s,rot=20,em=1.2):
    e=empty((x,y,z),(20,0,rot),sc=s); w=M(0xFFF0C8,.7,em,0xFFC870); w2=M(0xF6AFC4,.7,em*.7,0xF58FAA)
    for sx in(-1,1):
        plate([(0,-.05),(sx*.16,-.02),(sx*.42,.12),(sx*.46,.34),(sx*.24,.36),(sx*.04,.14)],.03,w,(0,0,0),bevel=.02,par=e); plate([(0,-.05),(sx*.18,-.05),(sx*.3,-.2),(sx*.16,-.32),(sx*.02,-.16)],.03,w2,(0,0,0),bevel=.02,par=e)
    sph(.07,M(0x6B4A8C,.8),(0,-.04,.02),sc=(.8,.8,2.2),par=e)
def grove(t=1,on=False):
    m=mats(); p,d=hue('gather',.8); base(1.5,m,h=.1); T=[(-.55,.25,2.0,.62),(.72,-.2,1.5,.5),(.35,.85,2.5,.56)][:1+t if t<3 else 3]
    for i,(x,y,h,r) in enumerate(T):
        tube([(x-.12,y,.05),(x,y,h*.35),(x+.08,y,h*.7),(x,y,h)],.09,m['wood'],radii=[1.8,1.1,.9,.7])
        for k,(dx,dy,dz) in enumerate(((0,0,.15),(r*.95,-.1,-.35),(-r*.95,0,-.42),(.1,-r*.8,-.55))): 
            tube([(x+.05,y,h-.5),(x+dx*.6,y+dy*.6,h+dz+.3),(x+dx,y+dy,h+dz+.18)],.03,m['wood']); s=r*(.62 if k==0 else .4); lamp(s,s*1.75,(p if (i+k)%2 else m['pale']) if on or k<3 else p,m['br'],(x+dx,y+dy,h+dz-(.0 if k==0 else .15)),ribs=8)
    if on:
        for i,(x,y,z) in enumerate(((-1.25,-.6,1.55),(.15,-.95,2.15),(1.35,-.6,2.2),(-.2,-.7,2.95))[:2+t]): moth(x,y,z,.85,20+20*(i%2))
    else: moth(.05,-.85,.95,.7)
    cyl(.34,.38,.34,m['wood'],(-.15,-1.02,.26),bevel=.03); tor(.38,.03,m['br'],(-.15,-1.02,.4)); sph(.33,M(0xD6EFFF,.3,2 if on else .7,0x9AD8FF),(-.15,-1.02,.42),sc=(1,1,.45 if on else .2))
# ------------------------------------------------------------- the starfall net
def net(t=1,on=False):
    m=mats(); p,d=hue('gather'); base(1.45,m); R0=1.0+.08*t; z0=1.75+.1*t
    body(.62,.5,.9,p,m,y=.35,ribs=8); lamp(.72,.45,d,m['br'],(0,.35,1.2),ribs=8,pw=1.9); door(m,-.29,.34,.55)
    # the great hoop, tipped to the sky, with its bag of net
    tube([(0,.35,1.3),(0,.3,z0-.35)],.09,m['br']); e=empty((0,.1,z0+.35),(32,0,12)); tor(R0,.075,m['br'],par=e,n=96)
    nt=M(0xFFF1D6,.6,.5,0xFFD9A0)
    for k in range(14):
        an=TAU*k/14; tube([(R0*math.cos(an),R0*math.sin(an),0),(R0*.8*math.cos(an+.1),R0*.8*math.sin(an+.1),-.36),(R0*.35*math.cos(an+.2),R0*.35*math.sin(an+.2),-.62),(0,0,-.68)],.014,nt,par=e); 
    for q,z in((.93,-.16),(.76,-.38),(.5,-.56)): tor(R0*q,.013,nt,(0,0,z),par=e,n=48,m=6)
    s=M(0xFFD66B,.5,2.0 if on else .8,0xFFC24A)
    for i in range((3+2*t) if on else 1): 
        q=i*2.4; rr=.62*R0*((i%4)/3) if i else 0; plate(starpts(.21,.105),.06,s,(rr*math.cos(q),rr*math.sin(q),-.42+.12*(i%3)+.05*i),bevel=.035,par=e,rot=(-40,0,14+25*i))
    if on: 
        for x,y,z,s2 in((-1.35,-.2,z0+1.1,.2),(.95,.1,z0+1.45,.16)): star(x,y,z,s2,em=2.6)
    for i in range(t): x,y=((-1.25,-.55),(1.2,-.6),(1.3,.5))[i]; lamp(.2,.36,m['pale'],m['br'],(x,y,.34),ribs=8)
    if t>1: tube([(.95,.6,.1),(1.05,.6,1.1),(.85,.5,1.5)],.05,m['br']); cyl(.16,.2,.62,m['ink'],(.8,.45,1.62),rot=(0,-60,10),bevel=.03) if t>1 else None
# ------------------------------------------------------------- the paper-plane launch
def plane(x,y,z,s,m,rot=(0,-14,24),col=0xFFF8EC,em=.25):
    e=empty((x,y,z),rot,sc=s); w=M(col,.8,em,0xCFE4FF)
    def tri(a1,b,c): 
        me=bpy.data.meshes.new('p'); me.from_pydata([a1,b,c],[],[(0,1,2)]); o=obj(me,w,par=e,smooth=False); q=o.modifiers.new('t','SOLIDIFY'); q.thickness=.035; q.offset=0
    n=(-1,0,0); 
    tri(n,(.75,-.62,.12),(.75,-.09,.02)); tri(n,(.75,.62,.12),(.75,.09,.02)); tri(n,(.75,-.09,.02),(.75,0,-.32)); tri(n,(.75,.09,.02),(.75,0,-.32)); 
    tube([(-.96,0,.0),(.75,-.09,.03)],.014,M(0x52BDB4,.6),par=e)
def planes(t=1,on=False):
    m=mats(); p,d=hue('deliver'); base(1.5,m); r=.7+.05*t; h=1.35+.12*t; body(r,r*.86,h,p,m,x=.45,y=.35,ribs=9); z=.18+h
    lamp(r*1.3,.56,d,m['br'],(.45,.35,z+.18),ribs=10,pw=1.9)
    if t>1: lamp(r*.75,.46,p,m['br'],(.45,.35,z+.6),ribs=10,pw=2)
    tp=z+(.46 if t==1 else .86); door(m,.35-r-.02,.46,.72,x=.42)
    # a flag to tell the wind
    tube([(.45,.35,tp-.05),(.45,.35,tp+.62)],.03,m['br']); plate([(0,0),(.55,-.1),(.02,-.3)],.03,M(0xFFC94D,.7,.5),(.47,.35,tp+.6),bevel=.01,rot=(0,0,12))
    # the ramp with a plane on it
    rp=M(0xB9805E,.7); e=empty((-.72,-.55,.62),(0,16,14)); box(1.75,.62,.09,rp,par=e,bevel=.03)
    for s in(-1,1): box(1.75,.06,.16,m['br'],(0,s*.31,.05),par=e,bevel=.02)
    for x,hh in((-1.4,.88),(-.35,.42)): 
        for yy in(-.8,-.3): tube([(x,yy,0),(x,yy,hh)],.045,m['br'])
    if on: plane(-1.55,-.95,2.05+.1*t,.62,m,(0,14,14),em=.7); 
    else: plane(-.78,-.55,.92,.66,m,(0,16,14))
    for i in range(t-1): plane((-.55,.9)[i],(.95,-1.15)[i],(2.7,.42)[i],.4,m,(0,(18,2)[i],(-30,40)[i]),(0xF6AFC4,0xFFE7B4)[i],.5)
    if on:
        for k in range(6): sph(.03,M(0xFFF3CF,.5,3,0xFFD98A),(-.85+.16*k,-.65+.05*k,1.72-.17*k+.1*t))
# ------------------------------------------------------------- the builders' lodge
def lodge(t=1,on=True):
    m=mats(); p,d=hue('help'); r=1.0+.07*t; h=1.05+.08*t; base(1.5,m); body(r,r*.95,h,p,m,y=.15); z=.18+h; lamp(r*1.28,.74,d,m['br'],(0,.15,z+.24),ribs=10,pw=1.9)
    if t>1: lamp(r*.72,.52,p,m['br'],(0,.15,z+.78),ribs=10,pw=2)
    fin(0,.15,z+(.6 if t==1 else 1.03),m,1.1,t==3); door(m,.15-r-.03,.72,.86)
    # crossed hammer and saw over the door
    e=empty((.02,-1.62-.05*t,z+.02),(-14,0,20)); g=M(0xFFD66B,.4,.7,0xFFC24A)
    cyl(.42,.42,.07,m['ink'],par=e,rot=(90,0,0),bevel=.02); tor(.42,.04,m['br'],(0,-.03,0),par=e,rot=(90,0,0))
    h1=empty((0,-.08,0),(0,38,0),par=e); box(.07,.05,.56,m['wood'],par=h1); box(.3,.09,.14,g,(0,0,.24),par=h1,bevel=.03)
    h2=empty((0,-.12,0),(0,-38,0),par=e); box(.07,.05,.56,m['cream'],par=h2); box(.12,.09,.16,g,(0,0,-.22),par=h2,bevel=.03)
    # planks, a ladder and a bucket of brass
    for k in range(2+t): box(.16,1.0,.09,M([0xB9805E,0xC99470,0xA56E50][k%3],.75),(1.28+.02*(k%2),-.45+.05*(k%2),.16+.1*k),rot=(0,0,10+4*(k%2)),bevel=.02)
    for sx in(-.13,.13): tube([(-1.35+sx,-.75,.05),(-1.12+sx,-.35,1.75)],.035,m['wood'])
    for k in range(5): f=.14+.18*k; tube([(-1.48+.23*f,-.75+.4*f,.05+1.7*f),(-1.22+.23*f,-.75+.4*f,.05+1.7*f)],.025,m['wood'])
    if t>1: hang(m,1.18,-.72,z-.05,.2,.2)
    if t>2: hang(m,-1.02,-1.0,z-.05,.2,.2)
# ------------------------------------------------------------- the spool mill
def mill(t=1,on=True):
    m=mats(); p,d=hue('weave'); base(1.55,m)
    # a house that is a spool of glowing thread
    r=.86+.05*t; h=1.35+.15*t; cyl(r*1.18,r*1.18,.16,m['wood'],(.2,.25,.26),bevel=.05); cyl(r*1.18,r*1.12,.16,m['wood'],(.2,.25,.42+h),bevel=.05); cyl(r*.86,r*.86,h,p,(.2,.25,.34+h/2))
    th=M(0xF58A78,.6,.55,0xF2685A); n=int(h/.105)
    for k in range(n): tor(r*(.93+.05*math.sin(k*.9)),.062,th if k%4 else M(0xFFD9A0,.6,.9,0xFFC070),(.2,.25,.42+(k+.5)*h/n),n=60,m=10)
    z=.5+h; lamp(r*.95,.55,d,m['br'],(.2,.25,z+.22),ribs=10,pw=1.9)
    if t>1: lamp(r*.56,.42,m['pale'],m['br'],(.2,.25,z+.62),ribs=8)
    fin(.2,.25,z+(.48 if t==1 else .8),m,1,t==3)
    # the big wheel that winds it
    e=empty((-1.0,-.72,1.02+.06*t),(0,0,20)); w=.78+.06*t; tor(w,.07,m['br'],par=e,rot=(90,0,0),n=80); tor(w*.8,.03,m['br'],par=e,rot=(90,0,0)); sph(.13,m['br'],par=e)
    for k in range(8): an=TAU*k/8+.2; tube([(0,0,0),(w*math.cos(an),0,w*math.sin(an))],.03,m['wood'],par=e)
    for s in(-1,1): tube([(s*.5,.18,-1.0-.06*t),(0,.12,0)],.05,m['wood'],par=e)
    tube([(-1.0+w*.6,-.6,1.55+.06*t),(-.3,-.35,1.9),(.0,-.5,1.75)],.022,th)
    plate(archpts(.42,.66),.06,m['br'],(.52,-.72-.05*t,.18),bevel=.02,rot=(0,0,18)); plate(archpts(.32,.58),.05,M(0xFFF2D2,.8,1.7,0xFFCF82),(.54,-.78-.05*t,.2),bevel=.01,rot=(0,0,18))
    for i in range(t): x,y,c=((1.32,-.72,0xF58A78),(1.4,-.1,0xFFD9A0),(-.2,-1.35,0xA886EA))[i]; cyl(.2,.2,.06,m['wood'],(x,y,.2)); cyl(.15,.15,.26,M(c,.7,.5),(x,y,.36),bevel=.05); cyl(.2,.2,.06,m['wood'],(x,y,.52))
SPRITES={}
def add(n,fn,states=('idle','on'),**kw):
    for t in(1,2,3):
        for s in states: SPRITES[f'{n}_{t}_{s}']=(fn,dict(t=t,on=s=='on',**kw))
for v in('sky','water','mist'): add('well2_'+v,well2,('on',) if v=='water' else ('idle','on'),v=v)
for v in('cards','letters','voice'): add('post2_'+v,post2,('on',) if v=='voice' else ('idle','on'),v=v)
add('dyes_dusk',dyes,v='dusk'); add('dyes_dawn',dyes,('on',),v='dawn')
add('hammocks',hammocks,('on',)); add('houses',houses,('on',)); add('grove',grove); add('net',net); add('planes',planes); add('lodge',lodge,('on',)); add('mill',mill,('on',))
