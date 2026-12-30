import bpy,math,sys,random,json
from mathutils import Vector as V, Euler
def hexl(h): 
    h=h.lstrip('#'); r=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return tuple((c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4) for c in r)+(1,)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def setup(w=720,h=1280,spp=24,world=(0,0,0),ws=0,look='AgX - Medium High Contrast',ex=.35):
    r=sc.render; r.engine='CYCLES'; r.resolution_x=w; r.resolution_y=h; r.fps=24
    c=sc.cycles; c.samples=spp; c.use_adaptive_sampling=True; c.adaptive_threshold=.06; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'
    c.max_bounces=5; c.glossy_bounces=3; c.transmission_bounces=4; c.diffuse_bounces=2; c.volume_bounces=0; c.caustics_reflective=False; c.caustics_refractive=False; c.sample_clamp_indirect=6
    r.use_motion_blur=True; r.motion_blur_shutter=.5; r.use_persistent_data=True
    r.image_settings.file_format='PNG'
    sc.view_settings.view_transform='AgX'; sc.view_settings.look=look; sc.view_settings.exposure=ex
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; b=wd.node_tree.nodes['Background']; b.inputs[0].default_value=(*world,1); b.inputs[1].default_value=ws
def mat(n,col=(.5,.5,.5,1),rough=.4,metal=0,**k):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=col; b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    for q,v in k.items(): b.inputs[q.replace('_',' ')].default_value=v
    return m,b,m.node_tree
def emit(n,col,s):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial'); e.inputs[0].default_value=col; e.inputs[1].default_value=s; t.links.new(e.outputs[0],o.inputs[0]); return m,e,t
def obj(n,me,m=None):
    o=bpy.data.objects.new(n,me); sc.collection.objects.link(o)
    if m: me.materials.append(m)
    return o
def lathe(n,prof,m,seg=128,smooth=True):
    k=len(prof); vs=[(r*math.cos(2*math.pi*i/seg),r*math.sin(2*math.pi*i/seg),z) for i in range(seg) for r,z in prof]
    fs=[(i*k+j,((i+1)%seg)*k+j,((i+1)%seg)*k+j+1,i*k+j+1) for i in range(seg) for j in range(k-1)]
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); me.validate(); me.update()
    for p in me.polygons: p.use_smooth=smooth
    return obj(n,me,m)
def area(loc,to,size,power,col=(1,1,1),sy=None):
    d=bpy.data.lights.new('a','AREA'); d.energy=power; d.color=col[:3]; d.size=size
    if sy: d.shape='RECTANGLE'; d.size_y=sy
    o=bpy.data.objects.new('a',d); sc.collection.objects.link(o); o.location=loc; o.rotation_euler=(V(to)-V(loc)).to_track_quat('-Z','Y').to_euler(); return o
def cam(lens=50,f=None,sensor=24):
    d=bpy.data.cameras.new('c'); d.lens=lens; d.sensor_width=sensor; d.sensor_fit='HORIZONTAL'; d.clip_start=.001; d.clip_end=5000
    if f: d.dof.use_dof=True; d.dof.aperture_fstop=f
    o=bpy.data.objects.new('c',d); sc.collection.objects.link(o); sc.camera=o; return o
def aim(c,loc,to,roll=0):
    q=(V(to)-V(loc)).to_track_quat('-Z','Y'); e=q.to_matrix().to_4x4()@Euler((0,0,roll)).to_matrix().to_4x4(); c.location=loc; c.rotation_euler=e.to_euler('XYZ',c.rotation_euler)
def symbol(size=1,depth=.12,bevel=.012,m=None):
    cs=json.load(open('/home/user/w/b/sym.json')); cu=bpy.data.curves.new('sym','CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'; cu.extrude=depth/2; cu.bevel_depth=bevel; cu.bevel_resolution=3
    for c in cs:
        s=cu.splines.new('POLY'); s.points.add(len(c)-1); s.use_cyclic_u=True
        for p,(x,y) in zip(s.points,c): p.co=((x-58)/116*size,(58-y)/116*size,0,1)
    return obj('sym',cu,m)
def stars(n=500,R=900,seed=1,s=2.2,mn=.25):
    random.seed(seed); m,_,_=emit('st',(.85,.92,1,1),s); vs=[];fs=[]
    for i in range(n):
        d=V((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized(); a=d.orthogonal().normalized(); b=d.cross(a); r=R*.0009*(mn+random.random()**4*1.6); k=len(vs)
        vs+=[tuple(d*R+a*r),tuple(d*R+b*r),tuple(d*R-a*r),tuple(d*R-b*r)]; fs.append((k,k+1,k+2,k+3))
    me=bpy.data.meshes.new('st'); me.from_pydata(vs,[],fs); return obj('st',me,m)
def smooth(x): x=max(0,min(1,x)); return x*x*(3-2*x)
def run(name,upd,n):
    a=sys.argv[sys.argv.index('--')+1:]; import os,time
    os.makedirs('out/'+name,exist_ok=True)
    if a[0]=='test': fr=[int(x) for x in a[1].split(',')]; sc.render.resolution_percentage=int(a[2]) if len(a)>2 else 100
    else: sc.render.resolution_percentage=75; k,m=map(int,a[0].split('/')); fr=[q for q in range(k,n,m) if not os.path.exists('out/%s/%04d.png'%(name,q))]; sc.render.threads_mode='FIXED'; sc.render.threads=2; ok={'B':lambda q:q<50,'C':lambda q:q<58,'A':lambda q:(q<119 or 122<q<183) and (q%2==0 or 62<q<101 or 122<q<160)}.get(name,lambda q:True); fr=[q for q in fr if ok(q)]
    from bpy.app.handlers import persistent
    # animación por claves, para que el desenfoque de movimiento sea real
    for f in range(-1,n+1): upd(f)
    for ac in bpy.data.actions:
        for l in getattr(ac,'layers',[]):
            for s in l.strips:
                for cb in s.channelbags:
                    for fc in cb.fcurves:
                        for kp in fc.keyframe_points: kp.interpolation='LINEAR'
    for f in fr:
        sc.frame_set(f); sc.render.filepath=os.path.abspath('out/%s/%s%04d.png'%(name,'t' if a[0]=='test' else '',f)); t=time.time(); bpy.ops.render.render(write_still=True); print('F',name,f,round(time.time()-t,1),flush=True)
def key(o,f,**k):
    for p,v in k.items(): setattr(o,p,v); o.keyframe_insert(p,frame=f)
