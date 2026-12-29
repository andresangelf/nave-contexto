# 365 tazas en espiral vistas desde arriba (camara ortogonal). La del centro es el primer cafe del ano.
# Blender -b --factory-startup -P tazas365.py -- SALIDA.png ANCHO MUESTRAS PX_POR_CM uno|todas
import bpy,sys,math,os
import numpy as np
A=sys.argv[sys.argv.index('--')+1:]; OUT,AN,SM,PC,ES=A[0],int(A[1]),int(A[2]),float(A[3]),A[4]; HERE=os.path.dirname(os.path.abspath(__file__))
sc=bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
import json
PL=json.load(open(HERE+'/tazas365.json')); N=len(PL)          # x, y (cm) y giro del asa; la primera va al centro
def pos(n): return PL[n]
def rev(pr,seg=128):
    v=[];f=[]
    for r,z in pr:
        for i in range(seg): t=2*math.pi*i/seg; v.append((r*math.cos(t),r*math.sin(t),z))
    for j in range(len(pr)-1):
        for i in range(seg): a=j*seg+i;b=j*seg+(i+1)%seg; f.append((a,b,b+seg,a+seg))
    return v,f
def mesh(n,v,f,mat):
    m=bpy.data.meshes.new(n); m.from_pydata(v,[],f); m.polygons.foreach_set('use_smooth',[True]*len(m.polygons)); m.materials.append(mat); m.update(); return m
def nodo(nt,t,**k):
    n=nt.nodes.new(t)
    for a,b in k.items(): setattr(n,a,b)
    return n
def mat(n,col,ro,sp=.5):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=ro; b.inputs['Specular IOR Level'].default_value=sp; return m,m.node_tree,b
# gres oliva oscuro, borde mas claro donde el esmalte es delgado
mg,nt,b=mat('gres',(.05,.042,.028),.36,.5)
geo=nodo(nt,'ShaderNodeNewGeometry'); tc=nodo(nt,'ShaderNodeTexCoord'); sep=nodo(nt,'ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Object'],sep.inputs[0])
mr=nodo(nt,'ShaderNodeMapRange'); mr.inputs['From Min'].default_value=6.95; mr.inputs['From Max'].default_value=7.6; nt.links.new(sep.outputs['Z'],mr.inputs['Value'])
no=nodo(nt,'ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=6; nt.links.new(tc.outputs['Object'],no.inputs['Vector'])
cr=nodo(nt,'ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(.044,.038,.028,1); cr.color_ramp.elements[0].position=.32; cr.color_ramp.elements[1].color=(.105,.088,.060,1); cr.color_ramp.elements[1].position=.70; nt.links.new(no.outputs['Fac'],cr.inputs[0])
mx=nodo(nt,'ShaderNodeMix',data_type='RGBA'); nt.links.new(mr.outputs[0],mx.inputs['Factor']); nt.links.new(cr.outputs[0],mx.inputs['A']); mx.inputs['B'].default_value=(.175,.128,.075,1); nt.links.new(mx.outputs['Result'],b.inputs['Base Color'])
n2=nodo(nt,'ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=9; n2.inputs['Detail'].default_value=4; nt.links.new(tc.outputs['Object'],n2.inputs['Vector']); bu=nodo(nt,'ShaderNodeBump'); bu.inputs['Strength'].default_value=.10; bu.inputs['Distance'].default_value=.06; nt.links.new(n2.outputs['Fac'],bu.inputs['Height']); nt.links.new(bu.outputs[0],b.inputs['Normal'])
# mesa azul Espacio
mm,nt,b=mat('mesa',(.0046,.0125,.0235),.52,.35); tc=nodo(nt,'ShaderNodeTexCoord'); no=nodo(nt,'ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.05; no.inputs['Detail'].default_value=9; nt.links.new(tc.outputs['Object'],no.inputs['Vector']); mr=nodo(nt,'ShaderNodeMapRange'); mr.inputs['To Min'].default_value=.44; mr.inputs['To Max'].default_value=.62; nt.links.new(no.outputs['Fac'],mr.inputs['Value']); nt.links.new(mr.outputs[0],b.inputs['Roughness'])
# latte real de Nave, enderezado de la foto
ml,nt,b=mat('latte',(1,1,1),.30,.35); im=nodo(nt,'ShaderNodeTexImage'); im.image=bpy.data.images.load(HERE+'/latte_arriba.jpg'); nt.links.new(im.outputs[0],b.inputs['Base Color']); b.inputs['Subsurface Weight'].default_value=0
R0,R1,HT=4.32,3.02,7.55; rim=.23
pr=[(0,.02),(R1-.35,.02),(R1-.08,.10),(R1+.05,.38)]+[(R1+.05+(R0-R1-.05)*(1-(1-k/14)**1.35),.38+(HT-.62-.38)*k/14) for k in range(1,15)]
pr+=[(R0-rim+rim*math.cos(a),HT-rim+rim*math.sin(a)) for a in [math.pi*k/10 for k in range(1,11)]]
pr+=[(R0-2*rim-(R0-R1-.02)*(1-(1-k/14)**1.35)*0-(R0-R1-.02)*(k/14)**1.35,HT-rim-(HT-1.15)*k/14) for k in range(1,15)]; pr+=[(R1-.9,.62),(0,.55)]
v,f=rev(pr); taza=mesh('taza',v,f,mg)
# asa: barrido de una seccion ovalada
P=[(R0-.20,6.78),(R0+.75,6.95),(R0+2.05,6.45),(R0+2.62,5.35),(R0+2.25,4.15),(R0+1.15,3.05),(R1+.78,2.15)]
def cat(P,t):
    n=len(P)-1; i=min(int(t*n),n-1); u=t*n-i; q=[P[max(i-1,0)],P[i],P[i+1],P[min(i+2,n)]]; return [.5*((2*q[1][k])+(-q[0][k]+q[2][k])*u+(2*q[0][k]-5*q[1][k]+4*q[2][k]-q[3][k])*u*u+(-q[0][k]+3*q[1][k]-3*q[2][k]+q[3][k])*u**3) for k in(0,1)]
v=[];f=[];K=40;Q=20
for i in range(K+1):
    t=i/K; x,z=cat(P,t); x1,z1=cat(P,min(1,t+.01)); x0,z0=cat(P,max(0,t-.01)); d=math.hypot(x1-x0,z1-z0); tx,tz=(x1-x0)/d,(z1-z0)/d; wd=.66-.12*math.sin(math.pi*t); th=.36
    for j in range(Q): a=2*math.pi*j/Q; o=th*math.sin(a); v.append((x-tz*o,wd*math.cos(a),z+tx*o))
for i in range(K):
    for j in range(Q): a=i*Q+j;b_=i*Q+(j+1)%Q; f.append((a,b_,b_+Q,a+Q))
asa=mesh('asa',v,f,mg)
# superficie del cafe con uv
ZC=6.62; RC=np.interp(HT-ZC,[rim,HT-1.15+rim],[R0-2*rim,R0-2*rim-.35])+.05; S=96; v=[(0,0,ZC)]+[(RC*math.cos(2*math.pi*i/S),RC*math.sin(2*math.pi*i/S),ZC) for i in range(S)]; f=[(0,1+i,1+(i+1)%S) for i in range(S)]
cafe=mesh('cafe',v,f,ml); uv=cafe.uv_layers.new(name='uv')
for l in cafe.loops: p=cafe.vertices[l.vertex_index].co; uv.data[l.index].uv=(.5+p.x/RC*.482,.5+p.y/RC*.482)
rg=np.random.default_rng(7)
vis=1080/PC*.75+12; vy=1920/PC*.75+12
for n in range(N):
    x,y,a=pos(n); 
    if abs(x)>vis+20 or abs(y)>vy+20: continue
    h=a
    for me in(taza,asa):
        o=bpy.data.objects.new('t',me); o.location=(x,y,0); o.rotation_euler=(0,0,h); sc.collection.objects.link(o)
    if ES=='todas' or n==0:
        o=bpy.data.objects.new('c',cafe); o.location=(x,y,0); o.rotation_euler=(0,0,0 if n==0 else rg.normal(0,.10)); sc.collection.objects.link(o)
bpy.ops.mesh.primitive_plane_add(size=1200,location=(0,0,0)); bpy.context.object.data.materials.append(mm)
su=bpy.data.lights.new('sol','SUN'); su.energy=4.6; su.angle=math.radians(3.2); su.color=(1,.84,.66); o=bpy.data.objects.new('sol',su); sc.collection.objects.link(o); el,az=math.radians(45),math.radians(128)
from mathutils import Vector
d=Vector((-math.cos(el)*math.cos(az),-math.cos(el)*math.sin(az),-math.sin(el))); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(.30,.46,.72,1); bg.inputs[1].default_value=.30
cd=bpy.data.cameras.new('c'); cd.type='ORTHO'; cd.ortho_scale=1920/PC; cd.clip_end=1000; cam=bpy.data.objects.new('c',cd); sc.collection.objects.link(cam); sc.camera=cam
cam.location=(0,(1076-960)/PC,200)                        # la primera taza cae en (540,1076)
sc.render.engine='CYCLES'; c=sc.cycles; c.samples=SM; c.use_denoising=True; c.max_bounces=6; c.use_adaptive_sampling=True; c.adaptive_threshold=.02
try:
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices(); [setattr(x,'use',x.type!='CPU') for x in p.devices]; c.device='GPU'
except Exception as e: print('sin metal',e)
r=sc.render; r.resolution_x=AN; r.resolution_y=round(AN*16/9); r.resolution_percentage=100; r.image_settings.file_format='OPEN_EXR'; r.image_settings.color_depth='16'; r.image_settings.color_mode='RGB'; r.image_settings.exr_codec='DWAA'; r.filepath=OUT; sc.view_settings.view_transform='Standard'
bpy.ops.render.render(write_still=True); print('LISTO',OUT)
