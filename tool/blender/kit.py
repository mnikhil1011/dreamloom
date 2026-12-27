import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
R=math.radians; TAU=math.tau
def lin(h):
    c=[(h>>16)&255,(h>>8)&255,h&255]
    return tuple((x/255/12.92 if x/255<=.04045 else ((x/255+.055)/1.055)**2.4) for x in c)+(1,)
_m={}
def M(col,rough=.55,em=0,emc=None,sub=0,coat=0,metal=0,trans=0):
    k=(col,rough,em,emc,sub,coat,metal,trans)
    if k in _m: return _m[k]
    m=bpy.data.materials.new(str(k)); m.use_nodes=True
    b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); i=b.inputs
    i['Base Color'].default_value=lin(col); i['Roughness'].default_value=rough; i['Metallic'].default_value=metal
    if em: i['Emission Color'].default_value=lin(emc or col); i['Emission Strength'].default_value=em
    if sub: i['Subsurface Weight'].default_value=sub; i['Subsurface Radius'].default_value=(.12,.07,.05)
    if coat: i['Coat Weight'].default_value=coat; i['Coat Roughness'].default_value=.25
    _m[k]=m; return m
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); _m.clear()
def obj(mesh,mat,loc=(0,0,0),rot=(0,0,0),sc=1,par=None,smooth=True,bevel=0,seg=4,sub=0):
    o=bpy.data.objects.new('o',mesh); bpy.context.scene.collection.objects.link(o)
    o.location=loc; o.rotation_euler=[R(a) for a in rot]; o.scale=(sc,)*3 if isinstance(sc,(int,float)) else sc
    if mat: mesh.materials.append(mat)
    if smooth:
        for p in mesh.polygons: p.use_smooth=True
    if bevel:
        b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=R(35); b.harden_normals=False
    if sub: s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=sub
    if bevel and not sub: o.modifiers.new('w','WEIGHTED_NORMAL')
    if par: o.parent=par
    return o
def bmm(f):
    bm=bmesh.new(); f(bm); me=bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free(); return me
def empty(loc=(0,0,0),rot=(0,0,0),par=None,sc=1):
    o=bpy.data.objects.new('e',None); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=[R(a) for a in rot]; o.scale=(sc,)*3
    if par:o.parent=par
    return o
def box(w,d,h,mat,loc=(0,0,0),bevel=.06,**k):
    def f(bm):
        bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(w,d,h),verts=bm.verts)
    return obj(bmm(f),mat,loc,bevel=min(bevel,min(w,d,h)*.48),**k)
def cyl(r1,r2,h,mat,loc=(0,0,0),n=48,bevel=.04,**k):
    return obj(bmm(lambda bm:bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r1,radius2=r2,depth=h)),mat,loc,bevel=bevel,**k)
def sph(r,mat,loc=(0,0,0),**k):
    return obj(bmm(lambda bm:bmesh.ops.create_uvsphere(bm,u_segments=40,v_segments=24,radius=r)),mat,loc,**k)
def tor(Rr,r,mat,loc=(0,0,0),n=64,m=16,**k):
    v=[];fa=[]
    for i in range(n):
        a=TAU*i/n
        for j in range(m):
            b=TAU*j/m; q=Rr+r*math.cos(b); v.append((q*math.cos(a),q*math.sin(a),r*math.sin(b)))
            fa.append((i*m+j,((i+1)%n)*m+j,((i+1)%n)*m+(j+1)%m,i*m+(j+1)%m))
    me=bpy.data.meshes.new('t'); me.from_pydata(v,[],fa); return obj(me,mat,loc,**k)
def lathe(pts,mat,loc=(0,0,0),n=64,rib=0,ribs=0,**k):
    "pts (radius,z) turned round z; rib: depth of [ribs] lobes"
    v=[];fa=[];m=len(pts)
    for i in range(n):
        a=TAU*i/n; q=1-rib*(1-abs(math.sin(a*ribs/2))) if rib else 1
        for r,z in pts: v.append((r*q*math.cos(a),r*q*math.sin(a),z))
        for j in range(m-1): fa.append((i*m+j,((i+1)%n)*m+j,((i+1)%n)*m+j+1,i*m+j+1))
    me=bpy.data.meshes.new('l'); me.from_pydata(v,[],fa); me.validate(); return obj(me,mat,loc,**k)
def grid(fn,nu,nv,mat,thick=0,**k):
    v=[fn(i/nu,j/nv) for i in range(nu+1) for j in range(nv+1)]
    fa=[(i*(nv+1)+j,(i+1)*(nv+1)+j,(i+1)*(nv+1)+j+1,i*(nv+1)+j+1) for i in range(nu) for j in range(nv)]
    me=bpy.data.meshes.new('g'); me.from_pydata(v,[],fa); o=obj(me,mat,**k)
    if thick: s=o.modifiers.new('t','SOLIDIFY'); s.thickness=thick; s.offset=0
    return o
def tube(pts,r,mat,cyc=False,par=None,loc=(0,0,0),rot=(0,0,0),radii=None):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=6; c.use_fill_caps=True
    s=c.splines.new('BEZIER'); s.bezier_points.add(len(pts)-1); s.use_cyclic_u=cyc
    for i,(b,p) in enumerate(zip(s.bezier_points,pts)):
        b.co=p; b.handle_left_type=b.handle_right_type='AUTO'
        if radii: b.radius=radii[i]
    s.resolution_u=12; c.materials.append(mat)
    o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=[R(a) for a in rot]
    if par:o.parent=par
    return o
def plate(pts,depth,mat,loc=(0,0,0),bevel=.03,holes=(),**k):
    "outline in x,z standing up, facing -y"
    c=bpy.data.curves.new('p','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=depth/2; c.bevel_depth=bevel; c.bevel_resolution=4
    for q in (pts,*holes):
        s=c.splines.new('POLY'); s.points.add(len(q)-1); s.use_cyclic_u=True
        for a,p in zip(s.points,q): a.co=(p[0],p[1],0,1)
    c.materials.append(mat)
    rot=k.get('rot',(0,0,0)); piv=empty(loc,rot,k.get('par'))
    o=bpy.data.objects.new('p',c); bpy.context.scene.collection.objects.link(o); o.rotation_euler=(R(90),0,0); o.parent=piv; o.scale=(k.get('sc',1),)*3
    return piv
def starpts(ro,ri,n=5): return [((ri if i%2 else ro)*math.sin(i*math.pi/n),(ri if i%2 else ro)*math.cos(i*math.pi/n)) for i in range(2*n)]
def moonpts(Rr,cut=.84,off=.36,n=40):
    r=Rr*cut;d=Rr*off;x=(Rr*Rr-r*r+d*d)/(2*d);y=math.sqrt(Rr*Rr-x*x);a0=math.atan2(y,x);b0=math.atan2(y,x-d)
    p=[(math.cos(a0+(TAU-2*a0)*i/n)*Rr,math.sin(a0+(TAU-2*a0)*i/n)*Rr) for i in range(n+1)]
    return p+[(d+math.cos(-b0-(TAU-2*b0)*i/n)*r,math.sin(-b0-(TAU-2*b0)*i/n)*r) for i in range(1,n)]
def archpts(w,h,n=20,top=1.0):
    "opening w wide, h high with a round top"
    r=w/2; return [(-r,0),(r,0)]+[(r*math.cos(math.pi*i/n),h-r*top+r*top*math.sin(math.pi*i/n)) for i in range(n+1)]
def light(kind,loc,energy,col,size=1,target=None,par=None):
    l=bpy.data.lights.new('l',kind); l.energy=energy; l.color=lin(col)[:3]
    if kind=='AREA': l.size=size
    elif kind=='SUN': l.angle=R(size)
    else: l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); bpy.context.scene.collection.objects.link(o); o.location=loc
    if target is not None: o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    if par:o.parent=par
    return o
def ground(style):
    "a round tile of town: moss, a cobble path to the viewer"
    rnd=random.Random(4)
    lathe([(0,0),(2.25,0),(2.42,-.05),(2.5,-.16),(2.45,-.34),(2.2,-.46),(0,-.5)],M(0x549C98,.9))
    path=M(0xC9A27A,.85); p2=M(0xB98F6C,.85); p3=M(0xD8B48E,.85)
    for i in range(70):
        t=rnd.random(); x=rnd.uniform(-.62,.62); y=-2.2+t*1.5
        ok=x*x+y*y<4.9
        if ok: 
            r=rnd.uniform(.09,.15); sph(r,rnd.choice([path,p2,p3]),(x+(.0),y,.0),sc=(1,rnd.uniform(.75,1),.22))
    for i in range(46):
        a=rnd.uniform(0,TAU); q=rnd.uniform(1.6,2.3); x,y=q*math.cos(a),q*math.sin(a)
        if abs(x)<.8 and y<0: continue
        h=rnd.uniform(.08,.17); g=M(rnd.choice([0x63AFA2,0x4A8F8A,0x78C2AE]),.9)
        for k in range(3): cyl(.028,.004,h,g,(x+rnd.uniform(-.05,.05),y+rnd.uniform(-.05,.05),h/2),n=8,bevel=0,rot=(rnd.uniform(-18,18),rnd.uniform(-18,18),0))
    for i in range(16):
        a=rnd.uniform(0,TAU); q=rnd.uniform(1.65,2.2); x,y=q*math.cos(a),q*math.sin(a)
        if abs(x)<.8 and y<0: continue
        c=rnd.choice([0xF4B6C8,0xFFF8EC,0xB99CF0]); cyl(.012,.012,.14,M(0x4C9088),(x,y,.07),n=8,bevel=0)
        for k in range(5): sph(.032,M(c,.6),(x+.036*math.cos(TAU*k/5),y+.036*math.sin(TAU*k/5),.15),sc=(1,1,.6))
        sph(.022,M(0xFFC94D,.5),(x,y,.165))
def render(path,res=1100,samples=96,scale=5.0,mid=1.05):
    sc=bpy.context.scene; sc.render.engine='CYCLES'; cy=sc.cycles; cy.device='CPU'; cy.samples=samples; cy.use_denoising=True; cy.max_bounces=6
    sc.render.film_transparent=True; sc.render.resolution_x=res; sc.render.resolution_y=int(res*1.08); sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    try: sc.view_settings.view_transform='Khronos PBR Neutral'
    except TypeError: sc.view_settings.view_transform='Standard'
    sc.view_settings.exposure=0
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=lin(0x8E84D8); bg.inputs[1].default_value=.8
    t=Vector((0,0,mid)); az,el=R(-90+24),R(27); d=Vector((math.cos(az)*math.cos(el),math.sin(az)*math.cos(el),math.sin(el)))
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=scale*1.08; o=bpy.data.objects.new('c',cam); sc.collection.objects.link(o)
    o.location=t+d*20; o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); sc.camera=o
    light('SUN',(-6,-5,8),3.0,0xFFD9A8,6,target=(0,0,0)); light('AREA',(5,6,5),380,0xB79CFF,4,target=(0,0,1)); light('AREA',(5,-7,3),110,0xE58FA8,5,target=(0,0,1))
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
def tint(col,em=.35,emc=None):
    "a panel that takes the building's own colour in the game"
    m=M(col,.76,em,emc or col); m['tint']=1; return m
def turn(loc,sc=1,az=26):
    "what the game spins: made in x,z, facing the viewer"
    o=empty(loc,(-30,0,az),sc=sc); o.name='TURN'; return o
