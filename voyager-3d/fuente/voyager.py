# Sala Voyager de NAVE Cafe en 3D, formato escuela. Uso: Blender -b --python voyager.py -- <alto|entrada|fondo|foto1|foto2> salida.png [pers=16|12 w=1500 h=1000 s=64 e=0 ...]
# Largo y entrada: plano acotado. Ancho, alturas y muebles: medidos en las dos fotos (la escala sale de la loseta de 24 pulgadas de la alfombra).
import bpy,sys,os,json,math,random,numpy as np
from mathutils import Vector,Matrix
AR=sys.argv[sys.argv.index('--')+1:]; VISTA,OUT=AR[:2]; OP=dict(a.split('=') for a in AR[2:]); AQ=os.path.dirname(os.path.abspath(__file__)); num=lambda k,d: float(OP.get(k,d)); ALTO=VISTA=='alto'; FOTO=VISTA.startswith('foto')
PERS=OP.get('pers','16'); J=json.load(open(AQ+f'/distribucion_{PERS}.json')); LX,A0,A1=J['LX'],J['A0'],J['A1']; crema=lambda x: A0+(A1-A0)*x/LX; random.seed(7)
Z0,PEND,TR=2.77,.0778,.075; cielo=lambda x: Z0+PEND*x                 # techo en la TV, pendiente hacia la ventana y moldura de madera
HC=num('hc',.16); G=.14; AL=.905; XA=1.40; PN=-.17; BO=.72             # corte de muros bajos, grueso, fondo y ancho de la entrada, panel liso, borde del ladrillo
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
exec(open(AQ+'/util.py').read())
# ---------- materiales
def img(n,datos=True): i=bpy.data.images.load(f'{AQ}/{n}.png',check_existing=True); i.colorspace_settings.name='Non-Color' if datos else 'sRGB'; return i
def con_uv(me,fn):                                                     # uv por posicion
    uv=me.uv_layers.new()
    for l in me.loops: uv.data[l.index].uv=fn(me.vertices[l.vertex_index].co)
    return me
def mat_ladrillo(n,base,tex,r,alto=.018):
    M=mat(n,base,r); nt=M.node_tree; b=nt.nodes['Principled BSDF']; h=nt.nodes.new('ShaderNodeTexImage'); h.image=img(tex+'_h'); h.interpolation='Cubic'; c=nt.nodes.new('ShaderNodeTexImage'); c.image=img(tex+'_c'); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; col=lin(base); mx.inputs[6].default_value=(*[min(1,v*1.08) for v in col],1); nt.links.new(c.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
    bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=num('lad',.75); bm.inputs['Distance'].default_value=alto; nt.links.new(h.outputs[0],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); return M
cNAR=OP.get('nar','dc9560'); cCRE=OP.get('cre','f1e6d0' if ALTO else 'ece4cf')
Mlad=mat_ladrillo('ladrillo crema',cCRE,'crema',.42); Mnar=mat_ladrillo('ladrillo naranja',cNAR,'naranja',.45); Mliso=mat('panel naranja',cNAR,.5,bump=(60,.05,.002)); Mcre=mat('muro crema',cCRE,.5,bump=(45,.06,.002)); Mtapa=mat('corte',OP.get('tapa','FFF5EE'),.7); Mlosa=mat('losa','d9cfc4',.8)
Mbla=mat('laminado blanco','e9e7e1',.30,bump=(900,.03,.0005),coat=.15); Mcan=mat('canto','1b1c1e',.42); Mneg=mat('negro','131416',.55,bump=(700,.10,.0004),spec=.32); Mneg2=mat('negro mate','17181a',.62); Mpat=mat('pata blanca','dcdcda',.42); Mrue=mat('rueda','e4e3df',.35); Mgom=mat('goma','141414',.7); Mblt=mat('blanco','eeece6',.45); Mpla=mat('aluminio','c9c9c6',.32,m=.75)
Mtel=mat('tela naranja',OP.get('tela','ad4e38'),.92,bump=(1500,.30,.0012),spec=.2); Mmal=mat('malla naranja',OP.get('malla','b85b38'),.85,bump=(1900,.35,.0012),spec=.2)
Mver=mat('hoja','2c5b2b',.38,ruido=(18,.45,3)); Mbar=mat('barro','2b2c2e',.6); Mvid=vidrio('vidrio')
def mat_alfombra():
    M=mat('alfombra','20222c',.96,spec=.12); nt=M.node_tree; b=nt.nodes['Principled BSDF']; c=nt.nodes.new('ShaderNodeTexImage'); c.image=img('alfombra_c',False); c.interpolation='Cubic'; hs=nt.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Value'].default_value=num('alf',1.05); hs.inputs['Saturation'].default_value=num('alfs',.95); nt.links.new(c.outputs[0],hs.inputs['Color']); nt.links.new(hs.outputs[0],b.inputs['Base Color'])
    h=nt.nodes.new('ShaderNodeTexImage'); h.image=img('alfombra_h'); bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=.6; bm.inputs['Distance'].default_value=.0022; nt.links.new(h.outputs[0],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); return M
Malf=mat_alfombra()
def mat_madera(base1,base2,ancho,junta,r):                             # tablillas a lo ancho (a lo largo de Y)
    M=mat('madera',base1,r,coat=.12); nt=M.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); se=nt.nodes.new('ShaderNodeSeparateXYZ'); co_=nt.nodes.new('ShaderNodeCombineXYZ'); nt.links.new(tc.outputs['Object'],se.inputs[0]); nt.links.new(se.outputs[1],co_.inputs[0]); nt.links.new(se.outputs[0],co_.inputs[1])
    br=nt.nodes.new('ShaderNodeTexBrick'); br.offset=.41
    for k,v in(('Scale',1.),('Brick Width',2.7),('Row Height',ancho),('Mortar Size',junta),('Mortar Smooth',.25),('Bias',.0)): br.inputs[k].default_value=v
    br.inputs['Color1'].default_value=(*lin(base1),1); br.inputs['Color2'].default_value=(*lin(base2),1); br.inputs['Mortar'].default_value=(*[v*.22 for v in lin(base1)],1); nt.links.new(co_.outputs[0],br.inputs['Vector'])
    mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.5,46,1); no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.; no.inputs['Detail'].default_value=6; nt.links.new(co_.outputs[0],mp.inputs[0]); nt.links.new(mp.outputs[0],no.inputs['Vector'])
    ra=nt.nodes.new('ShaderNodeValToRGB'); ra.color_ramp.elements[0].position=.30; ra.color_ramp.elements[0].color=(.66,.62,.60,1); ra.color_ramp.elements[1].position=.68; ra.color_ramp.elements[1].color=(1.08,1.06,1.03,1); nt.links.new(no.outputs['Fac'],ra.inputs[0]); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1.; nt.links.new(br.outputs['Color'],mx.inputs[6]); nt.links.new(ra.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
    bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=.6; bm.inputs['Distance'].default_value=.004; bm.invert=True; nt.links.new(br.outputs['Fac'],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); return M
Mmad=mat_madera(OP.get('mad1','5a4133'),OP.get('mad2','6b4f40'),.078,.0028,.34); Mmol=mat('moldura','4b3325',.45,ruido=(14,.18,4))
# ---------- salon
SALA=[Vector(p) for p in J['sala']]; me=mesh('piso',[(p.x,p.y,0) for p in SALA],[tuple(range(len(SALA)))]); con_uv(me,lambda c:((c.x+.20)/6.6,(c.y+.92)/5.4)); obj('piso',me,Malf)
n_=len(SALA)
def corre(i):
    a,b,c=SALA[i-1],SALA[i],SALA[(i+1)%n_]; d1=(b-a).normalized(); d2=(c-b).normalized(); n1=Vector((d1.y,-d1.x)); n2=Vector((d2.y,-d2.x)); k=n1.dot(n2); return b+(n1+n2)*(G/(1+k))
EXT=[corre(i) for i in range(n_)]; prisma('losa',EXT,-.19,-.004,Mlosa)
def pared(nm,p,q,zp,zq,m,uv=None):                                     # cara interior de un muro, de p a q, con altura zp y zq
    me=mesh(nm,[(p[0],p[1],0),(q[0],q[1],0),(q[0],q[1],zq),(p[0],p[1],zp)],[(0,1,2,3)])
    if uv: con_uv(me,uv)
    return obj(nm,me,m)
def macizo(i,h,tapa=True): a,b,A_,B_=SALA[i],SALA[(i+1)%n_],EXT[i],EXT[(i+1)%n_]; e=.002; w=(b-a).normalized(); o=Vector((w.y,-w.x))*e; return prisma('macizo',[a+o,b+o,B_,A_],0,h,Mcre,Mtapa if tapa else None)
hT=lambda x: cielo(x)-TR; bajo=lambda x: HC
# 0 muro de la puerta, 1 costado de la entrada, 2 muro sala 05, 3 ventana, 4 muro crema, 5 TV, 6 canto del ladrillo, 7 panel liso
alt=lambda x,i: (HC if ALTO and i<=3 else hT(x))
uvL=lambda f:(lambda c:(f(c)/6.4,c.z/3.4))
for i,(m,uv) in enumerate(((Mcre,None),(Mcre,None),(Mlad,uvL(lambda c:c.x+.13)),(Mlad,uvL(lambda c:c.y+.155)),(Mcre,None),(Mnar,lambda c:((c.y-.565)/2.6,c.z/3.0)),(Mliso,None),(Mliso,None))):
    a,b=SALA[i],SALA[(i+1)%n_]; ha,hb=alt(max(a.x,0),i),alt(max(b.x,0),i)
    if i==0:
        x0,x1=J['puerta']['bisagra'][0],J['puerta']['bisagra'][0]+J['puerta']['hoja']; tr=[(a.x,x0),(x1,b.x)]
        for p,q in tr: pared('muro puerta',(p,a.y),(q,a.y),ha,hb,m); prisma('macizo',[Vector((p,a.y-.002)),Vector((q,a.y-.002)),Vector((q if q!=b.x else EXT[1].x,a.y-G)),Vector((p if p!=a.x else EXT[0].x,a.y-G))],0,[ha,hb,hb,ha],Mcre,Mtapa)
        if not ALTO: pared('dintel',(x0,a.y),(x1,a.y),0,0,m); o=prisma('dintel',[Vector((x0,a.y)),Vector((x1,a.y)),Vector((x1,a.y-G)),Vector((x0,a.y-G))],2.10,[ha,hb,hb,ha],Mcre)
        continue
    pared('muro %d'%i,a,b,ha,hb,m,uv); macizo(i,[ha,hb,alt(max(EXT[(i+1)%n_].x,0),i),alt(max(EXT[i].x,0),i)])
bx,by=J['puerta']['bisagra']; hj=J['puerta']['hoja']; hz=HC*.94 if ALTO else 2.08; gp=math.radians(num('puerta',84 if ALTO else 0)); caja('hoja puerta',0,hj-.01,-.04,0,.004,hz,Mblt,.002,(bx,by-.0,0),gp)
if ALTO: caja('umbral',bx,bx+hj,by-G,by,-.004,.003,Mtapa)
# ---------- muro de la TV
tc,tw,tz,th=1.945,1.55,1.43,.87; caja('tv',.045,.085,tc-tw/2,tc+tw/2,tz,tz+th,Mneg,.005); caja('soporte',.0,.05,tc-.3,tc+.3,tz+.2,tz+.65,Mneg2)
im=bpy.data.images.load(AQ+'/'+OP.get('tv','tv.png')); Mtv=bpy.data.materials.new('pantalla'); Mtv.use_nodes=True; nt=Mtv.node_tree; b=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=im; nt.links.new(ti.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=num('tvs',1.3); b.inputs['Base Color'].default_value=(.004,.004,.005,1); b.inputs['Roughness'].default_value=.12
g=.011; me=mesh('pantalla',[(.0862,tc-tw/2+g,tz+g),(.0862,tc+tw/2-g,tz+g),(.0862,tc+tw/2-g,tz+th-g),(.0862,tc-tw/2+g,tz+th-g)],[(0,1,2,3)]); uv=me.uv_layers.new(); ar=im.size[0]/im.size[1]; rec=(tw-2*g)/(th-2*g); dv=(1-min(1,ar/rec))/2
for l,t in zip(me.polygons[0].loop_indices,((0,dv),(1,dv),(1,1-dv),(0,1-dv))): uv.data[l].uv=t
obj('pantalla',me,Mtv); caja('barra de sonido',.02,.10,tc-.50,tc+.50,tz-.085,tz-.02,Mneg2,.012)
def placa(x,y,z,rz,hu=2):                                              # apagador o tomacorriente
    caja('placa',-.036,.036,-.007,0,-.058,.058,Mblt,.003,(x,y,z),rz); [caja('mod',-.013,.013,-.010,-.006,s*.024-.017,s*.024+.017,Mbla,.002,(x,y,z),rz) for s in((-1,1) if hu==2 else (0,))]
incl=math.atan2(A1-A0,LX)
for x,z in((2.05,1.22),(3.15,.95),(3.32,1.0)): placa(x,crema(x)-.001,z,incl)
if not ALTO: placa(LX-.001,1.13,1.24,-math.pi/2,1); placa(LX-.001,1.13,.82,-math.pi/2)
# ---------- pizarra blanca con ruedas
def pizarra(x,y,rz):
    P=[]; w,h,z=1.20,.90,.66; T=lambda o: P.append(o)
    T(caja('p',-w/2,w/2,-.012,.012,z,z+h,mat('pizarra','f3f4f5',.16,coat=.4)))
    for a in((-w/2-.012,w/2+.012,z-.014,z+.014),(-w/2-.012,w/2+.012,z+h-.014,z+h+.014)): T(caja('m',a[0],a[1],-.016,.016,a[2],a[3],Mpla,.004))
    for s in(-1,1): T(caja('m',s*w/2-.014,s*w/2+.014,-.016,.016,z,z+h,Mpla,.004)); T(caja('parante',s*(w/2+.045)-.016,s*(w/2+.045)+.016,-.016,.016,.10,1.20,Mpat,.004)); T(caja('pie',s*(w/2+.045)-.016,s*(w/2+.045)+.016,-.27,.27,.075,.105,Mpat,.006)); T(torno('perilla',[(0,0),(.022,0),(.022,.03),(0,.03)],Mneg,24)); P[-1].location=(s*(w/2+.062),0,1.12); P[-1].rotation_euler=(0,math.pi/2*s,0)
    for s in(-1,1):
        for t in(-1,1): T(torno('r',[(0,-.012),(.026,-.012),(.030,-.008),(.030,.008),(.026,.012),(0,.012)],Mgom,24)); P[-1].location=(s*(w/2+.045),t*.245,.032); P[-1].rotation_euler=(0,math.pi/2,0); T(caja('h',s*(w/2+.045)-.010,s*(w/2+.045)+.010,t*.245-.010,t*.245+.010,.03,.08,Mneg2))
    T(caja('travesano',-w/2-.045,w/2+.045,-.012,.012,.30,.33,Mpat,.004)); T(caja('charola',-.30,.30,-.075,-.012,z-.012,z+.004,Mpla,.003))
    for x_,c in((-.18,'c8372d'),(-.05,'1f3f8f'),(.08,'17181a')): T(tubo('plumon',[(x_,-.045,z+.012),(x_+.11,-.043,z+.012)],.0075,mat('plumon',c,.4)))
    bpy.context.view_layer.update(); V=Matrix.Translation((x,y,0))@Matrix.Rotation(rz,4,'Z')
    for o in P: o.matrix_world=V@o.matrix_world
if FOTO: pizarra(.60,1.88,math.pi/2)
elif J['pizarra']: pizarra(*J['pizarra'])
# ---------- planta
def hoja(L_,W_,cae):
    v=[];f=[];N=10
    for i in range(N+1):
        t=i/N; w=W_*math.sin(math.pi*min(1,t*.94+.05))**.75*(1-.25*t); x=L_*t; z=.25*L_*math.sin(t*1.7)-cae*L_*t*t
        for s in(-1,-.5,0,.5,1): v.append((x,s*w/2,z+abs(s)*w*.22))
    for i in range(N):
        for j in range(4): a=i*5+j; f.append((a,a+5,a+6,a+1))
    return mesh('hoja',v,f,True)
hojas=[hoja(.30,.125,.55),hoja(.34,.135,.8),hoja(.26,.11,.35)]; [m.materials.append(Mver) for m in hojas]
rr=random.Random(4); qx,qy=(.27,A0-.27) if FOTO else J['planta']; torno('maceta',[(0,0),(.115,0),(.15,.28),(.13,.28),(.125,.25),(0,.25)],Mbar,40,(qx,qy,0)); torno('tierra',[(0,.245),(.126,.245)],mat('tierra','2a1c14',.9),40,(qx,qy,0))
for t in range(5):
    a=rr.uniform(0,6.28); inc=rr.uniform(.03,.10); alt_=rr.uniform(.45,.80); P=[(qx+math.cos(a)*inc*s*1.3,qy+math.sin(a)*inc*s*1.3,.22+alt_*s) for s in(0,.25,.5,.75,1)]; tubo('tallo',P,.008,Mver)
    for k_ in range(6):
        s=.35+.65*k_/5; b_=a+k_*2.4+rr.uniform(-.4,.4); hx=qx+math.cos(a)*inc*s*1.3; hy=qy+math.sin(a)*inc*s*1.3
        if hx+math.cos(b_)*.30<.03: b_=math.pi-b_
        if hy+math.sin(b_)*.30>crema(hx)-.03: b_=-b_
        h_=obj('hoja',rr.choice(hojas),None,(hx,hy,.22+alt_*s)); h_.rotation_euler=(rr.uniform(-.3,.3),-rr.uniform(.2,.8)*(.6+.6*s),b_); e=rr.uniform(.72,.98); h_.scale=(e,e,e)
# ---------- muebles
def junta(nm,partes,molde=True):
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); V=[];F=[];mi=[];ms=[];su=[]
    for o_ in partes:
        e=o_.evaluated_get(dg); m_=e.to_mesh(); k_=len(V); V+=[o_.matrix_world@v.co for v in m_.vertices]; ma=[s.material for s in o_.material_slots]
        for p_ in m_.polygons:
            t=ma[p_.material_index] if ma else None
            if t not in ms: ms.append(t)
            F.append(tuple(k_+i for i in p_.vertices)); mi.append(ms.index(t)); su.append(p_.use_smooth)
        e.to_mesh_clear()
    me=mesh(nm,V,F); [me.materials.append(t) for t in ms]; me.polygons.foreach_set('material_index',mi); me.polygons.foreach_set('use_smooth',su)
    for o_ in partes: bpy.data.objects.remove(o_)
    o=obj(nm,me); return fuera(o) if molde else o
def rueda(nm,r,an,m_,g_):                                              # rueda acostada sobre X
    a=torno(nm,[(0,-an/2),(r*.74,-an/2),(r*.76,-an/2+.001),(r*.76,an/2-.001),(r*.74,an/2),(0,an/2)],m_,28); b=torno(nm,[(r*.76,-an/2),(r*.95,-an/2),(r,-an/2+.004),(r,an/2-.004),(r*.95,an/2),(r*.76,an/2)],g_,28); a.rotation_euler=b.rotation_euler=(0,math.pi/2,0); return [a,b]
def tubo_r(nm,pts,rs,m):                                               # tubo de grosor variable
    cu=bpy.data.curves.new(nm,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=1.; cu.bevel_resolution=5; cu.use_fill_caps=True; s=cu.splines.new('NURBS'); s.points.add(len(pts)-1); s.order_u=3; s.use_endpoint_u=True; s.resolution_u=8
    for p,q,r in zip(s.points,pts,rs): p.co=(*q,1); p.radius=r
    cu.materials.append(m); return obj(nm,cu)
def redondo(L_,W_,r,k=8): return [Vector((sx*(L_/2-r)+r*math.cos(a),sy*(W_/2-r)+r*math.sin(a))) for sx,sy,a0 in((1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)) for a in [math.radians(a0+90*i/k) for i in range(k+1)]]
def mesa():                                                            # tablero abatible 1.20 x 0.60, largo en Y; patas en V invertida con ruedas
    L_,W_,Z_=J['mesa']; t=prisma('t',redondo(W_,L_,.045),Z_-.027,Z_-.0012,Mcan); bv=t.modifiers.new('b','BEVEL'); bv.width=.005; bv.segments=3; bv.limit_method='ANGLE'; bv.angle_limit=math.radians(50); P=[t,prisma('tb',redondo(W_-.009,L_-.009,.041),Z_-.004,Z_,Mbla)]
    for s in(-1,1):
        y=s*.545; P+=[torno('poste',[(.0255,.235),(.0255,Z_-.03)],Mneg,32,(0,y,0)),torno('union',[(.0,.222),(.026,.224),(.031,.236),(.031,.262),(.0275,.274),(.0255,.275)],Mpat,32,(0,y,0)),caja('placa',-.20,.20,y-.022,y+.022,Z_-.043,Z_-.027,Mneg,.003)]
        for d in(-1,1):
            P.append(tubo_r('brazo',[(0,y,.248),(d*.05,y,.240),(d*.13,y,.198),(d*.205,y,.150),(d*.243,y,.128),(d*.258,y,.118),(d*.260,y,.096),(d*.260,y,.082)],[.027,.0245,.0205,.0180,.0170,.0165,.0160,.0155],Mpat)); w=[]
            for t_ in(-1,1): w+=[(q,t_) for q in rueda('r',.0375,.016,Mrue,Mgom)]
            gi=math.radians(38*d*s+(90 if s>0 else 60)); 
            for q,t_ in w: q.location=(d*.260+math.cos(gi)*(t_*.0135)-math.sin(gi)*.012,y+math.sin(gi)*(t_*.0135)+math.cos(gi)*.012,.0375); q.rotation_euler=(0,math.pi/2,gi)
            P+= [q for q,_ in w]; P.append(caja('horq',-.004,.004,-.018,.022,.034,.088,Mpat,.002,(d*.260,y,0),gi))
    P+=[caja('viga',-.018,.018,-.545,.545,Z_-.066,Z_-.043,Mneg,.003),caja('palanca',.12,.16,-.36,-.29,Z_-.052,Z_-.028,Mneg2,.004)]; return junta('mesa',P)
def pieza(k,m):
    z=np.load(AQ+'/silla_oficina.npz'); V,F_=z[k+'_v'],z[k+'_f']; me=bpy.data.meshes.new(k); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); me.loops.add(F_.size); me.loops.foreach_set('vertex_index',F_.ravel()); me.polygons.add(len(F_)); me.polygons.foreach_set('loop_start',np.arange(0,F_.size,3)); me.update(calc_edges=True); me.validate()
    o=obj(k,me,m); s=o.modifiers.new('s','SMOOTH'); s.factor=.5; s.iterations=int(num('it',4)); d=o.modifiers.new('d','DECIMATE'); d.ratio=num('dec',.15 if ALTO else .35)
    dg=bpy.context.evaluated_depsgraph_get(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=m2
    for p_ in m2.polygons: p_.use_smooth=True
    return o
def silla():                                                           # parte de arriba (gira con el asiento) y base de cinco puntas, por separado
    A=[pieza('respaldo',Mmal),pieza('asiento',Mtel),pieza('marco',Mneg),pieza('charola',Mneg2),pieza('brazos',Mneg)]
    A+=[caja('mecanismo',-.075,.075,-.125,.075,.322,.376,Mneg2,.012),torno('perilla',[(0,0),(.020,0),(.0235,.005),(.0235,.062),(.019,.068),(0,.068)],Mneg2,28,(-.0,-.150,.262)),torno('perno',[(.010,0),(.010,.05)],Mneg2,16,(0,-.150,.32)),tubo('palanca',[(.05,.03,.352),(.16,.035,.350),(.275,.045,.336)],.0052,Mneg),caja('paleta',-.030,.030,-.011,.011,-.004,.004,Mneg,.003,(.292,.047,.333),.1),torno('piston',[(.0145,.255),(.0145,.33)],mat('cromo','3a3b3d',.25,m=.8),24)]
    B=[torno('columna',[(0,.052),(.0215,.052),(.0255,.060),(.0255,.262),(.022,.268),(.0145,.268)],Mneg2,32),torno('cubo',[(.0,.082),(.036,.082),(.040,.092),(.040,.132),(.034,.142),(.0,.142)],Mneg,32)]
    for k in range(5):
        a=2*math.pi*k/5; c,s=math.cos(a),math.sin(a); v=[]
        for r,w_,zt_,g_ in((.020,.027,.140,.040),(.10,.0245,.133,.036),(.22,.0195,.114,.028),(.315,.0160,.094,.022),(.338,.0130,.088,.018)):
            for dx,z_ in((-w_,zt_-g_),(w_,zt_-g_),(w_*.86,zt_),(-w_*.86,zt_)): v.append((r*c-dx*s,r*s+dx*c,z_))
        f=[(3,2,1,0),(16,17,18,19)]+[(4*i+q,4*i+(q+1)%4,4*i+4+(q+1)%4,4*i+4+q) for i in range(4) for q in range(4)]; o=obj('punta',mesh('punta',v,f),Mneg); b=o.modifiers.new('b','BEVEL'); b.width=.0045; b.segments=3; b.limit_method='ANGLE'; b.angle_limit=math.radians(35); B.append(o)
        gi=a+1.1+k*1.9; x,y=.335*c,.335*s; B.append(torno('vast',[(.0055,.04),(.0055,.085)],Mneg2,12,(x,y,0)))
        for t in(-1,1):
            q=torno('r',[(0,-.0085),(.0225,-.0085),(.0265,-.005),(.0265,.005),(.0225,.0085),(0,.0085)],Mgom,24); q.location=(x+math.cos(gi)*t*.0145-math.sin(gi)*.012,y+math.sin(gi)*t*.0145+math.cos(gi)*.012,.0265); q.rotation_euler=(0,math.pi/2,gi); B.append(q)
        B.append(caja('capota',-.0055,.0055,-.020,.030,.022,.058,Mneg2,.003,(x,y,0),gi))
    return junta('silla arriba',A),junta('silla base',B)
ME=mesa(); SA,SB=silla(); R=random.Random(5)
if FOTO:                                                               # acomodo de las fotos, solo para comparar
    gx,gy,gg=1.612,1.715,math.radians(1.4); Q=lambda a,b:(gx+a*math.cos(gg)-b*math.sin(gg),gy+a*math.sin(gg)+b*math.cos(gg))
    for a,b,r in((.30,0,0),(1.205,.302,90),(1.205,-.302,90),(2.41,.302,90),(2.41,-.302,90),(3.32,0,0)): x,y=Q(a,b); copia(ME,(x,y,0),math.radians(r)+gg)
    for x,y,r,b in((2.46,2.55,182,10),(3.13,2.58,178,40),(4.10,2.50,186,20),(5.42,1.95,92,15),(2.86,.98,-14,-8),(3.75,.93,-6,30),(4.72,.93,-2,12),(2.32,.88,38,20))[:int(num('nsillas',8))]: copia(SA,(x,y,0),math.radians(r)); copia(SB,(x,y,0),math.radians(b))
else:
    for x,y in J['mesas']: copia(ME,(x,y,0),0)
    for x,y,b in J['sillas']: copia(SA,(x+R.uniform(-.012,.012),y,0),math.radians(90+R.uniform(-2.5,2.5))); copia(SB,(x,y,0),math.radians(b))
# ---------- ventana, techo y luces
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes['Background']
exec(open(AQ+('/luz_alto.py' if ALTO else '/interior.py')).read())
# ---------- camara
cam=bpy.data.cameras.new('cam'); co=obj('cam',cam); sc.camera=co; W,H=int(num('w',1500)),int(num('h',1000)); cam.clip_start=.02
def mira(pos,yaw,pit,f,ancho=1620): co.location=pos; y,p_=math.radians(yaw),math.radians(pit); co.rotation_euler=Vector((math.cos(y)*math.cos(p_),math.sin(y)*math.cos(p_),math.sin(p_))).to_track_quat('-Z','Y').to_euler(); cam.sensor_fit='HORIZONTAL'; cam.sensor_width=36; cam.lens=f/ancho*36
if ALTO:
    az,el,di=math.radians(num('az',-52)),math.radians(num('el',44)),num('di',14.7); t=Vector((num('tx',2.98),num('ty',1.62),num('tz',.55))); co.location=t+Vector((math.cos(az)*math.cos(el),math.sin(az)*math.cos(el),math.sin(el)))*di; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler(); cam.lens=num('lens',50)
elif FOTO:                                                             # camaras calibradas de las dos fotos
    q=json.load(open(OP['calib'])); k=0 if VISTA=='foto1' else 9; f,cy_,C,rv,cx_=q[k],q[k+1],q[k+2:k+5],Vector(q[k+5:k+8]),q[28 if k==0 else 29]; Rm=Matrix.Rotation(rv.length,3,rv.normalized()); W,H=int(num('w',810)),int(num('h',1012)); M4=Matrix((Rm[0],-Rm[1],-Rm[2])).transposed().to_4x4(); M4.translation=Vector(C); co.matrix_world=M4; cam.sensor_fit='HORIZONTAL'; cam.sensor_width=36; cam.lens=f/1620*36; cam.shift_x=(810-cx_)/1620; cam.shift_y=(cy_-1012.5)/1620
else:                                                                  # con 16 las dos camaras van un paso atras de su muro, que no se dibuja, para que quepan todas las filas
    CA={('entrada','16'):(-.9,.6,1.70,26,-9,1060),('entrada','12'):(.16,.60,1.62,24,-9,800),('fondo','16'):(8.0,1.2,1.72,170,-11,1100),('fondo','12'):(7.68,.55,1.72,159,-9.5,1130)}[VISTA,PERS]
    mira((num('cx',CA[0]),num('cy',CA[1]),num('cz',CA[2])),num('yaw',CA[3]),num('pit',CA[4]),num('f',CA[5])); bpy.context.view_layer.update()
    for o in bpy.data.objects:
        if o.type in('MESH','CURVE'):
            X=[(o.matrix_world@Vector(c)).x for c in o.bound_box]
            if (VISTA=='fondo' and min(X)>LX-.35) or (VISTA=='entrada' and co.location.x<0 and max(X)<.13): o.visible_camera=False
# ---------- salida
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
for d in pr.devices: d.use=d.type=='METAL'
cy=sc.cycles; cy.device='GPU'; cy.samples=int(num('s',64)); cy.use_adaptive_sampling=True; cy.adaptive_threshold=num('th',.02); cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=9; cy.diffuse_bounces=5; cy.glossy_bounces=4; cy.transparent_max_bounces=12; cy.transmission_bounces=6; cy.sample_clamp_indirect=6; cy.caustics_reflective=False; cy.caustics_refractive=False
sc.render.threads_mode='FIXED'; sc.render.threads=4; sc.render.use_persistent_data=False
sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.resolution_percentage=100; sc.view_settings.view_transform='AgX'; sc.view_settings.look=OP.get('look','AgX - Medium High Contrast').replace('_',' '); sc.view_settings.exposure=num('e',0)
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA' if ALTO else 'RGB'; sc.render.image_settings.color_depth='16'; sc.render.filepath=OUT
if 'zona' in OP: z=[float(v) for v in OP['zona'].split(',')]; sc.render.use_border=True; sc.render.use_crop_to_border=True; sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=z
if 'blend' in OP: bpy.ops.wm.save_as_mainfile(filepath=OP['blend'])
if OP.get('no')!='1': bpy.ops.render.render(write_still=True)
print('LISTO',VISTA)
