# Distribucion escuela de la sala Voyager: coloca las mesas, revisa pasos y choques, y escribe distribucion_16.json
# Uso: distribucion.py [16|12] [plano]. Con 16 las filas van mas juntas y la pizarra no cabe; con 12 quedan comodas y la pizarra se queda. 'plano' solo muestra como quedaria con el ancho del plano.
# Metros. X=0 muro de la TV, X=LX muro de la ventana, Y=0 muro que da a la sala 05. Largo y entrada segun el plano; ancho segun las fotos (el plano da 2.71 y 3.86).
import json,math,os,sys
from shapely.geometry import Polygon,Point,box
from shapely.affinity import rotate,translate
from shapely.ops import unary_union
AQ=os.path.dirname(os.path.abspath(__file__))
LX,A0,A1=6.10,3.00,4.23; PLANO='plano' in sys.argv; N=12 if '12' in sys.argv else 16
if PLANO: LX,A0,A1=5.99,2.705,3.86           # solo para comparar con el plano
crema=lambda x: A0+(A1-A0)*x/LX
SALA=[(-.17,-.905),(1.40,-.905),(1.40,0),(LX,0),(LX,A1),(0,A0),(0,.72),(-.17,.72)]
L,W,Z=1.20,.60,.73; (X1,FILAS),CORT=((1.60,3) if N==12 else (.90,4)),.13; PASO=(LX-CORT-X1)/FILAS   # mesa; frente de la primera fila (con 12, el del plano; con 16, el minimo para entrar); cortina; el fondo se reparte igual entre filas
BRAZOS,RB,ATRAS,SEP,PARED=.60,.36,.22,.31,.03                                  # silla: ancho con brazos y radio de la base; centro detras del borde de la mesa; a cada lado del centro
OCUPADA=.32                                                                    # centro de la silla con alguien sentado
def cuerpo(x,y): return unary_union([box(x-.25,y-.246,x+.217,y+.246),box(x-.155,y-BRAZOS/2,x+.13,y+BRAZOS/2),box(x+.15,y-.236,x+.31,y+.236)])      # asiento, brazos y respaldo; mira hacia -X
def base(x,y,g): return unary_union([Polygon([(x+.05*math.cos(a+1.57),y+.05*math.sin(a+1.57)),(x+.05*math.cos(a-1.57),y+.05*math.sin(a-1.57)),(x+.335*math.cos(a)-.02*math.cos(a+1.57),y+.335*math.sin(a)-.02*math.sin(a+1.57)),(x+.335*math.cos(a)+.02*math.cos(a+1.57),y+.335*math.sin(a)+.02*math.sin(a+1.57))]).convex_hull for a in [math.radians(g+72*k) for k in range(5)]]+[Point(x+.335*math.cos(math.radians(g+72*k)),y+.335*math.sin(math.radians(g+72*k))).buffer(.034) for k in range(5)])
def patas(x,y): return unary_union([box(x-.30,y+s*.545-.035,x+.30,y+s*.545+.035) for s in(-1,1)])
mesas,sillas=[],[]
for k in range(FILAS):
    x0=X1+k*PASO
    for lado in(0,1):
        yc=PARED+L/2 if lado==0 else crema(x0)-PARED-k*.10-L/2                 # las del muro crema se despegan un poco mas hacia atras, donde la sala es mas ancha
        mesas.append((round(x0+W/2,4),round(yc,4)))
        for s in(-1,1):
            y=yc+s*SEP; y=max(y,BRAZOS/2+.03) if lado==0 else min(y,crema(x0+W)-BRAZOS/2-.03); y=y if lado or s<0 else max(y,sillas[-1][1]+2*SEP); y=y if not lado else y
            sillas.append([round(x0+W+ATRAS,4),round(y,4),0])
        if lado and sillas[-1][1]-sillas[-2][1]<2*SEP: sillas[-2][1]=round(sillas[-1][1]-2*SEP,4)
M=[box(x-W/2,y-L/2,x+W/2,y+L/2) for x,y in mesas]; PT=unary_union([patas(*m) for m in mesas])
P=Polygon(SALA); puestas=[]                                                                     # giro de cada base para que las ruedas no se toquen entre si ni con las patas de la mesa
for s in sillas:
    mejor=min(range(0,72,3),key=lambda g:(round(base(s[0],s[1],g).intersection(unary_union([PT]+puestas)).area+base(s[0],s[1],g).difference(P).area,5),abs(g-18))); s[2]=mejor; puestas.append(base(s[0],s[1],mejor).buffer(.004))
C=[cuerpo(x,y) for x,y,_ in sillas]; B=[base(x,y,g) for x,y,g in sillas]
bis=(.02,-.905); hoja=.92; puerta=Polygon([bis]+[(bis[0]+hoja*math.cos(a*math.pi/2/24),bis[1]+hoja*math.sin(a*math.pi/2/24)) for a in range(25)])
incl=math.atan2(A1-A0,LX); px=.80; PIZ=(px,round(crema(px)-.31/math.cos(incl),4),incl); PLANTA=(.21,.95) if N==12 else (.25,2.72)      # con 12: pizarra paralela al muro crema y planta al otro lado de la TV; con 16: sin pizarra y la planta en su rincon
piz=translate(rotate(box(-.69,-.275,.69,.275),math.degrees(incl),origin=(0,0)),PIZ[0],PIZ[1]) if N==12 else Polygon(); pla=Point(PLANTA).buffer(.17)
J=dict(sala=SALA,LX=LX,A0=A0,A1=A1,mesa=(L,W,Z),mesas=mesas,sillas=sillas,puerta=dict(bisagra=bis,hoja=hoja),pizarra=PIZ if N==12 else None,planta=PLANTA)
def pares(Q,t=2e-4): return [(i,j) for i in range(len(Q)) for j in range(i+1,len(Q)) if Q[i].intersection(Q[j]).area>t]
if __name__=='__main__':
    print('sala %.1f m2 | %d mesas de %.2f x %.2f | %d personas'%(P.area,len(mesas),L,W,len(sillas)),'(medidas del plano)' if PLANO else '')
    print('fuera de la sala:',[i for i,q in enumerate(M+C+B) if q.difference(P.buffer(.001)).area>5e-4],'| mesas que chocan:',pares(M),'| sillas que chocan:',pares(C),'| bases que chocan:',pares(B),'| bases con patas de mesa:',[i for i,b in enumerate(B) if b.intersection(PT).area>1e-4],'| puerta choca:',any(puerta.intersects(q) for q in M+C+B+[piz,pla]),'| pizarra o planta chocan:',any(q.intersects(z) for z in(piz,pla) for q in M+C+B) or piz.intersects(pla) or max(piz.difference(P).area,pla.difference(P).area)>1e-4,'| planta a la mesa %.2f'%pla.distance(M[1]),'| pizarra a la mesa %.2f'%piz.distance(M[1]) if N==12 else '| sin pizarra')
    for k in range(FILAS):
        a,b=M[2*k],M[2*k+1]; ca,cb=unary_union(C[4*k:4*k+2]),unary_union(C[4*k+2:4*k+4]); x0=X1+k*PASO; sig=x0+PASO if k<FILAS-1 else LX-CORT; r=max(q.bounds[2] for q in C[4*k:4*k+4])
        print('fila %d: frente a %.2f m de la TV | pasillo central entre mesas %.2f, entre sillas %.2f | de la mesa a lo que sigue %.2f | detras de las sillas: guardadas %.2f, con gente %.2f | muro crema a la mesa %.2f'%(k+1,x0,b.bounds[1]-a.bounds[3],ca.distance(cb),sig-x0-W,sig-r,sig-r-(OCUPADA-ATRAS),crema(x0)-b.bounds[3]))
    if not PLANO: json.dump(J,open(AQ+f'/distribucion_{N}.json','w'),indent=1)
