# Chemex modelada para el quiz. Blender en segundo plano: una imagen EXR lineal por camara y por luz, se suman en el video
# Blender -b --factory-startup -P chemex.py -- SALIDA ANCHO MUESTRAS camara:luz,luz camara:luz ...
import bpy,math,sys,mathutils,time
a=sys.argv[sys.argv.index('--')+1:]; OUT,RES,SPP=a[0],int(a[1]),int(a[2]); JOBS=[(j.split(':')[0],j.split(':')[1].split(',')) for j in a[3:]]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; V=mathutils.Vector
def mat(n): m=bpy.data.materials.new(n); m.use_nodes=True; return m,m.node_tree.nodes['Principled BSDF']
def pset(b,**k):
    for q,v in k.items():
        q=q.replace('_',' ')
        for c in b.inputs:
            if c.name.lower()==q.lower(): c.default_value=v; break
        else: print('sin entrada',q)
def lathe(n,prof,m,seg=192,smooth=True,defo=None):
    vs=[];fs=[];k=len(prof)
    for i in range(seg):
        t=2*math.pi*i/seg
        for r,z in prof:
            if defo: r,z=defo(t,r,z)
            vs.append((r*math.cos(t),r*math.sin(t),z))
    for i in range(seg):
        for j in range(k-1): fs.append((i*k+j,((i+1)%seg)*k+j,((i+1)%seg)*k+j+1,i*k+j+1))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); me.validate(); me.update(); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth=smooth
    return o
def spline(P,n=14):
    o=[];Q=[P[0]]+list(P)+[P[-1]]
    for a,b,c,d in zip(Q,Q[1:],Q[2:],Q[3:]):
        for i in range(n):
            t=i/n; o.append(tuple(.5*((2*b[q])+(-a[q]+c[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(-a[q]+3*b[q]-3*c[q]+d[q])*t**3) for q in(0,1)))
    return o+[P[-1]]
# proporciones de una de seis tazas, en decimetros: 21.6 cm de alto, 13 cm de base, cintura de 4.6
ext=spline([(0.0,0.012),(.30,.010),(.52,.030),(.635,.115),(.655,.26),(.600,.46),(.470,.70),(.330,.90),(.245,1.03),(.232,1.10),(.262,1.19),(.360,1.38),(.480,1.62),(.590,1.86),(.660,2.02),(.690,2.12)])
T=.028
inn=[(max(0,r-T*(1 if r>.05 else 0)),z+(T*1.4 if z<.05 else 0)) for r,z in ext]
# pico y canal de aire: la pared se abre hacia un lado, desde el borde hasta el cuello
TH=math.radians(200)
def spout(t,r,z):
    d=(t-TH+math.pi)%(2*math.pi)-math.pi; h=max(0,min(1,(z-1.30)/.62)); h=h*h*(3-2*h); g=math.exp(-(d/.20)**2)-.42*math.exp(-((abs(d)-.42)/.16)**2)
    return r+.060*g*h, z+.022*math.exp(-(d/.26)**2)*h
glass,b=mat('vidrio'); pset(b,Base_Color=(.945,.985,.98,1),Roughness=.0,IOR=1.47,Transmission_Weight=1.)
lathe('chemex',ext+[(ext[-1][0]-T*.25,ext[-1][1]+T*.40),(ext[-1][0]-T*.75,ext[-1][1]+T*.40)]+inn[::-1],glass,defo=spout)
# cafe en la base
top=.50; cof=[(r-T*1.02,max(z,.05)) for r,z in ext if z<=top and r>.3]
cm,b=mat('cafe'); pset(b,Base_Color=(1,1,1,1),Roughness=.0,IOR=1.33,Transmission_Weight=1.)
nt=cm.node_tree; va=nt.nodes.new('ShaderNodeVolumeAbsorption'); va.inputs['Color'].default_value=(.76,.38,.04,1); va.inputs['Density'].default_value=3.4; nt.links.new(va.outputs[0],nt.nodes['Material Output'].inputs['Volume'])
r_top=[r for r,z in ext if z<=top][-1]-T*1.02
lathe('cafe',[(0,.052)]+[(cof[0][0],.052)]+cof+[(r_top,top),(r_top-.02,top+.006),(0,top)],cm)
# collar de madera en dos mitades y cordon de cuero
wd,b=mat('madera'); nt=wd.node_tree; no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=4.; no.inputs['Detail'].default_value=8.; no.inputs['Roughness'].default_value=.62; mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(24,24,1.0); tc=nt.nodes.new('ShaderNodeTexCoord'); cr=nt.nodes.new('ShaderNodeValToRGB')
cr.color_ramp.elements[0].position=.28; cr.color_ramp.elements[0].color=(.20,.074,.024,1); cr.color_ramp.elements[1].position=.74; cr.color_ramp.elements[1].color=(.46,.205,.074,1)
nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],no.inputs[0]); nt.links.new(no.outputs['Fac' if 'Fac' in no.outputs else 0],cr.inputs[0]); nt.links.new(cr.outputs[0],b.inputs['Base Color'])
bu=nt.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.07; bu.inputs['Distance'].default_value=.02; nt.links.new(no.outputs[0],bu.inputs['Height']); nt.links.new(bu.outputs[0],b.inputs['Normal']); pset(b,Roughness=.38,Coat_Weight=.25,Coat_Roughness=.2)
def rad(z):
    for (r0,z0),(r1,z1) in zip(ext,ext[1:]):
        if z0<=z<=z1 and z1>z0: return r0+(r1-r0)*(z-z0)/(z1-z0)
    return .25
zz=[.845+i*.022 for i in range(23)]; cin=[(rad(z)+.004,z) for z in zz]; ce=[(rad(z)+.075+.012*math.sin(math.pi*(z-.845)/.484),z) for z in zz]
col=lathe('collar',cin+[(ce[-1][0]-.045,ce[-1][1]+.012),(ce[-1][0]-.015,ce[-1][1]+.010)]+ce[::-1]+[(ce[0][0]-.015,ce[0][1]-.010),(ce[0][0]-.045,ce[0][1]-.012),cin[0]],wd)
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-.45,1.09)); cu=bpy.context.object; cu.scale=(.026,.7,.8); mo=col.modifiers.new('r','BOOLEAN'); mo.object=cu; mo.operation='DIFFERENCE'; mo.solver='EXACT'; cu.hide_render=True; cu.hide_viewport=True
zf=[.838+i*.022 for i in range(24)]; bk,b=mat('funda'); pset(b,Base_Color=(.02,.010,.006,1),Roughness=.7); lathe('funda',[(rad(z)+.0025,z) for z in zf]+[(rad(z)+.012,z) for z in zf][::-1]+[(rad(zf[0])+.0025,zf[0])],bk)
le,b=mat('cuero'); pset(b,Base_Color=(.115,.045,.018,1),Roughness=.62)
def tube(P,r,m,cyc=False):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=8; c.resolution_u=24; s=c.splines.new('NURBS'); s.points.add(len(P)-1); s.use_cyclic_u=cyc; s.use_endpoint_u=not cyc; s.order_u=4
    for p,q in zip(s.points,P): p.co=(*q,1)
    o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); c.materials.append(m); return o
R0=rad(1.09)+.092
for dz in(-.022,.022): tube([(R0*math.cos(t),R0*math.sin(t),1.09+dz) for t in [2*math.pi*i/40 for i in range(40)]],.0125,le,True)
bd,b=mat('cuenta'); pset(b,Base_Color=(.42,.20,.075,1),Roughness=.3,Coat_Weight=.4)
bpy.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=32,radius=.062,location=(.0,-(R0+.045),1.06)); o=bpy.context.object; o.data.materials.append(bd); [setattr(p,'use_smooth',True) for p in o.data.polygons]
co=lambda z:rad(z)+.075+.012*math.sin(math.pi*(z-.845)/.484)
for sx,dx,ze in((-1,-.085,.905),(1,.060,.872)):
    P=[(sx*.010,-(R0+.028),1.075)]
    for i in range(9):
        k=i/8; z=1.03+(ze-1.03)*k; x=sx*.012+(dx-sx*.012)*k**1.3; P.append((x,-(math.sqrt(max(co(z),.3)**2-x*x)+.013+.020*math.exp(-k*5)),z))
    tube(P,.0115,le)
# mesa oscura con reflejo
fl,b=mat('mesa'); pset(b,Base_Color=(.0035,.012,.019,1),Roughness=.22,Specular_IOR_Level=.45)
bpy.ops.mesh.primitive_plane_add(size=60,location=(0,0,0)); bpy.context.object.data.materials.append(fl)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0,0,0,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.
# luces: cada una se rinde por separado y se suma en lineal; invisibles para la camara, visibles dentro del vidrio
L={}
def area(n,loc,tgt,sx,sy,e,c=(1,1,1)):
    d=bpy.data.lights.new(n,'AREA'); d.shape='RECTANGLE'; d.size=sx; d.size_y=sy; d.energy=e; d.color=c; o=bpy.data.objects.new(n,d); o.location=loc; o.rotation_euler=(V(tgt)-V(loc)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o); o.visible_camera=False; L.setdefault(n,[]).append(o); return o
area('izq',(-2.6,.9,1.5),(0,0,1.0),.35,3.2,95)
area('der',(2.6,.9,1.5),(0,0,1.0),.35,3.2,95)
em=bpy.data.materials.new('panel'); em.use_nodes=True; nt=em.node_tree; nt.nodes.clear(); tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); gr=nt.nodes.new('ShaderNodeTexGradient'); gr.gradient_type='SPHERICAL'; rp=nt.nodes.new('ShaderNodeValToRGB'); es=nt.nodes.new('ShaderNodeEmission'); ou=nt.nodes.new('ShaderNodeOutputMaterial')
rp.color_ramp.interpolation='EASE'; rp.color_ramp.elements[0].position=0.; rp.color_ramp.elements[0].color=(0,0,0,1); rp.color_ramp.elements[1].position=.85; rp.color_ramp.elements[1].color=(1,1,1,1); es.inputs['Strength'].default_value=2.2
nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],gr.inputs[0]); nt.links.new(gr.outputs[0],rp.inputs[0]); nt.links.new(rp.outputs[0],es.inputs[0]); nt.links.new(es.outputs[0],ou.inputs[0])
bpy.ops.mesh.primitive_plane_add(size=2,location=(0,3.4,1.22),rotation=(math.pi/2,0,0)); pn=bpy.context.object; pn.scale=(1.9,1.36,1); pn.data.materials.append(em); pn.visible_camera=False; L['atras']=[pn]; p2=pn.copy(); sc.collection.objects.link(p2); L['panel']=[p2]; rc=bpy.data.collections.new('receptores'); [rc.objects.link(o) for o in sc.objects if o.type in('MESH','CURVE') and o not in(pn,p2) and not(o.data.materials and o.data.materials[0].name=='mesa')]; pn.light_linking.receiver_collection=rc
# tiras verticales alrededor: se encienden por turno con el compas
for i,f in enumerate((-112,-72,-36,36,72,112)):
    q=math.radians(f); area(f't{i}',(3.0*math.sin(q),-3.0*math.cos(q),1.45),(0,0,1.0),.26,3.0,80)
area('frente',(-1.9,-3.4,3.2),(0,0,1.0),1.4,1.4,120)
area('arriba',(0,.5,4.4),(0,0,1.2),1.1,1.1,110)
C={}
def camera(n,loc,tgt,width,fs=None):
    """width = decimetros que caben a lo ancho a la distancia del objetivo"""
    c=bpy.data.cameras.new(n); o=bpy.data.objects.new(n,c); sc.collection.objects.link(o); o.location=loc; d=V(tgt)-V(loc); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); c.sensor_width=24; c.sensor_fit='HORIZONTAL'; c.lens=24*d.length/width; C[n]=o
    if fs: c.dof.use_dof=True; c.dof.focus_distance=d.length-.35; c.dof.aperture_fstop=fs; c.dof.aperture_blades=0
    return o
camera('todo',(0,-9.6,2.05),(0,0,1.29),2.62)
camera('borde',(-1.9,-6.2,3.35),(-.10,0,1.98),1.28,.75)
camera('collar',(1.7,-5.6,1.75),(.0,-.18,1.04),.98,1.0)
camera('base',(0,-7.4,.86),(0,0,.30),1.34,1.4)
r=sc.render; r.engine='CYCLES'; cy=sc.cycles; cy.samples=SPP; cy.use_adaptive_sampling=True; cy.adaptive_threshold=.012; cy.use_denoising=True; cy.max_bounces=20; cy.transmission_bounces=16; cy.glossy_bounces=6; cy.diffuse_bounces=3; cy.volume_bounces=0; cy.caustics_refractive=True; cy.caustics_reflective=False; cy.sample_clamp_indirect=6; cy.blur_glossy=.4; r.use_persistent_data=True
try:
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices()
    for d in p.devices: d.use=(d.type=='METAL')
    cy.device='GPU'; print('dispositivos',[(d.name,d.use) for d in p.devices])
except Exception as e: print('gpu',e)
r.resolution_x=RES; r.resolution_y=round(RES*16/9)
try: r.image_settings.media_type='IMAGE'
except Exception: pass
r.image_settings.file_format='OPEN_EXR'; r.image_settings.color_depth='16'; r.image_settings.color_mode='RGB'; r.image_settings.exr_codec='ZIP'; sc.view_settings.view_transform='Standard'
for cam,ls in JOBS:
    sc.camera=C[cam]
    for n in ls:
        for m,os_ in L.items():
            for o in os_: o.hide_render=(m!=n)
        t0=time.time(); r.filepath=f'{OUT}/{cam}_{n}.exr'; bpy.ops.render.render(write_still=True); print('LISTO',cam,n,round(time.time()-t0,1),'s',flush=True)
