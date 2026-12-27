from kit import *
import toybox as a
rnd=random.Random(7)
def shingles(prof,cols,loc,rows,bend,w=.25,seed=1,par=None):
    "rows of thick round-ended tiles on a turned roof; prof(t)->(radius,z), bend(z)->(dx,dy)"
    rr=random.Random(seed)
    for i in range(rows):
        t=i/rows; r,z=prof(t); r2,z2=prof(min(1,t+1/rows)); 
        n=max(5,int(TAU*r/w)); L=math.hypot(r-r2,z2-z)*1.75+.03; sl=math.degrees(math.atan2(z2-z,r-r2))
        for k in range(n):
            an=TAU*(k+(i%2)*.5)/n+rr.uniform(-.03,.03); b=bend(z)
            e=empty((loc[0]+b[0]+r*math.cos(an),loc[1]+b[1]+r*math.sin(an),loc[2]+z),(0,0,math.degrees(an)),par)
            box(.075,min(w,TAU*r/n)*1.02,L,M(rr.choice(cols),.75),(-.0,0,L*.32),bevel=.032,seg=3,rot=(rr.uniform(-4,4),-(90-sl)+11+rr.uniform(-3,3),0),par=e)
def mush(x,y,s,col=0xE77A6B):
    cyl(.07*s,.05*s,.26*s,M(0xFFF1DC,.7),(x,y,.12*s),bevel=.02); lathe([(0,.42*s),(.1*s,.4*s),(.19*s,.31*s),(.22*s,.22*s),(.18*s,.2*s),(0,.22*s)],M(col,.55,coat=.2),(x,y,0))
    for k in range(5): an=k*1.3; sph(.03*s,M(0xFFF8EC,.6),(x+.12*s*math.cos(an),y+.12*s*math.sin(an),.365*s),sc=(1,1,.6))
WOOD,WOOD2,WOOD3=0xA8693F,0x8A5233,0xC98A5A
def plank(p,q,w,d,mat):
    p,q=Vector(p),Vector(q); v=q-p; o=box(w,d,v.length+.04,mat,(p+q)/2,bevel=.045); o.rotation_euler=v.to_track_quat('Z','Y').to_euler(); return o
def well():
    ground('c'); st=[0x7FA9DC,0x94B9E6,0x6C93CB,0xA9C6EC]
    r=random.Random(3)
    for row in range(4):
        n=13-(row%2)
        for i in range(n):
            an=TAU*(i+.5*(row%2))/n+r.uniform(-.05,.05); q=1.12-.05*row+r.uniform(-.03,.03)
            box(TAU*q/n*r.uniform(.86,1.04),.36,.29*r.uniform(.85,1.1),M(r.choice(st),.85),(q*math.cos(an),q*math.sin(an),.15+.25*row),bevel=.1,seg=4,rot=(r.uniform(-6,6),r.uniform(-7,7),math.degrees(an)+90))
    cyl(1.0,1.0,.1,M(0x9FD8FF,.15,1.6,0x6FC4FF),(0,0,.86),bevel=0); light('POINT',(0,0,1.3),22,0x7CCBFF,.4)
    w,w2=M(WOOD,.75),M(WOOD2,.75)
    plank((-1.08,0,.1),(-.92,0,2.62),.24,.24,w); plank((1.1,0,.1),(1.12,0,2.6),.26,.24,w2); plank((-1.3,0,2.24),(1.42,0,2.34),.2,.2,w)
    plank((-1.0,0,1.5),(-.55,0,2.0),.12,.12,w2); plank((1.1,0,1.5),(.68,0,2.03),.12,.12,w)
    # rope drum and rope
    o=cyl(.17,.17,.9,M(0xE8C48A,.9),(.0,0,2.02),rot=(0,88,0)); 
    for i in range(7): tor(.18,.035,M(0xD8AC6E,.9),(-.3+.1*i,0,2.015+.004*i),rot=(0,88,0),m=8)
    # a tall crooked hat of blue tiles
    prof=lambda t:(1.45*(1-t)**1.25+.05,2.42+1.95*t**.92); bend=lambda z:(.62*max(0,(z-2.8)/1.6)**2.2,0)
    lathe([(max(.0,prof(t/12)[0]-.09),prof(t/12)[1]-.02) for t in range(8)],M(0x3F63A6,.8))
    shingles(prof,[0x5C8FDB,0x6FA8E8,0x4F7FCB,0x7FB6F0],(0,0,0),11,bend,seed=2)
    tip=(bend(4.4)[0]+.02,0,4.32)
    tube([tip,(tip[0]+.22,0,4.4),(tip[0]+.42,0,4.24)],.035,w2); tube([(tip[0]+.42,0,4.24),(tip[0]+.42,0,4.07)],.012,w2)
    plate(moonpts(.27),.1,M(0xFFE9B0,.4,.75,0xFFD98A),(tip[0]+.42,0,3.79),bevel=.04,rot=(0,25,0))
    # the giant bucket, brim full of moonlight
    b=empty((-.3,-1.0,1.42),(12,-12,0)); n=14
    for i in range(n):
        an=TAU*i/n; e=empty((0,0,0),(0,0,math.degrees(an)),b); box(.09,.235,.82,M([WOOD3,0xB87848,0xD69A68][i%3],.7),(.5,0,0),bevel=.035,rot=(0,9,0),par=e)
    for z,q in((-.24,.515),(.24,.595)): tor(q,.045,M(0xD9A441,.35,coat=.3,metal=.3),(0,0,z),par=b)
    a.moon_ball(.5,(0,0,.28),em=.8,par=b)
    tube([(-.56,0,.3),(-.42,0,.85),(0,0,1.05),(.42,0,.85),(.56,0,.3)],.03,M(0xD9A441,.35,metal=.3),par=b); light('POINT',(-.3,-1.6,2.1),22,0xFFE2A0,.3)
    mush(1.35,-.85,1.3); mush(1.62,-.62,.85); mush(-1.6,-.45,1.0,0xF4B6C8)
def theater():
    ground('c'); w,w2,w3=M(WOOD,.75),M(WOOD2,.75),M(WOOD3,.75); r=random.Random(5); g=M(0xD9A441,.35,coat=.3,metal=.3)
    # a stage of planks on stones
    for i in range(9): sph(.24,M(r.choice([0xB3A6CF,0xC8BCE0,0x9C8FBE]),.9),(-1.35+.34*i,-1.02,.12),sc=(1,.8,.75))
    for i in range(10): box(.31,1.35,.12,[w,w3,w2][i%3],(-1.45+.322*i,-.42,.36+r.uniform(-.015,.015)),bevel=.03,rot=(0,0,r.uniform(-1.5,1.5)))
    # back wall and leaning side walls in rose plaster
    ro,ro2=M(0xF4B6C8,.85),M(0xE79AB4,.85)
    box(2.5,1.2,2.0,ro,(0,.62,1.3),bevel=.12); 
    for s in(-1,1):
        plank((s*1.28,-.25,.35),(s*1.45,-.25,2.35),.26,.26,w if s<0 else w2); plank((s*1.28,1.1,.3),(s*1.42,1.1,2.35),.22,.22,w2)
        box(.18,1.15,1.95,ro2,(s*1.3,.42,1.32),bevel=.08,rot=(0,s*4,0))
    plate(archpts(2.1,1.75,top=.7),.03,M(0x4B3A8C,.8,.4,0x6A4FD0),(0,-.02,.42),bevel=0)
    plank((-1.62,-.32,2.2),(1.62,-.32,2.32),.24,.28,w3)
    # patchwork curtains
    def patch(x0,x1,seed):
        q=random.Random(seed); cs=[0xD2608A,0xE88AA8,0xB94A77,0x9B6FE0,0xF0A860]
        o=a.curtain(x0,x1,-.4,.45,2.2,M(cs[0],.85),amp=.07,gather=.5)
        for c in cs[1:]: o.data.materials.append(M(c,.85))
        nu,nv=90,36
        t={}
        for i in range(nu):
            for j in range(nv): k=(i//15,j//6); t.setdefault(k,q.randrange(5) if q.random()<.6 else 0); o.data.polygons[i*nv+j].material_index=t[k]
    patch(-1.12,-.02,1); patch(1.12,.02,8)
    for x in(-.78,.78): tor(.13,.03,M(0xE8C48A,.9),(x,-.42,1.02),sc=(1.3,.9,1))
    # a crescent on strings, and a stool
    plate(moonpts(.4),.12,M(0xFFE9B0,.4,.75,0xFFD98A),(0,-.45,1.35),bevel=.05,rot=(0,22,0)); tube([(-.12,-.45,1.72),(-.1,-.45,2.2)],.01,w2); light('POINT',(0,-.9,1.4),14,0xFFD28A,.3)
    cyl(.2,.17,.2,w3,(.05,-.55,.54),bevel=.04)
    # swooping tiled roof with a crooked ridge
    cols=[0xDB6E93,0xE683A3,0xC9597F,0xEE9BB4]; rows=8
    def rp(s,t,y):
        x=1.95*(1-t)**1.0; z=2.28+1.25*t**1.45+.16*math.sin((y+.6)*1.6)*t; return Vector((s*x,y,z))
    for s in(-1,1):
        grid(lambda u,v:rp(s,u,-.85+2.1*v)-Vector((0,0,.07)),16,8,M(0x7E2A55,.85),thick=.1)
        for i in range(rows):
            for k in range(9+i%2):
                y=-.86+.236*(k+(0 if i%2 else .5)); t=i/rows; p,q=rp(s,t,y),rp(s,min(1,t+1.7/rows),y); v=q-p
                o=box(.24,.075,v.length,M(r.choice(cols),.75),(p+q)/2+Vector((0,0,.05)),bevel=.03,seg=3)
                o.rotation_euler=(v.to_track_quat('Z','Y').to_matrix()@Matrix.Rotation(R(r.uniform(-4,4)),3,'Y')).to_euler()
                # turn the tile so that its broad side follows the ridge
                ax=Vector((0,1,0)); nz=v.normalized(); ny=nz.cross(ax).normalized(); o.rotation_euler=Matrix((ax,ny,nz)).transposed().to_euler()
    tube([(0,-1.0,3.38),(0,-.5,3.56),(0,.3,3.73),(0,1.35,3.5)],.11,w2)
    plate(starpts(.34,.17),.12,M(0xFFD873,.4,.7,0xFFC94D),(0,-1.02,2.92),bevel=.06,rot=(0,10,0)); 
    gable=[(-1.5,2.42),(1.5,2.42),(.75,2.78),(0,3.35),(-.75,2.78)]; plate(gable,.08,ro2,(0,-.42,0),bevel=.02)
    # bunting lamps
    pts=[(-1.75,-.98,2.35),(-.9,-1.02,2.12),(0,-1.04,2.36),(.9,-1.02,2.14),(1.75,-.98,2.4)]; tube(pts,.014,w2)
    for (x,z,c) in((-1.4,2.12,0xFFC94D),(-.9,2.0,0x8FC9FF),(-.42,2.12,0xFFC94D),(.42,2.14,0xF4B6C8),(.9,2.02,0xFFC94D),(1.4,2.15,0x8FC9FF)): sph(.09,M(c,.4,3,c),(x,-1.03,z),sc=(1,1,1.2))
    mush(-1.75,-1.0,1.1); mush(1.72,-1.12,.95,0x9B6FE0); box(.55,.3,.16,M(0xB3A6CF,.9),(0,-1.3,.12),bevel=.06)
