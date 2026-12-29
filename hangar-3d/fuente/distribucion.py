# Distribuciones del Hangar sobre el plano acotado. Metros. X=0 muro del letrero, Y=0 muro de la TV, X negativo hacia recepcion.
# Escala del plano: 0.80 m = 91.67 px (114.6 px/m); contorno leido de los muros interiores de las salas 7, 8 y 9 unidas.
import json,sys,math
from shapely.geometry import Polygon,box,Point,LineString
from shapely.affinity import rotate,translate
from shapely.ops import unary_union
SALON=[(0,0),(0,8.22),(-6.97,8.22),(-6.97,5.43),(-7.91,4.01),(-7.60,2.02),(-7.21,1.89),(-6.76,0)]
PUERTA=[(-6.97,5.43),(-7.91,4.01)]; COLUMNA=(-3.91,-3.60,5.24,5.70); PLANTAS=[(-.38,.36),(-6.32,.38)]
# puertas del fondo segun el plano: la de la sala 7 abre hacia adentro (bisagra en X=-3.52) y la de la sala 8 corre; frente a las dos queda libre
FONDO=[(-4.59,-3.52),(-3.40,-2.29)]
def giro(cx,cy,r,a0,a1,n=24): return Polygon([(cx,cy)]+[(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)),cy+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)])
LIBRE_FONDO=unary_union([giro(-3.52,8.22,1.07,180,270),box(-4.59,7.32,-2.29,8.22)])
_u=(-.5520,-.8339); _n=(.8339,-.5520)      # a lo largo de la entrada desde recepcion y hacia adentro del salon
LIBRE_ENTRADA=Polygon([PUERTA[0],PUERTA[1],(PUERTA[1][0]+.9*_n[0],PUERTA[1][1]+.9*_n[1]),(PUERTA[0][0]+.9*_n[0],PUERTA[0][1]+.9*_n[1])])
SILLA=(.54,.575); BANCO=(.47,.505); MESA=(1.20,.50); ALTA=.30; TARIMA=(-4.88,-1.88,.62,1.80)
def silla(x,y,r,d=SILLA): return translate(rotate(box(-d[0]/2,-d[1]*.51,d[0]/2,d[1]*.49),r,origin=(0,0)),x,y)   # r=180 mira a la TV
def auditorio(y0=1.85,paso=.80,der=(5,5,5,5,-4,5,5,-4),izq=(5,5,4,0,4,5,5,-4),tarima=False):
    # y0: del muro de la TV al frente de la primera fila; negativo = se quita la silla que da al pasillo central
    c=[]
    for f,(d,i) in enumerate(zip(der,izq)):
        y=y0+.28+f*paso
        for k in range(5):
            if k<abs(d) if d>=0 else k<4: c.append((-.36-k*.55,y,180.))
            if (k<i if i>=0 else k>0): c.append((-4.425-k*.55,y,180.))
    return dict(sillas=c,mesas=[],altas=[],bancos=[],tarima=tarima,filas=len(der),paso=paso)
def escuela(ys=(2.00,3.35,5.28,6.61)):     # centro de las mesas de cada fila; entre la 2 y la 3 queda el pasillo que viene de la entrada
    m=[];c=[]
    for y in ys:
        for x in(-.95,-2.25,-4.75,-6.05):
            m.append((x,y)); c+=[(x-.30,y+.41,180.),(x+.30,y+.41,180.)]
    return dict(sillas=c,mesas=m,altas=[],bancos=[],tarima=False,filas=len(ys),paso=1.35)
T_COCTEL=[(-1.90,.98),(-1.02,2.91),(-1.22,5.04),(-1.02,7.20),(-3.23,2.87),(-2.92,6.55),(-5.18,1.02),(-6.28,3.12),(-5.53,5.44),(-6.05,7.31)]   # 10 mesas: paso de 0.84 m de la entrada al frente y a las puertas del fondo
def coctel(t=None):
    t=t or T_COCTEL; b=[]
    for i,(x,y) in enumerate(t):
        for k in range(4):
            a=math.radians(45+90*k+(0,6,-5,8,-7,4,-4,7,-6,5,-8)[i]); b.append((x+.56*math.cos(a),y+.56*math.sin(a),math.degrees(a)+90))
    return dict(sillas=[],mesas=[],altas=t,bancos=b,tarima=False)
D=dict(auditorio=auditorio,escuela=escuela,coctel=coctel)
def revisa(n,d):
    S=Polygon(SALON); col=box(COLUMNA[0],COLUMNA[2],COLUMNA[1],COLUMNA[3]); P=[]
    P+=[('silla',silla(*q)) for q in d['sillas']]; P+=[('banco',silla(*q,d=BANCO)) for q in d['bancos']]
    M=[('mesa',box(x-MESA[0]/2,y-MESA[1]/2,x+MESA[0]/2,y+MESA[1]/2)) for x,y in d['mesas']]+[('alta',Point(q).buffer(ALTA)) for q in d['altas']]
    T=P+M; mal=[k for k,g in T if not S.contains(g)]; print(n,'| piezas fuera del salon:',len(mal),'| tocan la columna:',sum(g.intersects(col) for _,g in T),'| tocan plantas:',sum(g.distance(Point(p))<.16 for _,g in T for p in PLANTAS))
    ch=[(i,j) for i in range(len(P)) for j in range(i) if P[i][1].intersection(P[j][1]).area>.004]; print('   sillas encimadas:',len(ch))
    dmur=min(g.distance(S.exterior) for _,g in T); dcol=min(g.distance(col) for _,g in T); dp=min(g.distance(LineString(PUERTA)) for _,g in T); print('   al muro %.2f  a la columna %.2f  a la puerta %.2f'%(dmur,dcol,dp))
    U=unary_union([g for _,g in T]+[col]); libre=S.difference(U)
    # se puede caminar (circulo de 50 cm de ancho) desde la puerta hasta cada silla o mesa?
    pas=S.buffer(-.02).difference(U.buffer(.25)); pt=Point((PUERTA[0][0]+PUERTA[1][0])/2+.45,4.62); comp=[g for g in (pas.geoms if pas.geom_type=='MultiPolygon' else [pas]) if g.distance(pt)<.3]
    print('   personas %d  mesas %d  altas %d  area libre %.1f m2  zona caminable desde la puerta %.1f m2'%(len(d['sillas'])+len(d['bancos']),len(d['mesas']),len(d['altas']),libre.area,sum(g.area for g in comp)))
    print('   invaden la entrada:',sum(g.intersection(LIBRE_ENTRADA).area>1e-3 for _,g in T),'| invaden las puertas del fondo:',sum(g.intersection(LIBRE_FONDO).area>1e-3 for _,g in T))
    # ancho del camino de la entrada a las puertas del fondo y al frente
    for nom,meta in(('puertas del fondo',Point(-3.45,7.85)),('frente de la TV',Point(-3.4,1.0))):
        mejor=0
        for w in [x/100 for x in range(40,141,2)]:
            z=S.buffer(.30).intersection(unary_union([S,Polygon([PUERTA[0],PUERTA[1],(PUERTA[1][0]-.6*_n[0],PUERTA[1][1]-.6*_n[1]),(PUERTA[0][0]-.6*_n[0],PUERTA[0][1]-.6*_n[1])])])).difference(U).buffer(-w/2); gs=list(z.geoms) if z.geom_type=='MultiPolygon' else [z]
            e=Point((PUERTA[0][0]+PUERTA[1][0])/2+.45*_n[0],(PUERTA[0][1]+PUERTA[1][1])/2+.45*_n[1])
            if any(g.distance(e)<.12 and g.distance(meta)<.35 for g in gs if not g.is_empty): mejor=w
        print('   camino de la entrada a',nom,': %.2f m de ancho'%mejor)
    if d['altas']:
        a=d['altas']; print('   mesas altas mas cercanas %.2f m entre centros'%min(math.dist(p,q) for i,p in enumerate(a) for q in a[:i]))
    return libre.area
if __name__=='__main__':
    print('area del salon %.1f m2'%Polygon(SALON).area); R={}
    for n,f in D.items(): d=f(); revisa(n,d); R[n]=d
    revisa('escuela apretada (5 filas)',escuela((1.87,3.22,4.57,5.92,7.27))); revisa('auditorio con tarima',auditorio(2.40,.80,(5,5,5,-4,5,5,-4),(5,4,0,4,5,5,-4),True))
    if len(sys.argv)>1: json.dump(dict(salon=SALON,fondo=FONDO,puerta=PUERTA,columna=COLUMNA,plantas=PLANTAS,tarima=TARIMA,**R),open(sys.argv[1],'w'))
