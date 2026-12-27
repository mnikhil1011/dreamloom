"""The three buildings everything flows through, in seven looks each
(levels 1, 10, 25, 50, 100, 200, 300): wood, stone, painted, brass, gold,
moon-silver, crowned. Wheels are made with turn(): the game spins them."""
from town import *
def trim(t): return [M(0x9A6848,.7),M(0xA59CD0,.8),M(0xFFF1D6,.6,.12,0xFFE0B0),M(BRASS,.32,coat=.4,metal=.35),M(0xFFC94D,.25,.12,0xFFB030,coat=.6,metal=.45),M(0xDDE6FA,.22,.18,0xBFD0FF,coat=.7,metal=.4),M(0xFFD257,.2,.2,0xFFB030,coat=.8,metal=.5)][t-1]
def look(t):
    m=mats(); m['br']=trim(t)
    if t==1: m['ink']=M(0x5B4A7E,.8)
    if t==6: m['ink']=M(0x3A3F7A,.4,coat=.5)
    return m
def crown(x,y,z,r,par=None):
    g=M(0xFFD257,.2,.35,0xFFB030,coat=.8,metal=.4); n=8; tor(r,.07,g,(x,y,z),par=par); tor(r*1.02,.045,g,(x,y,z+.2),par=par)
    for k in range(n):
        a=TAU*k/n; px,py=x+r*math.cos(a),y+r*math.sin(a); cyl(.13,.02,.42,g,(px,py,z+.34),n=16,bevel=.01,par=par); sph(.065,M([0xF58FAA,0x9AD8FF][k%2],.2,1.5,[0xF58FAA,0x9AD8FF][k%2],coat=.8),(px,py,z+.58),par=par)
def starring(r,z,n=9,y=0,tilt=9):
    e=empty((0,y,z),(tilt,-tilt,0)); tor(r,.018,M(0xDDE6FA,.3,1.2,0xBFD0FF),par=e,n=96)
    for k in range(n):
        a=TAU*k/n+.2; plate(starpts(.13,.065),.035,M(0xFFF0B8,.4,2.4,0xFFD070),(r*math.cos(a),r*math.sin(a),0),bevel=.02,par=e,rot=(0,0,26))
def pinwheel(e,r,m,mat,n=6):
    tor(r,.055*r/.4,m['br'],par=e,rot=(90,0,0),n=56); sph(.15*r/.4*.55,m['br'],(0,-.03,0),par=e)
    for k in range(n): a=TAU*k/n; tube([(0,0,0),(r*math.cos(a),0,r*math.sin(a))],.026*r/.4,m['br'],par=e); sph(.07*r/.4,mat,(r*math.cos(a),-.03,r*math.sin(a)),par=e)
def crystal(x,y,z,s,c=0x9AD8FF,rot=(0,0,0)):
    e=empty((x,y,z),rot,sc=s); cyl(.13,.17,.5,M(c,.12,1.0,c,coat=.8),(0,0,.25),n=6,bevel=.02,par=e); cyl(.17,.01,.26,M(c,.12,1.2,c,coat=.8),(0,0,.63),n=6,bevel=.01,par=e)
# ---------------------------------------------------------------- the Moon Well
def well(t=1):
    m=look(t); r=.78+.075*t; base(r+.16,m); hue1,hue2=hue('gather',.6)
    w=M(0xD6EFFF,.2,2.0,0x9AD8FF); h=.72+.06*t
    lamp(r,h,hue1,m['br'],(0,0,.2+h/2),ribs=10 if t<4 else 12,pw=2.6,cap=False); z=.2+h
    tor(r*.7,.085,m['br'],(0,0,z)); cyl(r*.67,r*.67,.06,w,(0,0,z-.01),bevel=0)
    if t<=2:
        # two posts, a little roof, a bucket
        for s in(-1,1): tube([(s*r*.82,0,.3),(s*r*.82,0,z+.95)],.06,m['br'])
        tube([(-r*.82,0,z+.72),(r*.95,0,z+.72)],.045,m['br']); lamp(r*.98,.5,hue2,m['br'],(0,0,z+1.18),ribs=10,pw=1.9)
        if t==2: lamp(r*.55,.4,hue1,m['br'],(0,0,z+1.52),ribs=8,pw=2); fin(0,0,z+1.72,m,1)
        else: fin(0,0,z+1.4,m,1)
        tube([(0,-.05,z+.72),(0,-.05,z+.46)],.016,m['cream']); cyl(.15,.2,.27,m['wood'],(0,-.05,z+.32),bevel=.02); sph(.17,w,(0,-.05,z+.44),sc=(1,1,.5))
    else:
        # the moon hangs over it, bigger with each look
        q=.42+.075*(t-3); H=z+1.35+.2*(t-3); s=.8+.12*(t-3)
        tube([(r*.95,.25,.1),(r*1.16,.28,z+.35),(r*1.02,.2,H-.35),(r*.4,.1,H+.12),(-.1,0,H+.05),(-.22,0,H-.16)],.07,m['br'],radii=[1.6,1.2,1,.9,.75,.6])
        e=empty((-.2,0,H-.22-q),(0,28,12)); plate(moonpts(q,.8,.38),.2,M(0xFFEBB8,.6,.95,0xFFD27A),bevel=.08,par=e)
        if t>=5: star(-.2+q*.55,-.12,H-.22-q*1.02,.16,em=2.6)
        light('POINT',(-.4,-.8,H-.4-q),30,0xFFD28A,.4)
    if t>=4:
        # a second bowl: it runs over
        for k in range(8):
            a=TAU*k/8+.2; tube([(r*.62*math.cos(a),r*.62*math.sin(a),z+.02),(r*1.02*math.cos(a),r*1.02*math.sin(a),z-.12),(r*1.12*math.cos(a),r*1.12*math.sin(a),.24)],.035,M(0xD6EFFF,.2,1.5,0x9AD8FF),radii=[1,1,.6])
        tor(r*1.14,.05,w,(0,0,.22))
    if t>=5:
        for i,(a,s) in enumerate(((3.6,1),(3.95,.7),(5.7,.95),(5.35,.65),(2.9,.8))): crystal((r+.16)*math.cos(a),(r+.16)*math.sin(a),.1,s*.95,(0x9AD8FF,0xC9B2FF)[i%2],(8*math.sin(i),8*math.cos(i),0))
    if t>=6: starring(r*1.32,z+.34)
    if t>=7: crown(0,0,z+.02,r*.8)
    # lantern pails that go down for the light
    if t>=2:
        for (x,y,s) in((-.8,-.8,.2),(.55,-1.0,.17),(-1.05,-.2,.18))[:min(3,t-1)]:
            k=(r+.2)/1.13; lamp(s,s*1.7,m['pale'],m['br'],(x*k,y*k,.3),ribs=8)
    motes(m,[(.32*math.sin(i*2.1),-.1+.25*math.cos(i*1.7),z+.16+.12*i) for i in range(2+t//2)],.04)
    e=turn((r*.95,-r*.62,z-.02),1); pinwheel(e,.25+.022*t,m,M(0xFFE7B4,.5,1.2,0xFFC56B))
# ---------------------------------------------------------------- the looms
def spool(x,y,z,s,m,c,rot=(0,0,0),par=None):
    e=empty((x,y,z),rot,sc=s,par=par); d=M(0xFFE7C0,.6,.2,0xFFD9A0)
    for k in(-1,1): cyl(.3,.3,.08,m['wood'],(0,0,k*.28),bevel=.03,par=e)
    cyl(.2,.2,.5,c,par=e,bevel=0)
    for k in range(6): tor(.2,.05,c if k%3 else d,(0,0,-.2+.08*k),par=e,n=40,m=10)
def window(m,x,y,z,w=.26,h=.36,rot=0,em=1.9):
    e=empty((x,y,z),(0,0,rot)); plate(archpts(w+.09,h+.06),.05,m['br'],(0,.02,-.03),bevel=.015,par=e); plate(archpts(w,h),.05,M(0xFFF2D2,.8,em,0xFFCF82),(0,-.03,0),bevel=.01,par=e)
def loom(t=1):
    m=look(t); p,d=hue('weave',.5); r=.78+.05*t; base(r+.3,m); own=tint(0xEDE8F2,.32,0xF4F0FF); own2=tint(0xF6F2FA,.42,0xF8F4FF)
    h=.78+.03*t; body(r,r*.95,h,p,m); z=.18+h; door(m,-r-.03,.42,.62,x=-.12)
    if t>=2:
        tor(r*1.0,.06,m['br'],(0,0,z)); r2=r*.86; h2=.56+.04*t; body(r2,r2*.95,h2,d if t<5 else p,m,z=z); 
        for a in(-.34,.38): window(m,r2*math.sin(a),-r2*math.cos(a)-.04,z+.12,.24,.34,rot=-R(0)+a*57)
        z+=h2; R1=r2
    else: R1=r; window(m,.42*r,-.88*r-.05,.55,.24,.3,rot=26)
    if t>=4:
        # a third storey
        r3=R1*.84; h3=.46+.03*t; tor(R1*.98,.055,m['br'],(0,0,z)); body(r3,r3*.94,h3,p,m,z=z)
        for a in(-.1,.55): window(m,r3*math.sin(a),-r3*math.cos(a)-.04,z+.1,.2,.28,rot=a*57)
        z+=h3; R1=r3
    # the lantern roof carries the loom's own colour
    lamp(R1*1.32,.6,own,m['br'],(0,0,z+.18),ribs=10,pw=1.9); zz=z+.46
    if t>=3: lamp(R1*.78,.46,own2,m['br'],(0,0,z+.62),ribs=10,pw=2); zz=z+.84
    if t>=3:
        # a side house for the thread
        x,y=r*1.02,.32; ra=.42+.02*t; ha=.62+.05*t; body(ra,ra*.94,ha,d,m,x=x,y=y,ribs=8); lamp(ra*1.3,.4,own,m['br'],(x,y,.18+ha+.12),ribs=8,pw=1.9); window(m,x,y-ra-.04,.5,.2,.28,rot=14); fin(x,y,.18+ha+.32,m,.8)
    th=M(0xFFB3A6,.55,.6,0xF58A78)
    # one big spool on top says what is made here
    if t<7: spool(0,0,zz+.28,.62+.03*t,m,th,(0,0,0))
    if t>=5:
        x,y=-r*.98,.4; ra=.32; body(ra,ra*.9,1.35+.12*t,p,m,x=x,y=y,ribs=8); lamp(ra*1.35,.38,own,m['br'],(x,y,.18+1.45+.12*t),ribs=8,pw=1.9); fin(x,y,.18+1.62+.12*t,m,1,t>=6); window(m,x-.05,y-ra-.04,1.2,.17,.3,rot=-8)
    if t>=6: starring(R1*1.75,z+.26)
    if t>=7: crown(0,0,zz-.02,R1*.62); spool(0,0,zz+.42,.72,m,th)
    if t>=2: spool(-r*.98,-.78,.32,.42,m,M(0x9AC8F8,.6,.35,0x6FA8E8)); 
    if t>=3: hang(m,-r*.62,-r*.92,z-.42 if t<4 else 1.55,.15,.16)
    if t>=4: spool(-r*.62,-1.12,.3,.36,m,M(0xFFD98A,.6,.35,0xFFC24A))
    e=turn((r*.7,-r*.86,.52+.035*t),1); w=.31+.035*t; pinwheel(e,w,m,th,8)
# ---------------------------------------------------------------- the Dream Post
def post_(t=1):
    m=look(t); p,d=hue('deliver',.55); r=.68+.05*t; base(r+.34,m); h=.78+.05*t
    body(r,r*.95,h,p,m); z=.18+h; door(m,-r-.03,.4,.62,x=-.16)
    # the counter with its flap of light
    window(m,r*.55,-r*.84-.03,.52,.32,.32,rot=30); box(.44,.2,.05,m['br'],(r*.6,-r*.95,.5),rot=(0,0,30),bevel=.02)
    R1=r
    if t>=3:
        r2=r*.82; h2=.55+.04*t; tor(r,.06,m['br'],(0,0,z)); body(r2,r2*.94,h2,d,m,z=z)
        for a in(-.35,.35): window(m,r2*math.sin(a),-r2*math.cos(a)-.04,z+.14,.22,.3,rot=a*57)
        z+=h2; R1=r2
    lamp(R1*1.32,.56,d if t<3 else p,m['br'],(0,0,z+.17),ribs=10,pw=1.9); zz=z+.42
    if t>=2: lamp(R1*.76,.42,p if t<3 else d,m['br'],(0,0,z+.56),ribs=10,pw=2); zz=z+.78
    if t<4: tube([(0,0,zz-.05),(0,0,zz+.1)],.035,m['br']); envelope(0,-.08,zz+.36,.74+.06*t,m,(10,-8,26))
    else:
        # letters go up by balloon
        R=.72+.07*(t-4); B=zz+1.0+R*.9
        lamp(R,R*1.75,p if t!=6 else hue('gather',.7)[0],m['br'],(0,0,B),ribs=12,pw=2.1); tor(R*.66,.05,m['br'],(0,0,B-R*.62))
        for k in range(4): a=TAU*k/4+.6; tube([(R*.6*math.cos(a),R*.6*math.sin(a),B-R*.66),(.2*math.cos(a),.2*math.sin(a),zz+.36)],.014,m['cream'])
        cyl(.25,.22,.26,m['wood'],(0,0,zz+.24),bevel=.05); tor(.25,.03,m['br'],(0,0,zz+.36))
        for i in range(3): box(.2,.02,.14,m['cream'],(-.1+.1*i,-.06,zz+.42+.03*i),rot=(0,15*i-15,26),bevel=.01)
        envelope(0,-R*.98,B,.62+.05*(t-4),m,(4,-6,20))
        if t>=7: crown(0,0,B+R*.8,R*.34)
    # the chute that parcels slide down
    if t>=3:
        pts=[(-r*.62,-.2,z-.12),(-r*1.25,-.4,z-.35),(-r*1.4,-.62,.85),(-r*1.32,-.95,.42)]; tube(pts,.13,m['br']); e=empty((-r*1.32,-1.02,.36)); 
        box(.3,.26,.22,M(0xD9A074,.7,.15),(-r*1.32,-1.12,.22),rot=(0,0,18),bevel=.03); box(.05,.28,.23,m['cream'],(-r*1.32,-1.12,.22),rot=(0,0,18),bevel=.01)
    if t>=2:
        x,y=r*1.05,-.72; cyl(.17,.17,.36,M(0xE0525F,.5,.12),(x,y,.36),bevel=.04); sph(.17,M(0xE0525F,.5,.12),(x,y,.54),sc=(1,1,.6)); box(.18,.05,.04,m['ink'],(x+.04,y-.15,.46),rot=(0,0,26),bevel=.01)
    if t>=5:
        for s in(-1,1): x,y=s*r*1.12,.38; ra=.36; body(ra,ra*.92,.8+.05*t,d,m,x=x,y=y,ribs=8); lamp(ra*1.32,.38,p,m['br'],(x,y,.18+.92+.05*t),ribs=8,pw=1.9); fin(x,y,1.27+.05*t,m,.9); window(m,x,y-ra-.04,.55,.18,.28)
    if t>=6: starring(R1*1.72,z+.28)
    if t>=2: hang(m,r*.86,-r*.6,.18+h-.1,.15,.14)
SPRITES={}; OPT={}
_f=dict(dir='showpieces',group='showpiece')
for t in range(1,8):
    SPRITES[f'moon_well_t{t}']=(well,dict(t=t)); OPT[f'moon_well_t{t}']=dict(_f,wheel='crank',span=5.0+.15*t,mid=1.25+.08*t)
    SPRITES[f'loom_workshop_t{t}']=(loom,dict(t=t)); OPT[f'loom_workshop_t{t}']=dict(_f,wheel='wheel',span=4.8+.3*t,mid=1.2+.16*t)
    SPRITES[f'dream_post_t{t}']=(post_,dict(t=t)); OPT[f'dream_post_t{t}']=dict(_f,span=4.8+(.75*(t-3) if t>3 else 0)+.2*t,mid=1.2+.1*t+(.75 if t>3 else 0)+.04*max(0,t-4))
# as big as the map shows them (town_map.dart: tierBaseWidth, tierGrowth)
for b,w in(('moon_well',560),('loom_workshop',540),('dream_post',580)):
    for t in range(1,8): OPT[f'{b}_t{t}']['fit']=w*(1+.12*(t-1))
