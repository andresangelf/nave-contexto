# Utilidades de Blender compartidas con el modelo del Hangar: materiales, mallas, luces y copias (las ejecuta voyager.py)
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
