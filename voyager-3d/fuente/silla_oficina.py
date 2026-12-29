# Silla de oficina naranja de Voyager (respaldo de malla con marco negro en V, brazos fijos, base de cinco puntas), medida en las fotos.
# Escribe silla_oficina.npz con cuatro mallas: respaldo y asiento (naranja), marco (negro) y brazos. Uso: silla_oficina.py carpeta [voxel]
# Mira hacia +Y, x a los lados, z arriba, metros.
import sys,numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline
from skimage import measure
OUT=sys.argv[1]; VOX=float(sys.argv[2]) if len(sys.argv)>2 else .003
def dentro(poly,q):
    x,y=q.T; c=np.zeros(len(q),bool); px,py=poly.T; j=len(poly)-1
    for i in range(len(poly)):
        k=((py[i]>y)!=(py[j]>y))&(x<(px[j]-px[i])*(y-py[i])/(py[j]-py[i]+1e-12)+px[i]); c^=k; j=i
    return c
def cerrada(mitad,n=900):          # contorno simetrico y suave a partir de la mitad derecha
    P=np.array(mitad,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
    m=CubicSpline(s,P,bc_type=((1,np.array([1.,0.])),(1,np.array([-1.,0.]))))(np.linspace(0,s[-1],n)); return np.vstack([m,(m*[-1,1])[::-1][1:-1]])
class Contorno:                    # distancia con signo a un contorno plano, tabulada en una rejilla fina
    def __init__(s,mitad,a,b,paso=.0015):
        s.P=cerrada(mitad); s.lo=np.array([a[0],b[0]]); s.h=paso; u,v=np.arange(a[0],a[1],paso),np.arange(b[0],b[1],paso); q=np.stack(np.meshgrid(u,v,indexing='ij'),-1).reshape(-1,2); d=cKDTree(s.P).query(q,workers=3)[0]; d[dentro(s.P,q)]*=-1; s.D=d.reshape(len(u),len(v))
    def __call__(s,x,y):
        i=np.clip((x-s.lo[0])/s.h,0,s.D.shape[0]-1.001); j=np.clip((y-s.lo[1])/s.h,0,s.D.shape[1]-1.001); a,b=i.astype(int),j.astype(int); f,g=i-a,j-b; D=s.D
        return (D[a,b]*(1-f)+D[a+1,b]*f)*(1-g)+(D[a,b+1]*(1-f)+D[a+1,b+1]*f)*g
def losa(d2,t,semi,r):             # placa de contorno d2, semigrosor semi y canto redondo r; t: distancia al plano medio
    a,b=d2+r,np.abs(t)-(semi-r); return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
def une(a,b,k): h=np.clip(k-np.abs(a-b),0,None)/k; return np.minimum(a,b)-h*h*h*k/6
def cinta(P,W,n=300,k=9):          # banda: lineas paralelas de esferas. W: semiancho, radio, direccion del ancho
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; c=CubicSpline(s,P)(np.linspace(0,s[-1],n)); e=np.linspace(0,1,len(W)); W=np.array(W,float); t=np.linspace(0,1,n); w=np.stack([np.interp(t,e,W[:,j]) for j in range(W.shape[1])],1)
    tg=np.gradient(c,axis=0); tg/=np.linalg.norm(tg,axis=1,keepdims=True); d=w[:,2:5]; d=d-(d*tg).sum(1,keepdims=True)*tg; d/=np.linalg.norm(d,axis=1,keepdims=True); o=[];r=[]
    for q in np.linspace(-1,1,k): o.append(c+d*(q*np.maximum(w[:,0]-w[:,1],0))[:,None]); r.append(w[:,1]*(1-.12*q*q))
    return np.vstack(o),np.concatenate(r)
def dist(q,partes):
    D=np.full(len(q),9.)
    for P,r in partes:
        R=np.round(r,4)
        for a in np.unique(R): D=np.minimum(D,cKDTree(P[R==a]).query(q,workers=3)[0]-a)
    return D
def malla(fn,lo,hi,vox=VOX):
    ax=[np.arange(lo[i],hi[i]+vox,vox) for i in range(3)]; sh=[len(a) for a in ax]; D=np.empty(sh,'f4')
    for i in range(0,sh[0],24): G=np.stack(np.meshgrid(ax[0][i:i+24],ax[1],ax[2],indexing='ij'),-1).reshape(-1,3); D[i:i+24]=fn(G).reshape(-1,sh[1],sh[2])
    v,f,_,_=measure.marching_cubes(D,0,spacing=(vox,)*3); v+=lo; return v.astype('f4'),f[:,::-1].astype('i4')
# ---------- respaldo
CR=Contorno([(0,.948),(.10,.946),(.17,.938),(.212,.918),(.232,.884),(.236,.84),(.234,.78),(.229,.71),(.222,.64),(.209,.575),(.184,.528),(.14,.504),(.08,.497),(0,.496)],(-.27,.27),(.46,.98))
CS_=CubicSpline([.46,.50,.56,.62,.70,.80,.88,.945,.98],[-.210,-.203,-.196,-.198,-.211,-.237,-.264,-.290,-.305])
yb=lambda x,z: CS_(np.clip(z,.46,.98))+.050*(np.abs(x)/.236)**2.2
co=lambda z: 1/np.sqrt(1+CS_(np.clip(z,.46,.98),1)**2)            # corrige el grosor por la inclinacion
def respaldo(q): x,y,z=q.T; return losa(CR(x,z),(y-yb(x,z)-.004)*co(z),.0095,.0085)
def marco(q):
    x,y,z=q.T; d=CR(x,z); aro=np.maximum(d+.0035,-(d+.047)); a=losa(aro,(y-yb(x,z)+.013)*co(z),.0095,.0055); b=dist(q,BAR); return une(a,b,.016)
BAR=[]
for s in(-1,1): BAR.append(cinta([(s*.108,-.292,.924),(s*.092,-.301,.84),(s*.070,-.296,.74),(s*.046,-.284,.64),(s*.028,-.274,.56),(s*.022,-.264,.47),(s*.021,-.240,.402),(s*.021,-.175,.372),(s*.021,-.07,.366)],[(.016,.0085,1,0,0),(.0175,.0090,1,0,0),(.020,.0095,1,0,0),(.0235,.0105,1,0,0),(.027,.0120,1,0,0),(.028,.0130,1,0,0),(.028,.0130,1,0,0),(.027,.0125,1,0,0),(.026,.0120,1,0,0)]))
BAR.append(cinta([(0,-.262,.505),(0,-.240,.512),(0,-.222,.520)],[(.036,.010,1,0,0)]*3,60))
# ---------- asiento
CA=Contorno([(0,.250),(.10,.247),(.175,.231),(.222,.192),(.242,.130),(.246,.05),(.241,-.04),(.229,-.12),(.202,-.180),(.150,-.208),(.07,-.216),(0,-.217)],(-.29,.29),(-.26,.29))
zt=lambda x,y: .434-.013*np.clip(1-(x/.22)**2,0,1)*np.clip(1-((y+.01)/.22)**2,0,1)-.026*np.clip((y-.12)/.13,0,1)**2+.008*np.clip((-y-.12)/.1,0,1)**2
def asiento(q): x,y,z=q.T; return losa(CA(x,y),z-zt(x,y),.044,.031)
def charola(q): x,y,z=q.T; return losa(CA(x,y)+.020,z-.385,.0120,.007)
# ---------- brazos
BRA=[]
for s in(-1,1):
    BRA.append(cinta([(s*.260,.030,.682),(s*.263,.024,.61),(s*.263,.010,.52),(s*.256,-.004,.43),(s*.226,-.010,.384),(s*.16,-.012,.374),(s*.06,-.012,.372)],[(.024,.0080,0,1,0),(.0255,.0085,0,1,0),(.029,.0095,0,1,0),(.034,.0105,0,1,0),(.035,.0110,0,1,0),(.032,.0105,0,1,0),(.030,.0100,0,1,0)]))
    BRA.append(cinta([(s*.258,-.118,.688),(s*.258,-.06,.693),(s*.258,.02,.695),(s*.257,.09,.692),(s*.254,.140,.683)],[(.034,.0125,1,0,0),(.041,.0140,1,0,0),(.042,.0145,1,0,0),(.041,.0140,1,0,0),(.033,.0115,1,0,0)],260,15))
brazos=lambda q: dist(q,BRA)
if __name__=='__main__':
    o={}
    for n,fn,lo,hi in(('respaldo',respaldo,(-.255,-.33,.475),(.255,-.12,.965)),('asiento',asiento,(-.262,-.235,.375),(.262,.27,.497)),('marco',marco,(-.255,-.345,.345),(.255,-.04,.960)),('charola',charola,(-.24,-.21,.368),(.24,.245,.402)),('brazos',brazos,(-.315,-.145,.355),(.315,.165,.715))):
        v,f=malla(fn,np.array(lo),np.array(hi)); o[n+'_v'],o[n+'_f']=v,f; print(n,len(v),len(f),'min',v.min(0).round(3),'max',v.max(0).round(3),flush=True)
    np.savez_compressed(OUT+'/silla_oficina.npz',**o)
