"""The places people visit, as paper lanterns. t = look 1 to 3; s = what
is on, as in the picture's name."""
from town import *
from flow import window,crystal
import toybox as a
C={'pink':0xF6AFC4,'gold':0xFFD98A,'blue':0x8FC0F2,'mint':0x9FE0C8,'lilac':0xC9B2FF,'peach':0xFFB48A,'coral':0xF58A78}
def roofs(r,z,mats2,m,t,y=0,x=0,ribs=12,moon=True):
    "one lantern roof for each look, one on the other"
    q=r
    for k in range(t):
        lamp(q,[.62,.52,.44][k]*max(.8,r/1.4),mats2[k%2],m['br'],(x,y,z+.2),ribs=ribs if k==0 else 10,pw=1.9); z+=[.42,.36,.3][k]*max(.8,r/1.4); q*=.62
    fin(x,y,z+.02,m,1.1,moon and t==3); return z
def monster(x,y,z,s,c,par=None,rot=20,happy=True):
    e=empty((x,y,z),(0,0,rot),sc=s,par=par); b=M(c,.65,.18,c); sph(.3,b,(0,0,.27),par=e,sc=(1,.95,.95))
    for k in(-1,1):
        cyl(.07,.01,.17,M(0xFFF1D6,.6),(k*.16,0,.58),par=e,n=14,bevel=0,rot=(0,k*16,0)); sph(.085,M(0xFFF8EC,.4,.3,0xFFF8EC),(k*.115,-.235,.33),par=e); sph(.045,M(0x2B2350,.3),(k*.11,-.305,.33),par=e); sph(.035,M(0xF79C9C,.8),(k*.2,-.235,.2),par=e)
    tube([(-.07,-.29,.2),(0,-.3,.16),(.07,-.29,.2)],.014,M(0x2B2350,.5),par=e)
def bear(x,y,z,s,c,capc,m,rot=20):
    "a big sleepy townsman of paper"
    e=empty((x,y,z),(0,0,rot),sc=s); b=M(c,.75,.12,c); sph(.42,b,(0,0,.4),par=e,sc=(1,.95,1.05)); sph(.3,b,(0,-.02,.95),par=e); sph(.13,M(0xFFF1D6,.7,.1),(0,-.27,.88),par=e,sc=(1.2,.8,.8)); sph(.045,M(0x2B2350,.4),(0,-.38,.92),par=e)
    for k in(-1,1): sph(.09,b,(k*.21,0,1.18),par=e); tube([(k*.13-.045,-.285,1.02),(k*.13,-.3,.99),(k*.13+.045,-.285,1.02)],.014,M(0x2B2350,.5),par=e); sph(.13,b,(k*.38,-.2,.5),par=e,sc=(.8,1.2,.8))
    if capc: cyl(.24,.24,.12,M(capc,.7,.15),(0,0,1.22),par=e,bevel=.04); cyl(.27,.27,.03,M(capc,.7,.15),(0,-.05,1.17),par=e)
    return e
# ---------------------------------------------------------------- the theatre
def theater(t=1,s='closed'):
    m=mats(); p,d=hue('fun'); r=1.36; base(1.62,m,.05); sh=M(0x3A1F55,.8)
    body(r+.02,r-.02,1.4,p,m,y=.1,ribs=12); z=1.58
    for k in range(t): 
        lamp((1.72,1.05,.62)[k],(.9,.72,.55)[k],(d,p,m['pale'])[k],m['br'],(0,.1,z+(.3,.98,1.5)[k]),ribs=12,pw=1.9)
    top=z+(.75,1.36,1.8)[t-1]; fin(0,.1,top,m,1.3,True)
    y=-1.38; plate(archpts(1.9,1.5,top=.8),.12,m['br'],(0,y-.02,.2),bevel=.05); 
    plate(archpts(1.64,1.36,top=.8),.05,M(0xFFF2D2,.8,1.7,0xFFCF82) if s!='closed' else M(0xD0476F,.75,.35,0xE0507A),(0,y-.13,.24),bevel=.01); f=y-.22
    if s=='closed':
        for k in range(9): x=-.72+.18*k; hh=1.32*math.sqrt(max(.06,1-(abs(x)/.86)**2.6)); tube([(x,f+.05,.28),(x,f+.03,.26+hh*.5),(x,f+.05,.24+hh)],.085,M(0xD0476F,.75,.3,0xE0507A))
        for q in(-1,1): sph(.09,m['br'],(q*.12,f-.08,.72))
    else:
        for q in(-1,1): 
            for k in range(3): x=q*(.76-.12*k); hh=1.3*math.sqrt(max(.1,1-(abs(x)/.88)**2.4)); tube([(x,f+.02,.27),(x*1.04,f,.26+hh*.45),(x,f+.02,.24+hh)],.07,M(0xD0476F,.75,.3,0xE0507A))
        plate([(-.8,0),(.8,0),(.8,.12),(.3,.19),(-.3,.16),(-.8,.2)],.02,sh,(0,f,.24),bevel=.005)
        if s=='show0':
            for q,c in((-.24,0x4E7BE8),(.26,0xE0509A)): cyl(.19,.05,.42,M(c,.7,.25),(q,f-.06,.62),n=24); sph(.13,M(0xFFD9BC,.7,.15),(q,f-.08,.92)); cyl(.12,.01,.2,M(c,.6,.3),(q,f-.08,1.09),n=20,bevel=0); tube([(q,f-.06,1.1),(q,f-.02,1.5)],.01,sh)
            star(0,f-.04,1.32,.13,em=2,rot=0)
        elif s=='show1':
            b=M(0x5B3FBE,.6,.25,0x7A5AE0); sph(.4,b,(0,f+.05,.78),sc=(1,.6,1))
            for q in(-1,1): sph(.095,M(0xFFF3CF,.4,2.4,0xFFE9B0),(q*.14,f-.2,.86)); cyl(.08,.01,.2,b,(q*.22,f,1.16),n=14,bevel=0,rot=(0,q*18,0)); sph(.1,b,(q*.42,f-.05,.6))
            tube([(-.14,f-.2,.66),(0,f-.21,.6),(.14,f-.2,.66)],.022,M(0xFFF3CF,.5,2))
        else:
            cyl(.36,.07,.74,M(0x9B4FE0,.65,.3),(0,f-.06,.68),n=32); sph(.17,M(0xFFD9BC,.7,.15),(0,f-.08,1.14)); sph(.05,M(0x7A2340,.6),(0,f-.24,1.09)); tor(.12,.03,m['br'],(0,f-.08,1.28))
            for q in(-1,1): tube([(q*.1,f-.08,.92),(q*.32,f-.14,1.02),(q*.44,f-.14,1.22)],.045,M(0x9B4FE0,.65,.3)); star(q*.52,f-.05,1.34-.12*q,.09,em=2,rot=0)
    a.bulbs([(1.0*math.cos(math.pi*k/12),f+.02,.28+.62+.88*math.sin(math.pi*k/12)) for k in range(1,12)],.045,em=3)
    # two paper masks
    for q,c in((-.24,0xFFF8EC),(.2,0xFFD98A)): e=empty((q,-1.62,1.92),(0,0,10),sc=1.15); sph(.17,M(c,.6,.45,c),par=e,sc=(1,.4,1)); [tube([(k*.065-.03,-.07,.03),(k*.065,-.075,.05 if q<0 else .015),(k*.065+.03,-.07,.03)],.012,m['ink'],par=e) for k in(-1,1)]; tube([(-.06,-.07,-.05),(0,-.075,-.05-(.035 if q<0 else -.035)),(.06,-.07,-.05)],.012,m['ink'],par=e)
    for k in range(t): x,yy=((-1.35,-.95),(1.35,-.95),(1.5,.2))[k]; post(m,x,yy,1.35,.2,(-1,1,1)[k]*-1 if k<2 else 1)
# ---------------------------------------------------------------- the wishing fountain
def fountain(t=1,s='on'):
    m=mats(); p,d=hue('gather',.7); r=1.24+.08*t; base(r+.12,m); lamp(r,.72,p,m['br'],(0,0,.44),ribs=14,pw=2.8,cap=False); w=M(0xD6EFFF,.2,1.2,0x9AD8FF)
    # wide open, so the coins can be seen
    cyl(r*.8,r*.8,.06,w,(0,0,.79),bevel=0); tor(r*.8,.085,m['br'],(0,0,.8))
    zz=.8
    for k in range(t):
        q=.5-.13*k; h=.6-.06*k; tube([(0,.1,zz),(0,.1,zz+h)],.09-.02*k,m['br']); zz+=h; lamp(q,.3,(d,p,d)[k],m['br'],(0,.1,zz),ribs=10,pw=2,cap=False); cyl(q*.78,q*.78,.04,w,(0,.1,zz+.13),bevel=0); 
        for i in range(7):
            an=TAU*i/7+k; tube([(q*.8*math.cos(an),.1+q*.8*math.sin(an),zz+.12),(q*1.15*math.cos(an),.1+q*1.15*math.sin(an),zz-.02),(q*1.25*math.cos(an),.1+q*1.25*math.sin(an),zz-h*.8)],.022,M(0xE8F6FF,.2,1.4,0xBFE4FF))
        zz+=.1
    star(0,.08,zz+.38,.3+.02*t,em=2.4 if s=='on' else 1)
    rnd=random.Random(5)
    for i in range((9+4*t) if s=='on' else 3): an=rnd.uniform(3.4,6.6); q=r*rnd.uniform(.45,.7); cyl(.075,.075,.03,M(0xFFC94D,.3,1.2 if s=='on' else .4,0xFFB030),(q*math.cos(an),q*math.sin(an),.84),rot=(rnd.uniform(-20,20),0,0),n=20,bevel=.01)
    # the frog who keeps the wishes
    e=empty((.72+.05*t,-.85-.04*t,.84),(0,0,24),sc=1.05); g=M(0x5CC48E,.6,.2,0x3FB47A); sph(.27,g,(0,0,.16),par=e,sc=(1.15,1,.9)); 
    for k in(-1,1): sph(.115,g,(k*.14,-.06,.4),par=e); sph(.055,M(0xFFF8EC,.4,.4) if s=='on' else g,(k*.14,-.15,.42),par=e); sph(.03,m['ink'],(k*.14,-.2,.42),par=e) if s=='on' else tube([(k*.14-.05,-.165,.41),(k*.14,-.18,.385),(k*.14+.05,-.165,.41)],.013,m['ink'],par=e); sph(.1,g,(k*.25,-.16,.03),par=e,sc=(1,1.3,.6)); sph(.045,M(0xF79C9C,.8),(k*.2,-.2,.2),par=e)
    tube([(-.12,-.255,.17),(0,-.28,.12),(.12,-.255,.17)],.015,m['ink'],par=e); cyl(.1,.13,.08,m['br'],(0,0,.5),par=e) if t==3 else cap(0,0,.46,.6,0x6E58D8,m,par=e)
    if s=='on': motes(m,[(.7*math.sin(i*2.1),-.5+.4*math.cos(i*1.7),1.1+.13*i) for i in range(5+t)],.045)
    for k in range(t-1): x=(-1,1)[k]*(r+.05); lamp(.2,.36,m['pale'],m['br'],(x,-.45,.38),ribs=8)
# ---------------------------------------------------------------- the bakery
def bun(x,y,z,s,par=None): sph(.14*s,M(0xE8A764,.6,.25,0xFFB060),(x,y,z),par=par,sc=(1.15,1,.7)); sph(.1*s,M(0xFFF1D6,.7,.2),(x,y,z+.055*s),par=par,sc=(1.1,1,.5))
def bakery(t=1,s='on'):
    m=mats(); p,d=hue('fun',.5); r=.98+.06*t; h=1.15+.05*t; base(r+.42,m); body(r,r*.95,h,p,m,y=.15); z=.18+h
    top=roofs(r*1.3,z,(d,p),m,t-1 if t>1 else 1,y=.15,moon=False) if t<3 else roofs(r*1.3,z,(d,p),m,2,y=.15,moon=False)
    # a great bun on the roof
    e=empty((0,.1,top+.12),(-8,8,0),sc=1); sph(.56+.03*t,M(0xE8A764,.55,.3,0xFFB060),(0,0,.18),par=e,sc=(1.1,1,.66)); sph(.46+.03*t,M(0xFFF1D6,.6,.35,0xFFE0B8),(0,-.02,.33),par=e,sc=(1.08,1,.5)); face(0,-.52,.3,1.7,rot=12)
    # the counter
    f=.15-r; plate(archpts(1.1,.95,top=.7),.1,m['br'],(.05,f-.0,.34),bevel=.03,rot=(0,0,0)); plate(archpts(.96,.84,top=.7),.05,M(0xFFE3B0,.8,1.7,0xFFB860),(.05,f-.07,.38),bevel=.01)
    box(1.3,.4,.42,m['wood'],(.05,f-.22,.36),bevel=.05); box(1.38,.48,.06,m['br'],(.05,f-.22,.58),bevel=.02)
    for i in range((3+2*t) if s=='on' else 1): bun(-.4+.225*(i%5),f-.3+.16*(i//5),.68+.1*(i//5),1)
    # striped awning
    for k in range(8): plate([(0,0),(.17,0),(.17,.42),(.085,.47),(0,.42)][::-1],.03,M((0xFFF8EC,0xF58FAA)[k%2],.8,.3),(-.62+.17*k,f-.08-.0,1.5),bevel=.005,rot=(118,0,0))
    bear(.02,f+.16,.36,.62,0xE6E0F8,None,m,rot=8)
    x,y=r*.72,.55; body(.2,.18,.9,M(0xB4705C,.8,.1),m,z=z-.1,x=x,y=y,ribs=6); 
    if s=='on':
        for i in range(4): sph(.13+.04*i,M(0xF3ECFF,.9,.35),(x+.07*i,y,z+.95+.24*i))
    for i in range(t): xx,yy=((-1.15,-.6),(1.2,-.45),(-1.25,.3))[i]; hang(m,xx,yy,z-.2,.2,.2)
# ---------------------------------------------------------------- the bandstand
def note(x,y,z,s,c=0xFFE7B4): b=M(c,.5,2,0xFFC56B); sph(.1*s,b,(x,y,z),sc=(1.25,1,.85)); tube([(x+.1*s,y,z),(x+.1*s,y,z+.36*s),(x+.24*s,y,z+.27*s)],.022*s,b)
def bandstand(t=1,s='on'):
    m=mats(); p,d=hue('fun',.6); r=1.22+.07*t; cyl(r+.16,r+.06,.34,m['ink'],(0,0,.17),bevel=.06); tor(r+.08,.05,m['br'],(0,0,.35)); cyl(r-.02,r-.02,.05,m['wood'],(0,0,.35),bevel=.01); h=2.0+.05*t
    for k in range(6): an=TAU*k/6+.3; tube([(r*.93*math.cos(an),r*.93*math.sin(an),.3),(r*.93*math.cos(an),r*.93*math.sin(an),h)],.05,m['br']); hang(m,r*.93*math.cos(an),r*.93*math.sin(an)-.02,h-.36,.13,.06)
    roofs(r*1.16,h,(d,p),m,t,ribs=14)
    # three moths and what they play
    for i,(x,y,c) in enumerate(((-.5,-.35,0x7E9CF0),(.42,-.42,0x9B6FE0),(0,.35,0x52BDB4))):
        e=empty((x,y,.38),(0,0,14),sc=1.15); sph(.21,M(c,.7,.2,c),(0,0,.26),par=e,sc=(1,1,1.25)); sph(.17,M(0xFFF1D6,.7,.15),(0,-.03,.62),par=e)
        for k in(-1,1): plate([(0,-.1),(k*.2,-.14),(k*.34,.05),(k*.3,.28),(k*.12,.22)],.03,M((0xFFE7B4,0xF6AFC4,0xBFE0FF)[i],.7,.7),(0,.12,.36),bevel=.02,par=e); tube([(k*.05,-.03,.76),(k*.12,-.06,.92)],.012,m['ink'],par=e); sph(.03,m['ink'],(k*.12,-.06,.93),par=e); tube([(k*.07-.03,-.19,.64),(k*.07,-.2,.62),(k*.07+.03,-.19,.64)],.011,m['ink'],par=e)
        if i==0: cyl(.2,.2,.2,M(0xE0607A,.6,.2),(0,-.33,.2),par=e,bevel=.02); cyl(.19,.19,.02,m['cream'],(0,-.33,.31),par=e)
        elif i==1: sph(.15,M(0xC98048,.5,.15),(.03,-.25,.27),par=e,sc=(1,.45,1.25)); tube([(.03,-.27,.4),(.1,-.27,.76)],.022,m['wood'],par=e)
        else: tube([(-.02,-.2,.5),(-.05,-.42,.42)],.02,m['br'],par=e,radii=[1,3.6])
    if s=='on': note(-1.35,-.9,1.7,1.35); note(1.42,-.7,2.05,1.15,0xF9C9DA); note(1.2,-1.05,1.45,.9,0xBFE0FF)
# ---------------------------------------------------------------- the moon clock tower
FACE_Z={1:2.16,2:2.52,3:2.88}
def clock(t=1,s='on'):
    m=mats(); p,d=hue('help',.5); r=.78; z=.2; base(1.16,m); door(m,-r-.05,.42,.66)
    for k in range(t): h=1.05 if k==0 else .36; body(r-.05*min(k,1),r-.08-.02*k,h,(p,d)[k%2],m,z=z,ribs=8); z+=h; tor(r-.04,.055,m['br'],(0,0,z))
    # the head: one big round lantern with the face on it
    z=FACE_Z[t]; lamp(.92,1.5,p,m['br'],(0,.04,z),ribs=10,pw=2.5,cap=False); e=empty((0,0,z),(0,0,26)); 
    cyl(.72,.72,.14,m['br'],(0,-.86,0),par=e,rot=(90,0,0),bevel=.04); cyl(.62,.62,.05,M(0xFFF2D2,.8,1.25,0xFFDC9A),(0,-.93,0),par=e,rot=(90,0,0),bevel=.01)
    for k in range(12): an=TAU*k/12; sph(.05 if k%3 else .075,m['ink'],(.5*math.sin(an),-.96,.5*math.cos(an)),par=e,sc=(1,.4,1))
    face(-.0+.0,0,0,.001); e2=empty((0,-.965,-.02),par=e,sc=1.55)
    for k in(-1,1): sph(.035,M(0xF79C9C,.8,.3),(k*.17,0,-.08),par=e2,sc=(1,.3,1))
    tube([(-.045,0,-.1),(0,0,-.125),(.045,0,-.1)],.012,m['ink'],par=e2)
    zz=z+.72; q=1.12
    for k in range(min(t,2)): lamp(q,.62-.1*k,(d,p)[k],m['br'],(0,.04,zz+.12),ribs=10,pw=1.9); zz+=.42; q*=.62
    e=empty((0,.04,zz+.45),(0,22,20)); plate(moonpts(.34+.04*t,.8,.38),.13,M(0xFFEBB8,.6,1.5,0xFFD27A),bevel=.05,par=e)
    for k in range(t): x=(-1,1,-1)[k]; lamp(.19,.34,m['pale'],m['br'],(x*1.02,(-.55,-.55,.45)[k],.36),ribs=8)
# ---------------------------------------------------------------- the nightmare menagerie
def menagerie(t=1,s='on'):
    m=mats(); p,d=hue('help',.45); r=1.05+.06*t; h=1.1+.05*t; base(1.62,m); body(r,r*.95,h,p,m,y=.42); z=.18+h; top=roofs(r*1.24,z,(d,p),m,t,y=.42)
    for k in(-1,1): body(.3,.27,1.5+.1*t,d,m,x=k*1.22,y=.35,ribs=7); lamp(.42,.42,p,m['br'],(k*1.22,.35,1.78+.1*t),ribs=8,pw=1.9); fin(k*1.22,.35,1.98+.1*t,m,.8)
    # a big friendly nightmare looks out over the door
    plate(archpts(.9,.72),.1,m['br'],(0,.42-r-.0,.62),bevel=.03); plate(archpts(.78,.62),.05,M(0x3A2A7A,.8,.3,0x4A3AA0),(0,.36-r,.66),bevel=.01); monster(0,.34-r,.66,1.15,0xA06AF0,rot=8)
    # nests of lamplight with little ones in them
    n=[(-.72,-.98),(.6,-1.05),(1.32,-.62)][:max(2,t)]
    for i,(x,y) in enumerate(n):
        cyl(.42,.36,.28,m['wood'],(x,y,.3),bevel=.04); tor(.42,.045,m['br'],(x,y,.43)); sph(.38,M(0xF3ECFF,.9,.3),(x,y,.42),sc=(1,1,.3)); monster(x,y,.42,.88,(0x35B5B0,0xF2805A,0xE070B0)[i],rot=10)
        if s=='on': star(x+.1,y-.12,1.36,.15,em=2.4); 
        for k in range(6): an=TAU*k/6+.4; tube([(x+.4*math.cos(an),y+.4*math.sin(an),.42),(x+.36*math.cos(an),y+.36*math.sin(an),.85),(x,y,1.12)],.016,m['br'])
# ---------------------------------------------------------------- the inn
def inn(t=1,s='on'):
    m=mats(); p,d=hue('home',.6); r=1.0; h=1.0; base(1.5,m); z=.18; door(m,.15-r-.05,.5,.74,x=.05)
    for k in range(t):
        body(r,r*.94,h if k==0 else .72,(p,d)[k%2],m,z=z,y=.15); hh=h if k==0 else .72
        for an in((-.62,.62) if k==0 else (-.6,0,.6)): window(m,r*math.sin(an),.15-r*math.cos(an)-.05,z+(.36 if k==0 else .2),.3,.4,rot=an*57,em=1.9 if s=='on' else 1.2)
        z+=hh; tor(r*.98,.055,m['br'],(0,.15,z)); r*=.9
    # the roof is a great blue nightcap
    mt=paper(0x6E7FE8,.45,0x5A6CF0); tor(r*1.14,.17,m['white'],(0,.15,z+.05)); tube([(0,.15,z+.05),(.02,.15,z+.55),(.3,.08,z+1.02),(.86,0,z+.86)],r*.56,mt,radii=[1.95,1.5,.85,.3]); sph(.2,m['white'],(.95,-.02,z+.72)); e=empty((-.12,.15-r*.93,z+.5),(-22,0,8)); face(-.12,.13-r*.95,z+.42,2.1,rot=6)
    for i,(x,y,zz,q) in enumerate(((.75,-.5,z+1.3,.2),(1.0,-.5,z+1.65,.28))):
        for g in([(-1,1),(1,1),(-1,-1),(1,-1)],): tube([(x+q*g[0][0]*.5,y,zz+q*.5),(x+q*.5,y,zz+q*.5)],.03,M(0xF3ECFF,.6,1.2)); tube([(x+q*.5,y,zz+q*.5),(x-q*.5,y,zz-q*.5)],.03,M(0xF3ECFF,.6,1.2)); tube([(x-q*.5,y,zz-q*.5),(x+q*.5,y,zz-q*.5)],.03,M(0xF3ECFF,.6,1.2))
    # bags of the guests, and presents when somebody has slept well
    for i,(x,y,c) in enumerate(((-.95,-.85,0xE0607A),(-1.22,-.5,0x4F84D8))): box(.36,.22,.28,M(c,.7,.12),(x,y,.33),bevel=.05,rot=(0,0,14)); tube([(x-.07,y,.47),(x,y,.55),(x+.07,y,.47)],.02,m['br'])
    if s=='on':
        for i in range(2+t): x,y,zz,c=((.85,-.95,.33,'pink'),(1.18,-.62,.33,'blue'),(.98,-.8,.62,'gold'),(1.25,-.25,.33,'mint'),(.62,-1.2,.3,'lilac'))[i]; box(.3,.3,.28,M(C[c],.6,.35),(x,y,zz),bevel=.03,rot=(0,0,20+15*i)); box(.07,.31,.29,m['cream'],(x,y,zz),bevel=.005,rot=(0,0,20+15*i)); star(x,y,zz+.2,.08,em=1.4)
# ---------------------------------------------------------------- the star pier
def pier(t=1,s='on'):
    m=mats(); p,d=hue('gather',.55); cyl(1.75,1.7,.16,m['ink'],(0,0,.08),bevel=.05); tor(1.72,.05,m['br'],(0,0,.16)); cyl(1.66,1.66,.04,M(0x7FA0F0,.15,.55,0x5C86F0,coat=.8),(0,0,.17),bevel=0)
    for r,x,y in((.24,.98,-.95),(.42,.98,-.95),(.2,-.6,-1.2)): tor(r,.012,M(0xE8F4FF,.3,1.4),(x,y,.2))
    for k in range(9): box(.2,.78,.07,M((0xB9805E,0xC99470,0xA56E50)[k%3],.75),(-1.25+.215*k,.0,.56),bevel=.015,rot=(0,0,0))
    for x in(-1.2,-.4,.4): [tube([(x,yy,.1),(x,yy,.66)],.06,m['wood']) for yy in(-.36,.36)]
    x,y=-.92,.45; r=.52+.03*t; h=.82+.12*t; body(r,r*.92,h,p,m,z=.5,x=x,y=y,ribs=8); z=.5+h; q=r*1.35
    for k in range(min(t,2)): lamp(q,.44-.06*k,(d,p)[k],m['br'],(x,y,z+.12),ribs=8,pw=1.9); z+=.32; q*=.62
    window(m,x+.12,y-r-.02,.82,.28,.36,rot=10); star(x,y,z+.42,.28,em=2)
    bear(.3,.05,.6,.92,0x8FA6EE,0x3F62D8,m,rot=24)
    tube([(.62,-.32,1.05),(1.0,-.62,1.62),(1.3,-.82,1.95)],.025,m['wood'],radii=[1.4,1,.6]); 
    if s=='on': tube([(1.3,-.82,1.95),(1.3,-.85,1.0)],.009,m['cream']); star(1.3,-.9,.75,.36,em=2,rot=16); face(1.3,-1.0,.78,1.15,rot=16)
    else: tube([(1.3,-.82,1.95),(1.0,-.95,.3)],.009,m['cream']); sph(.06,M(0xE0525F,.5,.5),(1.0,-.95,.24))
    for k in range(t): xx,yy=((-1.4,-.62),(1.45,.35),(.5,-1.42))[k]; lamp(.19,.32,m['pale'],m['br'],(xx,yy,.36),ribs=8)
# ---------------------------------------------------------------- the dream mender
def mender(t=1,s='on'):
    m=mats(); r=1.0+.05*t; h=1.1+.05*t; base(1.55,m); body(r,r*.95,h,paper(0xFFE2C0,.55,0xFFC080),m,y=.2); z=.18+h
    # a patchwork roof: every panel its own cloth
    cols=(0xF6AFC4,0x8FC0F2,0xFFB48A,0x9FE0C8,0xC9B2FF,0xFFD98A); q=r*1.32; zz=z
    for k in range(t):
        hh=(.62,.5,.42)[k]; lamp(q,hh,paper(cols[k],.4,cols[k]),m['br'],(0,.2,zz+.2),ribs=12,pw=1.9)
        for i in range(12):
            an0=TAU*i/12+.04; c=paper(cols[(i+2*k)%6],.42,cols[(i+2*k)%6])
            def f(u,v,q=q,hh=hh,an0=an0,zz=zz): an=an0+u*(TAU/12-.08); w=.05+.8*v; b=(1-abs(w)**1.9)**(1/1.9); rr=q*(.42+.58*b)*1.012*(1-.07*(1-abs(math.sin(an*6)))); return (rr*math.cos(an),.2+rr*math.sin(an),zz+.2+w*hh/2*1.03)
            grid(f,6,10,c)
        zz+=(.42,.34,.3)[k]; q*=.62
    # the needle, right through the roof
    e=empty((.35,.1,zz+.35),(12,24,0)); lathe([(0,-1.0),(.05,-.7),(.06,.55),(.05,.75)],M(0xE6EEFF,.2,.35,coat=.8,metal=.5),par=e); tor(.13,.04,M(0xE6EEFF,.2,.35,coat=.8,metal=.5),(0,0,.86),par=e,rot=(90,0,0)); tube([(0,-.0,.86),(.35,-.1,1.05),(.62,-.2,.7),(.5,-.3,.2),(.85,-.4,-.35)],.028,M(0xF58FAA,.6,.8),par=e)
    f=.2-r; plate(archpts(1.12,.92,top=.7),.1,m['br'],(.0,f,.36),bevel=.03); plate(archpts(.98,.82,top=.7),.05,M(0xFFE3B0,.8,1.6,0xFFB860),(.0,f-.07,.4),bevel=.01); box(1.34,.42,.1,m['wood'],(0,f-.24,.62),bevel=.03)
    for k in(-.55,.55): tube([(k,f-.36,.18),(k,f-.36,.6)],.04,m['br'])
    bear(.05,f+.15,.38,.66,0xA4B4F0,None,m,rot=8); cloud(-.38,f-.28,.8,.62,M(0xF6BFD6,.9,.45,0xF58FAA)); cyl(.2,.16,.2,m['wood'],(.42,f-.28,.76),bevel=.03); tor(.2,.025,m['br'],(.42,f-.28,.85))
    if s=='on':
        for k,(dx,rot) in enumerate(((0,0),(-.09,-14),(.1,14),(.02,6))[:2+t]): crystal(.42+dx,f-.28,.8,.62-.08*k,(0x9AD8FF,0xC9B2FF)[k%2],(0,rot,0))
    for k in range(t): x,y=((-1.25,-.6),(1.3,-.5),(-1.35,.35))[k]; e=empty((x,y,.38)); cyl(.2,.2,.05,m['wood'],(0,0,-.17),par=e); cyl(.14,.14,.28,M(cols[k],.7,.35),par=e); cyl(.2,.2,.05,m['wood'],(0,0,.17),par=e)
# ---------------------------------------------------------------- the teahouse
def teahouse(t=1,s='on'):
    m=mats(); p,d=hue('deliver',.55); r=1.02; base(1.6,m); z=.18; door(m,.2-r-.05,.46,.7,x=-.2); 
    for k in range(t):
        hh=.98 if k==0 else .62; body(r,r*.94,hh,(p,d)[k%2],m,z=z,y=.2)
        for an in((.45,) if k==0 else (-.55,0,.55)): window(m,r*math.sin(an),.2-r*math.cos(an)-.05,z+(.36 if k==0 else .16),.3,.36,rot=an*57)
        z+=hh; lamp(r*1.34,.5,(d,p)[k%2],m['br'],(0,.2,z+.1),ribs=12,pw=1.8); z+=.3; r*=.78
    # a teapot of rose paper on top
    s1=.5+.04*t; e=empty((0,.2,z+s1*.72),(0,0,20),sc=s1/.5); tp=paper(0xF6AFC4,.6,0xF58FAA); lamp(.5,.74,tp,m['br'],(0,0,0),ribs=10,par=e,pw=2.1); sph(.07,m['br'],(0,0,.46),par=e)
    tube([(-.44,0,-.1),(-.7,0,.02),(-.82,0,.28)],.09,tp,par=e,radii=[1.4,1,.7]); tube([(.44,0,.2),(.78,0,.2),(.78,0,-.12),(.44,0,-.18)],.055,m['br'],par=e)
    for i in range(4): sph(.08+.035*i,M(0xF3ECFF,.9,.35),(-.62-.05*i+.12*(i%2),-.1,z+s1*1.3+.22*i))
    # tables outside, with somebody at them
    for k in range(min(t,2)): 
        x,y=((.88,-.9),(-1.12,-.62))[k]; cyl(.3,.3,.06,m['cream'],(x,y,.56),bevel=.02); tube([(x,y,.15),(x,y,.55)],.045,m['br']); lathe([(.05,0),(.1,.03),(.11,.13)],M(0xF6AFC4,.4,.4,coat=.5),(x-.06,y-.05,.6)); sleeper(x+.42*(1,-1)[k],y+.12,.62,.95,m,(0x6E58D8,0xE0607A)[k],rot=10); cyl(.2,.24,.36,M((0x8FC0F2,0xFFB48A)[k],.8,.15),(x+.42*(1,-1)[k],y+.12,.36),bevel=.08)
    for k in(-1,1): hang(m,k*1.18,-.5+.2,1.0,.18,.2)
# ---------------------------------------------------------------- the museum
def museum(t=1,s='on'):
    m=mats(); p,d=hue('help',.5); r=1.12+.05*t; wh=M(0xEDE6FF,.6,.15,0xD9CCFF); 
    for k in range(3): cyl(1.72-.12*k,1.72-.12*k,.13,(m['ink'],wh,wh)[k],(0,0,.065+.13*k),bevel=.03)
    tor(1.7,.04,m['br'],(0,0,.13)); body(r-.1,r-.14,1.15,p,m,z=.39,ribs=10); door(m,-r+.03,.52,.8,z=.39); h=1.55
    for k in range(10): an=TAU*k/10+.31; x,y=1.3*math.cos(an),1.3*math.sin(an); cyl(.1,.085,h-.42,wh,(x,y,.39+(h-.42)/2),n=20,bevel=.01); cyl(.14,.14,.07,m['br'],(x,y,h-.03),n=20,bevel=.02); cyl(.14,.14,.07,m['br'],(x,y,.42),n=20,bevel=.02)
    tor(1.32,.09,wh,(0,0,h+.04)); 
    lamp(1.48,.6,d,m['br'],(0,0,h+.24),ribs=14,pw=1.9); z=h+.5
    # a dome of gold glass, bigger with every look
    q=.6+.1*t; cyl(q*1.06,q*1.06,.2,wh,(0,0,z+.06),bevel=.03); lamp(q,q*(1.1+.12*t),M(0xFFDFA0,.35,.95,0xFFC060,coat=.6),m['br'],(0,0,z+.12+q*.45),ribs=12,pw=2.1,cap=True); star(0,0,z+q*(1.0+.12*t)+.45,.24,em=2)
    # treasures between the pillars
    for k,(an,c) in enumerate(((-2.12,'pink'),(-1.02,'blue'),(-2.62,'mint'),(-.5,'peach'))[:2+min(t,2)]):
        x,y=1.36*math.cos(an),1.36*math.sin(an); cyl(.13,.15,.3,m['ink'],(x,y,.52),bevel=.02); mt=M(C[c],.4,1.3,C[c])
        if k%2: star(x,y,.88,.17,em=1.8)
        else: plate(moonpts(.17),.06,mt,(x,y,.88),bevel=.03,rot=(0,0,26))
    for k in range(t-1): x=(-1,1)[k]*1.62; post(m,x,-.75,1.25,.19,-(-1,1)[k])
# ---------------------------------------------------------------- the fairground
def fairground(t=1,s='closed'):
    m=mats(); p,d=hue('fun',.55); base(1.72,m); on=lambda q:s==q
    lit=lambda q:2.6 if on(q) else .7
    # the wheel of lanterns
    W=.95+.1*t; zc=1.42+.12*t; e=empty((-.1,.62,zc),(0,0,22)); fr=m['br']
    for y in(-.11,.11): tor(W,.045,fr,(0,y,0),par=e,rot=(90,0,0),n=90)
    n=8; ph=.2 if on('show1') else 0
    for k in range(n):
        an=TAU*k/n+ph; x,z=W*math.cos(an),W*math.sin(an); tube([(0,0,0),(x,0,z)],.022,fr,par=e); c=(0xF6AFC4,0x8FC0F2,0xFFD98A,0x9FE0C8)[k%4]; lamp(.19,.3,paper(c,1.0 if on('show1') else .5,c),fr,(x,0,z-.2),ribs=6,par=e)
        sph(.05,M(0xFFF3CF,.5,lit('show1')*1.5,0xFFD98A),(x*1.04,-.14,z*1.04),par=e)
    plate(starpts(.24,.12),.08,M(0xFFD66B,.5,1.8 if s!='closed' else .9,0xFFC24A),(0,-.18,0),bevel=.04,par=e)
    for k in(-1,1): tube([(k*.62,-.2,-zc+.2),(0,-.16,0)],.05,m['br'],par=e); tube([(k*.62,.2,-zc+.2),(0,.16,0)],.05,m['br'],par=e)
    # the carousel
    x,y=-.72,-.78; cyl(.68,.68,.16,d,(x,y,.28),bevel=.04); tor(.68,.03,m['br'],(x,y,.36)); cyl(.09,.09,.9,m['br'],(x,y,.78)); lamp(.84,.5,p,m['br'],(x,y,1.34),ribs=12,pw=1.8); fin(x,y,1.58,m,.9)
    for k in range(5): an=TAU*k/5+(.35 if on('show0') else 0)-.9; xx,yy=x+.48*math.cos(an),y+.48*math.sin(an); tube([(xx,yy,.36),(xx,yy,1.2)],.014,m['br']); monster(xx,yy,.42+.1*(k%2)*(on('show0')),.62,(0x35B5B0,0xF2805A,0x5C86F0,0xE070B0,0xF0B040)[k],rot=an*57+90)
    a.bulbs([(x+.84*math.cos(TAU*k/12),y+.84*math.sin(TAU*k/12),1.28) for k in range(12)],.04,em=lit('show0')*1.6)
    # the little coaster
    pts=[(.2,-1.3,.35),(.72,-1.22,.5),(1.1,-.9,1.25+.1*t),(1.36,-.35,1.45+.12*t),(1.3,.2,.95),(.95,-.1,.45),(.75,-.7,.38)]
    rl=M(0xF2689A,.35,.5 if on('show2') else .15,0xF2689A,coat=.4); tube(pts,.035,rl); tube([(a1+.1,b1-.1,c1) for a1,b1,c1 in pts],.035,rl)
    for a1,b1,c1 in pts[1:5]: tube([(a1+.05,b1-.05,.15),(a1+.05,b1-.05,c1)],.028,m['cream'])
    cx=((.45,-1.27,.42),(.72,-1.22,.55)) if not on('show2') else ((1.1,-.92,1.3+.1*t),(1.25,-.62,1.46+.12*t),(1.36,-.35,1.52+.12*t))
    for i,(a1,b1,c1) in enumerate(cx): box(.26,.24,.17,M((0xFFD98A,0x8FC0F2,0xF6AFC4)[i],.4,.35,coat=.5),(a1+.05,b1-.05,c1+.08),bevel=.05,rot=(0,0,40)); monster(a1+.05,b1-.05,c1+.1,.42,(0xA06AF0,0xF2805A,0x35B5B0)[i],rot=14)
    for k in range(t): xx,yy=((-1.5,-.05),(1.55,-.55),(.05,-1.62))[k]; lamp(.17,.3,m['pale'],m['br'],(xx,yy,.34),ribs=8)
# ---------------------------------------------------------------- plots and the scaffold
def plot(kind='star'):
    m=mats(); st=M(0x6B62A8,.9); 
    lathe([(0,.1),(1.35,.1),(1.44,.05),(1.44,0)],M(0x4C4688,.95)); tor(1.4,.04,m['br'],(0,0,.1))
    # paper ground plan pegged out with string and little lamps
    for k in range(6): an=TAU*k/6+.5; x,y=1.26*math.cos(an),1.26*math.sin(an); tube([(x,y,.05),(x,y,.55)],.035,m['wood']); sph(.07,M(0xFFF3CF,.5,2.2,0xFFC56B),(x,y,.6)); an2=an+TAU/6; tube([(x,y,.45),((x+1.26*math.cos(an2))/2,(y+1.26*math.sin(an2))/2,.34),(1.26*math.cos(an2),1.26*math.sin(an2),.45)],.012,m['cream'])
    for k in range(5): box(.95,.15,.09,M((0xB9805E,0xC99470,0xA56E50)[k%3],.75),(-.55+.03*(k%2),.15+.17*(k%3),.17+.1*(k//3)),bevel=.02,rot=(0,0,12))
    for k in range(4): e=empty((.62+.24*(k%2),-.05+.05*k,.24+.2*(k//2))); lamp(.17,.28,paper((0xF6AFC4,0x8FC0F2,0xFFD98A,0x9FE0C8)[k],.4,(0xF6AFC4,0x8FC0F2,0xFFD98A,0x9FE0C8)[k]),m['br'],(.62+.26*(k%2),.1+.1*k,.26+.2*(k//2)),ribs=6)
    tube([(-.02,-.5,.05),(-.02,-.5,.7)],.05,m['wood']); e=empty((-.02,-.54,.98),(0,0,18)); box(.86,.08,.62,m['wood'],par=e,bevel=.05); box(.74,.05,.5,m['cream'],(0,-.04,0),par=e,bevel=.03)
    if kind=='star': plate(starpts(.2,.1),.05,M(0xFFC94D,.5,1.2,0xFFB030),(0,-.09,0),bevel=.03,par=e)
    else: tube([(-.1,-.09,.05),(-.1,-.09,.09)],.03,m['ink'],par=e); tube([(.1,-.09,.05),(.1,-.09,.09)],.03,m['ink'],par=e); tube([(-.13,-.09,-.05),(0,-.09,-.13),(.13,-.09,-.05)],.026,m['ink'],par=e)
def builder(x,y,z,s,rot=20):
    "a builder moth in a yellow hat, hammer in hand"
    e=empty((x,y,z),(0,0,rot),sc=s); sph(.2,M(0x9B6FE0,.7,.2,0x8A62E6),(0,0,.24),par=e,sc=(1,1,1.2)); sph(.18,M(0xFFF1D6,.7,.18),(0,-.03,.58),par=e); w=M(0xFFE7B4,.7,.8,0xFFC870)
    for k in(-1,1): plate([(0,-.1),(k*.2,-.16),(k*.38,.02),(k*.36,.28),(k*.12,.22)],.03,w,(0,.13,.34),bevel=.02,par=e); sph(.032,M(0x2B2350,.3),(k*.075,-.19,.6),par=e); sph(.032,M(0xF79C9C,.8),(k*.12,-.165,.53),par=e)
    lathe([(.24,0),(.19,.02),(.18,.1),(.1,.18),(0,.2)],M(0xFFC94D,.35,.35,0xFFB030,coat=.6),(0,-.03,.66),par=e); tor(.21,.025,M(0xFFC94D,.35,.35,0xFFB030,coat=.6),(0,-.05,.67),par=e)
    h=empty((.27,-.12,.36),(0,38,0),par=e); box(.04,.04,.36,M(0x8A5A48,.7),(0,0,.08),par=h,bevel=.01); box(.2,.08,.1,M(0xC9D2EA,.3,.1,metal=.4),(0,0,.27),par=h,bevel=.02)
def scaffold():
    m=mats(); W,D=1.15,.95; H=2.35
    for x in(-W,W):
        for y in(-D,D): tube([(x,y,0),(x,y,H)],.05,m['br']); sph(.075,m['br'],(x,y,H+.03))
    for z in(.85,1.7):
        for y in(-D,D): tube([(-W,y,z),(W,y,z)],.035,m['wood'])
        for x in(-W,W): tube([(x,-D,z),(x,D,z)],.035,m['wood'])
        for k in range(3): box(2*W+.2,.17,.05,M((0xB9805E,0xC99470,0xA56E50)[k%3],.75),(0,-D+.18*k-.12,z+.04),bevel=.012)
    for y in(-D,): tube([(-W,y,.05),(W,y,.85)],.025,m['br']); tube([(W,y,.9),(-W,y,1.7)],.025,m['br'])
    # a cloth of cream paper hides the surprise
    a.curtain(-W+.05,W-.05,D-.05,.1,H-.1,M(0xF6EBDD,.85,.25,0xFFD9A0),folds=6,gather=0,amp=.05)
    for sx in(-.12,.12): tube([(W+.2+sx,-.6,.02),(W+.05+sx,-.25,1.72)],.028,m['wood'])
    for k in range(6): f=.1+.15*k; tube([(W+.08-.15*f,-.6+.35*f,1.7*f),(W+.32-.15*f,-.6+.35*f,1.7*f)],.02,m['wood'])
    tube([(-W,-D,H),(-.4,-D-.05,H-.18),(.4,-D-.05,H-.18),(W,-D,H)],.012,m['cream'])
    for x,c in((-.75,'pink'),(-.25,'gold'),(.25,'blue'),(.75,'mint')): lamp(.11,.19,paper(C[c],1.3,C[c]),m['br'],(x,-D-.05,H-.3+.1*abs(x)),ribs=6)
    builder(-.35,-D+.05,1.78,1.05); builder(.55,-D+.02,.93,.95,rot=10); cyl(.13,.1,.18,M(0x4F84D8,.5,.1),(.05,-D,1.86),bevel=.02)
SPRITES={}; OPT={}
def add2(n,fn,states,W,**o):
    for t in(1,2,3):
        for s in states:
            k=f'{n}_{t}_{s}'; SPRITES[k]=(fn,dict(t=t,s=s)); OPT[k]=dict(fit=W[t-1],fitkw=dict(t=t,s=states[-1]),**o)
io=('idle','on'); on=('on',); sh=('closed','show0','show1','show2')
add2('theater',theater,sh,(840,900,960),span=6.4,mid=1.6); add2('fountain',fountain,io,(720,760,810)); add2('bakery',bakery,io,(780,810,850),span=6.2,mid=1.6)
add2('bandstand',bandstand,on,(790,840,890),span=6.4,mid=1.6); add2('clock',clock,on,(720,760,800),span=7.6,mid=2.2)
add2('menagerie',menagerie,io,(800,850,900),span=6.4,mid=1.5); add2('inn',inn,io,(780,830,880),span=6.8,mid=1.8); add2('pier',pier,io,(760,780,800),span=6.2,mid=1.4)
add2('mender',mender,io,(800,830,870),span=6.6,mid=1.75); add2('teahouse',teahouse,on,(800,860,900),span=7.0,mid=1.95); add2('museum',museum,on,(800,850,900),span=6.6,mid=1.7)
add2('fairground',fairground,sh,(820,860,900),span=6.6,mid=1.6)
for n,k in(('street_plot','star'),('venue_plot','face')): SPRITES[n]=(plot,dict(kind=k)); OPT[n]=dict(fit=562,span=4.6,mid=.6)
SPRITES['prop_scaffold']=(scaffold,{}); OPT['prop_scaffold']=dict(dir='showpieces',group='prop',fit=715,span=5.2,mid=1.2)
