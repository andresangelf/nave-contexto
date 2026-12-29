# Hangar de NAVE Cafe en 3D. Uso: Blender -b --python hangar.py -- <coctel|escuela|auditorio> <alto|A|B|sala> salida.png [w=1500 h=1200 s=64 e=0 ...]
# Planta: plano acotado (salas 7, 8 y 9 unidas). Alturas: estimadas con las fotos. X=0 muro del letrero, Y=0 muro de la TV, Z arriba, metros.
import bpy,sys,os,json,math,random,numpy as np
from mathutils import Vector
AR=sys.argv[sys.argv.index('--')+1:]; LAY,VISTA,OUT=AR[:3]; OP=dict(a.split('=') for a in AR[3:]); AQ=os.path.dirname(os.path.abspath(__file__))
num=lambda k,d: float(OP.get(k,d)); ALTO=VISTA=='alto'
J=json.load(open(AQ+'/distribuciones.json')); D=J[LAY]; SALON=[Vector((x,y)) for x,y in J['salon']]
H0,PEND,HL,HV,HN,YV=2.73,.10,2.52,2.12,2.56,(5.24,5.44)      # techo en la TV, pendiente, muro del letrero, bajo de viga, techo plano, viga
TV=(-3.37,2.18,1.25,1.38); HC=num('hc',.16); random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
# ---------- utilidades
def lin(h): h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
def mat(n,c,r=.5,m=0.,coat=0.,em=None,es=1.,ruido=None,bump=None,spec=.5):
    M=bpy.data.materials.new(n); M.use_nodes=True; nt=M.node_tree; b=nt.nodes['Principled BSDF']; c=lin(c) if isinstance(c,str) else c
    b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.08; b.inputs['Specular IOR Level'].default_value=spec
    if em: b.inputs['Emission Color'].default_value=(*(lin(em) if isinstance(em,str) else em),1); b.inputs['Emission Strength'].default_value=es
    tc=nt.nodes.new('ShaderNodeTexCoord') if ruido or bump else None
    if ruido:                                  # (escala, variacion, detalle)
        t=nt.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=ruido[0]; t.inputs['Detail'].default_value=ruido[2] if len(ruido)>2 else 3; nt.links.new(tc.outputs['Object'],t.inputs['Vector'])
        r_=nt.nodes.new('ShaderNodeValToRGB'); v=ruido[1]; r_.color_ramp.elements[0].position=.3; r_.color_ramp.elements[1].position=.7
        r_.color_ramp.elements[0].color=(*[x*(1-v) for x in c],1); r_.color_ramp.elements[1].color=(*[min(1,x*(1+v)) for x in c],1); nt.links.new(t.outputs['Fac'],r_.inputs[0]); nt.links.new(r_.outputs[0],b.inputs['Base Color'])
    if bump:                                   # (escala, fuerza, distancia)
        t=nt.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=bump[0]; t.inputs['Detail'].default_value=4; nt.links.new(tc.outputs['Object'],t.inputs['Vector'])
        q=nt.nodes.new('ShaderNodeBump'); q.inputs['Strength'].default_value=bump[1]; q.inputs['Distance'].default_value=bump[2]; nt.links.new(t.outputs['Fac'],q.inputs['Height']); nt.links.new(q.outputs[0],b.inputs['Normal'])
    return M
def luz_mat(n,c,s):
    M=bpy.data.materials.new(n); M.use_nodes=True; nt=M.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*(lin(c) if isinstance(c,str) else c),1); e.inputs[1].default_value=s; nt.links.new(e.outputs[0],o.inputs[0]); return M
def vidrio(n,tinte=(.93,.97,1.),refl=.10):
    M=bpy.data.materials.new(n); M.use_nodes=True; nt=M.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); t=nt.nodes.new('ShaderNodeBsdfTransparent'); g=nt.nodes.new('ShaderNodeBsdfGlossy'); x=nt.nodes.new('ShaderNodeMixShader')
    t.inputs[0].default_value=(*tinte,1); g.inputs['Roughness'].default_value=.02; x.inputs[0].default_value=refl; nt.links.new(t.outputs[0],x.inputs[1]); nt.links.new(g.outputs[0],x.inputs[2]); nt.links.new(x.outputs[0],o.inputs[0]); return M
def obj(n,me,m=None,loc=(0,0,0),rz=0.,col=None):
    o=bpy.data.objects.new(n,me); (col or sc.collection).objects.link(o); o.location=loc; o.rotation_euler[2]=rz
    if m is not None and hasattr(me,'materials') and not me.materials: me.materials.append(m)
    return o
def mesh(n,v,f,suave=False):
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(p) for p in v],[],f); me.update()
    if suave:
        for p in me.polygons: p.use_smooth=True
    return me
def caja(n,x0,x1,y0,y1,z0,z1,m,bisel=0.,loc=(0,0,0),rz=0.):
    v=[(x,y,z) for z in(z0,z1) for x,y in((x0,y0),(x1,y0),(x1,y1),(x0,y1))]; me=mesh(n,v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]); o=obj(n,me,m,loc,rz)
    if bisel: b=o.modifiers.new('b','BEVEL'); b.width=bisel; b.segments=3; b.limit_method='ANGLE'
    return o
def prisma(n,pol,z0,z1,m,tapa=None):          # pol en orden; tapa: material de la cara de arriba
    k=len(pol); z1=z1 if isinstance(z1,(list,tuple)) else [z1]*k; v=[(p[0],p[1],z0) for p in pol]+[(p[0],p[1],z) for p,z in zip(pol,z1)]
    a=sum(pol[i][0]*pol[(i+1)%k][1]-pol[(i+1)%k][0]*pol[i][1] for i in range(k)); f=[tuple(range(k,2*k)),tuple(range(k-1,-1,-1))]+[(i,(i+1)%k,k+(i+1)%k,k+i) for i in range(k)]
    if a<0: f=[t[::-1] for t in f]
    me=mesh(n,v,f); o=obj(n,me,m)
    if tapa: me.materials.append(tapa); me.polygons[0].material_index=1
    return o
def torno(n,perf,m,seg=40,loc=(0,0,0)):        # perfil (r,z) girado
    v=[];f=[];k=len(perf)
    for i in range(seg):
        a=2*math.pi*i/seg; v+=[(r*math.cos(a),r*math.sin(a),z) for r,z in perf]
    for i in range(seg):
        j=(i+1)%seg
        for q in range(k-1): f.append((i*k+q,j*k+q,j*k+q+1,i*k+q+1))
    me=mesh(n,v,f,True); me.materials.append(m); return obj(n,me,None,loc)
def tubo(n,pts,r,m,loc=(0,0,0)):
    cu=bpy.data.curves.new(n,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=4; s=cu.splines.new('POLY'); s.points.add(len(pts)-1)
    for p,q in zip(s.points,pts): p.co=(*q,1)
    cu.materials.append(m); return obj(n,cu,None,loc)
def copia(o,loc,rz=0.): c=o.copy(); sc.collection.objects.link(c); c.location=loc; c.rotation_euler[2]=rz; return c
def fuera(o): o.location.z-=500; return o      # molde: se usa solo por sus copias
def area(l,hacia,tam,e,c,ty=None,cam=False):
    d=bpy.data.lights.new('area','AREA'); d.energy=e; d.color=c; d.size=tam
    if ty: d.shape='RECTANGLE'; d.size_y=ty
    o=obj('area',d,None,l); o.rotation_euler=(Vector(hacia)-Vector(l)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=cam; return o
def foco(l,hacia,e,c,ang=70,mez=.8,r=.03):
    d=bpy.data.lights.new('foco','SPOT'); d.energy=e; d.color=c; d.spot_size=math.radians(ang); d.spot_blend=mez; d.shadow_soft_size=r; o=obj('foco',d,None,l); o.rotation_euler=(Vector(hacia)-Vector(l)).to_track_quat('-Z','Y').to_euler(); return o
# ---------- materiales
Mnavy=mat('alfombra',OP.get('piso','1f2a46' if ALTO else '1e2944'),.95,ruido=(420,.22,2),bump=(520,.35,.004),spec=.15); Mnar=mat('naranja',OP.get('nar','bd5c22'),.95,ruido=(420,.16,2),bump=(520,.35,.004),spec=.15)
Mpar=mat('muro',OP.get('muro','1f2b4c' if ALTO else '212e50'),.42,ruido=(2.2,.10,4),bump=(9,.10,.01)); Mtapa=mat('corte',OP.get('tapa','FFF5EE'),.7); Mlosa=mat('losa','d9cfc4',.8)
Mcor=mat('coral',OP.get('coral','c9493d' if ALTO else 'dc5448'),.36,spec=.45); Mtab=mat('tablero','cfccc2',.13,ruido=(3.5,.05,6),coat=.4); Mneg=mat('negro','0d0e10',.38,m=.2); Mneg2=mat('negro mate','131416',.6)
Mbla=mat('blanco','ece8df',.5); Mcre=mat('crema','e9d7b6',.45); Mpla=mat('plata','b9b8b2',.35,m=.7); Mver=mat('hoja','2f6b2a',.42,ruido=(18,.45,3)); Mpas=mat('pasto','6fa52c',.5); Mbar=mat('barro','23262b',.6)
Mvid=vidrio('vidrio'); Mvas=vidrio('vaso',(.96,.98,1.),.16)
# ---------- salon
n=len(SALON); G=.14
def corre(i):                                 # esquina exterior i
    a,b,c=SALON[i-1],SALON[i],SALON[(i+1)%n]; d1=(b-a).normalized(); d2=(c-b).normalized(); n1=Vector((d1.y,-d1.x)); n2=Vector((d2.y,-d2.x)); k=n1.dot(n2); return b+(n1+n2)*(G/(1+k))
EXT=[corre(i) for i in range(n)]
prisma('losa',EXT,-.19,-.004,Mlosa); prisma('piso',SALON,-.004,0,Mnavy); caja('tira naranja',-5.55,-1.16,.0,2.30,0,.004,Mnar)
PU=3                                          # la arista 3 es la entrada desde recepcion
for i in range(n):
    if i==PU: continue
    a,b,A_,B_=SALON[i],SALON[(i+1)%n],EXT[i],EXT[(i+1)%n]; pol=[a,b,B_,A_]
    if i==0:                                  # muro del letrero: rectangulo, vidrio en cuna y, pasada la viga, hasta el techo plano
        yv=YV[0]; h1,h2=(H0,H0) if ALTO else (HL,HN); prisma('muro letrero',[a,Vector((0,yv)),Vector((G,yv)),A_],0,h1,Mpar,Mtapa if ALTO else None); prisma('muro letrero 2',[Vector((0,yv)),b,B_,Vector((G,yv))],0,h2,Mpar,Mtapa if ALTO else None)
        t=lambda y:H0+PEND*y
        if ALTO: continue
        prisma('cuna vidrio',[(.05,0),(.05,yv),(.06,yv),(.06,0)],HL,[t(0)-.03,t(yv)-.03,t(yv)-.03,t(0)-.03],Mvid)
        me=mesh('riel',[(-.01,0,t(0)-.04),(-.01,yv,t(yv)-.04),(-.01,yv,t(yv)),(-.01,0,t(0)),(.09,0,t(0)-.04),(.09,yv,t(yv)-.04),(.09,yv,t(yv)),(.09,0,t(0))],[(0,1,2,3),(7,6,5,4),(3,2,6,7),(0,4,5,1),(0,3,7,4),(1,5,6,2)]); obj('riel',me,Mneg)
    elif i==1 and ALTO:
        (a0,a1),(b0_,b1)=J['fondo']; yf=a.y
        for q0,q1 in((0,b1),(b0_,a1),(a0,b.x)): prisma('muro fondo',[Vector((q0,yf)) if q0 else a,Vector((q1,yf)),Vector((q1,yf+G)) if q1!=b.x else B_,Vector((q0,yf+G)) if q0 else A_],0,HC,Mpar,Mtapa)
        for q0,q1,yy_ in((a1,a0,yf+.03),(b1,b0_,yf+.075)): caja('umbral',q1,q0,yf,yf+G,-.004,.004,Mtapa); caja('hoja',q1+.02,q0-.02,yy_,yy_+.04,0,HC*.94,Mcre)
    elif i==7: prisma('muro TV',pol,0,H0,Mpar,Mtapa if ALTO else None)
    else: prisma('muro',pol,0,HC if ALTO else 3.3,Mpar,Mtapa if ALTO else None)
cx0,cx1,cy0,cy1=J['columna']; caja('columna',cx0,cx1,cy0,cy1,0,HN,Mpar,.006)
if ALTO: caja('tapa columna',cx0+.004,cx1-.004,cy0+.004,cy1-.004,HN,HN+.004,Mtapa)
# entrada de vidrio desde recepcion
p,q=SALON[3],SALON[4]; u=(q-p).normalized(); L=(q-p).length; hz=2.08
def marco(s0,s1,z0,z1,g=.05,m=Mcre):
    c=[p+u*s0,p+u*s1]; w=Vector((-u.y,u.x))*g/2; prisma('marco',[c[0]-w,c[1]-w,c[1]+w,c[0]+w],z0,z1,m)
if ALTO:
    marco(.02,.07,0,hz); marco(L-.07,L-.02,0,hz); marco(.02,L-.02,hz-.05,hz); marco(L/2-.025,L/2+.025,0,hz); marco(.07,L-.07,.0,hz-.05,.008,vidrio('vidrio claro',(.98,.99,1.),.03))
else:
    marco(.02,.07,0,hz); marco(L-.07,L-.02,0,hz); marco(.02,L-.02,hz-.05,hz); marco(L/2-.025,L/2+.025,0,hz); marco(.07,L-.07,0,hz-.05,.008,Mvid); marco(0,L,hz,3.2,.12,Mpar)
# letrero
from mathutils import Matrix
def letras(nm,ex,bis,m,dx):
    tx=bpy.data.curves.new(nm,'FONT'); tx.font=bpy.data.fonts.load(AQ+'/st800.ttf',check_existing=True); tx.body='Houston,\ntenemos\nuna idea.'; tx.size=.362; tx.space_line=.94; tx.extrude=ex; tx.bevel_depth=bis; tx.materials.append(m); o=obj(nm,tx); bpy.context.view_layer.update()
    b0=[Vector(c) for c in o.bound_box]; xm=min(c.x for c in b0)+bis; xM=max(c.x for c in b0)-bis; ym=min(c.y for c in b0); yM=max(c.y for c in b0); k=1.30/(xM-xm)
    o.matrix_world=Matrix.Translation(Vector((dx,2.98+xm*k,1.62-(ym+yM)/2*k)))@Matrix(((0,0,-1,0),(-1,0,0,0),(0,1,0,0),(0,0,0,1)))@Matrix.Diagonal((k,k,1,1)); return o
letras('letrero canto',.020,.0,mat('canto letrero','f1dfb4',.5,em='ffd48a' if ALTO else 'ffc94e',es=num('canto',.10 if ALTO else 1.5)),-.045); letras('letrero cara',.0,.0,luz_mat('neon','ffe2a6',num('neon',2.2 if ALTO else 5.)),-.0665)
area((-.10,2.33,1.62),(.5,2.33,1.62),1.25,num('halo',3 if ALTO else .01),(1,.80,.48),.85)
# TV
tc,tw,th,tz=TV; caja('tv',tc-tw/2,tc+tw/2,.02,.075,tz,tz+th,Mneg,.006); caja('tv filo',tc-tw/2-.004,tc+tw/2+.004,.03,.062,tz-.004,tz+th+.004,Mpla)
im=bpy.data.images.load(AQ+'/'+OP.get('tv','tv.png')); Mtv=bpy.data.materials.new('pantalla'); Mtv.use_nodes=True; nt=Mtv.node_tree; b=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=im; nt.links.new(ti.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=num('tvs',1.5); b.inputs['Base Color'].default_value=(.004,.004,.005,1); b.inputs['Roughness'].default_value=.12
g=.012; me=mesh('pantalla',[(tc+tw/2-g,.0765,tz+g),(tc-tw/2+g,.0765,tz+g),(tc-tw/2+g,.0765,tz+th-g),(tc+tw/2-g,.0765,tz+th-g)],[(3,2,1,0)]); uv=me.uv_layers.new(); 
for l,t in zip(me.polygons[0].loop_indices,((0,1),(1,1),(1,0),(0,0))): uv.data[l].uv=t
obj('pantalla',me,Mtv)
# musica: receptor, tornamesa y bocinas
def bocina(x): caja('bocina',x-.17,x+.17,.12,.44,0,.58,Mneg2,.008); caja('tela',x-.15,x+.15,.44,.446,.03,.55,Mneg)
MX=-3.47; bocina(MX+.62 if LAY!='auditorio' else -1.55); bocina(MX-.62 if LAY!='auditorio' else -5.95)
if LAY!='auditorio':
    for x in(MX-.27,MX+.27):
        for y in(.14,.50): tubo('pata',[(x,y,0),(x,y,.50)],.009,Mneg)
        tubo('t',[(x,.14,.01),(x,.50,.01)],.009,Mneg)
    caja('repisa',MX-.28,MX+.28,.13,.51,.50,.515,Mneg); caja('receptor',MX-.25,MX+.25,.16,.49,.52,.66,Mpla,.006); caja('dial',MX-.10,MX+.17,.49,.494,.585,.635,Mneg); caja('plato',MX-.25,MX+.25,.15,.50,.66,.70,Mneg2,.006); caja('tapa acrilica',MX-.245,MX+.245,.155,.495,.70,.80,vidrio('acrilico',(.35,.36,.38),.12),.004)
    torno('disco',[(0,.703),(.145,.703),(.145,.706),(0,.707)],Mneg,48,(MX+.03,.32,0))
# plantas altas de las esquinas
def hoja(L_,W_,cae):
    v=[];f=[];N=9
    for i in range(N+1):
        t=i/N; w=W_*math.sin(math.pi*min(1,t*.94+.05))**.75*(1-.25*t); x=L_*t; z=.25*L_*math.sin(t*1.7)-cae*L_*t*t
        for s in(-1,-.5,0,.5,1): v.append((x,s*w/2,z+abs(s)*w*.22))
    for i in range(N):
        for j in range(4): a=i*5+j; f.append((a,a+5,a+6,a+1))
    return mesh('hoja',v,f,True)
hojas=[hoja(.34,.135,.55),hoja(.40,.15,.8),hoja(.30,.12,.35)]
for me in hojas: me.materials.append(Mver)
for (x,y),sem in zip(J['plantas'],(3,11)):
    rr=random.Random(sem); torno('maceta',[(0,0),(.12,0),(.155,.30),(.135,.30),(.13,.26),(0,.26)],Mbar,40,(x,y,0))
    for t in range(5):
        a=rr.uniform(0,6.28); inc=rr.uniform(.03,.13); alt=rr.uniform(.75,1.22); P=[(x+math.cos(a)*inc*s*1.3,y+math.sin(a)*inc*s*1.3,.24+alt*s) for s in(0,.25,.5,.75,1)]; tubo('tallo',P,.010,Mver)
        for k_ in range(7):
            s=.35+.65*k_/6; b_=a+k_*2.4+rr.uniform(-.4,.4); bx=x+math.cos(a)*inc*s*1.3; by=y+math.sin(a)*inc*s*1.3
            ex,ey=bx+math.cos(b_)*.36,by+math.sin(b_)*.36
            if ey<.05: b_=-b_
            if ex>-.03: b_=math.pi-b_
            h_=obj('hoja',rr.choice(hojas),None,(bx,by,.24+alt*s)); h_.rotation_euler=(rr.uniform(-.3,.3),-rr.uniform(.15,.75)*(.6+.6*s),b_); e=rr.uniform(.72,.98); h_.scale=(e,e,e)
# ---------- muebles
def pieza(nm):
    z=np.load(f'{AQ}/{nm}.npz'); me=bpy.data.meshes.new(nm); V,F_=z['v'],z['f']; me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); me.loops.add(F_.size); me.loops.foreach_set('vertex_index',F_.ravel()); me.polygons.add(len(F_)); me.polygons.foreach_set('loop_start',np.arange(0,F_.size,3)); me.update(calc_edges=True); me.validate()
    o=obj(nm,me,Mcor); s=o.modifiers.new('s','SMOOTH'); s.factor=.5; s.iterations=int(num('it',4)); d=o.modifiers.new('d','DECIMATE'); d.ratio=num('dec',.25 if not ALTO else .12)
    dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=m2
    for p_ in m2.polygons: p_.use_smooth=True
    return fuera(o)
if D['sillas']: S=pieza('silla')
if D['bancos'] or LAY=='auditorio': B=pieza('silla_alta')
R=random.Random(5)
for x,y,r in D['sillas']:
    d=.012 if LAY=='auditorio' else .02; copia(S,(x+R.uniform(-d,d),y+R.uniform(-d,d),0),math.radians(r+R.uniform(-1.6,1.6)))
for x,y,r in D['bancos']: copia(B,(x,y,0),math.radians(r+R.uniform(-9,9)))
def junta(n_,partes):                          # une varias piezas en una sola malla para copiarla
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); V=[];F=[];mi=[];ms=[];su=[]
    for o_ in partes:
        e=o_.evaluated_get(dg); m_=e.to_mesh(); k_=len(V); V+=[o_.matrix_world@v.co for v in m_.vertices]
        ma=[s.material for s in o_.material_slots]
        for p_ in m_.polygons:
            t=ma[p_.material_index] if ma else None
            if t not in ms: ms.append(t)
            F.append(tuple(k_+i for i in p_.vertices)); mi.append(ms.index(t)); su.append(p_.use_smooth)
        e.to_mesh_clear()
    me=mesh(n_,V,F); [me.materials.append(t) for t in ms]; me.polygons.foreach_set('material_index',mi); me.polygons.foreach_set('use_smooth',su)
    for o_ in partes: bpy.data.objects.remove(o_)
    return fuera(obj(n_,me))
def maceta():
    P=[torno('m',[(0,0),(.034,0),(.037,.004),(.037,.072),(.033,.072),(.032,.060),(0,.060)],Mbla,32)]; v=[];f=[]; rr=random.Random(2)
    for i in range(95):
        a=rr.uniform(0,6.28); r0=rr.uniform(0,.026); h_=rr.uniform(.06,.115); inc=rr.uniform(.1,.62); x,y=r0*math.cos(a),r0*math.sin(a); dx,dy=math.cos(a)*inc,math.sin(a)*inc; w_=.0017; k_=len(v)
        for s in(0,.35,.7,1): v+= [(x+dx*h_*s*s-dy*w_*(1-s),y+dy*h_*s*s+dx*w_*(1-s),.058+h_*s*(1-.25*s*inc)),(x+dx*h_*s*s+dy*w_*(1-s),y+dy*h_*s*s-dx*w_*(1-s),.058+h_*s*(1-.25*s*inc))]
        f+=[(k_+2*q,k_+2*q+1,k_+2*q+3,k_+2*q+2) for q in range(3)]
    P.append(obj('pasto',mesh('pasto',v,f),Mpas)); return junta('maceta',P)
MAC=maceta()
if D['altas']:
    zt=1.08; tab=[torno('t',[(0,zt-.022),(.292,zt-.022),(.299,zt-.017),(.300,zt-.010),(.299,zt-.004),(.294,zt),(0,zt)],Mtab,72),caja('poste',-.036,.036,-.036,.036,.012,zt-.022,Mneg,.003),caja('base',-.21,.21,-.21,.21,0,.012,Mneg,.003),caja('cruz',-.16,.16,-.16,.16,zt-.030,zt-.022,Mneg)]
    TA=junta('mesa alta',tab)
    bebida=lambda c: mat('bebida',c,.08,coat=.5)
    def vaso(c): return junta('vaso',[torno('v',[(.026,0),(.031,.004),(.034,.095),(.0325,.095),(.029,.008),(0,.008)],Mvas,32),torno('b',[(0,.009),(.0285,.009),(.0315,.068),(0,.068)],bebida(c),32)])
    VA=[vaso('d98a2b'),vaso('d8452f'),vaso('e9d9b0')]
    for i,(x,y) in enumerate(D['altas']):
        copia(TA,(x,y,0),math.radians((3,-4,5,-2,4,-3,2,-5,3,-2,4)[i%11])); copia(MAC,(x+.02,y-.015,zt),i*1.1)
        for k_ in range((3,2,3,2,3,3,2,3,2,3,2)[i%11]):
            a=i*.9+k_*2.2; copia(VA[(i+k_)%3],(x+.19*math.cos(a),y+.19*math.sin(a),zt),a)
if D['mesas']:
    a,b=1.20,.50; zt=.745; P=[caja('t',-a/2,a/2,-b/2,b/2,zt-.022,zt,Mtab,.005)]
    for s in(-1,1): P+= [caja('p',s*.40-.03,s*.40+.03,-.03,.03,.012,zt-.022,Mneg,.003),caja('b',s*.40-.055,s*.40+.055,-.215,.215,0,.012,Mneg,.003),caja('c',s*.40-.03,s*.40+.03,-.20,.20,zt-.034,zt-.022,Mneg)]
    ME=junta('mesa',P); cuad=[junta('cuaderno',[caja('c',-.075,.075,-.105,.105,0,.011,mat('pasta',c,.6),.002),caja('h',-.072,.074,-.102,.102,.0015,.0095,Mbla),tubo('l',[(.09,-.06,.005),(.098,.075,.005)],.0042,Mneg)]) for c in('e55c41','ece4d6','efa441')]
    taza=junta('taza',[torno('p',[(0,.002),(.045,.002),(.066,.012),(.068,.013),(.045,.006),(0,.006)],Mbla,40),torno('t',[(0,.008),(.022,.008),(.034,.030),(.038,.060),(.0355,.060),(.031,.030),(.0,.016)],Mbla,40),torno('k',[(0,.052),(.0348,.052)],mat('cafe','3a1d0e',.15),40),tubo('a',[(.036,0,.050),(.050,0,.052),(.056,0,.040),(.050,0,.026),(.033,0,.024)],.0038,Mbla)])
    for i,(x,y) in enumerate(D['mesas']):
        copia(ME,(x,y,0),0)
        for s in(-1,1): copia(cuad[R.randrange(3)],(x+s*.30+R.uniform(-.02,.02),y+.06+R.uniform(-.015,.015),zt),math.pi+R.uniform(-.13,.13))
        copia(taza if i%2 else MAC,(x+R.uniform(-.02,.02),y-.08,zt),R.uniform(0,6))
if D.get('tarima'):
    h=np.zeros((128,128)); yy,xx=np.mgrid[0:128,0:128]
    for ccx,ccy,s in((32,32,1),(96,96,1),(96,32,-1),(32,96,-1)):
        u_=((xx-ccx)+s*(yy-ccy))/1.414; v_=((xx-ccx)-s*(yy-ccy))/1.414; h=np.maximum(h,np.clip(1-(u_/27)**2-(v_/7)**2,0,1)**.5)
    ig=bpy.data.images.new('rombo',128,128,float_buffer=True); px=np.ones((128,128,4),'f4'); px[...,:3]=h[...,None]; ig.pixels.foreach_set(px.ravel())
    Mrom=mat('rombo','101113',.28,m=.55); nt=Mrom.node_tree; tc_=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(14,14,14); ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=ig; ti.projection='BOX'; bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=.55; bm.inputs['Distance'].default_value=.004
    nt.links.new(tc_.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],ti.inputs[0]); nt.links.new(ti.outputs[0],bm.inputs['Height']); nt.links.new(bm.outputs[0],nt.nodes['Principled BSDF'].inputs['Normal'])
    x0,x1,y0,y1=J['tarima']; caja('tarima',x0,x1,y0,y1,.0,.16,Mrom,.006)
if LAY=='auditorio':                          # lugar de quien expone, a un lado de la TV para no taparla
    zt,mx,my,sx_,sy_=(.16,-3.05,1.30,-4.05,1.22) if D.get('tarima') else (0,-5.22,1.05,-5.78,1.0)
    torno('pie',[(0,0),(.13,0),(.13,.012),(.02,.025),(0,.025)],Mneg,40,(mx,my,zt)); tubo('m',[(mx,my,zt+.01),(mx,my,zt+1.44)],.009,Mneg); tubo('m2',[(mx,my,zt+1.43),(mx,my+.05,zt+1.49)],.011,Mneg2); torno('mic',[(0,0),(.022,.006),(.026,.030),(.022,.052),(0,.058)],Mneg2,24,(mx,my+.055,zt+1.475)); copia(B,(sx_,sy_,zt),math.radians(-14))
# ---------- techo y luces
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes['Background']
if ALTO:
    sc.render.film_transparent=True; bg.inputs[0].default_value=(.86,.92,1,1); bg.inputs[1].default_value=num('amb',.42)
    me=mesh('sombra',[(-40,-40,-.141),(40,-40,-.141),(40,40,-.141),(-40,40,-.141)],[(0,1,2,3)]); o=obj('sombra',me,mat('s','ffffff',1)); o.is_shadow_catcher=True
    area((-3.4,4.2,8.5),(-3.4,4.1,0),6.5,num('cenital',470),(1,.965,.92)); area((-10.5,12.5,9.5),(-3.2,2.6,.6),3.2,num('llave',1250),(1,.93,.84)); area((4.5,10,7),(-3,3,.5),4,num('rell',260),(.78,.88,1))
    for x in(-1.05,-5.45): foco((x,.42,2.75),(x,-.02,1.95),num('lava',30),(1,.90,.74),78)
else:
    bg.inputs[1].default_value=.0
    for sx in(-1.05,-5.45): foco((sx,.42,2.62),(sx,-.02,1.9),num('lava',26),(1,.92,.80),80); torno('c',[(0,0),(.035,0),(.035,.11),(0,.11)],Mneg,24,(sx,.42,H0-.09))
    exec(open(AQ+'/techo.py').read())
# ---------- camara
cam=bpy.data.cameras.new('cam'); co=obj('cam',cam); sc.camera=co; W,H=int(num('w',1500)),int(num('h',1200))
def mira(pos,yaw,pit,f,ancho): co.location=pos; y,p_=math.radians(yaw),math.radians(pit); co.rotation_euler=Vector((math.cos(y)*math.cos(p_),math.sin(y)*math.cos(p_),math.sin(p_))).to_track_quat('-Z','Y').to_euler(); cam.sensor_fit='HORIZONTAL'; cam.sensor_width=36; cam.lens=f/ancho*36
if VISTA=='alto':
    az,el,di=math.radians(num('az',31)),math.radians(num('el',43)),num('di',17.5); t=Vector((num('tx',-3.55),num('ty',3.75),num('tz',.35))); co.location=t+Vector((-math.sin(az)*math.cos(el),math.cos(az)*math.cos(el),math.sin(el)))*di; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler(); cam.lens=num('lens',50)
elif VISTA=='A': mira((-7.04,5.0,1.43),-38.3,-4.5,1161,1620)
elif VISTA=='ojo': mira((num('cx',-7.10),num('cy',4.98),num('cz',1.68)),num('yaw',-37),num('pit',-9),num('f',900),1620)
elif VISTA=='fondo': mira((num('cx',-.50),num('cy',7.88),num('cz',1.70)),num('yaw',-129),num('pit',-9),num('f',900),1620)
elif VISTA=='B': mira((-.49,7.91,1.55),-128.6,-7.4,1138,1620)
else: mira((num('cx',-6.3),num('cy',7.75),num('cz',1.62)),num('yaw',-62),num('pit',-8),num('f',1000),1620)
cam.clip_start=.02
# ---------- salida
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; GPU=sys.platform=='darwin'                       # Metal en la Mac, procesador en cualquier otra maquina
if GPU:
    pr.compute_device_type='METAL'; pr.get_devices()
    for d in pr.devices: d.use=d.type=='METAL'
cy=sc.cycles; cy.device='GPU' if GPU else 'CPU'; cy.samples=int(num('s',64)); cy.use_adaptive_sampling=True; cy.adaptive_threshold=num('th',.02); cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=8; cy.diffuse_bounces=4; cy.glossy_bounces=4; cy.transparent_max_bounces=12; cy.transmission_bounces=6; cy.sample_clamp_indirect=6; cy.caustics_reflective=False; cy.caustics_refractive=False
sc.render.threads_mode='FIXED' if GPU else 'AUTO'; sc.render.threads=4 if GPU else sc.render.threads; sc.render.use_persistent_data=False
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.resolution_percentage=100; sc.view_settings.view_transform='AgX'; sc.view_settings.look=OP.get('look','AgX - Medium High Contrast').replace('_',' '); sc.view_settings.exposure=num('e',0)
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA' if ALTO else 'RGB'; sc.render.image_settings.color_depth='16'; sc.render.filepath=OUT
if 'zona' in OP: z=[float(v) for v in OP['zona'].split(',')]; sc.render.use_border=True; sc.render.use_crop_to_border=True; sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=z
if 'blend' in OP: bpy.ops.wm.save_as_mainfile(filepath=OP['blend'])
if OP.get('no')!='1': bpy.ops.render.render(write_still=True)
print('LISTO',LAY,VISTA)
