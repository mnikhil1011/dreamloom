"""Nib (1.9), the lonely little nightmare: worried, then happy.
python sprites.py nib nib; then python3 tool/scenery/make_dart.py"""
from kit import *
from town import mats,motes
def nib(happy=False):
    m=mats(); rnd=random.Random(12); fur=[M(c,.95,.1,0x6A4FC8) for c in(0x4B3A96,0x5A47AC,0x43338A)]
    sph(.62,fur[0],(0,0,.78),sc=(1.05,.95,.98))
    # tufts all over, longer on top
    for i in range(70):
        z=rnd.uniform(-.75,1); a=rnd.random()*TAU; q=math.sqrt(1-z*z); x,y=q*math.cos(a),q*math.sin(a)
        if y<-.45 and -.35<z<.6: continue
        sph(rnd.uniform(.13,.2),fur[i%3],(x*.6,y*.54,.78+z*.57),sc=(1,1,.9))
    # the lighter face
    face=M(0x9C86E0,.85,.16,0x8A74E0); sph(.5,face,(0,-.2,.76),sc=(1.02,.9,.86))
    # soft little horns
    for s in(-1,1): tube([(s*.3,-.02,1.28),(s*.42,-.03,1.48),(s*.36,-.05,1.64)],.085,M(0xFFE3B0,.6,.35,0xFFC87A),radii=[1.25,.85,.3])
    # big shy eyes, looking up
    w=M(0xFFFFFF,.15,.5,0xFFFFFF); p=M(0x2A1D5C,.12,.02,coat=1); g=M(0xFFFFFF,.1,2.5,0xFFFFFF); line=M(0x2A1D5C,.6)
    for s in(-1,1):
        if happy: tube([(s*.2-.11,-.635,.8),(s*.2-.05,-.655,.875),(s*.2+.05,-.655,.875),(s*.2+.11,-.635,.8)],.026,line)
        else:
            sph(.15,w,(s*.2,-.56,.83),sc=(.95,.5,1.12)); sph(.098,p,(s*.185,-.625,.86),sc=(1,.4,1.1)); sph(.036,g,(s*.185-.035,-.67,.905)); sph(.018,g,(s*.185+.035,-.665,.82))
            tube([(s*.11,-.62,1.075),(s*.21,-.61,1.045),(s*.31,-.57,.985)],.022,line)
        sph(.065,M(0xFF9CBE,.9,.25,0xFF8FB8),(s*.37,-.52,.67),sc=(1.2,.4,.75))
    if happy: tube([(-.09,-.645,.69),(0,-.65,.62),(.09,-.645,.69)],.024,line)
    else: tube([(-.06,-.645,.635),(-.02,-.65,.66),(.03,-.65,.65),(.07,-.645,.625)],.02,line)
    # one small fang
    cyl(.026,.003,.07,w,(.05,-.655,.63 if not happy else .615),bevel=.004,rot=(180,0,0)) if not happy else cyl(.026,.003,.07,w,(.055,-.655,.62),bevel=.004,rot=(180,0,0))
    for s in(-1,1): sph(.15,fur[1],(s*.24,-.2,.13),sc=(1.15,1.35,.75))
    # a thread it could not leave alone
    cols=(0xB99CF0,0xF6AFC4,0xFFE09A); t=M(cols[1],.5,1.1,cols[1]); y=M(cols[2],.5,1.1,cols[2])
    if happy:
        for s in(-1,1): sph(.12,fur[2],(s*.68,-.2,1.0),sc=(.9,.9,1.3))
        lathe([(.01,.0),(.3,.0),(.33,.05),(.3,.1),(.01,.1)],t,(0,0,1.36)); sph(.09,y,(0,0,1.5))
    else:
        for s in(-1,1): sph(.115,fur[2],(s*.17,-.62,.42),sc=(1.1,.9,.9))
        for k in range(4): tor(.13+.012*(k%2),.028,(t,y)[k%2],(0,-.72,.4),rot=(20+37*k,30*k,0))
        tube([(.1,-.8,.32),(.35,-.95,.12),(.7,-.8,.04),(.95,-1.0,.05),(1.2,-.85,.04)],.026,t)
    motes(m,[(.85,-.1,1.35),(-.85,-.1,1.15)] if happy else [(-.85,-.1,1.3)],r=.04)
K=dict(dir='islands',span=3.0,mid=.85,az=0,shadow=True,ppu=170,group='islands',samples=40,size=1)
SPRITES={'nib':(nib,{}),'nib_happy':(nib,{'happy':True})}
OPT={n:K for n in SPRITES}
