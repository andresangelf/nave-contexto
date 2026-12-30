from lib3 import *
import bmesh
# contador mecánico: 12 MESES pasa a 01 MES
setup(spp=24)
hou,b,_=mat('caja',hexl('#0b1a26'),.42,.9); ax,_,_=mat('eje',(.5,.52,.54,1),.25,1); scr=ax
z1,z2=.60,-.42
W,H,G=.62,.92,.035
cards={}
def cm(n):
    if n in cards: return cards[n]
    m,b,t=mat('k'+n,(1,1,1,1),.5,0); im=t.nodes.new('ShaderNodeTexImage'); im.image=bpy.data.images.load('/home/user/w/b/fl/%s.png'%n); t.links.new(im.outputs[0],b.inputs['Base Color']); b.inputs['Coat Weight'].default_value=.25; b.inputs['Coat Roughness'].default_value=.25; cards[n]=m; return m
def half(n,top,back=False):
    # media tarjeta con el eje en el origen
    s=1 if top else -1; g=.008
    y0,y1=(g,H/2) if top else (-H/2,-g)
    vs=[(-W/2,0,y0),(W/2,0,y0),(W/2,0,y1),(-W/2,0,y1)]
    me=bpy.data.meshes.new('h'); me.from_pydata(vs,[],[(0,1,2,3)]); uv=me.uv_layers.new()
    for l,vx in zip(me.loops,[0,1,2,3]): x,_,z=vs[vx]; uv.data[l.index].uv=((x+W/2)/W,(z+H/2)/H)
    o=obj('h',me,cm(n)); md=o.modifiers.new('s','SOLIDIFY'); md.thickness=.008; md.offset=0; bv=o.modifiers.new('b','BEVEL'); bv.width=.012; bv.affect='VERTICES' if False else 'EDGES'; bv.segments=2; return o
class Unit:
    def __init__(s,x,z,seq): # seq: [(frame, glifo)]
        s.x,s.z,s.seq=x,z,seq; s.o=[]
        for i,(f,g) in enumerate(seq):
            s.o.append((half(g,True),half(g,False)))
        for i in range(2):
            me=bpy.data.meshes.new('p')
        lathe_o=lathe('eje',[(0,-W/2-.05),(.022,-W/2-.05),(.022,W/2+.05),(0,W/2+.05)],ax,32); lathe_o.rotation_euler=(0,math.pi/2,0); lathe_o.location=(x,.02,z)
    def upd(s,f,D=3.2):
        n=len(s.seq)
        for i,(t,b) in enumerate(s.o):
            fi=s.seq[i][0]; fn=s.seq[i+1][0] if i+1<n else 1e9
            # superior: visible desde que la anterior empieza a caer, cae cuando entra la siguiente
            p=max(0,min(1,(f-fn)/D)); p=p**1.6
            ang=p*math.pi   # la tarjeta i cae hacia el frente llevando su dorso
            vis=(f>=fi-1) and p<.5
            key(t,f,rotation_euler=(ang,0,0),location=(s.x,-.012 if p>0 else (0 if f>=fi+D else .012),s.z)); key(t,f,hide_render=not vis)
            q=max(0,min(1,(f-fi)/D)); q=q**1.6 if i>0 else 1
            vis2=(q>=.5) and f<fn+D
            key(b,f,rotation_euler=(-(1-q)*math.pi,0,0),location=(s.x,-.014 if q<1 else (0 if f<fn else .012),s.z)); key(b,f,hide_render=not vis2)

# 12 MESES -> 365 DÍAS -> 23 DÍAS. F1 y F2 llegan por argumentos del montaje
F1,F2=74,150
def seq(k):
    ch=lambda n:'d'+n[k] if n[k]!=' ' else 'l_'
    st=[(-10,' 12')]
    g=['174','208','291','330','365']
    st+=[(F1-9+i*2.6+k*1.3,n) for i,n in enumerate(g)]
    dn=[365-i for i in(9,31,58,87,119,154,188,221,253,282,307,325,337)]+['23']
    st+=[(F2-26+i*2.3+(i/13)**3*6+k*.5,('%03d'%n if n!='23' else ' 23')) for i,n in enumerate(dn)]
    out=[]
    for f,n in st:
        if not out or ch(n)!=out[-1][1]: out.append((f,ch(n)))
    return out
units=[Unit((k-1)*.70,z1,seq(k)) for k in range(3)]
rows=[]
for i,(p,q) in enumerate(zip('MESES',['lD','lII','lA','lS','l_'])):
    rows.append(Unit((i-2)*.70,0,[(-10,'l'+p),(F1-8+i*2.2,'lM' if i%2 else 'lA'),(F1-2+i*2.2,q)]))
z1,z2=.60,-.42
E0=bpy.data.objects.new('g',None); sc.collection.objects.link(E0); E0.scale=(.42,)*3; E0.location=(0,0,z2)
for u in rows:
    for t,b in u.o: t.parent=E0; b.parent=E0
for o in list(sc.collection.objects):
    if o.name.startswith('eje') and abs(o.location.z)<.001: o.parent=E0
# caja con ventanas
def box(x0,x1,y0,y1,z0,z1,m,bev=.02):
    me=bpy.data.meshes.new('b'); bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bm.to_mesh(me); o=obj('b',me,m); o.scale=(x1-x0,y1-y0,z1-z0); o.location=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)
    bpy.context.view_layer.objects.active=o; md=o.modifiers.new('b','BEVEL'); md.width=bev; md.segments=3; return o
bk,_,_=mat('fondo',(.004,.008,.012,1),.8); box(-3,3,.16,.2,-4,4,bk)
P=.10
def frame(xs,w,z,h):
    e=[]; xx=[-3]+sum([[x-w/2,x+w/2] for x in xs],[])+[3]
    for a,b in zip(xx[::2],xx[1::2]): box(a,b,-.10,.12,z-h/2,z+h/2,hou,.012)
frame([-.70,0,.70],W+.03,z1,H+.03)
frame([(i-2)*.70*.42 for i in range(5)],(W+.05)*.42,z2,(H+.04)*.42)
zz=[(z1+(H+.03)/2,4),(z2+(H+.04)*.21,z1-(H+.03)/2),(-4,z2-(H+.04)*.21)]
for a,b in zz: box(-3,3,-.10,.12,a,b,hou,.012)
# tornillos y línea ámbar
for x in(-1.16,1.16):
    for z in(1.2,-.02,-.78): o=lathe('t',[(0,.02),(.026,.02),(.034,.008),(.034,0)],ax,40); o.rotation_euler=(math.pi/2,0,0); o.location=(x,-.10,z); sq=box(x-.024,x+.024,-.124,-.116,z-.003,z+.003,bk,.001)
am,_,_=emit('ambar',hexl('#EFA441'),6); box(-.10,.10,-.106,-.098,1.215,1.222,am,.001)
area((-2.2,-2.0,2.6),(0,0,.3),1.0,95,(1,.86,.70)); area((2.4,-1.2,-.6),(0,0,0),.6,26,(.45,.72,1)); area((0,-2.5,3.2),(0,0,.6),2.4,26,(1,.95,.9),.25)
area((.3,-2.6,-1.2),(0,0,-.42),.8,16,(1,.9,.8))
c=cam(37,2.2)
N=200
def upd(f):
    for u in units+rows: u.upd(f)
    e=f/N; k=smooth((f-(F2-30))/34)
    loc=V((-.75+.70*e,-3.45+.30*e-.0*k,-.18+.30*e)); aim(c,loc,(-.02+.10*k,0,.18),math.radians(-4+4*e)); key(c,f,location=c.location); c.keyframe_insert('rotation_euler',frame=f)
    c.data.dof.focus_distance=(V((0,0,.3))-loc).length; c.data.dof.keyframe_insert('focus_distance',frame=f)
run('A',upd,N)
