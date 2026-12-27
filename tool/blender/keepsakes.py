"""What the folk's favours leave in the world (1.9), two for each of them.
python sprites.py keepsakes 'keep_'; then python3 tool/scenery/make_dart.py"""
from kit import *
from town import mats,star,cloud,face,motes,envelope
from lanterns import paper,lamp
def stone(r,c=0x8A7CC9):
    s=M(c,.9); rnd=random.Random(int(r*100))
    cyl(r,r*1.06,.1,M(0x6E60B0,.95),(0,0,.05),bevel=.04)
    for i in range(11): a=TAU*i/11; sph(.16*r,s,(r*math.cos(a),r*math.sin(a),.07),sc=(1.2,1.2,.7))
def fireflies():
    m=mats(); stone(.62); gl=M(0xCFF3FF,.06,.18,0x8FD8FF,coat=1,trans=.75)
    lathe([(.01,.12),(.42,.12),(.5,.26),(.5,.86),(.36,1.06),(.32,1.14)],gl); tor(.33,.05,m['br'],(0,0,1.12))
    lathe([(.36,1.12),(.3,1.24),(.01,1.3)],M(0xF6AFC4,.9,.12)); tor(.35,.03,M(0xB99CF0,.6,.8,0x8F6BFF),(0,0,1.17))
    rnd=random.Random(4)
    for i in range(13): a=R(-150+300*rnd.random()*.45); sph(rnd.uniform(.035,.07),M(0xFFF3B0,.3,5,0xFFD75A),(.5*math.cos(a),.5*math.sin(a),rnd.uniform(.24,.88)))
    motes(m,[(.62,-.2,1.25),(-.55,-.3,1.4),(.2,-.4,1.6),(-.7,-.1,.7)],r=.05,col=0xFFF3B0,emc=0xFFD75A)
def rainbow():
    m=mats(); cols=(0xF58FA8,0xFFB877,0xFFE58A,0x9BE3B4,0x86C6F5,0xB69CF2)
    for i,c in enumerate(cols):
        R0=1.12-.1*i; tube([(R0*math.cos(math.pi*k/28),0,.3+R0*math.sin(math.pi*k/28)) for k in range(29)],.056,M(c,.45,1.15,c))
    puff=M(0xEFE6FF,.95,.15,0xCDBBFF)
    for s in(-1,1): cloud(s*.86,-.12,.26,.52,puff)
    star(0,-.05,.62,.16,em=2.2); motes(m,[(-.3,-.1,1.6),(.75,-.1,1.42),(1.2,-.1,.95)],r=.045)
def pigeons():
    m=mats(); w=M(0x8B5FBF,.7,.05); stone(.5); cyl(.09,.11,1.1,w,(0,0,.6)); wall=paper(0xFFE9C9,.35,0xFFC47A)
    cyl(.46,.5,.74,wall,(0,0,1.44),bevel=.05); cyl(.6,.6,.08,w,(0,0,1.04)); lathe([(.72,1.78),(.5,2.02),(.2,2.32),(.01,2.42)],M(0x5DA7C9,.8,.08),rib=.02,ribs=12); sph(.09,m['br'],(0,0,2.46))
    for a in(-52,8,66):
        t=R(a-90+26); x,y=.47*math.cos(t),.47*math.sin(t); sph(.15,M(0x3B2A5C,.9),(x*.93,y*.93,1.44),sc=(1,1,1.15))
    b=M(0xF3F0FF,.9,.12); b2=M(0xB9C4F2,.9,.1)
    for x,y,z,s,c in((.34,-.56,1.2,1,b),(-.36,-.42,1.2,.9,b2),(.08,-.62,1.52,.7,b2)):
        sph(.17*s,c,(x,y,z),sc=(1,1.15,.95)); sph(.105*s,c,(x+.05*s,y-.12*s,z+.17*s)); cyl(0.001,.03*s,.08*s,M(0xFFB24A,.6),(x+.07*s,y-.24*s,z+.16*s),rot=(90,0,0)); face(x+.055*s,y-.225*s,z+.18*s,.34*s)
    lamp(.1,.2,paper(0xFFD98A,1.8,0xFFB84A),m['br'],(.66,-.2,1.42))
def lettertree():
    m=mats(); stone(.62); t=M(0x7A5A92,.9,.03)
    tube([(0,0,.05),(.05,0,.6),(-.06,0,1.1),(.04,0,1.5)],.13,t,radii=[1.5,1,.85,.6])
    for a,l,z in((20,.62,1.05),(160,.66,1.15),(80,.5,1.3),(250,.5,1.2),(320,.55,1.35)): q=R(a); tube([(0,0,z),(l*.55*math.cos(q),l*.4*math.sin(q),z+.28),(l*math.cos(q),l*.6*math.sin(q),z+.42)],.055,t,radii=[1.2,1,.5])
    leaf=[M(c,.95,.1,c) for c in(0x8FD3B6,0xA6DDC0,0x7CC3B8)]; rnd=random.Random(8)
    for i in range(15): a=rnd.random()*TAU; r=rnd.uniform(.1,.72); sph(rnd.uniform(.24,.36),leaf[i%3],(r*math.cos(a),r*.6*math.sin(a),1.62+rnd.uniform(-.18,.4)*(1.1-r)))
    for x,y,z,s in((-.5,-.52,1.5,.3),(.02,-.62,1.36,.32),(.5,-.5,1.62,.3),(-.2,-.5,1.86,.28),(.32,-.48,1.98,.25)): envelope(x,y,z,s,m)
    motes(m,[(.85,-.3,1.3),(-.85,-.3,1.8),(0,-.5,2.3)],r=.05)
def nightlight():
    m=mats(); stone(.6,0x6C86C9); b=m['br']; cyl(.3,.38,.16,b,(0,0,.2),bevel=.05); cyl(.05,.05,.35,b,(0,0,.42))
    bell=M(0xC9B8FF,.12,1.5,0xA98BFF,coat=1); lathe([(.01,1.42),(.3,1.36),(.5,1.14),(.56,.9),(.5,.82),(.4,.86)],bell,rib=.03,ribs=10); sph(.2,M(0xFFF3D0,.2,4,0xFFD98A),(0,0,.95))
    for i in range(9): a=TAU*i/9; x,y=.42*math.cos(a),.42*math.sin(a); tube([(x,y,.84),(x*1.12,y*1.12,.66),(x*.92,y*.92,.5),(x*1.1,y*1.1,.3)],.025,M(0xF6C4E4,.5,1,0xF6A0D0))
    face(-.1,-.5,1.08,1); motes(m,[(.62,-.2,1.5),(-.6,-.2,1.2),(.3,-.3,1.75)],r=.05,col=0xD8F4FF,emc=0x9FD8FF)
def library():
    m=mats(); w=M(0x3F6FA0,.7,.05); d=M(0x20385C,.9); stone(.8,0x6C86C9); e=empty((0,0,.1),(0,0,0))
    box(1.3,.42,1.75,w,(0,0,.9),par=e,bevel=.08); 
    for i in range(3): box(1.12,.1,.44,d,(0,-.19,.42+.52*i),par=e,bevel=.02)
    cols=(0xF6AFC4,0xFFD98A,0x9BE3B4,0xB69CF2,0x86C6F5,0xF58FA8); rnd=random.Random(3)
    for r in range(3):
        x=-.5
        while x<.42:
            t=rnd.uniform(.075,.13); h=rnd.uniform(.28,.38); c=rnd.choice(cols); box(t,.2,h,M(c,.7,.25,c),(x+t/2,-.24,.22+.52*r+h/2),par=e,bevel=.015,rot=(0,rnd.choice((0,0,0,9)),0)); x+=t+.015
    sh=M(0xFFD9E6,.6,.3,0xF6AFC4); grid(lambda u,v:(.62*v*math.cos(math.pi*u),-.12,1.86+.55*v*math.sin(math.pi*u)+.02*math.cos(u*math.pi*14)*v),84,8,sh,thick=.12); sph(.1,M(0xFFFFFF,.1,2.5,0xBFE8FF),(0,-.26,1.95))
    lamp(.13,.26,paper(0xFFD98A,2,0xFFB84A),m['br'],(.82,-.2,1.2)); box(.34,.26,.07,M(0xF58FA8,.7,.2),(-.55,-.72,.2),bevel=.02,rot=(0,0,20)); box(.3,.24,.06,M(0xFFF3E0,.8,.2),(-.53,-.72,.27),bevel=.02,rot=(0,0,8))
def chimes():
    m=mats(); w=M(0x7A5A92,.85,.04); stone(.5); tube([(-.5,0,.05),(-.55,0,1.2),(-.3,0,2.05),(.35,0,2.2),(.6,0,1.95)],.085,w,radii=[1.4,1,.9,.8,.5])
    tor(.42,.045,m['br'],(.18,0,1.82)); 
    for i,(a,l,c) in enumerate(((0,.6,0xFFD66B),(72,.42,0xF6AFC4),(144,.75,0x9BE3F0),(216,.5,0xB69CF2),(288,.85,0xFFD66B))):
        q=R(a+15); x,y=.18+.42*math.cos(q),.42*math.sin(q); cyl(.012,.012,l,m['br'],(x,y,1.82-l/2)); plate(starpts(.19,.095),.07,M(c,.3,1.8,c),(x,y-.02,1.82-l-.14),bevel=.04,rot=(0,0,14))
    cyl(.012,.012,.5,m['br'],(.18,0,1.6)); sph(.11,M(0xEAF6FF,.1,1,0xBFE8FF,coat=1),(.18,-.02,1.32)); tube([(.18,0,2.18),(.18,0,1.86)],.015,m['br']); motes(m,[(.85,-.2,1.5),(-.2,-.3,1.1)],r=.045)
def hammock():
    m=mats(); mo=M(0xFFEBB8,.6,1.25,0xFFD27A); plate(moonpts(1.02,.84,.4),.34,mo,(0,.08,1.2),bevel=.12,rot=(0,-52,0))
    c=[0xF6AFC4,0xB69CF2,0x9BD8F0]
    for k in range(3):
        a,b=k/3,(k+1)/3
        grid(lambda u,v,a=a,b=b:(-.72+1.44*u,-.32+.56*(a+(b-a)*v),1.22-.5*math.sin(math.pi*u)+.55*(a+(b-a)*v-.5)**2),40,6,M(c[k],.9,.25,c[k]),thick=.05)
    for s in(-1,1): tube([(s*.72,-.05,1.22),(s*.9,.02,1.55)],.025,m['br'])
    star(.02,-.12,1.0,.3,em=1.6,rot=0); face(.0,-.36,1.0,.8,rot=0); cloud(0,.1,.16,.8,M(0xEFE6FF,.95,.15,0xCDBBFF)); motes(m,[(.95,-.2,1.95),(-.5,-.2,2.1)],r=.05)
def kettle():
    m=mats(); s=M(0xC98A6A,.95)
    for i in range(9): a=TAU*i/9; sph(.17,s,(.5*math.cos(a),.5*math.sin(a),.1),sc=(1.1,1.1,.8))
    for i in range(3): a=TAU*i/3; tube([(.34*math.cos(a),.34*math.sin(a),.12),(-.2*math.cos(a),-.2*math.sin(a),.24)],.07,M(0x7A5A52,.95))
    for x,z,r,c in((0,.34,.24,0xFFB04A),(.12,.3,.16,0xFFD66B),(-.13,.28,.15,0xFF8F5A)): lathe([(.01,0),(r*.8,.06),(r,.18),(r*.5,.4),(.01,.62)],M(c,.4,3,c),(x,-.02,z-.2))
    for a in(30,150,270): q=R(a); tube([(.72*math.cos(q),.72*math.sin(q),.05),(0,0,1.95)],.04,M(0x7A5A92,.8))
    tube([(0,0,1.9),(0,0,1.45)],.018,m['br']); k=M(0x4FB3B0,.3,.2,coat=1)
    lathe([(.01,.78),(.32,.8),(.42,.98),(.36,1.18),(.2,1.28),(.01,1.3)],k); sph(.06,m['br'],(0,0,1.34)); tube([(.34,-.12,.98),(.56,-.2,1.08),(.62,-.22,1.26)],.06,k,radii=[1.3,.9,.7]); tube([(-.26,0,1.2),(-.2,0,1.46),(.2,0,1.46),(.26,0,1.2)],.03,m['br']); plate(moonpts(.13),.04,M(0xFFEBB8,.5,1.4,0xFFD27A),(-.05,-.42,1.02),bevel=.015)
    for x,y,z,r in((.7,-.24,1.5,.09),(.78,-.24,1.72,.12),(.7,-.24,1.98,.1)): sph(r,M(0xFFFFFF,1,.35,0xFFE9D0),(x,y,z))
    for x,y,c in((-.72,-.42,0xF6AFC4),(-.5,-.66,0xFFD98A)): lathe([(.01,.02),(.09,.02),(.12,.2),(.1,.2),(.08,.06)],M(c,.4,.2,c),(x,y,.02))
def bed():
    m=mats(); w=M(0x8B5FBF,.7,.06)
    for s in(-1,1):
        for y in(-.42,.42): cyl(.055,.07,.4,w,(s*.78,y,.2)); 
    box(1.7,.98,.2,w,(0,0,.4),bevel=.07); plate(archpts(.98,.5,top=1.0),.1,w,(-.84,0,.42),bevel=.04,rot=(0,0,90)); box(1.56,.86,.2,M(0xFFF3E0,.95,.12),(0,0,.56),bevel=.09)
    f=M(0xE0A46A,.95,.06); sph(.33,f,(.02,0,.84),sc=(1.55,1,.85)); sph(.2,f,(.02,.0,1.12),sc=(1.1,.9,1)); tube([(-.42,-.05,.86),(-.58,-.1,.98),(-.6,-.12,1.0)],.1,f); sph(.17,f,(-.6,-.16,.98),sc=(1.05,1.25,.9)); face(-.6,-.37,.99,.55,rot=8)
    for s in(-1,1): sph(.05,f,(-.6+s*.12,-.08,1.14),sc=(.8,.6,1.2))
    c=(0xB99CF0,0xF6AFC4,0xFFE09A,0x9BD8F0)
    for k in range(5):
        a=.26*k-.22; grid(lambda u,v,a=a:(a+.265*v,-.62+1.24*u,.64+.52*max(0,math.sin(math.pi*u))**.55*(1 if a+.265*v<.62 else .8)-(.3 if u in(0,1) else 0)),30,4,M(c[k%4],.95,.22,c[k%4]),thick=.05)
    lathe([(.17,0),(.13,.12),(.06,.28),(.01,.34)],M(0x5B3F9E,.9,.1),(-.6,-.13,1.08),rot=(0,-18,0)); star(-.72,-.2,1.42,.07); lamp(.12,.24,paper(0xFFD98A,2,0xFFB84A),m['br'],(.98,-.4,.62)); cyl(.03,.03,.5,m['br'],(.98,-.4,.25))
K=dict(dir='islands',span=3.4,mid=1.05,shadow=True,ppu=130,group='islands',samples=32,size=1)
SPRITES={'keep_'+n:(f,{}) for n,f in dict(fireflies=fireflies,rainbow=rainbow,pigeons=pigeons,letter_tree=lettertree,nightlight=nightlight,library=library,chimes=chimes,hammock=hammock,kettle=kettle,bed=bed).items()}
OPT={n:K for n in SPRITES}
