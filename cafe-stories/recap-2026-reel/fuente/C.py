from lib3 import *
# cinco motores vistos desde abajo: encienden uno tras otro
setup(spp=20)
mt,b,t=mat('campana',(.16,.155,.15,1),.38,1.0)
no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=5; no.inputs['Detail'].default_value=8; mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[3].default_value=.25; mr.inputs[4].default_value=.62; t.links.new(no.outputs[0],mr.inputs[0]); t.links.new(mr.outputs[0],b.inputs['Roughness'])
prof=[(.30,1.9),(.26,1.75),(.30,1.55),(.45,1.2),(.62,.8),(.76,.4),(.86,0)]
def bell():
    pr=[]
    n=90
    for i in range(n+1):
        u=i/n*(len(prof)-1); k=min(int(u),len(prof)-2); a=u-k; r=prof[k][0]*(1-a)+prof[k+1][0]*a; z=prof[k][1]*(1-a)+prof[k+1][1]*a
        pr.append((r+.006*math.sin(i*1.35),z))
    return pr
eng=[]
pos=[(0,0)]+[(1.42*math.cos(math.radians(45+90*i)),1.42*math.sin(math.radians(45+90*i))) for i in range(4)]
for i,(x,y) in enumerate(pos):
    pr=bell(); o=lathe('n',pr+[(pr[-1][0]+.035,pr[-1][1]),(pr[-1][0]+.035,.06)]+[(r+.03,z) for r,z in pr[::-1]],mt,144); o.location=(x,y,0)
    for z,rr in((.10,.90),(.45,.80),(.85,.66),(1.2,.51)):
        bpy.ops.mesh.primitive_torus_add(major_radius=rr,minor_radius=.024,major_segments=96,minor_segments=10,location=(x,y,z)); q=bpy.context.object; q.data.materials.append(mt); [setattr(w,'use_smooth',True) for w in q.data.polygons]
    m,em,tt=emit('fuego%d'%i,(1,.36,.07,1),0); 
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=.27,location=(x,y,1.55)); fb=bpy.context.object; fb.data.materials.append(m)
    l=bpy.data.lights.new('l','POINT'); l.color=(1,.36,.09); l.shadow_soft_size=.25; lo=bpy.data.objects.new('l',l); sc.collection.objects.link(lo); lo.location=(x,y,.9)
    eng.append((em,l,i))
# base del cohete: placa, tubos, remaches
hull,_,_=mat('casco',hexl('#D7E1E2'),.42,.15); dk,_,_=mat('placa',(.05,.06,.07,1),.5,.8)
lathe('placa',[(0,2.0),(2.75,2.0),(2.80,2.05),(2.80,9)],dk,160)
lathe('casco',[(2.86,2.15),(2.90,2.10),(2.92,2.2),(2.92,9)],hull,160)
random.seed(3)
for i in range(48):
    a=2*math.pi*i/48; bpy.ops.mesh.primitive_cube_add(size=1,location=(2.55*math.cos(a),2.55*math.sin(a),1.98),rotation=(0,0,a)); q=bpy.context.object; q.scale=(.24,.05,.06); q.data.materials.append(mt)
for (x,y) in pos:
    for k in range(5):
        a=random.random()*6.28; r=random.uniform(.32,.5); cu=bpy.data.curves.new('t','CURVE'); cu.dimensions='3D'; cu.bevel_depth=random.uniform(.025,.05); sp=cu.splines.new('BEZIER'); sp.bezier_points.add(2)
        for bp,cq in zip(sp.bezier_points,[(x+r*math.cos(a),y+r*math.sin(a),2.05),(x+(r+.12)*math.cos(a+.3),y+(r+.12)*math.sin(a+.3),1.6),(x+.40*math.cos(a+.7),y+.40*math.sin(a+.7),1.30)]): bp.co=cq; bp.handle_left_type=bp.handle_right_type='AUTO'
        obj('t',cu,mt)
area((5,-3,-2),(0,0,1),2.2,420,(.45,.72,1)); area((-5,-1,1.4),(0,0,1.2),1.2,300,(1,.80,.62)); area((0,5,-1),(0,0,1),2.5,160,(.5,.75,1))
c=cam(26,None)
IG=[16,20,24,22,18]
def upd(f):
    for em,l,i in eng:
        t=f-IG[i]; 
        if t<0: v=0
        else: v=min(1,t/5)**1.5*(1+.10*math.sin(f*2.3+i)+.07*math.sin(f*4.1+i*2))*(1.35 if 4<t<8 else 1)
        em.inputs[1].default_value=16*v; em.inputs[1].keyframe_insert('default_value',frame=f); l.energy=230*v; l.keyframe_insert('energy',frame=f)
    sh=max(0,min(1,(f-18)/8))*.022; random.seed(f*7+1); j=lambda: random.uniform(-sh,sh)
    aim(c,(1.35-.004*f+j(),-3.0+.004*f+j(),-3.1+.006*f+j()),(j(),-.05+j(),1.0),math.radians(-8+.10*f)); key(c,f,location=c.location); c.keyframe_insert('rotation_euler',frame=f)
run('C',upd,80)
