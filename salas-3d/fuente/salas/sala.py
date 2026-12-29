# Atlantis, Artemis, Founders, Eagle y Garage en 3D. Uso: Blender -b --python sala.py -- <sala> <distribucion> <alto|entrada|fondo> salida.png [w=1500 h=1000 s=64 e=0 ...]
# Medidas y muebles: salas.json (lo escribe distribuciones.py). Piezas: piezas.py. Todo lo que no sale del plano sale de las fotos.
import bpy,sys,os,json,math,random,numpy as np
from mathutils import Vector,Matrix
AR=sys.argv[sys.argv.index('--')+1:]; ID,DIS,VISTA,OUT=AR[:4]; OP=dict(a.split('=') for a in AR[4:]); AQ=os.path.dirname(os.path.abspath(__file__)); num=lambda k,d: float(OP.get(k,d)); ALTO=VISTA=='alto'
J=json.load(open(AQ+'/salas.json'))[ID]; D=J['dist'][DIS]; SALA=[Vector(p) for p in J['sala']]; n_=len(SALA); random.seed(7); GAR=ID=='garage'; LADO=1 if ID in('founders','garage') else -1
z0_,px_,py_=J['techo']; cielo=lambda x,y=0: z0_+px_*x+py_*y; TR=0 if GAR else .06; HC=.16; G=.14; PN=-9
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
exec(open(AQ+'/util.py').read()); exec(open(AQ+'/piezas.py').read())
MURO=[-1]; _obj=obj                                                      # cada pieza recuerda de que muro cuelga, para poder quitar ese muro de una vista
def obj(*a,**k): o=_obj(*a,**k); o['muro']=MURO[0]; return o
# ---------- materiales propios
NEGRO=mat('letrero negro','17171b',.45); Mjam=mat('madera puerta','5b3321',.42,ruido=(9,.22,5)); Mesm=mat('vidrio esmerilado','cfcdbf',.35); Mcrom=mat('cromo','c9ccd0',.16,m=1.)
MU={'crema':(mat_ladrillo('ladrillo crema',cCRE,'crema',.42),6.4,3.4)}
if ID in('atlantis','artemis'): MU['naranja']=(mat_ladrillo('ladrillo naranja',OP.get('nar','dc9560'),'naranjaw',.45),6.2,3.6)
if ID=='founders': MU['ladrillo']=(mat_ladrillo('ladrillo rojizo',OP.get('lad_','a85f42'),'naranjaw',.5),6.2,3.6)
if ID=='eagle': MU['fino']=(mat_ladrillo('ladrillo fino','ece4cf','fino',.42),5.76,3.6); MU['finonaranja']=(mat_ladrillo('ladrillo fino naranja',OP.get('nar','c4824c'),'fino',.45),5.76,3.6)
if GAR: MU['bloque']=(mat_ladrillo('bloque crema','ebdfbd','bloque',.5,.012),7.2,3.6); MU['granate']=(mat_ladrillo('ladrillo granate',OP.get('gra','7d3328'),'naranjaw',.5),6.2,3.6); MU['porton']=(mat('porton','1b1f3d',.42,bump=(500,.1,.0006)),1,1)
def nodo(nt,t,**k):
    n=nt.nodes.new(t)
    for a,b in k.items(): n.inputs[a.replace('_',' ')].default_value=b
    return n
if ID=='eagle':                                                          # piedra irregular con juntas
    M=mat('piedra','a59f8c',.85); nt=M.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); no=nodo(nt,'ShaderNodeTexNoise',Scale=2.2,Detail=5.); ad=nt.nodes.new('ShaderNodeVectorMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=(.16,.16,.16); nt.links.new(tc.outputs['Object'],no.inputs['Vector']); nt.links.new(no.outputs['Color'],ad.inputs[0]); nt.links.new(tc.outputs['Object'],ad.inputs[2])
    v1=nodo(nt,'ShaderNodeTexVoronoi',Scale=3.1); v1.feature='DISTANCE_TO_EDGE'; v2=nodo(nt,'ShaderNodeTexVoronoi',Scale=3.1); [nt.links.new(ad.outputs[0],v.inputs['Vector']) for v in(v1,v2)]
    r1=nt.nodes.new('ShaderNodeValToRGB'); r1.color_ramp.elements[0].position=.012; r1.color_ramp.elements[0].color=(.36,.34,.30,1); r1.color_ramp.elements[1].position=.035; r1.color_ramp.elements[1].color=(1,1,1,1); nt.links.new(v1.outputs['Distance'],r1.inputs[0])
    se=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(v2.outputs['Color'],se.inputs[0]); r2=nt.nodes.new('ShaderNodeValToRGB'); r2.color_ramp.elements[0].color=(*lin('8f8a78'),1); r2.color_ramp.elements[1].color=(*lin('b9b29b'),1); nt.links.new(se.outputs[0],r2.inputs[0])
    n2=nodo(nt,'ShaderNodeTexNoise',Scale=9.,Detail=8.); nt.links.new(tc.outputs['Object'],n2.inputs['Vector']); r3=nt.nodes.new('ShaderNodeValToRGB'); r3.color_ramp.elements[0].position=.3; r3.color_ramp.elements[0].color=(.62,.62,.62,1); r3.color_ramp.elements[1].position=.7; nt.links.new(n2.outputs['Fac'],r3.inputs[0])
    m1=nt.nodes.new('ShaderNodeMix'); m2=nt.nodes.new('ShaderNodeMix')
    for m_ in(m1,m2): m_.data_type='RGBA'; m_.blend_type='MULTIPLY'; m_.inputs[0].default_value=1.
    nt.links.new(r1.outputs[0],m1.inputs[6]); nt.links.new(r2.outputs[0],m1.inputs[7]); nt.links.new(m1.outputs[2],m2.inputs[6]); nt.links.new(r3.outputs[0],m2.inputs[7]); nt.links.new(m2.outputs[2],b.inputs['Base Color'])
    bm=nodo(nt,'ShaderNodeBump',Strength=.8,Distance=.03); nt.links.new(r1.outputs[0],bm.inputs['Height']); b2=nodo(nt,'ShaderNodeBump',Strength=.5,Distance=.012); nt.links.new(n2.outputs['Fac'],b2.inputs['Height']); nt.links.new(bm.outputs[0],b2.inputs['Normal']); nt.links.new(b2.outputs[0],b.inputs['Normal']); MU['piedra']=(M,1,1)
if GAR:                                                                  # piso de concreto pulido y techo blanco texturizado
    Mpis=mat('concreto','a79c89',.38,bump=(40,.05,.002),coat=.12); nt=Mpis.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); a_=nodo(nt,'ShaderNodeTexNoise',Scale=.9,Detail=9.,Roughness=.62,Distortion=.9); nt.links.new(tc.outputs['Object'],a_.inputs['Vector']); r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.33; e[0].color=(*lin('857a69'),1); e[1].position=.66; e[1].color=(*lin('beb39f'),1); q=e.new(.5); q.color=(*lin('a59a87'),1); nt.links.new(a_.outputs['Fac'],r.inputs[0]); nt.links.new(r.outputs[0],b.inputs['Base Color'])
    Mtec=mat('techo blanco','e4dfd4',.8,bump=(55,.6,.012)); Mblq=mat('bloque de vidrio','6fae1e',.18,em='6fc01c',es=.35,coat=.5)
# ---------- piso, muros, puertas
me=mesh('piso',[(p.x,p.y,0) for p in SALA],[tuple(range(n_))]); con_uv(me,lambda c:((c.x+.20)/6.6,(c.y+.92)/5.4)); obj('piso',me,Mpis if GAR else Malf)
def corre(i,g=G):
    a,b,c=SALA[i-1],SALA[i],SALA[(i+1)%n_]; d1=(b-a).normalized(); d2=(c-b).normalized(); n1=Vector((d1.y,-d1.x)); n2=Vector((d2.y,-d2.x)); k=n1.dot(n2); return b+(n1+n2)*(g/(1+k))
EXT=[corre(i) for i in range(n_)]; prisma('losa',EXT,-.19,-.004,Mlosa)
def marco(i): a,b=SALA[i],SALA[(i+1)%n_]; u=(b-a).normalized(); return a,u,Vector((-u.y,u.x)),(b-a).length,math.atan2(u.y,u.x)
def alt(i,p): return HC if ALTO and i in J['bajos'] else cielo(p.x,p.y)-TR
ALP=2.06
for i in range(n_):
    MURO[0]=i; a,u,nn,q,rz=marco(i); m,mu,mv=MU[J['muros'][i]]; H_=[p for p in J['puertas'] if p['muro']==i]; co=[0]+[s for p in H_ for s in p['s']]+[q]; tope=.0
    if J['muros'][i]=='porton': tope=2.12
    for k,(s0,s1) in enumerate(zip(co,co[1:])):
        if s1-s0<1e-4: continue
        hueco=k%2==1; p0,p1=a+u*s0,a+u*s1; h0,h1=alt(i,p0),alt(i,p1); zb=ALP if hueco else 0
        if zb<min(h0,h1):
            me=mesh('muro',[(p0.x,p0.y,zb),(p1.x,p1.y,zb),(p1.x,p1.y,h1),(p0.x,p0.y,h0)],[(0,1,2,3)]); con_uv(me,lambda c:((Vector((c.x,c.y))-a).dot(u)/mu+.013*i,c.z/mv)); obj('muro',me,m)
            e0=EXT[i] if s0==0 else p0-nn*G; e1=EXT[(i+1)%n_] if s1==q else p1-nn*G; o_=-nn*.002; d_=i*.0008*ALTO; prisma('macizo',[p0+o_,p1+o_,e1,e0],zb,[h0+d_,h1+d_,h1+d_,h0+d_],Mcre if not GAR or J['muros'][i]!='porton' else m,Mtapa)
        if hueco and not zb<min(h0,h1): prisma('umbral',[p0,p1,p1-nn*G,p0-nn*G],-.004,.003,Mtapa)
    if tope and not (ALTO and i in J['bajos']):                             # porton: hojas, juntas, letreros y bloques de vidrio verde arriba
        L_=lambda *b_: caja(*b_[:-1],loc=(a.x,a.y,0),rz=rz,bisel=b_[-1])
        for k in range(3): L_('hoja porton',k*q/3+.01,(k+1)*q/3-.01,.0,.035,.03,tope,m,.004); L_('nervio',k*q/3+.02,(k+1)*q/3-.02,.035,.05,.98,1.02,m,.003)
        L_('riel',0,q,.0,.07,tope,tope+.06,m,.004); nb=int(q/.2)
        for r_ in range(9):
            for c_ in range(nb):
                x0=c_*q/nb; z=tope+.07+r_*.2; hm=min(cielo((a+u*x0).x),cielo((a+u*(x0+q/nb)).x))
                if z+.05<hm: L_('bloque vidrio',x0+.008,x0+q/nb-.008,.0,.03,z,min(z+.19,hm-.005),Mblq,.012)
        for x_,t_ in((1.75,'PARKING FOR\nTEACHERS\nONLY'),(2.55,'PARKING FOR\nASTRONAUTS\nONLY')):
            L_('senal',x_-.15,x_+.15,.05,.054,1.42,1.80,mat('senal','ece6d6',.5),.002); tx=bpy.data.curves.new('senal texto','FONT'); tx.font=bpy.data.fonts.load(AQ+'/st800.ttf',check_existing=True); tx.body=t_; tx.size=.043; tx.align_x='CENTER'; tx.extrude=.0004; tx.materials.append(NEGRO); o=obj('senal texto',tx); o.matrix_world=Matrix.Translation((a.x+u.x*x_+nn.x*.0555,a.y+u.y*x_+nn.y*.0555,1.66))@Matrix.Rotation(rz+math.pi,4,'Z')@Matrix.Rotation(math.pi/2,4,'X')
def vano(p):                                                             # marco, hoja y letrero de una puerta
    i=p['muro']; MURO[0]=i; a,u,nn,q,rz=marco(i); s0,s1=p['s']; bajo=ALTO and i in J['bajos']; izq=p['bisagra']=='a'; hw=s1-s0
    c=a+u*(s0 if izq else s1); g0=rz if izq else rz+math.pi; sg=1 if izq else -1; sg=-sg if p.get('afuera') else sg; ab=num('puerta',0 if p.get('afuera') else 92); gi=g0+sg*math.radians(ab); hz=HC*.94 if bajo else ALP-.02
    mm=Mblt if p['hoja']=='lisa' else Mjam
    if not bajo:
        for x0,x1,z0,z1 in((s0-.05,s0+.004,0,ALP+.05),(s1-.004,s1+.05,0,ALP+.05),(s0-.05,s1+.05,ALP-.004,ALP+.05)): caja('jamba',x0,x1,-G,.018,z0,z1,mm,.003,(a.x,a.y,0),rz)
        if p.get('letrero'):
            zt=min(cielo(*(a+u*s0)),cielo(*(a+u*s1)))-TR-.02; caja('letrero',s0-.05,s1+.05,.0,.02,ALP+.05,zt,NEGRO,.002,(a.x,a.y,0),rz); tx=bpy.data.curves.new('letrero texto','FONT'); tx.font=bpy.data.fonts.load(AQ+'/st800.ttf',check_existing=True); tx.body=p['letrero']; tx.size=.17; tx.align_x='CENTER'; tx.align_y='CENTER'; tx.extrude=.0005; tx.materials.append(Mbla); o=obj('letrero texto',tx); w_=a+u*((s0+s1)/2)+nn*.022; o.matrix_world=Matrix.Translation((w_.x,w_.y,(ALP+.05+zt)/2))@Matrix.Rotation(rz+math.pi,4,'Z')@Matrix.Rotation(math.pi/2,4,'X')
        if not ALTO and not GAR: caja('claridad puerta',s0-3,s1+3,-1.3,-1.28,0,2.6,mat('claridad','d9d3c4',.8,em='fff1dc',es=num('pas',.55)),0,(a.x,a.y,0),rz); prisma('piso rec',[a+u*(s0-3)-nn*(G+.001),a+u*(s1+3)-nn*(G+.001),a+u*(s1+3)-nn*1.3,a+u*(s0-3)-nn*1.3],-.02,-.001,mat('piso rec','cfc6b6',.4))
    y0,y1=((-.040,0) if sg<0 else (0,.040)); L_=lambda nm,x0,x1,z0,z1,m_,d_=0: caja(nm,x0,x1,y0+d_,y1-d_,z0,z1,m_,.003 if not d_ else 0,(c.x,c.y,0),gi)
    if bajo or p['hoja']=='lisa': L_('hoja puerta',.005,hw-.01,.004,hz,mm)
    else:                                                                # bastidor de madera con ocho vidrios
        x0,x1=.005,hw-.01; L_('hoja puerta',x0,x0+.10,.004,hz,mm); L_('hoja puerta',x1-.10,x1,.004,hz,mm); L_('hoja puerta',(x0+x1)/2-.02,(x0+x1)/2+.02,.2,hz-.08,mm); zs=[.22+k*(hz-.32)/4 for k in range(5)]
        L_('hoja puerta',x0+.1,x1-.1,.004,.22,mm); L_('hoja puerta',x0+.1,x1-.1,hz-.10,hz,mm); [L_('hoja puerta',x0+.1,x1-.1,z-.02,z+.02,mm) for z in zs[1:4]]; L_('vidrios',x0+.1,x1-.1,.22,hz-.1,Mesm if p['hoja']=='madera' else Mvid,.016)
        for d_ in(-1,1): q_=torno('perilla',[(0,0),(.010,0),(.010,.035),(.026,.042),(.028,.055),(.018,.066),(0,.068)],Mpla,20); q_.matrix_world=Matrix.Translation((c.x,c.y,0))@Matrix.Rotation(gi,4,'Z')@Matrix.Translation((x1-.05,(y1 if d_>0 else y0),1.0))@Matrix.Rotation(-d_*math.pi/2,4,'X')
for p in J['puertas']: vano(p)
# ---------- pantalla
t=J['tv']; i=t['muro']; MURO[0]=i; a,u,nn,q,rz=marco(i); tw,tz,th=t['w'],t['z'],t['h']; tv_=a+u*t['s']; en=dict(loc=(tv_.x,tv_.y,0),rz=rz)
if not(ALTO and i in J['bajos']):
    caja('tv',-tw/2,tw/2,.045,.085,tz,tz+th,Mneg,.005,**en); caja('soporte',-.3,.3,.0,.05,tz+.2,tz+.65,Mneg2,**en)
    im=bpy.data.images.load(AQ+'/tv.png'); Mtv=bpy.data.materials.new('pantalla'); Mtv.use_nodes=True; nt=Mtv.node_tree; b=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=im; nt.links.new(ti.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=num('tvs',1.3); b.inputs['Base Color'].default_value=(.004,.004,.005,1); b.inputs['Roughness'].default_value=.12
    g=.011; me=mesh('pantalla',[(-tw/2+g,.0862,tz+g),(tw/2-g,.0862,tz+g),(tw/2-g,.0862,tz+th-g),(-tw/2+g,.0862,tz+th-g)],[(1,0,3,2)]); uv=me.uv_layers.new(); ar=im.size[0]/im.size[1]; rec=(tw-2*g)/(th-2*g); dv=(1-min(1,ar/rec))/2
    for l,t_ in zip(me.polygons[0].loop_indices,((0,dv),(1,dv),(1,1-dv),(0,1-dv))): uv.data[l].uv=t_
    obj('pantalla',me,Mtv,**en)
    if not GAR: q_=a+u*(t['s']+tw/2+.35); placa(q_.x+nn.x*.001,q_.y+nn.y*.001,.45,rz+math.pi)
MURO[0]=-1
if D['pizarra'] and 'pizarra' in J: x,y,f=J['pizarra']; pizarra(x,y,math.radians(f+90))
def planta(qx,qy):
    rr=random.Random(4); torno('maceta',[(0,0),(.10,0),(.135,.26),(.12,.26),(.115,.23),(0,.23)],Mbar,40,(qx,qy,0)); torno('tierra',[(0,.225),(.116,.225)],mat('tierra','2a1c14',.9),40,(qx,qy,0)); dentro_=lambda x,y: all((Vector((x,y))-marco(i)[0]).dot(marco(i)[2])>.03 for i in range(n_) if (marco(i)[0]-Vector((qx,qy))).dot(marco(i)[2])<0 and -(marco(i)[0]-Vector((qx,qy))).dot(marco(i)[2])<.6)
    for t in range(5):
        a=rr.uniform(0,6.28); inc=rr.uniform(.03,.09); alt_=rr.uniform(.45,.80); tubo('tallo',[(qx+math.cos(a)*inc*s*1.2,qy+math.sin(a)*inc*s*1.2,.22+alt_*s) for s in(0,.25,.5,.75,1)],.008,Mver)
        for k_ in range(6):
            s=.35+.65*k_/5; hx=qx+math.cos(a)*inc*s*1.2; hy=qy+math.sin(a)*inc*s*1.2; b_=a+k_*2.4+rr.uniform(-.4,.4)
            for w_ in range(12):
                if dentro_(hx+math.cos(b_)*.33,hy+math.sin(b_)*.33): break
                b_+=.55
            h_=obj('hoja',rr.choice(hojas),None,(hx,hy,.22+alt_*s)); h_.rotation_euler=(rr.uniform(-.3,.3),-rr.uniform(.2,.8)*(.6+.6*s),b_); e=rr.uniform(.72,.98); h_.scale=(e,e,e)
if D['planta'] and 'planta' in J: planta(*J['planta'])
# ---------- muebles
R=random.Random(5)
if D['mesas']:
    ME=mesa()
    for x,y,r in D['mesas']: copia(ME,(x,y,0),math.radians(r))
if D['sillas']:
    SA,SB=silla(); CAB=None
    if ID=='eagle':                                                      # respaldo con cabecera y base cromada
        for k,m_ in enumerate(SB.data.materials):
            if m_ in(Mneg,Mneg2): SB.data.materials[k]=Mcrom if m_==Mneg else Mneg2
        zc=max(v.co.z for v in SA.data.vertices); alt_y=[v.co.y for v in SA.data.vertices if v.co.z>zc-.06]; yc=sum(alt_y)/len(alt_y)
        c1=caja('c',-.135,.135,yc-.030,yc+.035,zc+.045,zc+.185,Mtel,.03); c2=tubo_r('c',[(0,yc-.045,zc-.12),(0,yc-.060,zc-.02),(0,yc-.055,zc+.07),(0,yc-.02,zc+.115)],[.017,.015,.013,.012],Mneg); c3=caja('c',-.120,.120,yc-.043,yc-.026,zc+.055,zc+.172,Mneg,.02); CAB=junta('cabecera',[c1,c2,c3])
    for (x,y,f),g in zip(D['sillas'],D['bases']):
        r=math.radians(f-90+R.uniform(-2.5,2.5)); copia(SA,(x,y,0),r); copia(SB,(x,y,0),math.radians(g)); CAB and copia(CAB,(x,y,0),r)
if GAR: exec(open(AQ+'/garage.py').read())
# ---------- techo, cortinas, luces
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=w.node_tree.nodes['Background']; X0,X1=min(p.x for p in SALA),max(p.x for p in SALA); Y0,Y1=min(p.y for p in SALA),max(p.y for p in SALA); CX,CY=(X0+X1)/2,(Y0+Y1)/2
if ALTO:
    sc.render.film_transparent=True; bg.inputs[0].default_value=(.94,.96,1,1); bg.inputs[1].default_value=num('amb',.42); me=mesh('sombra',[(-40,-40,-.20),(40,-40,-.20),(40,40,-.20),(-40,40,-.20)],[(0,1,2,3)]); o=obj('sombra',me,mat('s','ffffff',1)); o.is_shadow_catcher=True
    area((CX,CY,8.5),(CX,CY,0),5.5,num('cenital',400),(1,.97,.93)); area((CX+6.5,CY+LADO*8.6,9.0),(CX,CY,.5),3.0,num('llave',1050),(1,.94,.86)); area((CX-6,CY+LADO*9.6,7),(CX,CY,.5),4,num('rell',300),(.90,.94,1))
    for s in(-.45,.45): p=tv_+u*s*tw+nn*.95; foco((p.x,p.y,2.72),(tv_.x+u.x*s*tw,tv_.y+u.y*s*tw,1.75),num('lava',16),(1,.88,.70),78)
else:
    bg.inputs[1].default_value=0.; TP=[corre(i,.05) for i in range(n_)]; obj('techo',mesh('techo',[(p.x,p.y,cielo(p.x,p.y)) for p in TP],[tuple(range(n_))]),Mtec if GAR else Mmad)
    for i in range(n_):
        MURO[0]=i; a,u,nn,q,rz=marco(i); b=a+u*q
        if GAR: continue
        v=[]
        for p in(a,b):
            for s in(0,1): x=p+nn*.022*s; v+=[(x.x,x.y,cielo(p.x,p.y)-TR-.012),(x.x,x.y,cielo(p.x,p.y)+.01)]
        obj('moldura',mesh('moldura',v,[(2,6,7,3),(0,4,6,2),(0,2,3,1),(4,5,7,6)]),Mmol)
    MURO[0]=-1
    if 'viga' in J: x0,x1,y0,y1=J['viga']; caja('viga',x0,x1,y0,y1,cielo(x0)-.30,cielo(x0)+.01,Mmol,.004)
    Mbarra=mat('barra','141416',.4)
    def cortina(i,s0,s1,zb,zp,sem,m_):
        a,u,nn,q,rz=marco(i); r=random.Random(sem); oj=max(3,round((s1-s0)*6.2)); n=int((s1-s0)/.006); m=46; v=[]; fa=r.uniform(0,6); amp=[r.uniform(.6,1.25) for _ in range(oj+2)]
        for j in range(m+1):
            t=j/m
            for k in range(n+1):
                s=k/n; w_=amp[min(int(s*oj),oj)]*(1-s*oj%1)+amp[min(int(s*oj)+1,oj+1)]*(s*oj%1); y=s0+(s1-s0)*s+.016*t*math.sin(s*9+fa)*min(1,8*s,8*(1-s)); d=.095-(.030+.012*t)*w_*math.sin(s*oj*math.pi+fa+.35*t*math.sin(s*7+sem))-.006*math.sin(s*40+t*5+sem)*t; z=zb+.035-(zb+.035-zp-.010*math.sin(s*5+sem))*t; p=a+u*y+nn*d; v.append((p.x,p.y,z))
        f=[(j*(n+1)+k,j*(n+1)+k+1,(j+1)*(n+1)+k+1,(j+1)*(n+1)+k) for j in range(m) for k in range(n)]; o=obj('cortina',mesh('cortina',v,f,True),m_); o['adentro']=(nn.x,nn.y,0.)
        for k in range(oj): p=a+u*(s0+(s1-s0)*(k+.5)/oj)+nn*.10; o=torno('ojal',[(.021,-.0015),(.032,-.0015),(.033,.0),(.032,.0015),(.021,.0015),(.021,-.0015)],Mpla,28,(p.x,p.y,zb)); o.rotation_euler=(math.pi/2,0,rz+math.pi/2+.5*(-1)**k)
    for nv in('ventana','ventana2'):
        if nv not in J: continue
        V=J[nv]; i=V['muro']; MURO[0]=i; a,u,nn,q,rz=marco(i); s0,s1=V['s']; zt=min(cielo(*(a+u*s0)),cielo(*(a+u*s1)))-TR; zb=V.get('barra',min(2.62,zt-.40)); ta=max(zb-.12,1.9); f=lambda s,z,d=.004: (a.x+u.x*s+nn.x*d,a.y+u.y*s+nn.y*d,z)
        obj('ventana',mesh('ventana',[f(s0,.80),f(s1,.80),f(s1,ta),f(s0,ta)],[(1,0,3,2)]),luz_mat('dia','dfe9ff',num('dia',5 if ID!='eagle' else 1.5)))
        for s in(s0,(s0+s1)/2,s1): caja('parteluz',s-.025,s+.025,.004,.03,.78,ta+.02,Mbla,.003,(a.x,a.y,0),rz)
        Mcor=mat('cortina',V['color'],.62,bump=(1300,.18,.0008),spec=.35); [cortina(i,c0,c1,zb,V['z']+.05*k,2+3*k+i,Mcor) for k,(c0,c1) in enumerate(V['cortina'])]; c0,c1=V['cortina'][0][0],V['cortina'][-1][1]; tubo('barra',[f(c0-.02,zb,.10),f(c1+.02,zb,.10)],.0125,Mbarra); [tubo('mensula',[f(s,zb,.0),f(s,zb,.10)],.007,Mbarra) for s in(c0+.03,c1-.03)]
    if 'ac' in J:
        i=J['ac']['muro']; MURO[0]=i; a,u,nn,q,rz=marco(i); s=J['ac']['s']; p=a+u*s; z=J['ac'].get('z',cielo(p.x,p.y)-TR-.33); en=dict(loc=(p.x,p.y,0),rz=rz); caja('ac',-.42,.42,0,.205,z,z+.28,Mblt,.028,**en); caja('ac rej',-.38,.38,.17,.208,z-.003,z+.02,mat('rejilla','c9c9c6',.5),.004,**en); caja('ac linea',-.40,.40,.2,.2065,z+.083,z+.086,mat('linea','bdbdb8',.5),**en)
    MURO[0]=-1; Mlam=luz_mat('lampara','fff1de',num('lam',5. if not GAR else 11.)); nl=len(J['lamparas'])
    for x,y,g,L_ in J['lamparas']:                                       # x,y: inicio; g: direccion; L_: largo
        c_,s_=round(math.cos(math.radians(g)),6),round(math.sin(math.radians(g)),6); cxl,cyl=x+c_*L_/2,y+s_*L_/2; z=min(cielo(x,y),cielo(x+c_*L_,y+s_*L_))-(.42 if not GAR else .30); en=dict(loc=(cxl,cyl,z),rz=math.radians(g)); h=L_/2; an=1. if not GAR else .55
        pol=[(-.035*an,.030),(.035*an,.030),(.026*an,-.012),(-.026*an,-.012)]; v=[(x_,a_,b_) for x_ in(-h,h) for a_,b_ in pol]; obj('lampara',mesh('l',v,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)]),Mblt,**en)
        obj('difusor',mesh('difusor',[(-h+.05,-.0235*an,-.0128),(-h+.05,.0235*an,-.0128),(h-.05,.0235*an,-.0128),(h-.05,-.0235*an,-.0128)],[(0,1,2,3)]),Mlam,**en)
        for s in(-1,1): obj('difusor lado',mesh('difusor lado',[(-h+.05,s*.0268*an,-.010),(h-.05,s*.0268*an,-.010),(h-.05,s*.0345*an,.024),(-h+.05,s*.0345*an,.024)][::s],[(0,1,2,3)]),Mlam,**en)
        for t_ in(-h+.10,h-.10): p=(cxl+c_*t_,cyl+s_*t_); tubo('cable',[(*p,z+.03),(*p,cielo(*p))],.0022,Mneg2)
        E_=(num('wlam',30) if not GAR else num('wlam',58))*(1 if nl<3 or GAR else .42)
        for dz,hz_,k in((-.03,0,1),(.05,4,.4)): o=area((cxl,cyl,z+dz),(cxl,cyl,hz_),L_-.1,E_*k,(1,.94,.85),.05); o.rotation_euler=(0 if dz<0 else math.pi,0,math.radians(g))
    if 'detector' in J: x,y=J['detector']; torno('detector',[(0,-.045),(.03,-.045),(.062,-.035),(.068,-.012),(.068,0)],Mblt,40,(x,y,cielo(x,y)-.004))
    for x,y,h_ in J['focos']:
        z=cielo(x,y); torno('foco',[(0,-.145),(.026,-.145),(.028,-.150),(.031,-.150),(.031,-.03),(.031,0)],Mneg,28,(x,y,z)); torno('luz',[(0,-.1465),(.0255,-.1465)],luz_mat('foco luz','ffe2b0',num('flu',9)),24,(x,y,z)); hx=X1 if h_ else X0; foco((x,y,z-.17),(hx,y,1.55 if h_ else 1.75),num('lavav',55) if h_ else num('lava',45),(1,.84,.62),72,.75,.02)
    A_=abs(sum(a.x*b.y-b.x*a.y for a,b in zip(SALA,SALA[1:]+SALA[:1])))/2; area((CX,min(CY,3.3),2.5),(CX,min(CY,3.3),0),min(2.2,(Y1-Y0)*.6),num('wrel',2.3)*A_,(1,.96,.91))
# ---------- camara
cam=bpy.data.cameras.new('cam'); co=_obj('cam',cam); sc.camera=co; W,H=int(num('w',1500)),int(num('h',1000)); cam.clip_start=.02; cam.sensor_fit='HORIZONTAL'; cam.sensor_width=36
if ALTO:
    az,el=math.radians(num('az',52*LADO)),math.radians(num('el',44)); di=num('di',4.0+1.28*(X1-X0+Y1-Y0)); t=Vector((CX+num('tx',0),CY+num('ty',0),num('tz',.80))); co.location=t+Vector((math.cos(az)*math.cos(el),math.sin(az)*math.cos(el),math.sin(el)))*di; co.rotation_euler=(t-co.location).to_track_quat('-Z','Y').to_euler(); cam.lens=num('lens',50)
else:
    x,y,z,yaw,pit,f,quita=J['camaras'][VISTA]; x,y,z,yaw,pit,f=[num(k,v) for k,v in zip(('cx','cy','cz','yaw','pit','f'),(x,y,z,yaw,pit,f))]; co.location=(x,y,z); a_,b_=math.radians(yaw),math.radians(pit); co.rotation_euler=Vector((math.cos(a_)*math.cos(b_),math.sin(a_)*math.cos(b_),math.sin(b_))).to_track_quat('-Z','Y').to_euler(); cam.lens=f/1620*36
    for o in bpy.data.objects:
        if o.type in('MESH','CURVE','FONT') and o.get('muro',-1) in quita: o.visible_camera=False
# ---------- salida
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; GPU=sys.platform=='darwin'
if GPU:
    pr.compute_device_type='METAL'; pr.get_devices()
    for d in pr.devices: d.use=d.type=='METAL'
cy=sc.cycles; cy.device='GPU' if GPU else 'CPU'; cy.samples=int(num('s',64)); cy.use_adaptive_sampling=True; cy.adaptive_threshold=num('th',.02); cy.use_denoising=True; cy.denoiser='OPENIMAGEDENOISE'; cy.max_bounces=9; cy.diffuse_bounces=5; cy.glossy_bounces=4; cy.transparent_max_bounces=12; cy.transmission_bounces=6; cy.sample_clamp_indirect=6; cy.caustics_reflective=False; cy.caustics_refractive=False
sc.render.threads_mode='FIXED' if GPU else 'AUTO'; sc.render.threads=4 if GPU else sc.render.threads; sc.render.resolution_x,sc.render.resolution_y=W,H; sc.render.resolution_percentage=100; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=num('e',0)
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA' if ALTO else 'RGB'; sc.render.image_settings.color_depth='16'; sc.render.filepath=OUT
if OP.get('no')!='1': bpy.ops.render.render(write_still=True)
print('LISTO',ID,DIS,VISTA)
