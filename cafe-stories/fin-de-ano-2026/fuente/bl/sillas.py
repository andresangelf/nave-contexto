# Las 70 sillas del Hangar vistas desde arriba. Lee la coreografia de sillas.json y rinde los cuadros
# Blender -b --factory-startup -P sillas.py -- sillas.json SALIDA ANCHO MUESTRAS inicio:fin:paso [mas rangos]
import bpy,math,sys,json,time,mathutils
a=sys.argv[sys.argv.index('--')+1:]; PL=json.load(open(a[0])); OUT,RES,SPP=a[1],int(a[2]),int(a[3]); FR=[]
for x in a[4:]: q=[int(v) for v in x.split(':')]; FR+=list(range(q[0],(q[1] if len(q)>1 else q[0])+1,q[2] if len(q)>2 else 1))
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; V=mathutils.Vector
bpy.context.preferences.edit.keyframe_new_interpolation_type='LINEAR'
def mat(n,**k):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    for q,v in k.items():
        for c in b.inputs:
            if c.name.lower()==q.replace('_',' ').lower(): c.default_value=v; break
        else: print('sin entrada',q)
    return m,b
def spline(P,n=5):
    o=[];Q=[P[0]]+list(P)+[P[-1]]
    for a,b,c,d in zip(Q,Q[1:],Q[2:],Q[3:]):
        for i in range(n): t=i/n; o.append(tuple(.5*((2*b[q])+(-a[q]+c[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(-a[q]+3*b[q]-3*c[q]+d[q])*t**3) for q in range(len(b))))
    return o+[P[-1]]
# concha de una pieza: asiento ancho, cintura y respaldo de mariposa, como las del Hangar
PR=spline([(.250,.398,.150,0),(.247,.418,.200,0),(.228,.440,.224,0),(.17,.449,.236,0),(.05,.441,.240,.1),(-.07,.436,.222,.2),(-.155,.444,.165,.3),(-.208,.478,.098,.4),(-.234,.540,.074,.6),(-.252,.610,.112,.8),(-.270,.680,.190,1),(-.287,.745,.234,1),(-.302,.800,.236,1),(-.314,.842,.205,1),(-.320,.862,.130,1)])
NU=17; vs=[];fs=[]
for y,z,w,k in PR:
    for i in range(NU):
        u=-1+2*i/(NU-1); vs.append((u*w,y+k*.060*u*u,z+(1-k)*.016*u*u-(1-k)*.010))
for r in range(len(PR)-1):
    for i in range(NU-1): q=r*NU+i; fs.append((q,q+1,q+NU+1,q+NU))
me=bpy.data.meshes.new('silla'); me.from_pydata(vs,[],fs); me.update()
naranja,b=mat('naranja',Base_Color=(.60,.105,.024,1),Roughness=.38,Coat_Weight=.18,Coat_Roughness=.25)
me.materials.append(naranja); [setattr(p,'use_smooth',True) for p in me.polygons]
ob=bpy.data.objects.new('silla',me); sc.collection.objects.link(ob); m=ob.modifiers.new('s','SOLIDIFY'); m.thickness=.014; m.offset=0; m=ob.modifiers.new('b','SUBSURF'); m.levels=1; m.render_levels=1
def cyl(p,q,r,m):
    d=V(q)-V(p); bpy.ops.mesh.primitive_cylinder_add(vertices=14,radius=r,depth=d.length,location=(V(p)+V(q))/2,rotation=d.to_track_quat('Z','Y').to_euler()); o=bpy.context.object; o.data.materials.append(m); [setattr(f,'use_smooth',True) for f in o.data.polygons]; return o
parts=[ob]+[cyl((sx*.185,.165,.436),(sx*.225,.225,0),.0135,naranja) for sx in(-1,1)]+[cyl((sx*.140,-.13,.434),(sx*.205,-.255,0),.0135,naranja) for sx in(-1,1)]
bpy.ops.object.select_all(action='DESELECT'); dg=bpy.context.evaluated_depsgraph_get(); me2=bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data=me2
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active=ob; bpy.ops.object.join(); SM=ob.data; ob.hide_render=True; ob.hide_viewport=True
N=len(PL['sillas'][0]); SI=[]
for i in range(N): o=bpy.data.objects.new(f's{i}',SM); sc.collection.objects.link(o); o.rotation_mode='ZYX'; SI.append(o)
# mesas de la formacion de escuela
tb,_=mat('mesa',Base_Color=(.27,.30,.32,1),Roughness=.42); ng,_=mat('negro',Base_Color=(.012,.013,.015,1),Roughness=.5)
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,.735)); t0=bpy.context.object; t0.scale=(1.20,.48,.030); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); m=t0.modifiers.new('b','BEVEL'); m.width=.012; m.segments=3; bpy.ops.object.modifier_apply(modifier='b'); t0.data.materials.append(tb)
P=[t0]+[cyl((sx*.54,sy*.19,.72),(sx*.56,sy*.21,0),.014,ng) for sx in(-1,1) for sy in(-1,1)]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in P]; bpy.context.view_layer.objects.active=t0; bpy.ops.object.join(); TM=t0.data; t0.hide_render=True; t0.hide_viewport=True
ME=[]
for i in range(len(PL['mesas'][0])): o=bpy.data.objects.new(f'm{i}',TM); sc.collection.objects.link(o); ME.append(o)
# alfombra azul oscuro
al,b=mat('alfombra',Roughness=.95,Specular_IOR_Level=.12); nt=al.node_tree; tc=nt.nodes.new('ShaderNodeTexCoord'); n1=nt.nodes.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=95; n1.inputs['Detail'].default_value=4; cr=nt.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.30; cr.color_ramp.elements[0].color=(.0022,.0085,.0165,1); cr.color_ramp.elements[1].position=.72; cr.color_ramp.elements[1].color=(.0072,.0230,.0400,1)
nt.links.new(tc.outputs['Object'],n1.inputs['Vector']); nt.links.new(n1.outputs[0],cr.inputs[0]); nt.links.new(cr.outputs[0],b.inputs['Base Color']); bu=nt.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; bu.inputs['Distance'].default_value=.01; nt.links.new(n1.outputs[0],bu.inputs['Height']); nt.links.new(bu.outputs[0],b.inputs['Normal'])
bpy.ops.mesh.primitive_plane_add(size=40); bpy.context.object.data.materials.append(al)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.30,.55,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.045
def area(loc,tgt,sx,sy,e,c,gl=True):
    d=bpy.data.lights.new('l','AREA'); d.shape='RECTANGLE'; d.size=sx; d.size_y=sy; d.energy=e; d.color=c; o=bpy.data.objects.new('l',d); o.location=loc; o.rotation_euler=(V(tgt)-V(loc)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o); o.visible_camera=False; o.visible_glossy=gl
area((-6.4,6.2,7.4),(0,-.4,0),1.1,1.1,2050,(1,.83,.64)); area((6.0,-5.0,8.5),(0,0,0),5,5,230,(.50,.76,1),False); area((0,7.6,2.4),(0,-1.5,.4),4.2,.9,170,(1,.74,.40))
c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; c.sensor_width=24; c.sensor_fit='HORIZONTAL'; FP=1250; c.lens=24*FP/1080; co.rotation_mode='XYZ'
need=sorted({min(max(f+d,0),PL['n']-1) for f in FR for d in(-1,0,1)})
for f in need:
    for o,(x,y,z,tx,ty,r) in zip(SI,PL['sillas'][f]): o.location=(x,y,z); o.rotation_euler=(tx,ty,r); o.keyframe_insert('location',frame=f); o.keyframe_insert('rotation_euler',frame=f)
    for o,(x,y) in zip(ME,PL['mesas'][f]): o.location=(x,y,0); o.keyframe_insert('location',frame=f)
    pxm,ro=PL['cam'][f]; h=FP/pxm; q=math.radians(ro); off=85/pxm; co.location=(-math.sin(q)*off,math.cos(q)*off,h); co.rotation_euler=(0,0,q); co.keyframe_insert('location',frame=f); co.keyframe_insert('rotation_euler',frame=f)
r=sc.render; r.engine='CYCLES'; cy=sc.cycles; cy.samples=SPP; cy.use_adaptive_sampling=True; cy.adaptive_threshold=.02; cy.use_denoising=True; cy.max_bounces=5; cy.diffuse_bounces=3; cy.glossy_bounces=2; cy.seed=3; cy.sample_clamp_indirect=4; r.use_persistent_data=True; r.use_motion_blur=True; r.motion_blur_shutter=.45; r.fps=30
try:
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices()
    for d in p.devices: d.use=(d.type=='METAL')
    cy.device='GPU'
except Exception as e: print('gpu',e)
r.resolution_x=RES; r.resolution_y=round(RES*16/9)
try: r.image_settings.media_type='IMAGE'
except Exception: pass
r.image_settings.file_format='JPEG'; r.image_settings.quality=97; r.image_settings.color_mode='RGB'; sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=0
t0=time.time()
for f in FR:
    sc.frame_set(f); r.filepath=f'{OUT}/s{f:04d}.jpg'; bpy.ops.render.render(write_still=True); print('LISTO',f,round(time.time()-t0,1),'s',flush=True)
