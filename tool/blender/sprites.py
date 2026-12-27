"""Game sprites from the Blender models: python sprites.py <module> <regex> [--draft]

Each module has SPRITES = {name: (function, kwargs)}. A sprite gets the
picture with its shadow, a glow layer (only what shines) and its line in
assets/3d/sprites/manifest.json, like those of tool/render3d.
"""
import sys,os,re,json,math,time,fcntl
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import importlib,bpy,kit
from kit import *
import numpy as np
from PIL import Image,ImageFilter
ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
OUT=os.path.join(ROOT,'assets','3d'); PPU=240; GROW=1.08; TMP=os.environ.get('TMP_SPRITES','/tmp')
def camera(az,span,mid):
    t=Vector((0,0,mid)); a,e=R(-90+az),R(30); d=Vector((math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)))
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=span; o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o)
    o.location=t+d*30; o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
def shot(path,res,samples):
    sc=bpy.context.scene; sc.cycles.samples=samples; sc.render.resolution_x=sc.render.resolution_y=res; sc.render.filepath=path; bpy.ops.render.render(write_still=True)
    return np.asarray(Image.open(path).convert('RGBA')).astype(np.float32)/255
def under(o,name):
    while o:
        if o.name==name: return True
        o=o.parent
    return False
def project(p,az,mid,span,res):
    a,e=R(-90+az),R(30); q=Vector(p)-Vector((0,0,mid)); r=Vector((-math.sin(a),math.cos(a),0)); u=Vector((-math.cos(a)*math.sin(e),-math.sin(a)*math.sin(e),math.cos(e)))
    return res/2+q.dot(r)*res/span,res/2-q.dot(u)*res/span
def make(name,fn,kw,dir='venues',az=26,span=5.8,mid=1.42,draft=False,samples=18,shadow=True,ppu=PPU,group='district',size=None,fit=0,fitkw=None,wheel=None,glow=1):
    if fit and not draft:
        # as wide as the picture it takes the place of
        im,_=make(name,fn,fitkw or kw,dir,az,span,mid,True,samples,shadow,ppu,group,1); size=fit/(im.shape[1]*2)
    # places stand at .8 of what they are modelled at: beside the old town
    size=size or (.8 if shadow else 1)
    kit.reset(); fn(**kw); sc=bpy.context.scene; sc.render.engine='CYCLES'; cy=sc.cycles; cy.device='CPU'; cy.use_denoising=True; cy.max_bounces=3; cy.use_adaptive_sampling=True; cy.adaptive_threshold=.04
    sc.render.film_transparent=True; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    try: sc.view_settings.view_transform='Khronos PBR Neutral'
    except TypeError: sc.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=lin(0x8E84D8); bg.inputs[1].default_value=.8
    camera(az,span,mid)
    L=[light('SUN',(-4.5,-4.5,10.5),3.0,0xFFD9A8,6,target=(0,0,0)),light('AREA',(5,6,5),380,0xB79CFF,4,target=(0,0,1)),light('AREA',(5,-7,3),110,0xE58FA8,5,target=(0,0,1))]
    turn=bpy.data.objects.get('TURN'); parts=[o for o in bpy.data.objects if under(o,'TURN')] if turn else []
    if not draft:
        for o in parts: o.hide_render=True
    if shadow:
        g=box(40,40,.02,M(0x3E6A78,.9),(0,0,-.012),bevel=0); g.is_shadow_catcher=True
    res=round(span*ppu*size*GROW*(.5 if draft else 1))
    if draft: size=1; res=round(span*ppu*GROW*.5)
    f=os.path.join(TMP,f'sp_{os.getpid()}.png')
    c=shot(f,res,(6 if '--fast' in sys.argv else 14) if draft else samples)
    # only what shines: no lamps, no sky, no bounces
    for o in bpy.data.objects:
        if o.type=='LIGHT': o.hide_render=True
    if shadow: g.hide_render=True
    bg.inputs[1].default_value=0; cy.max_bounces=0; cy.use_denoising=False
    e=shot(f,res,8); os.remove(f)
    lit=e[...,:3]*e[...,3:]; hot=lit.max(-1); k=np.clip((hot-.25)/.75,0,1)**1.4*.4*glow
    glow=np.dstack([np.divide(lit,np.maximum(hot,1e-4)[...,None]),k])
    k[k<.02]=0; glow=np.dstack([np.where((k>0)[...,None],glow[...,:3],np.float32([1,.75,.43])),k])
    # the shadow alone: no faint veil round it, lilac-black as the others'
    sh=c[...,:3].max(-1)<.03; c=c.copy(); c[...,3]=np.where(sh,np.clip((c[...,3]-.16)*1.05,0,1),c[...,3])
    for i,v in enumerate((10,6,32)): c[...,i]=np.where(sh,v/255,c[...,i])
    ys,xs=np.where(c[...,3]>.03); p=3; x0,x1,y0,y1=max(0,xs.min()-p),xs.max()+p,max(0,ys.min()-p),ys.max()+p
    ax=res/2-x0; ay=res/2+mid*math.cos(R(30))*res/span-y0
    if draft: return c[y0:y1,x0:x1],(ax,ay)
    im=Image.fromarray((c[y0:y1,x0:x1]*255+.5).clip(0,255).astype('uint8')); gl=Image.fromarray((glow[y0:y1,x0:x1]*255+.5).clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.5))
    for kind,ext in(('sprites','png'),('webp','webp')):
        os.makedirs(os.path.join(OUT,kind,dir),exist_ok=True)
        for i,s,q in((im,'',82),(gl,'_glow',60)):
            i.save(os.path.join(OUT,kind,dir,f'{name}{s}.{ext}'),**({'quality':q,'method':6,'alpha_quality':90 if not s else 60} if ext=='webp' else {'optimize':True}))
    # what takes the building's own colour: the panels made with tint()
    mats=[q for q in bpy.data.materials if q.get('tint')]; roof=bool(mats)
    if roof:
        for q in bpy.data.materials:
            b=next(n for n in q.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs; on=1 if q.get('tint') else 0
            b['Base Color'].default_value=(0,0,0,1); b['Emission Color'].default_value=(1,1,1,1); b['Emission Strength'].default_value=on; b['Coat Weight'].default_value=0; b['Metallic'].default_value=0
        for o in bpy.data.objects:
            if o.type=='LIGHT': o.hide_render=True
        sc.view_settings.view_transform='Standard'; q=shot(f,res,8)[y0:y1,x0:x1]; os.remove(f)
        a=np.clip(q[...,0]*1.02,0,1)*q[...,3]; rf=np.dstack([c[y0:y1,x0:x1,:3],a]); ro=Image.fromarray((rf*255+.5).clip(0,255).astype('uint8'))
        ro.save(os.path.join(OUT,'sprites',dir,name+'_roof.png')); ro.save(os.path.join(OUT,'webp',dir,name+'_roof.webp'),quality=75,method=6,alpha_quality=80)
    extra={}
    if parts and wheel:
        # the wheel alone, turned to the viewer, so the game can spin it
        fn2=fn; kit.reset(); fn2(**kw); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.use_denoising=True; sc.render.film_transparent=True; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
        try: sc.view_settings.view_transform='Khronos PBR Neutral'
        except TypeError: pass
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=lin(0x8E84D8); bg.inputs[1].default_value=.8
        camera(az,span,mid); light('SUN',(-4.5,-4.5,10.5),3.0,0xFFD9A8,6,target=(0,0,0)); light('AREA',(5,-7,3),110,0xE58FA8,5,target=(0,0,1))
        for o in bpy.data.objects:
            if o.type in('MESH','CURVE') and not under(o,'TURN'): o.hide_render=True
        bpy.context.view_layer.update(); px,py=project(bpy.data.objects['TURN'].matrix_world.translation,az,mid,span,res)
        q=shot(f,res,samples); os.remove(f); ys,xs=np.where(q[...,3]>.03); u0,u1,v0,v1=xs.min()-2,xs.max()+3,ys.min()-2,ys.max()+3
        wi=Image.fromarray((q[v0:v1,u0:u1]*255+.5).clip(0,255).astype('uint8')); gi=Image.new('RGBA',wi.size,(255,192,110,0))
        for kind,ext in(('sprites','png'),('webp','webp')):
            for i,s in((wi,''),(gi,'_glow')): i.save(os.path.join(OUT,kind,dir,f'{name}_{wheel}{s}.{ext}'),**({'quality':82,'method':6} if ext=='webp' else {}))
        extra[f'{name}_{wheel}']={'file':f'{dir}/{name}_{wheel}.png','w':wi.width,'h':wi.height,'anchor':[round(ax+x0-u0),round(ay+y0-v0)],'ppu':ppu,'glow':True,'roof':False,'group':group,'pivot':[round(px-u0,1),round(py-v0,1)]}
    mp=os.path.join(OUT,'sprites','manifest.json')
    with open(os.path.join(TMP,'manifest.lock'),'w') as lk:
        fcntl.flock(lk,fcntl.LOCK_EX); m=json.load(open(mp))
        m[name]={'file':f'{dir}/{name}.png','w':im.width,'h':im.height,'anchor':[round(ax),round(ay)],'ppu':ppu,'glow':True,'roof':roof,'group':group}; m.update(extra)
        json.dump(m,open(mp,'w'),indent=1,ensure_ascii=False)
if __name__=='__main__':
    m=importlib.import_module(sys.argv[1]); draft='--draft' in sys.argv; todo=[(n,s) for n,s in m.SPRITES.items() if re.search(sys.argv[2],n)]
    tiles=[]
    for n,(fn,kw) in todo:
        t=time.time(); o=dict(getattr(m,'OPT',{}).get(n,{})); r=make(n,fn,kw,draft=draft,**o); print(n,round(time.time()-t,1),flush=True)
        if draft: tiles.append((n,r[0]))
    if draft:
        W=1800; x=y=h=0; pos=[]
        for n,c in tiles:
            if x+c.shape[1]>W: x=0; y+=h+10; h=0
            pos.append((x,y)); x+=c.shape[1]+10; h=max(h,c.shape[0])
        sh=Image.new('RGB',(W,y+h),(62,122,122))
        for (n,c),(px,py) in zip(tiles,pos): i=Image.fromarray((c*255).clip(0,255).astype('uint8')); sh.paste(i,(px,py),i)
        sh.save(os.environ.get('SHEET','/tmp/sheet.png'))
