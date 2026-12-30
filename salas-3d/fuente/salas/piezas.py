# Piezas y materiales tomados de voyager.py y hangar.py para las demas salas (las ejecuta sala.py, que define AQ, ALTO, num, OP)
cCRE=OP.get('cre','f1e6d0' if ALTO else 'ece4cf')
def img(n,datos=True): i=bpy.data.images.load(f'{AQ}/{n}.png',check_existing=True); i.colorspace_settings.name='Non-Color' if datos else 'sRGB'; return i
def con_uv(me,fn):                                                     # uv por posicion
    uv=me.uv_layers.new()
    for l in me.loops: uv.data[l.index].uv=fn(me.vertices[l.vertex_index].co)
    return me
def mat_ladrillo(n,base,tex,r,alto=.018):
    M=mat(n,base,r); nt=M.node_tree; b=nt.nodes['Principled BSDF']; h=nt.nodes.new('ShaderNodeTexImage'); h.image=img(tex+'_h'); h.interpolation='Cubic'; c=nt.nodes.new('ShaderNodeTexImage'); c.image=img(tex+'_c'); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; col=lin(base); mx.inputs[6].default_value=(*[min(1,v*1.08) for v in col],1); nt.links.new(c.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
    bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=num('lad',.75); bm.inputs['Distance'].default_value=alto; nt.links.new(h.outputs[0],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); return M
Mcre=mat('muro crema',cCRE,.5,bump=(45,.06,.002)); Mtapa=mat('corte',OP.get('tapa','FFF5EE'),.7); Mlosa=mat('losa','d9cfc4',.8)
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
def placa(x,y,z,rz,hu=2):                                              # apagador o tomacorriente
    caja('placa',-.036,.036,-.007,0,-.058,.058,Mblt,.003,(x,y,z),rz); [caja('mod',-.013,.013,-.010,-.006,s*.024-.017,s*.024+.017,Mbla,.002,(x,y,z),rz) for s in((-1,1) if hu==2 else (0,))]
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
def hoja(L_,W_,cae):
    v=[];f=[];N=10
    for i in range(N+1):
        t=i/N; w=W_*math.sin(math.pi*min(1,t*.94+.05))**.75*(1-.25*t); x=L_*t; z=.25*L_*math.sin(t*1.7)-cae*L_*t*t
        for s in(-1,-.5,0,.5,1): v.append((x,s*w/2,z+abs(s)*w*.22))
    for i in range(N):
        for j in range(4): a=i*5+j; f.append((a,a+5,a+6,a+1))
    return mesh('hoja',v,f,True)
hojas=[hoja(.30,.125,.55),hoja(.34,.135,.8),hoja(.26,.11,.35)]; [m.materials.append(Mver) for m in hojas]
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
