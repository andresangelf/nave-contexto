# Muebles del Garage (los ejecuta sala.py). Sala de las fotos: D['lounge']. Coctel y auditorio: muebles del Hangar. Posiciones y tamanos de la sala, a ojo con las fotos.
rg=random.Random(11)
Mcoral=mat('coral','c2432f',.36,spec=.45); Mtabl=mat('tablero','cfccc2',.13,ruido=(3.5,.05,6),coat=.4); Macero=mat('acero','8d8c88',.35,m=.8)
def plastica(nm):                                                        # silla de una pieza del Hangar y su version alta
    z=np.load(f'{AQ}/{nm}.npz'); V,F_=z['v'],z['f']; me=bpy.data.meshes.new(nm); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); me.loops.add(F_.size); me.loops.foreach_set('vertex_index',F_.ravel()); me.polygons.add(len(F_)); me.polygons.foreach_set('loop_start',np.arange(0,F_.size,3)); me.update(calc_edges=True); me.validate()
    o=obj(nm,me,Mcoral); s=o.modifiers.new('s','SMOOTH'); s.factor=.5; s.iterations=int(num('it',4)); d=o.modifiers.new('d','DECIMATE'); d.ratio=num('dec',.12 if ALTO else .25)
    m2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=m2
    for p_ in m2.polygons: p_.use_smooth=True
    return fuera(o)
if D['plasticas']:
    PL=plastica('silla')
    for x,y,f in D['plasticas']: copia(PL,(x+rg.uniform(-.012,.012),y+rg.uniform(-.012,.012),0),math.radians(f-90+rg.uniform(-1.6,1.6)))
if D['bancos']:
    BA=plastica('silla_alta')
    for x,y,f in D['bancos']: copia(BA,(x,y,0),math.radians(f-90+rg.uniform(-9,9)))
if D['altas']:
    zt=1.08; TA=junta('mesa alta',[torno('t',[(0,zt-.022),(.292,zt-.022),(.299,zt-.017),(.300,zt-.010),(.299,zt-.004),(.294,zt),(0,zt)],Mtabl,72),caja('poste',-.036,.036,-.036,.036,.012,zt-.022,Mneg,.003),caja('base',-.21,.21,-.21,.21,0,.012,Mneg,.003)])
    Mvaso=vidrio('vaso',(.96,.98,1.),.16); vaso=lambda c: junta('vaso',[torno('v',[(.026,0),(.031,.004),(.034,.095),(.0325,.095),(.029,.008),(0,.008)],Mvaso,32),torno('b',[(0,.009),(.0285,.009),(.0315,.068),(0,.068)],mat('bebida',c,.08,coat=.5),32)]); VA=[vaso(c) for c in('d98a2b','d8452f','e9d9b0')]
    for i,(x,y) in enumerate(D['altas']):
        copia(TA,(x,y,0),math.radians(4*(-1)**i))
        for k in range(3): a=i*.9+k*2.2; copia(VA[(i+k)%3],(x+.19*math.cos(a),y+.19*math.sin(a),zt),a)
if D.get('lounge'):
    Mfut=mat('tela futon','15161a',.95,bump=(700,.5,.0012),spec=.2); Mcol=mat('colchoneta','121317',.6,bump=(300,.3,.002)); Mmes=mat_madera('7c4d24','a06a34',.21,.003,.32); Mclara=mat('madera clara','c79a5c',.4,ruido=(30,.12,4)); Mpap=mat('papel','e8e0cc',.7); Mcue=mat('tela cafe','4d3720',.8,bump=(600,.4,.001))
    # futon: respaldo al este, mira a la TV
    fx,fy=3.62,3.30
    for k in(-1,0,1):
        y0,y1=k*.62-.305,k*.62+.305; caja('futon',-.50,.24,y0,y1,.24,.42,Mfut,.055,(fx,fy,0)); b=caja('futon',-.02,.15,y0,y1,0,.52,Mfut,.055,(fx+.20,fy,.34)); b.rotation_euler=(0,.34,0)
    for s in(-1,1): tubo('pata futon',[(fx-.40,fy+s*.72,.25),(fx-.43,fy+s*.72,.01)],.018,Macero); tubo('pata futon',[(fx+.18,fy+s*.80,.26),(fx+.40,fy+s*.80,.02)],.016,Macero)
    tubo('pata futon',[(fx+.40,fy-.80,.02),(fx+.40,fy+.80,.02)],.016,Macero); c=caja('cojin',-.20,.20,-.07,.07,-.20,.20,Mpap,.065,(fx+.02,fy+.72,.60),.15); c.rotation_euler=(.12,.30,1.35)
    # tapete y mesa baja
    Mtap=mat('tapete','9a8d7b',.95); nt=Mtap.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(2.2,34,1); no=nodo(nt,'ShaderNodeTexNoise',Scale=1.,Detail=5.,Roughness=.7); r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.36; e[0].color=(*lin('40372f'),1); e[1].position=.62; e[1].color=(*lin('c3b6a2'),1); nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],no.inputs['Vector']); nt.links.new(no.outputs['Fac'],r.inputs[0]); nt.links.new(r.outputs[0],b.inputs['Base Color'])
    caja('tapete',-1.0,1.0,-1.45,1.45,.0,.012,Mtap,.003,(2.45,3.30,0)); mx,my,mz=2.30,3.30,.42; en=dict(loc=(mx,my,.012))
    for k in range(5): caja('tabla mesa',-.525+k*.21+.002,-.525+(k+1)*.21-.002,-.95,.95,mz-.062,mz-.012,Mmes,.004,**en)
    for s in(-1,1):
        for t in(-1,1): caja('pata mesa',s*.42-.055,s*.42+.055,t*.82-.055,t*.82+.055,0,mz-.062,Mmes,.004,**en)
        caja('larguero',s*.42-.025,s*.42+.025,-.77,.77,mz-.15,mz-.062,Mmes,.003,**en); caja('travesano mesa',-.37,.37,s*.82-.025,s*.82+.025,.03,.10,Mmes,.003,**en)
    def libro(x,y,z,rz,c,w=.14,l=.21,h=.028): caja('libro',-w/2,w/2,-l/2,l/2,0,h,mat('pasta '+c,c,.5),.002,(x,y,z),rz); caja('hojas libro',-w/2+.004,w/2+.0008,-l/2+.004,l/2-.004,.004,h-.004,Mpap,0,(x,y,z),rz)
    zt=mz; [libro(mx+a,my+b_,zt+q,r_,c) for a,b_,q,r_,c in((-.25,.35,0,.4,'2d5f8a'),(-.27,.36,.028,.7,'c9b27a'),(.18,.62,0,-.3,'8a3b2a'),(.19,.61,.028,-.1,'2f3b3a'),(.17,.63,.056,.25,'b98a4a'),(.30,-.10,0,1.3,'d8cfb8'),(-.30,-.28,0,.2,'3f6f8f'),(.02,.12,0,-.8,'c25a35'))]
    # maquina de escribir con tapa
    Mmaq=mat('maquina','7f8c80',.4); Mtec_=mat('teclas','3f5a4c',.4); q=dict(loc=(mx+.12,my-.52,zt),rz=-1.45)
    caja('maquina',-.17,.17,-.02,.15,0,.085,Mmaq,.014,**q); caja('maquina',-.17,.17,-.17,-.01,0,.035,Mmaq,.010,**q); [caja('tecla',-.145+k*.029,-.123+k*.029,-.155+f_*.034,-.133+f_*.034,.035,.046+.006*f_,Mtec_,.003,**q) for k in range(10) for f_ in range(4)]; ro=torno('rodillo',[(0,-.19),(.018,-.19),(.018,.19),(0,.19)],Mneg,24); ro.matrix_world=Matrix.Translation(q['loc'])@Matrix.Rotation(q['rz'],4,'Z')@Matrix.Translation((0,.10,.10))@Matrix.Rotation(math.pi/2,4,'Y'); hj=caja('hoja papel',-.10,.10,.098,.0995,.10,.24,Mpap,0,**q)
    caja('tapa maquina',-.18,.18,.20,.29,0,.31,Mmaq,.03,**q); caja('asa',-.05,.05,.225,.265,.31,.335,Mneg,.006,**q)
    Mama=mat('amarillo','e0b437',.35,coat=.3); q=dict(loc=(mx+.10,my+.28,zt),rz=.5); caja('telefono',-.10,.10,-.09,.09,0,.055,Mama,.02,**q); torno('disco telefono',[(0,.055),(.045,.055),(.045,.062),(0,.064)],Mpap,32,(mx+.10,my+.28,zt)); a=caja('auricular',-.11,.11,-.022,.022,.072,.098,Mama,.011,loc=(mx+.062,my+.348,zt),rz=.5); [caja('auricular',s*.085-.026,s*.085+.026,-.026,.026,.052,.086,Mama,.012,loc=(mx+.062,my+.348,zt),rz=.5) for s in(-1,1)]
    caja('portarretrato',-.05,.05,-.008,.008,0,.13,Mneg2,.003,(mx-.38,my+.70,zt),.9)
    # colchoneta junto al muro de la TV
    caja('colchoneta',.10,.70,2.20,4.0,0,.15,Mcol,.035)
    # silla cafe de respaldo alto
    sx,sy,sr=.80,4.72,math.radians(-35); B=[]; per=[(.24,.44),(.22,.465),(.10,.455),(-.08,.445),(-.17,.46),(-.215,.52),(-.235,.66),(-.265,.86),(-.30,1.06),(-.31,1.10)]; cu=[]
    for (a0,a1),(b0,b1) in zip(per,per[1:]): cu+=[(a0+(b0-a0)*t/6,a1+(b1-a1)*t/6) for t in range(6)]
    cu.append(per[-1]); v=[]; rib=lambda i:.006*abs(math.sin(i*math.pi/2.5))
    for i,(a0,a1) in enumerate(cu):
        n1=cu[min(i+1,len(cu)-1)]; n0=cu[max(i-1,0)]; tx_,tz_=n1[0]-n0[0],n1[1]-n0[1]; q_=math.hypot(tx_,tz_); nx,nz=tz_/q_,-tx_/q_
        for d in(-.010-rib(i),.010+rib(i)): v+=[(a0+nx*d,-.235,a1+nz*d),(a0+nx*d,.235,a1+nz*d)]
    f=[]; N=len(cu)
    for i in range(N-1): a=i*4; f+=[(a,a+1,a+5,a+4),(a+2,a+6,a+7,a+3),(a,a+4,a+6,a+2),(a+1,a+3,a+7,a+5)]
    f+=[(0,2,3,1),(4*N-4,4*N-3,4*N-1,4*N-2)]; B.append(obj('asiento cafe',mesh('asiento cafe',v,f,False),Mcue))
    for s in(-1,1): B.append(tubo_r('brazo',[(.10,s*.245,.44),(.16,s*.275,.52),(.17,s*.285,.64),(.08,s*.285,.665),(-.12,s*.28,.665),(-.22,s*.25,.66)],[.012]*6,Mneg)); B.append(caja('apoyo',-.12,.14,s*.285-.022,s*.285+.022,.665,.688,Mneg,.009))
    B+=[torno('columna',[(0,.07),(.026,.07),(.026,.26),(.017,.265),(.017,.43),(0,.43)],Mneg,28),caja('placa',-.09,.09,-.08,.08,.41,.435,Mneg,.005)]
    for k in range(5):
        a=.3+2*math.pi*k/5; c_,s_=math.cos(a),math.sin(a); B.append(tubo_r('punta',[(0,0,.115),(.15*c_,.15*s_,.10),(.30*c_,.30*s_,.072)],[.02,.017,.013],Mneg)); w=torno('r',[(0,-.018),(.024,-.018),(.027,-.013),(.027,.013),(.024,.018),(0,.018)],Mgom,20); w.location=(.30*c_,.30*s_,.027); w.rotation_euler=(0,math.pi/2,a+1.2); B.append(w)
    sc_=junta('silla cafe',B,False); import bmesh; bm_=bmesh.new(); bm_.from_mesh(sc_.data); bmesh.ops.recalc_face_normals(bm_,faces=bm_.faces); bm_.to_mesh(sc_.data); bm_.free(); sc_.location=(sx,sy,0); sc_.rotation_euler[2]=sr
    # televisor antiguo con videocasetera y caja
    q=dict(loc=(.58,6.13,0)); Mnog=mat('nogal','4a2f1d',.42,ruido=(16,.25,5)); Mvcr=mat('videocasetera','8f8d86',.45,m=.3)
    caja('tele vieja',-.36,.36,-.22,.26,.03,.68,Mnog,.010,**q); caja('frente tele',-.33,.33,-.232,-.215,.10,.65,Mneg2,.006,**q); caja('cristal tele',-.30,.17,-.246,-.22,.18,.60,mat('cristal tele','5c625c',.12,coat=.6),.03,**q); caja('perillas',.20,.31,-.240,-.225,.14,.62,Mvcr,.004,**q)
    for z in(.55,.46): t_=torno('perilla tele',[(0,0),(.026,0),(.024,.02),(0,.022)],Mneg,24); t_.location=(.58+.255,6.13-.24,z); t_.rotation_euler=(math.pi/2,0,0)
    caja('videocasetera',-.21,.21,-.16,.12,.683,.765,Mvcr,.006,**q); caja('ranura',-.16,.02,-.1615,-.155,.71,.74,Mneg,**q); caja('caja carton',-.14,.14,-.16,.16,0,.24,mat('carton','7a5a38',.8),.004,(.20,5.62,0))
    # refrigerador rojo, sin marca
    Mroj=mat('rojo esmalte','8e1420',.16,coat=.7); q=dict(loc=(3.72,6.18,0)); caja('refrigerador',-.24,.24,-.21,.25,.05,.86,Mroj,.045,**q); caja('puerta refrigerador',-.235,.235,-.262,-.216,.10,.80,Mroj,.022,**q); caja('zoclo refrigerador',-.23,.23,-.22,.24,0,.06,Mpap,.004,**q); caja('jaladera',.165,.185,-.292,-.262,.42,.66,Mcrom,.006,**q); caja('placa refrigerador',-.10,.10,-.2645,-.261,.62,.69,Mpap,.002,**q); caja('control',-.03,.03,-.09,.09,.862,.880,Mpap,.005,(3.68,6.20,0),.5)
    # dos mesitas de madera y metal con libros
    for x,y,h,r_ in((1.95,1.42,.46,.05),(2.38,1.12,.54,-.12)):
        q=dict(loc=(x,y,0),rz=r_); caja('tapa mesita',-.20,.20,-.20,.20,h-.02,h,Mclara,.002,**q)
        for a in(-1,1):
            for b_ in(-1,1): caja('marco mesita',a*.19-.009,a*.19+.009,b_*.19-.009,b_*.19+.009,0,h-.02,Mneg,**q)
            for z in(.009,h-.029): caja('marco mesita',a*.19-.009,a*.19+.009,-.18,.18,z-.009,z+.009,Mneg,**q); caja('marco mesita',-.18,.18,a*.19-.009,a*.19+.009,z-.009,z+.009,Mneg,**q)
    libro(2.36,1.16,.54,.3,'24272b',.15,.22,.03); libro(2.37,1.17,.57,-.4,'c85a2a',.15,.21,.012); [libro(2.02,1.47,.46+.026*k,.2*k,c,.13,.19,.026) for k,c in enumerate(('5a3a24','cdbf9c','2c4a6a'))]; caja('libro parado',-.085,.085,-.022,.022,0,.21,mat('pasta naranja','b5692c',.5),.003,(1.87,1.38,.46),.5)
