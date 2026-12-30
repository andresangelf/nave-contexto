# Medidas y distribuciones de Atlantis, Artemis, Founders, Eagle y Garage. Revisa choques y pasos y escribe salas.json, que lee sala.py. Uso: python distribuciones.py
# Metros. Plantas segun los planos; techo = z0 + px*x + py*y y altura de la TV calculados con las fotos (Garage a ojo). Muros en orden contrario al reloj; s = distancia desde el inicio del muro.
import json,math,os
from shapely.geometry import Polygon,Point,box
from shapely.affinity import rotate,translate
from shapely.ops import unary_union
AQ=os.path.dirname(os.path.abspath(__file__)); L,W,Z=1.20,.60,.73; SEP=.30; ATRAS=.22
def mesa(x,y,r=0): return [x,y,r]                                    # r=0: lado largo en Y
def bloque(cx,cy,r=90):                                              # cuatro mesas juntas, 2.40 x 1.20; r=90: largo en X
    d=(.602,.302); return [mesa(cx+s*d[0],cy+t*d[1],90) if r==90 else mesa(cx+t*d[1],cy+s*d[0],0) for s in(-1,1) for t in(-1,1)]
def filas(xs,ys): return [mesa(x,y) for x in xs for y in ys],[[x+W/2+ATRAS,y+s*SEP,180] for x in xs for y in ys for s in(-1,1)]     # escuela hacia la TV en x=0
def rejilla(xs,ys,f): return [[x,y,f] for x in xs for y in ys]
def rect(l,a): return [[0,0],[l,0],[l,a],[0,a]]
S={}
S['atlantis']=dict(nombre='Atlantis',sala=rect(4.48,3.05),techo=[2.885,.072,0],muros=['crema','crema','crema','naranja'],puertas=[dict(muro=0,s=[.73,1.82],bisagra='a',hoja='madera')],tv=dict(muro=3,s=1.51,w=1.50,z=1.45,h=.85),
  ventana=dict(muro=1,s=[.12,2.95],cortina=[[.06,1.62],[1.55,2.98]],color='6f686d',z=.52),ac=dict(muro=1,s=1.55),lamparas=[[1.62,1.55,0,1.22]],detector=[3.2,1.75],focos=[[1.25,.80,0],[1.25,2.35,0],[3.55,.8,1],[3.55,2.35,1]],pizarra=[.47,2.36,-14],planta=[4.12,2.78],bajos=[0,1],
  camaras=dict(entrada=[.62,-.42,1.62,52,-9,900,[0]],fondo=[4.78,-.10,1.66,137,-9,1080,[0,1]]))
S['artemis']=dict(nombre='Artemis',sala=rect(4.50,3.07),techo=[2.885,.072,0],muros=['crema','crema','crema','naranja'],puertas=[dict(muro=2,s=[2.69,3.70],bisagra='b',hoja='madera',letrero='Artemis')],tv=dict(muro=3,s=1.50,w=1.51,z=1.48,h=.85),
  ventana=dict(muro=1,s=[.12,2.97],cortina=[[.06,1.55],[1.62,3.0]],color='8a8386',z=.62),ac=dict(muro=1,s=1.60),lamparas=[[1.55,1.78,0,1.22]],detector=[1.55,1.30],focos=[[1.05,.75,0],[1.05,2.25,0],[3.55,.8,1],[3.55,2.35,1]],pizarra=[1.06,.33,90],planta=[.19,.19],bajos=[0,1],
  camaras=dict(entrada=[.62,3.50,1.62,-52,-9,900,[2]],fondo=[4.85,1.78,1.66,184,-9,980,[1]]))
S['founders']=dict(nombre='Founders',sala=[[0,0],[4.47,0],[4.47,3.05],[0,3.05],[0,2.12],[.81,2.12],[.81,1.95],[0,1.95]],techo=[2.86,.095,0],muros=['crema','crema','crema','crema','crema','crema','crema','ladrillo'],puertas=[dict(muro=3,s=[.03,.90],bisagra='a',hoja='madera')],tv=dict(muro=0,s=2.45,w=1.50,z=1.44,h=.87),
  ventana=dict(muro=1,s=[.12,2.95],cortina=[[.06,1.45],[1.40,2.75]],color='a29a93',z=.55),ac=dict(muro=1,s=1.25),lamparas=[[1.75,1.62,0,1.22]],detector=[2.2,.95],focos=[[1.35,.62,0],[1.35,1.4,0],[3.6,.75,1],[3.6,2.3,1]],pizarra=[.42,.98,0],planta=[4.14,2.76],viga=[.70,.86,0,1.95],bajos=[1,2],
  camaras=dict(entrada=[.86,3.34,1.62,-49,-9,960,[2,3]],fondo=[4.90,2.30,1.66,-145,-9,1000,[1]]))
S['eagle']=dict(nombre='Eagle',sala=[[0,0],[3.80,0],[4.75,4.80],[0,4.80]],techo=[3.44,-.15,0],muros=['piedra','fino','finonaranja','fino'],puertas=[dict(muro=2,s=[.05,.99],bisagra='a',hoja='vidrio',letrero='Eagle')],tv=dict(muro=3,s=2.155,w=1.48,z=1.43,h=.85),
  ventana=dict(muro=1,s=[.62,3.75],cortina=[[.45,2.25],[2.20,3.78]],color='4b3631',z=.10,barra=2.36),ventana2=dict(muro=0,s=[3.24,3.68],cortina=[[3.12,3.72]],color='4b3631',z=.12,barra=2.25),ac=dict(muro=3,s=.52,z=2.72),lamparas=[[1.05,.75,90,1.22],[1.05,2.95,90,1.22],[2.05,1.85,90,1.22],[3.0,.75,90,1.22],[3.0,2.95,90,1.22]],detector=[1.6,3.9],focos=[[.95,1.55,0],[.95,3.2,0],[2.9,.9,1],[3.2,3.6,1]],pizarra=[.88,.31,90],bajos=[0,1],
  camaras=dict(entrada=[4.55,5.12,1.66,-137,-9,1100,[1,2]],fondo=[1.75,-.35,1.66,59,-8,900,[0]]))
S['garage']=dict(nombre='Garage',sala=[[0,0],[5.40,0],[5.40,1.67],[5.78,1.67],[5.78,7.55],[4.30,7.55],[4.30,6.51],[0,6.51]],techo=[2.72,.13,0],muros=['porton','bloque','bloque','bloque','bloque','granate','granate','bloque'],puertas=[dict(muro=5,s=[.09,.97],bisagra='b',hoja='lisa',afuera=True)],tv=dict(muro=7,s=1.96,w=1.50,z=1.52,h=.86),
  ac=dict(muro=6,s=.75,z=2.72),lamparas=[[1.15,1.9,90,2.4],[2.75,1.9,90,2.4],[4.35,1.9,90,2.4]],focos=[],planta=[2.75,.42],pizarra=[.95,.55,75],bajos=[1,2,3,4,5,6],
  camaras=dict(entrada=[4.90,6.30,1.62,-131,-9,900,[]],fondo=[5.62,-.28,1.66,133,-9,960,[0,1,2]]))
def d(sala,k,**q): S[sala].setdefault('dist',{})[k]=dict(dict(mesas=[],sillas=[],altas=[],bancos=[],plasticas=[],pizarra=True,planta=True),**q)
# --- Atlantis
d('atlantis','reunion',mesas=bloque(2.49,1.55),sillas=[[1.78,2.36,-90],[2.50,2.37,-92],[3.22,2.36,-86],[1.98,.72,88],[2.78,.72,94],[3.92,1.55,180]])
m,s=filas((2.13,3.37),(.66,2.39)); d('atlantis','escuela',mesas=m,sillas=s,planta=False)
d('atlantis','auditorio',sillas=rejilla((2.05,2.95,3.85),(.83,1.45,2.07,2.69),180),pizarra=False,planta=False)
# --- Artemis
m,s=filas((2.12,3.37),(.66,2.41)); d('artemis','escuela',mesas=m,sillas=s)
d('artemis','reunion',mesas=bloque(2.45,1.50),sillas=[[1.95,2.32,-90],[2.85,2.32,-90],[1.95,.68,90],[2.85,.68,90],[3.88,1.50,180],[1.02,1.50,0]],pizarra=False)
d('artemis','auditorio',sillas=rejilla((2.05,2.95,3.85),(.35,.97,1.59,2.21),180),pizarra=False)
# --- Founders (TV en el muro sur)
d('founders','reunion',mesas=bloque(2.45,1.36),sillas=[[1.72,.52,90],[2.46,.52,90],[3.20,.52,90],[1.72,2.18,-90],[2.46,2.19,-86],[3.20,2.18,-93]])
d('founders','escuela',mesas=[mesa(x,1.50,90) for x in(1.31,2.51,3.71)],sillas=[[1.15+.70*k,2.02,-90] for k in range(5)],pizarra=False)
d('founders','auditorio',sillas=[[x,y,-90] for y in(1.62,2.52) for x in(1.30,1.92,2.54,3.16,3.78)],planta=False)
# --- Eagle
d('eagle','reunion',mesas=bloque(2.0,2.36,0),sillas=[[1.16,1.55,0],[1.16,2.34,4],[1.16,3.14,-3],[2.84,1.55,180],[2.84,2.36,176],[2.84,3.16,184],[2.02,3.80,-90],[1.98,.92,90]])
d('eagle','u',mesas=[mesa(2.80,1.76),mesa(2.80,2.98),mesa(1.89,1.46,90),mesa(1.89,3.28,90)],sillas=[[3.32,y,180] for y in(1.45,2.07,2.68,3.29)]+[[x,3.80,-90] for x in(1.60,2.21)]+[[x,.94,90] for x in(1.60,2.21)])
m,s=filas((1.62,2.86),(1.22,2.43,3.64)); d('eagle','escuela',mesas=m,sillas=s)
# --- Garage: la sala de las fotos y dos usos con muebles del Hangar
d('garage','sala',lounge=True)
d('garage','coctel',altas=[[1.35,1.75],[4.05,1.75],[2.70,3.35],[1.35,5.05],[4.15,4.95]],bancos=[[x+.56*math.cos(a),y+.56*math.sin(a),math.degrees(a)+180] for x,y in((1.35,1.75),(4.05,1.75),(2.70,3.35),(1.35,5.05),(4.15,4.95)) for a in[math.pi/4+k*math.pi/2 for k in range(4)]])
d('garage','auditorio',plasticas=[[x,y,180] for x in(2.15,3.0,3.85,4.7) for y in[1.62+.62*k for k in range(6)]])
# ---------- revision
def silla(x,y,f): return rotate(translate(unary_union([box(-.217,-.246,.25,.246),box(-.13,-.30,.155,.30),box(-.31,-.236,-.15,.236)]),x,y),f,origin=(x,y))
def base(x,y,g): return unary_union([rotate(box(x,y-.03,x+.335,y+.03),g+72*k,origin=(x,y)) for k in range(5)]+[Point(x+.335*math.cos(math.radians(g+72*k)),y+.335*math.sin(math.radians(g+72*k))).buffer(.034) for k in range(5)])
def tab(x,y,r): return rotate(box(x-W/2,y-L/2,x+W/2,y+L/2),r,origin=(x,y))
def patas(x,y,r): return rotate(unary_union([box(x-.30,y+t*.545-.035,x+.30,y+t*.545+.035) for t in(-1,1)]),r,origin=(x,y))
def muro(P,i): a,b=P[i],P[(i+1)%len(P)]; q=math.hypot(b[0]-a[0],b[1]-a[1]); return a,((b[0]-a[0])/q,(b[1]-a[1])/q),q
if __name__=='__main__':
    for k,q in S.items():
        P=Polygon(q['sala']); q['id']=k; q['mesa']=[L,W,Z]; ob=[]; print('\n%s  %.1f m2'%(q['nombre'],P.area))
        for u in q['puertas']:
            if u.get('afuera'): continue
            a,v,_=muro(q['sala'],u['muro']); s0,s1=u['s']; h=s1-s0; o=(s0 if u['bisagra']=='a' else s1); c=(a[0]+v[0]*o,a[1]+v[1]*o); g0=math.atan2(v[1],v[0]) if u['bisagra']=='a' else math.atan2(-v[1],-v[0]); sg=1 if u['bisagra']=='a' else -1
            ob.append(('puerta',Polygon([c]+[(c[0]+h*math.cos(g0+sg*t*math.pi/48),c[1]+h*math.sin(g0+sg*t*math.pi/48)) for t in range(25)])))
        for v in('ventana','ventana2'):
            if v in q: a,u,_=muro(q['sala'],q[v]['muro']); s0,s1=q[v]['cortina'][0][0],q[v]['cortina'][-1][1]; n=(-u[1],u[0]); ob.append(('cortina',Polygon([(a[0]+u[0]*s,a[1]+u[1]*s) if not t else (a[0]+u[0]*s+n[0]*.15,a[1]+u[1]*s+n[1]*.15) for s,t in((s0,0),(s1,0),(s1,1),(s0,1))])))
        for n,D in q['dist'].items():
            M=[tab(*m) for m in D['mesas']]; T=unary_union([patas(*m) for m in D['mesas']]); C=[silla(*c) for c in D['sillas']]; puestas=[]; D['bases']=[]
            for x,y,_ in D['sillas']:
                g=min(range(0,72,3),key=lambda g:(round(base(x,y,g).intersection(unary_union([T]+puestas)).area+base(x,y,g).difference(P).area,5),abs(g-18))); D['bases'].append(g); puestas.append(base(x,y,g).buffer(.004))
            C2=[silla(*c) for c in D['plasticas']]+[Point(x,y).buffer(.25) for x,y,_ in D['bancos']]; A=[Point(*a).buffer(.30) for a in D['altas']]; extra=list(ob)
            if D['pizarra'] and 'pizarra' in q: x,y,f=q['pizarra']; extra.append(('pizarra',rotate(box(x-.275,y-.69,x+.275,y+.69),f,origin=(x,y))))
            if D['planta'] and 'planta' in q: extra.append(('planta',Point(*q['planta']).buffer(.16)))
            todo=[('mesa',i,m) for i,m in enumerate(M)]+[('silla',i,c) for i,c in enumerate(C+C2)]+[('base',i,b) for i,b in enumerate(puestas)]+[('alta',i,a) for i,a in enumerate(A)]; mal=[]
            for t,i,g in todo:
                if g.difference(P.buffer(.001)).area>4e-4: mal.append(f'{t}{i} fuera')
                mal+= [f'{t}{i} con {e}' for e,z in extra if g.intersection(z).area>4e-4]
            for t in('mesa','silla','base'):
                G=[g for r,_,g in todo if r==t]; mal+=[f'{t}{i} con {t}{j}' for i in range(len(G)) for j in range(i) if G[i].intersection(G[j]).area>4e-4]
            mal+=[f'{a[0]} con {b[0]}' for i,a in enumerate(extra) for b in extra[:i] if a[1].intersection(b[1]).area>4e-4]
            print('  %-10s %2d lugares  %s'%(n,len(C)+len(C2),'; '.join(mal) or 'sin choques'))
    json.dump(S,open(AQ+'/salas.json','w'),indent=1)
