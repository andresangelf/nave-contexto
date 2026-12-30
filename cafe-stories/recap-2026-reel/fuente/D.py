from lib3 import *
# símbolo de NAVE en metal, en órbita sobre el limbo de un planeta
setup(spp=20)
stars(900)
R=60; 
pl,b,t=mat('planeta',hexl('#01101c'),.55,0)
no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.16; no.inputs['Detail'].default_value=12; no.inputs['Roughness'].default_value=.62; no.inputs['Distortion'].default_value=1.1
tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['Object'],no.inputs['Vector']); cr=t.nodes.new('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.47; e[0].color=hexl('#012436'); e[1].position=.66; e[1].color=hexl('#D7E1E2'); t.links.new(no.outputs[0],cr.inputs[0]); t.links.new(cr.outputs[0],b.inputs['Base Color'])
bpy.ops.mesh.primitive_uv_sphere_add(segments=256,ring_count=128,radius=R); p=bpy.context.object; p.data.materials.append(pl); [setattr(q,'use_smooth',True) for q in p.data.polygons]; p.location=(0,40,-R-5)
# atmósfera: cáscara con brillo rasante
m,em,t=emit('atm',hexl('#5fb4e8'),1.0); tr=t.nodes.new('ShaderNodeBsdfTransparent'); mx=t.nodes.new('ShaderNodeMixShader'); lw=t.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.5
r=t.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.0; e[0].color=(0,0,0,1); e[1].position=.05; e[1].color=(1,1,1,1); x=r.color_ramp.elements.new(.22); x.color=(0,0,0,1)
inv=t.nodes.new('ShaderNodeMath'); inv.operation='SUBTRACT'; inv.inputs[0].default_value=1; t.links.new(lw.outputs['Facing'],inv.inputs[1]); t.links.new(inv.outputs[0],r.inputs[0])
t.links.new(r.outputs[0],mx.inputs[0]); t.links.new(tr.outputs[0],mx.inputs[1]); t.links.new(em.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],t.nodes['Material Output'].inputs[0])
bpy.ops.mesh.primitive_uv_sphere_add(segments=256,ring_count=128,radius=R*1.013); a=bpy.context.object; a.data.materials.append(m); [setattr(q,'use_smooth',True) for q in a.data.polygons]; a.location=p.location; a.visible_shadow=False
# metal cepillado, tono Ignición
mt,b,t=mat('metal',hexl('#E55C41'),.24,1.0); b.inputs['Coat Weight'].default_value=.6; b.inputs['Coat Roughness'].default_value=.08
no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=9; mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,60,1); tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['Object'],mp.inputs[0]); t.links.new(mp.outputs[0],no.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[3].default_value=.17; mr.inputs[4].default_value=.42; t.links.new(no.outputs[0],mr.inputs[0]); t.links.new(mr.outputs[0],b.inputs['Roughness'])
s=symbol(2.3,.34,.022,mt)
# anillo de órbita
rg,_,_=mat('anillo',hexl('#FFF5EE'),.2,1)
def ring(R,r,m):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=256,minor_segments=12); o=bpy.context.object; o.data.materials.append(m); [setattr(q,'use_smooth',True) for q in o.data.polygons]; return o
r1=ring(2.35,.011,rg); r2=ring(3.0,.006,rg)
bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=.10); sat=bpy.context.object; sat.data.materials.append(mat('sat',hexl('#EFA441'),.25,1)[0]); [setattr(q,'use_smooth',True) for q in sat.data.polygons]
sun=bpy.data.lights.new('s','SUN'); sun.energy=5.5; sun.color=(1,.80,.62); sun.angle=.01; so=bpy.data.objects.new('s',sun); sc.collection.objects.link(so)
area((-5,-6,1),(0,0,0),5,260,(.40,.68,1)); area((4.5,2.5,4),(0,0,0),3,900,(1,.72,.5)); area((0,-7,6),(0,0,.4),6,110,(1,.93,.88),.8)
c=cam(34,None)
N=100
def upd(f):
    t=f/N; e=smooth(t)*.6+t*.4
    key(s,f,rotation_euler=(math.radians(80+6*math.sin(t*3)),math.radians(-4+4*e),math.radians(-52+58*e)),location=(0,0,.15+.12*math.sin(t*3.1)))
    ta=math.radians(66); tb=math.radians(12)
    for o in(r1,r2): key(o,f,rotation_euler=(math.radians(20),math.radians(16),0),location=(0,0,.1))
    an=math.radians(200+190*t); v=Euler((math.radians(20),math.radians(16),0)).to_matrix()@V((2.35*math.cos(an),2.35*math.sin(an),0)); key(sat,f,location=v+V((0,0,.1)))
    d=V((.55-.2*e,1.,.20+.22*e)); so.rotation_euler=d.to_track_quat('Z','Y').to_euler(); so.keyframe_insert('rotation_euler',frame=f)
    key(p,f,rotation_euler=(0,math.radians(-3*t),math.radians(4*t)))
    aim(c,(-.9+.9*e,-9.8+1.5*e,-.5+.5*e),(0,0,-.05),math.radians(6-6*e)); key(c,f,location=c.location); c.keyframe_insert('rotation_euler',frame=f)
run('D',upd,N)
