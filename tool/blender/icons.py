"""Little pictures of what places give and what is on (1.9)."""
from kit import *
from town import mats,star,moth,plane,sleeper,envelope,face,cloud,HUE
from lanterns import paper,lamp
import toybox as a
Z=.55
def stage(col=0xE0607A,scr=0xFFF0C8,em=1.5,open=.12):
    m=mats(); cyl(.74,.8,.14,m['ink'],(0,.05,.07),bevel=.04); tor(.76,.035,m['br'],(0,.05,.14)); e=empty((0,.12,.14),(0,0,26)); plate(archpts(1.24,1.12),.1,m['br'],(0,0,0),bevel=.03,par=e); plate(archpts(1.08,1.03),.06,M(scr,.8,em,0xFFCF82),(0,-.08,.02),bevel=.01,par=e)
    for s in(-1,1): x0,x1=sorted((s*.6,s*open)); a.curtain(x0,x1,-.2,.02,1.02,M(col,.7,.15),folds=2.5,gather=.5,side=s,amp=.035,par=e)
    return m,e
def puppet():
    m,e=stage()
    for x,c in((-.2,0x4F84D8),(.2,0xF2A33A)):
        sph(.15,M(0xFFD9BC,.7),(x,-.32,.62),par=e); cyl(.17,.1,.3,M(c,.8),(x,-.32,.37),par=e); cyl(.15,.01,.2,M(c,.7),(x,-.32,.8),par=e)
        for s in(-1,1): sph(.022,m['ink'],(x+s*.05,-.46,.64),par=e)
def socks():
    m,e=stage(0x3A9C98)
    for x,c,d in((-.22,0xF58A78,1),(.22,0x8FC0F2,-1)):
        mt=M(c,.9); tube([(x,-.3,.05),(x,-.32,.4),(x,-.36,.62),(x+.12*d,-.44,.66)],.12,mt,par=e,radii=[1,1,1.15,1.05]); tor(.115,.025,m['white'],(x,-.31,.3),par=e)
        for s in(-1,1): sph(.045,m['white'],(x+s*.055,-.46,.76),par=e); sph(.022,m['ink'],(x+s*.055,-.5,.765),par=e)
def parade():
    m=mats(); cyl(.8,.86,.12,m['ink'],(0,0,.06),bevel=.04); tor(.82,.035,m['br'],(0,0,.12))
    for i,(x,y,c) in enumerate(((-.5,-.25,0xE0607A),(0,-.05,0xF2A33A),(.48,.15,0x6E58D8))):
        cyl(.18,.12,.34,M(c,.8),(x,y,.29)); sph(.17,M(0xFFD9BC,.7),(x,y,.6)); cyl(.17,.01,.26,M(c,.7),(x,y,.84)); sph(.045,m['white'],(x,y,.98))
        tube([(x+.16,y-.12,.35),(x+.2,y-.14,1.12)],.018,m['br']); plate([(0,0),(.24,-.08),(0,-.17)],.02,M([0xFFD66B,0x8FC0F2,0xF6AFC4][i],.7,.7),(x+.2,y-.14,1.12),bevel=.006,rot=(0,0,20))
def note(x,y,z,s,c=0xFFD66B): mt=M(c,.5,1.6,0xFFC24A); sph(.13*s,mt,(x,y,z),sc=(1.25,.8,.9)); tube([(x+.13*s,y,z),(x+.13*s,y,z+.5*s),(x+.32*s,y,z+.36*s)],.032*s,mt)
def singer(cols,dress,k=1):
    m,e=stage(0x6E40D0); mt=M(dress,.6,.25); lathe([(.02,.04),(.36,.04),(.3,.2),(.15,.42),(.16,.56),(.02,.62)],mt,(0,-.36,0),par=e); sph(.17,M(0xFFD9BC,.7),(0,-.36,.76),par=e); sph(.2,M(0x6B3F2E,.8),(0,-.27,.8),par=e); sph(.09,M(0x6B3F2E,.8),(0,-.27,1.02),par=e); [tube([(q*.07-.03,-.52,.8),(q*.07,-.535,.785),(q*.07+.03,-.52,.8)],.011,m['ink'],par=e) for q in(-1,1)]; sph(.038,M(0x7A2B3A,.6),(0,-.52,.7),par=e); return m
def aria(): singer(None,0xF6AFC4); note(-.75,-.6,.95,.8)
def opera(): singer(None,0xE0607A); note(-.8,-.6,.85,.95); note(.55,-.7,1.05,.8)
def gala():
    singer(None,0xFFD66B); plate(moonpts(.42),.1,M(0xFFEBB8,.6,1.8,0xFFD27A),(-.05,-.2,1.42),bevel=.03,rot=(0,20,26))
    for x,z,s in((-.75,1.1,.16),(.72,1.15,.18),(.62,.7,.11)): star(x,-.4,z,s)
def shadowscr(): return stage(0x6E58D8,0xFFE6B0,2,.34)
def cat():
    m,e=shadowscr(); k=m['ink']; sph(.2,k,(0,-.14,.3),sc=(1,.25,1.2),par=e); sph(.15,k,(0,-.15,.62),sc=(1,.3,.9),par=e)
    for s in(-1,1): plate([(-.06,0),(.06,0),(s*.03,.15)],.05,k,(s*.09,-.15,.7),bevel=.01,par=e)
    tube([(.15,-.15,.16),(.34,-.15,.2),(.36,-.15,.44)],.035,k,par=e)
def nightmare():
    m,e=shadowscr(); k=m['ink']; sph(.27,k,(0,-.14,.42),sc=(1,.25,1),par=e)
    for s in(-1,1): plate([(-.07,0),(.07,0),(s*.1,.2)],.05,k,(s*.15,-.15,.6),bevel=.01,par=e); sph(.05,M(0xFFF3CF,.4,2.6,0xFFE09A),(s*.1,-.22,.47),sc=(1,.4,1),par=e)
    plate(moonpts(.15),.03,k,(.28,-.14,.86),bevel=.01,par=e)
def dance():
    m,e=shadowscr(); k=m['ink']
    for x,s in((-.2,1),(.18,-1)):
        sph(.085,k,(x,-.15,.72),sc=(1,.3,1),par=e); lathe([(.01,.1),(.17,.1),(.06,.42),(.07,.6),(.01,.64)],k,(x,-.15,0),sc=(1,.25,1),par=e) if s<0 else tube([(x,-.15,.6),(x,-.15,.36),(x-.1,-.15,.1)],.075,k,par=e); tube([(x,-.15,.56),(0,-.15,.68)],.03,k,par=e); tube([(x,-.15,.56),(x-.2*s,-.15,.8)],.03,k,par=e)
def pstar(): star(0,0,.62,.62,em=1.5); face(-.03,-.14,.66,1.5)
def drop():
    import math; P=[(max(.001,.42*math.sin(math.pi*t)*math.sin(math.pi*t/2)**1.3*1.12),1.3-1.28*t) for t in (i/24 for i in range(25))]; lathe(P,M(0x7FC4FF,.12,.75,0x5AB0FF,coat=.6)); sph(.07,M(0xFFFFFF,.2,1.5),(-.2,-.26,.62),sc=(.8,.5,1.4)); face(.02,-.44,.42,1.1)
def home():
    m=mats(); p=paper(0xFFCFA0,.9,0xFFB070); cyl(.6,.62,.1,m['ink'],(0,0,.05)); lathe([(.46,.08),(.5,.35),(.45,.72),(.01,.74)],p); tor(.48,.09,m['white'],(0,0,.72)); tube([(0,0,.72),(.03,0,1.0),(.24,0,1.26),(.52,0,1.12)],.24,paper(0x6E58D8,.3,0x6E58D8),radii=[1.8,1.4,.8,.3]); sph(.11,m['white'],(.56,0,1.06))
    plate(archpts(.26,.4),.06,M(0xFFF2D2,.8,1.9,0xFFCF82),(-.04,-.5,.1),bevel=.02,rot=(0,0,10))
def card():
    m=mats(); 
    for (x,y,z,r,c) in((.16,.2,.62,16,0xF6AFC4),(-.05,0,.55,-6,0xFFF1D6)): 
        e=empty((x,y,z),(0,r,26)); box(1.15,.06,.8,M(c,.8,.25),par=e,bevel=.05); box(.24,.02,.28,M(0x8FC0F2,.7,.5),(.36,-.04,.18),par=e,bevel=.01)
        for k in range(3): box(.46,.015,.045,M(0xB9A5C8,.8),(-.26,-.035,.12-.15*k),par=e,bevel=.005)
def pmoth(): moth(0,0,.62,1.55,26,1.0)
def hammer():
    m=mats(); e=empty((0,0,.62),(0,32,26)); cyl(.06,.075,1.1,m['wood'],(0,0,-.12),par=e,bevel=.02); box(.72,.26,.3,M(0xFFD66B,.35,.35,0xFFC24A,coat=.4),(0,0,.42),par=e,bevel=.07); tor(.1,.03,m['br'],(0,0,.24),par=e)
def bowl(cs):
    m=mats(); cyl(.5,.58,.5,m['wood'],(0,0,.27),bevel=.05); tor(.58,.05,m['br'],(0,0,.5)); cyl(.52,.52,.05,M(cs[0],.2,1.3),(0,0,.5),bevel=0)
    a.curtain(-.5,.36,-.1,.62,1.28,M(cs[1],.7,.4),folds=2.5,gather=0,amp=.05); tube([(-.62,-.1,1.29),(.5,-.1,1.29)],.03,m['br']); 
    for x,y,z in((.2,-.3,.62),(-.15,-.35,.6),(.05,-.2,.7)): sph(.06,M(cs[0],.4,1.8),(x,y,z))
def spool():
    m=mats(); 
    for z in(.1,1.05): cyl(.5,.5,.14,m['wood'],(0,0,z),bevel=.04)
    th=M(0xF58A78,.6,.55,0xF2685A)
    for k in range(8): tor(.34,.065,th if k%3 else M(0xFFD9A0,.6,.9,0xFFC070),(0,0,.24+.097*k))
    cyl(.3,.3,.8,th,(0,0,.57)); tube([(.38,-.1,.3),(.62,-.2,.14),(.8,-.3,.05)],.03,th)
def pl(c,e=.3): plane(.05,0,.72,.78,None,(0,-16,24),c,e)
def machine(k):
    m=mats(); p,d=[paper(c,.5,g) for c,g in HUE['weave']]; box(1.15,.8,.16,m['ink'],(0,0,.08),rot=(0,0,26),bevel=.06)
    if k==0: 
        e=empty((0,0,.66),(0,0,26)); lamp(.42,.66,p,m['br'],(0,.02,-.14),ribs=8,par=e); cyl(.3,.3,.16,M(0xFFF1D6,.9,.3),(0,-.46,.02),rot=(90,0,0),par=e); star(0,-.6,.05,.22,rot=0)
        o=empty((0,0,0)); star(-.5,-.4,1.05,.14); star(.45,-.45,1.15,.17)
    if k==1:
        cyl(.3,.3,.62,M(0xBFE4FF,.1,.35,0x9AD0FF,coat=.7),(-.05,-.05,.5),bevel=.08); cyl(.15,.2,.16,M(0xBFE4FF,.1,.35,0x9AD0FF),(-.05,-.05,.88)); cyl(.15,.13,.14,m['wood'],(-.05,-.05,1.02),bevel=.03); star(-.08,-.36,.5,.2); tor(.3,.03,m['br'],(-.05,-.05,.24)); tube([(.55,.3,.1),(.55,.3,1.2),(.3,.15,1.32),(.02,0,1.2)],.06,m['br'])
    if k==2:
        e=empty((0,0,.52),(0,0,26)); box(.78,.62,.62,p,par=e,bevel=.07); r=M(0xFFD66B,.5,.4,0xFFC24A); box(.8,.14,.64,r,par=e,bevel=.02); box(.14,.64,.64,r,par=e,bevel=.02)
        for s in(-1,1): tor(.17,.05,r,(s*.17,0,.42),par=e,rot=(90,0,0),sc=(1.25,.75,1))
        sph(.08,r,(0,0,.36),par=e)
I={'show_puppet':puppet,'show_socks':socks,'show_parade':parade,'show_aria':aria,'show_opera':opera,'show_gala':gala,'show_cat':cat,'show_nightmare':nightmare,'show_shadows':dance,'pick_star':pstar,'pick_drop':drop,'pick_home':home,'pick_card':card,'pick_moth':pmoth,'pick_hammer':hammer,'pick_spool':spool}
SPRITES={k:(f,{}) for k,f in I.items()}
SPRITES['pick_dusk']=(bowl,{'cs':(0x7B5CFF,0xD85CC8)}); SPRITES['pick_dawn']=(bowl,{'cs':(0xFFC24A,0xFF8A5C)})
for n,c in(('white',0xFFF8EC),('pink',0xF6AFC4),('gold',0xFFD66B)): SPRITES['plane_'+n]=(pl,{'c':c})
for k,n in enumerate(('polisher','bottler','ribboner')): SPRITES['machine_'+n]=(machine,{'k':k})
OPT={k:dict(dir='props',span=2.5,mid=.72,shadow=False,ppu=160,group='menu',samples=32) for k in SPRITES}
