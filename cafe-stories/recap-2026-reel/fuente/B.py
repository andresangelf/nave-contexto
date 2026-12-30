from lib3 import *
# taza NAVE en órbita: el café se escapa en gotas
setup(spp=20)
stars(700,seed=4)
cer,b,t=mat('ceramica',hexl('#FFF5EE'),.22,0); b.inputs['Coat Weight'].default_value=.7; b.inputs['Coat Roughness'].default_value=.06
def spl(P,n=8):
    o=[];Q=[P[0]]+list(P)+[P[-1]]
    for a,b,c,d in zip(Q,Q[1:],Q[2:],Q[3:]):
        for i in range(n):
            t=i/n; o.append(tuple(.5*((2*b[q])+(-a[q]+c[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(-a[q]+3*b[q]-3*c[q]+d[q])*t**3) for q in(0,1)))
    return o+[P[-1]]
EXT=spl([(.42,.08),(.62,.30),(.735,.62),(.78,.98)]); INN=spl([(.755,.995),(.70,.62),(.58,.32),(.40,.12)])
cup=lathe('taza',[(0,0),(.36,0),(.38,.02),(.38,.05)]+EXT+[(.772,1.0)]+INN+[(0,.10)],cer,160)
# asa
cu=bpy.data.curves.new('asa','CURVE'); cu.dimensions='3D'; cu.bevel_depth=.052; cu.bevel_resolution=6; sp=cu.splines.new('NURBS'); P=[(-.72,0,.80),(-.90,0,.88),(-1.12,0,.80),(-1.13,0,.55),(-.98,0,.36),(-.78,0,.34),(-.60,0,.34)]; sp.points.add(len(P)-1); sp.use_endpoint_u=True; sp.order_u=4
for p,q in zip(sp.points,P): p.co=(*q,1)
asa=obj('asa',cu,cer)
sm,_,_=mat('ign',hexl('#E55C41'),.35); s=symbol(.42,.004,.0,sm)
# el símbolo se pega a la pared curva, mirando a -Y
bpy.context.view_layer.objects.active=s; s.select_set(True); bpy.ops.object.convert(target='MESH'); 
import bmesh
bm=bmesh.new(); bm.from_mesh(s.data); bmesh.ops.triangulate(bm,faces=bm.faces); bmesh.ops.subdivide_edges(bm,edges=[e for e in bm.edges if e.calc_length()>.03],cuts=6,use_grid_fill=False); bm.to_mesh(s.data)
def rad(z):
    Q=EXT
    for (r0,z0),(r1,z1) in zip(Q,Q[1:]):
        if z0<=z<=z1: return r0+(r1-r0)*(z-z0)/(z1-z0)
    return .7
_a=math.radians(-22)
for v in s.data.vertices:
    v.co.x,v.co.y=v.co.x*math.cos(_a)-v.co.y*math.sin(_a),v.co.x*math.sin(_a)+v.co.y*math.cos(_a)
    x,y,z=v.co; zz=.60+y; r=rad(zz)+.006+z*.5; a=x/r; v.co=(r*math.sin(a),-r*math.cos(a),zz)
E0=bpy.data.objects.new('E',None); sc.collection.objects.link(E0)
for o in(cup,asa,s): o.parent=E0
# café líquido: metaballs
cof,b,t=mat('cafe',hexl('#210A05'),.04,0); b.inputs['Base Color'].default_value=(.030,.0095,.0035,1); b.inputs['Coat Weight'].default_value=1; b.inputs['Coat Roughness'].default_value=.02; b.inputs['Specular IOR Level'].default_value=.7
mb=bpy.data.metaballs.new('m'); mb.resolution=.045; mb.render_resolution=.028; mb.threshold=.5; mo=bpy.data.objects.new('m',mb); sc.collection.objects.link(mo); mb.materials.append(cof); mo.parent=E0
random.seed(7); bl=[]
for i in range(34):
    u=i/33; e=mb.elements.new(); h=.80+2.3*u**1.1; sw=.04+.46*u; an=u*5.2+random.random()*1.2
    r=(.26*(1-u)**1.3+.085+random.random()*.05) if u<.45 else .07+random.random()*.12*(1.25-u)
    bl.append((e,V((sw*math.cos(an),sw*math.sin(an),h)),r,V((random.uniform(-.25,.25),random.uniform(-.25,.25),random.uniform(.05,.5)*(.3+u))),random.random()*6.28))
base=mb.elements.new(); base.co=(0,0,.60); base.radius=.92; base.type='ELLIPSOID'; base.size_x=.62; base.size_y=.62; base.size_z=.15
# gotas sueltas
dr=[]
for i in range(26):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4,radius=random.uniform(.012,.055)); o=bpy.context.object; o.data.materials.append(cof); [setattr(q,'use_smooth',True) for q in o.data.polygons]
    P0=V((random.uniform(-1.3,1.5),random.uniform(-2.4,1),random.uniform(-.6,2.6))); P0.x+=(1.3 if P0.y<-.3 and -.95<P0.x<.95 and P0.z<1.3 else 0)
    dr.append((o,P0,V((random.uniform(-.2,.35),random.uniform(-.2,.1),random.uniform(-.1,.4)))))
# limbo del planeta al fondo
pl,b,t=mat('planeta',hexl('#0a3a55'),.6,0)
no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.11; no.inputs['Detail'].default_value=12; no.inputs['Distortion'].default_value=1.2; tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['Object'],no.inputs['Vector']); cr=t.nodes.new('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.48; e[0].color=hexl('#043450'); e[1].position=.66; e[1].color=hexl('#D7E1E2'); t.links.new(no.outputs[0],cr.inputs[0]); t.links.new(cr.outputs[0],b.inputs['Base Color'])
bpy.ops.mesh.primitive_uv_sphere_add(segments=256,ring_count=128,radius=60,location=(-22,70,-66)); p=bpy.context.object; p.data.materials.append(pl); [setattr(q,'use_smooth',True) for q in p.data.polygons]
sun=bpy.data.lights.new('s','SUN'); sun.energy=5; sun.color=(1,.86,.72); sun.angle=.02; so=bpy.data.objects.new('s',sun); sc.collection.objects.link(so); so.rotation_euler=V((1.1,-.75,.75)).to_track_quat('Z','Y').to_euler()
area((-3.5,1.5,.5),(0,0,.8),2.5,230,(.40,.70,1)); area((-1,-5,-2),(0,0,.6),3,45,(.7,.85,1)); area((2.5,3,3),(0,0,1.4),1.6,260,(1,.62,.35))
c=cam(40,3.2)
def upd(f):
    t=f/24
    key(E0,f,rotation_euler=(math.radians(16+5*t),math.radians(-7-5*t),math.radians(-24+13*t)),location=(-.06,0,-.35+.05*t))
    for i,(e,p0,r,v,ph) in enumerate(bl):
        w=1+t*.10; q=p0+v*t*.55; e.co=(q.x*w+.03*math.sin(t*1.7+ph),q.y*w+.03*math.cos(t*1.4+ph),q.z); e.radius=r*1.28; e.keyframe_insert('co',frame=f); e.keyframe_insert('radius',frame=f)
    for o,p0,v in dr: key(o,f,location=p0+v*t*.6)
    aim(c,(.35-.12*t,-6.0+.22*t,.55+.10*t),(.05,0,.80),math.radians(-5+2*t)); key(c,f,location=c.location); c.keyframe_insert('rotation_euler',frame=f); c.data.dof.focus_distance=5.35-.2*t; c.data.dof.keyframe_insert('focus_distance',frame=f)
run('B',upd,110)
