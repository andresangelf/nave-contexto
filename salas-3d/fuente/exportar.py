# Lleva una sala modelada en Blender al visor: hornea la luz del cuarto en una textura y guarda geometria + textura en visor/datos/<id>.js
# Uso: Blender -b --python exportar.py -- <id> <guion.py> <carpeta_salida> tex=4096 s=96 -- <argumentos del guion...>
import bpy,sys,os,math,json,base64,time,numpy as np
from mathutils import Vector
t0=time.time(); A=sys.argv[sys.argv.index('--')+1:]; k=A.index('--'); (ID,GUION,SAL),OPX,ARG=A[:3],dict(a.split('=') for a in A[3:k]),A[k+1:]
TEX=int(OPX.get('tex',4096)); MU=int(OPX.get('s',96)); TMP=OPX['tmp']
sys.argv=['blender','--']+ARG+['no=1']; ns={'__file__':GUION,'__name__':'sala'}; exec(compile(open(GUION).read(),GUION,'exec'),ns)
sc=bpy.context.scene; HANGAR='SALON' in ns; POL=[tuple(p) for p in ns['SALON' if HANGAR else 'SALA']]
ceil=(lambda x,y: ns['H0']+ns['PEND']*y if y<5.24 else ns['HN']) if HANGAR else (lambda x,y: ns['cielo'](x,y) if 'ID' in ns else ns['cielo'](x))
def en_pol(x,y):
    r=False
    for (a,b),(c,d) in zip(POL,POL[1:]+POL[:1]):
        if (b>y)!=(d>y) and x<(c-a)*(y-b)/(d-b)+a: r=not r
    return r
def dentro(p): return en_pol(p.x,p.y) and -.003<p.z<ceil(p.x,p.y)+.2
EXTERIOR=('piso rec','muro rec','techo rec','mostrador','cubierta','zocalo','claridad'); QUITA=('macizo','losa','sombra')
PEGADO=('hoja porton','nervio','riel','bloque vidrio','senal','senal texto','parteluz')     # pegado a un muro: solo la cara que da al cuarto, para que por detras no quede nada flotando
ARRIBA=('lampara','difusor','difusor lado','cable','barra','mensula','ojal','foco','luz','detector','parteluz','viga','ac','ac rej','ac linea')     # no se dibuja en la vista desde arriba
def tipo_mat(m):
    if not m: return 'normal'
    nt=m.node_tree; ts=[n.type for n in nt.nodes]
    if 'BSDF_TRANSPARENT' in ts: return 'vidrio'
    if 'EMISSION' in ts: return 'luz'
    if m.name.startswith('pantalla'): return 'tv'
    b=nt.nodes['Principled BSDF']; return 'metal' if b.inputs['Metallic'].default_value>.3 else 'normal'
SIMPLE={}
def simple(m):                                    # material limpio que glTF entiende
    if m is None: return None
    t=tipo_mat(m)
    if t=='tv': return m
    if m.name in SIMPLE: return SIMPLE[m.name]
    n=bpy.data.materials.new('S '+m.name); n.use_nodes=True; b=n.node_tree.nodes['Principled BSDF']
    if t=='vidrio':
        c=next(x for x in m.node_tree.nodes if x.type=='BSDF_TRANSPARENT').inputs[0].default_value; b.inputs['Base Color'].default_value=c; b.inputs['Alpha'].default_value=.12; b.inputs['Roughness'].default_value=.05; n.name='V '+m.name
        try: n.surface_render_method='BLENDED'
        except Exception: pass
    elif t=='luz':
        e=next(x for x in m.node_tree.nodes if x.type=='EMISSION'); b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Emission Color'].default_value=e.inputs[0].default_value; b.inputs['Emission Strength'].default_value=e.inputs[1].default_value
    else:
        o=m.node_tree.nodes['Principled BSDF']
        for q in('Base Color','Roughness','Metallic'): b.inputs[q].default_value=o.inputs[q].default_value
    SIMPLE[m.name]=n; return n
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
todos=[o for o in sc.objects if o.type in('MESH','CURVE','FONT')]
for o in todos: o.visible_camera=True
usos={}
for o in todos:
    if o.type=='MESH': usos.setdefault(o.data.name,[]).append(o)
moldes=[o for o in todos if o.location.z<-100]; muebles=[o for o in todos if o not in moldes and o.type=='MESH' and len(usos[o.data.name])>1]
resto=[o for o in todos if o not in moldes and o not in muebles]
cocer,ext_cocer,sueltos,ext_sueltos=[],[],[],[]
def malla(o):
    me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); me.name=o.name; return me
for o in resto:
    nm=o.name.split('.')[0]
    if nm in QUITA: continue
    ex=any(nm.startswith(e) for e in EXTERIOR); ms=[s.material for s in o.material_slots]; ts={tipo_mat(m) for m in ms} or {'normal'}
    me=malla(o)
    if not me.polygons: continue
    if ts=={'normal'}: (ext_cocer if ex else cocer).append((o,me))
    else: (ext_sueltos if ex else sueltos).append((o,me))
# caras que se ven desde adentro, con la normal hacia adentro
import bmesh
def orienta(o,me,ex):
    nm=o.name.split('.')[0]; bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); lay=bm.faces.layers.int.new('ver'); bm.normal_update()
    if nm in('cortina',):
        if sum((f.normal*f.calc_area() for f in bm.faces),Vector()).dot(Vector(o.get('adentro',(-1,0,0))))<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
        for f in bm.faces: f[lay]=1
    elif nm in('techo','techo madera'):
        for f in bm.faces:
            if f.normal.z>0: f.normal_flip()
            f[lay]=1
    elif ex:
        for f in bm.faces: f[lay]=1
    else:
        plano=len(bm.faces)==1
        for f in bm.faces:
            c=f.calc_center_median(); a=dentro(c+f.normal*.012); b=dentro(c-f.normal*.012)
            if plano and b and not a: f.normal_flip(); a=True
            if nm in PEGADO and o.get('muro',-1)>=0 and f.normal.dot(Vector((*ns['marco'](o['muro'])[2],0)))<.3: a=False
            f[lay]=int(a or nm=='canto')*(2 if nm in ARRIBA else 1)
    bm.to_mesh(me); bm.free()
import mathutils
def une(lista,nombre,ex):
    objs=[]
    for o,me in lista:
        orienta(o,me,ex)
        if 'UVMap' not in me.uv_layers:
            if me.uv_layers: me.uv_layers[0].name='UVMap'
            else: me.uv_layers.new(name='UVMap')
        me.uv_layers.new(name='LM'); n=bpy.data.objects.new(nombre,me); sc.collection.objects.link(n); objs.append(n); n['nm']=o.name.split('.')[0]
        bpy.data.objects.remove(o)
    # uv de la luz
    bpy.ops.object.select_all(action='DESELECT')
    for n in objs:
        me=n.data; me.uv_layers.active=me.uv_layers['LM']; bpy.context.view_layer.objects.active=n; n.select_set(True)
        if n['nm']=='cortina':
            nv=len(me.vertices); w=nv//47-1; uv=me.uv_layers['LM'].data; anc=math.hypot(*[max(v.co[k_] for v in me.vertices)-min(v.co[k_] for v in me.vertices) for k_ in(0,1)])
            for l in me.loops: q=l.vertex_index; uv[l.index].uv=((q%(w+1))/w*anc*1.25,(q//(w+1))/46*2.2)
        else:
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=0,scale_to_bounds=False,correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT')
        n.select_set(False)
    base=bpy.data.objects.new(nombre,bpy.data.meshes.new(nombre)); sc.collection.objects.link(base)
    for n in objs: n.select_set(True)
    base.select_set(True); bpy.context.view_layer.objects.active=base; bpy.ops.object.join(); base=bpy.context.view_layer.objects.active; base.name=nombre; me=base.data
    ver=np.zeros(len(me.polygons),'i4'); me.attributes['ver'].data.foreach_get('value',ver); me.uv_layers.active=me.uv_layers['LM']; me.uv_layers['UVMap'].active_render=True
    bpy.ops.object.mode_set(mode='EDIT'); bpy.context.tool_settings.mesh_select_mode=(False,False,True); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT'); me.polygons.foreach_set('select',ver>0); bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=.0012,shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
    uv=me.uv_layers['LM'].data; a=np.empty(len(uv)*2,'f4'); uv.foreach_get('uv',a); a=a.reshape(-1,2); ls=np.empty(len(me.polygons),'i4'); me.polygons.foreach_get('loop_total',ls); a[np.repeat(ver,ls)==0]=-5.; uv.foreach_set('uv',a.ravel())
    return base,ver
cuartos=[une(cocer,'cuarto',False)]+([une(ext_cocer,'exterior',True)] if ext_cocer else [])
print('preparado',round(time.time()-t0),flush=True)
# ---------- hornear
for n in {o.data.name for o in muebles}:            # normales hacia afuera: el visor no dibuja el reverso
    me=bpy.data.meshes[n]
    if 'hoja' in n: continue
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
cy=sc.cycles; cy.samples=MU; cy.use_adaptive_sampling=False; sc.render.threads_mode='FIXED' if sys.platform=='darwin' else 'AUTO'; sc.render.threads=6 if sys.platform=='darwin' else sc.render.threads
bk=sc.render.bake; bk.use_pass_direct=bk.use_pass_indirect=bk.use_pass_diffuse=bk.use_pass_emit=True; bk.use_pass_glossy=bk.use_pass_transmission=False; bk.margin=6; bk.use_clear=True
tex={}
for (o,ver),lado in zip(cuartos,(TEX,1024)):
    nb=o.name.split('.')[0]; im=bpy.data.images.new(nb,lado,lado,float_buffer=True,alpha=False); im.colorspace_settings.name='Linear Rec.709'
    for m in o.data.materials:
        if not m: continue
        nt=m.node_tree; n=nt.nodes.new('ShaderNodeTexImage'); n.image=im; nt.nodes.active=n
        for q in nt.nodes: q.select=q==n
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='COMBINED'); px=np.empty(lado*lado*4,'f4'); im.pixels.foreach_get(px); px=px.reshape(lado,lado,4); np.save(f'{TMP}/{ID}_{nb}.npy',px[...,:3].astype('f2')); tex[nb]=lado
    print('horneado',o.name,round(time.time()-t0),flush=True)
# ---------- sombra propia de los muebles, en los vertices
mall=sorted({o.data.name for o in muebles}); fila=[]
for l in [x for x in sc.objects if x.type in('MESH','CURVE','FONT','LIGHT')]: l.hide_render=True
for i,n in enumerate(mall):
    me=bpy.data.meshes[n]; c=me.color_attributes.new('AO','FLOAT_COLOR','POINT'); me.color_attributes.active_color=c; q=bpy.data.objects.new('ao',me); sc.collection.objects.link(q); q.location=(i*30,0,900); fila.append(q)
    for m in me.materials: pass
sc.world.light_settings.distance=.6; cy.samples=48; bk.target='VERTEX_COLORS'; bpy.ops.object.select_all(action='DESELECT')
for q in fila: q.select_set(True)
if fila: bpy.context.view_layer.objects.active=fila[0]; bpy.ops.object.bake(type='AO')
for q in fila: bpy.data.objects.remove(q)
# ---------- geometria final
for (o,ver) in cuartos:
    bm=bmesh.new(); bm.from_mesh(o.data); L=bm.faces.layers.int['ver']; bmesh.ops.delete(bm,geom=[f for f in bm.faces if not f[L]],context='FACES'); bm.to_mesh(o.data); bm.free(); me=o.data; capa=np.zeros(len(me.polygons),'i4'); me.attributes['ver'].data.foreach_get('value',capa); me.uv_layers.remove(me.uv_layers['UVMap']); me.attributes.remove(me.attributes['ver'])
    nb=o.name.split('.')[0]; me.materials.clear(); me.materials.append(bpy.data.materials.new('LM '+nb)); me.materials.append(bpy.data.materials.new('LM '+nb+' alto'))
    me.polygons.foreach_set('material_index',(capa==2).astype('i4'))
sal=[o for o,_ in cuartos]
for l,ex in((sueltos,0),(ext_sueltos,1)):
    for o,me in l:
        if len(me.polygons)==1 and not ex:          # planos sueltos (ventana, pantalla, difusor): de cara al cuarto
            f=me.polygons[0]; c=f.center; a,b=dentro(c+f.normal*.012),dentro(c-f.normal*.012)
            if b and not a or (a and b and f.normal.z>.9 and c.z>2): me.flip_normals()
        for i,m in enumerate(list(me.materials)): me.materials[i]=simple(m)
        n=bpy.data.objects.new(('EXT ' if ex else 'ALTO ' if o.name.split('.')[0] in ARRIBA else 'SUELTO ')+o.name,me); sc.collection.objects.link(n); sal.append(n)
for n in mall:
    me=bpy.data.meshes[n]
    for i,m in enumerate(list(me.materials)): me.materials[i]=simple(m)
for o in muebles: o.name='MUEBLE '+o.data.name
sal+=muebles; bpy.ops.object.select_all(action='DESELECT')
for o in sal: o.hide_render=False; o.select_set(True)
glb=f'{TMP}/{ID}.glb'; bpy.ops.export_scene.gltf(filepath=glb,use_selection=True,export_format='GLB',export_yup=True,export_apply=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_image_format='JPEG',export_animations=False,export_cameras=False,export_lights=False)
json.dump({'poligono':POL,'texturas':tex,'corte':min(ceil(*p) for p in POL)-.12},open(f'{TMP}/{ID}.json','w'))
tr=sum(len(p.vertices)-2 for o in sal for p in o.data.polygons); print('LISTO',ID,'triangulos',tr,'glb MB',round(os.path.getsize(glb)/1e6,1),'muebles',len(muebles),'mallas',{n:len(bpy.data.meshes[n].polygons) for n in mall},round(time.time()-t0),flush=True)
