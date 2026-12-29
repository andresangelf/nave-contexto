# Silla coral de una pieza (la del Hangar, medida a ojo en las fotos) y su version alta para coctel. Escribe .npz con vertices y caras.
import sys,numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline
from skimage import measure
OUT=sys.argv[1]; VOX=float(sys.argv[2]) if len(sys.argv)>2 else .004
def curva(P,n):
    P=np.array(P,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,:3],axis=0),axis=1))]; return CubicSpline(s,P)(np.linspace(0,s[-1],n))
def dentro(poly,q):
    x,y=q.T; c=np.zeros(len(q),bool); px,py=poly.T; j=len(poly)-1
    for i in range(len(poly)):
        k=((py[i]>y)!=(py[j]>y))&(x<(px[j]-px[i])*(y-py[i])/(py[j]-py[i]+1e-12)+px[i]); c^=k; j=i
    return c
def cerrada(mitad,n=400):         # contorno suave a partir de la mitad derecha (de arriba al centro del arco)
    P=np.array(mitad,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]   # llega plano al centro, sin pico en el eje
    m=CubicSpline(s,P,bc_type=((1,np.array([1.,0.])),(1,np.array([-1.,0.]))))(np.linspace(0,s[-1],n)); return np.vstack([m,(m*[-1,1])[::-1][1:-1]])
def anillo(poly,ins):             # borde metido hacia adentro, para un canto limpio
    t=np.roll(poly,-1,0)-np.roll(poly,1,0); n=np.stack([t[:,1],-t[:,0]],1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12; c=poly.mean(0); a=poly+n*ins; b=poly-n*ins
    k=dentro(poly,a); r=np.where(k[:,None],a,b); return r
def canto(poly,ins,n=1800):        # misma curva metida hacia adentro y con puntos parejos: hace el labio redondeado del borde
    a=anillo(poly,ins); a=np.vstack([a,a[:1]]); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(a,axis=0),axis=1))]; t=np.linspace(0,d[-1],n,endpoint=False); o=np.stack([np.interp(t,d,a[:,j]) for j in(0,1)],1)
    k=np.hanning(25); k/=k.sum(); return np.stack([np.convolve(np.r_[o[-12:,j],o[:,j],o[:12,j]],k,'valid') for j in(0,1)],1)
def cinta(P,W,n=260,k=7):          # cinta con ancho y grosor variables: lineas paralelas de esferas. P: x,y,z  W: semiancho, radio, dir ancho (dx,dy,dz)
    c=curva(P,n); s=np.linspace(0,1,len(W)); W=np.array(W,float); t=np.linspace(0,1,n); w=np.stack([np.interp(t,s,W[:,j]) for j in range(W.shape[1])],1)
    tg=np.gradient(c,axis=0); tg/=np.linalg.norm(tg,axis=1,keepdims=True); d=w[:,2:5]; d=d-(d*tg).sum(1,keepdims=True)*tg; d/=np.linalg.norm(d,axis=1,keepdims=True)
    o=[];r=[]
    for q in np.linspace(-1,1,k): o.append(c+d*(q*np.maximum(w[:,0]-w[:,1],0))[:,None]); r.append(w[:,1]*(1-.28*q*q))
    return np.vstack(o),np.concatenate(r)
def forma(alta=False):
    ex,ey,dz=(.86,.86,.30) if alta else (1,1,0)
    # respaldo
    mit=[(0,.822),(.10,.818),(.185,.806),(.240,.787),(.266,.757),(.262,.715),(.240,.665),(.212,.612),(.192,.560),(.182,.505),(.166,.480),(.150,.500),(.128,.535),(.096,.562),(.05,.578),(0,.583)]
    pol=cerrada(mit); g=np.stack(np.meshgrid(np.arange(-.28,.281,.003),np.arange(.46,.84,.003)),-1).reshape(-1,2); g=g[dentro(pol,g)]
    kd=cKDTree(pol); dd=kd.query(g)[0]; g=np.vstack([g[dd>.0085],anillo(pol,.0055),anillo(pol,.0080)]); x,z=g.T
    yb=lambda x,z:-.172-.115*np.clip((z-.47)/.34,0,1.1)**1.15+.082*(np.abs(x)/.265)**2.1
    resp=np.stack([x,yb(x,z),z],1); rr=np.full(len(resp),.0062); lr=canto(pol,.0070); lr=np.stack([lr[:,0],yb(lr[:,0],lr[:,1]),lr[:,1]],1)
    # reborde del respaldo por detras
    c=np.stack([pol[:,0]*.93,(pol[:,1]-.69)*.86+.69],1); c=c[(c[:,1]>.60)]; bor=np.stack([c[:,0],yb(c[:,0],c[:,1])-.0052,c[:,1]],1); rb=np.full(len(bor),.0042)
    # asiento
    ms=[(0,.238),(.09,.237),(.165,.230),(.205,.205),(.215,.165),(.211,.10),(.196,.0),(.173,-.10),(.152,-.165),(.10,-.182),(0,-.186)]
    ps=cerrada(ms); q=np.stack(np.meshgrid(np.arange(-.23,.231,.003),np.arange(-.2,.25,.003)),-1).reshape(-1,2); q=q[dentro(ps,q)]
    dd=cKDTree(ps).query(q)[0]; q=np.vstack([q[dd>.0085],anillo(ps,.0055),anillo(ps,.0080)]); x,y=q.T
    fz=lambda x,y: .458-.017*np.clip(1-(x/.21)**2,0,1)*np.clip(1-((y-.0)/.24)**2,0,1)-.030*np.clip((y-.150)/.088,0,1)**2+.010*np.clip((-y-.09)/.1,0,1)**2
    asi=np.stack([x,y,fz(x,y)],1); ra=np.full(len(asi),.0062); ls=canto(ps,.0074); ls=np.stack([ls[:,0],ls[:,1],fz(ls[:,0],ls[:,1])],1)
    casc=[np.vstack([resp,bor,asi,lr,ls]),np.concatenate([rr,rb,ra,np.full(len(lr),.0070),np.full(len(ls),.0074)])]
    casc[0]=casc[0]*[ex,ey,1]+[0,0,dz]
    pat=[]
    if not alta:
        y0=lambda x,z:float(yb(np.array(x),np.array(z)))
        tras=[(.222,y0(.222,.680),.680),(.203,y0(.203,.610),.610),(.181,y0(.181,.545),.545),(.172,-.180,.490),(.192,-.206,.440),(.218,-.236,.360),(.233,-.254,.230),(.243,-.266,.100),(.249,-.274,.006)]
        wt=[(.010,.0060,1,.3,0),(.020,.0072,1,.3,0),(.025,.0100,1,.3,0),(.028,.0128,1,.2,0),(.026,.0130,1,-.1,.3),(.022,.0125,1,-.3,0),(.017,.0116,1,-.4,0),(.014,.0106,1,-.5,0),(.0115,.0100,1,-.5,0)]
        dela=[(.172,-.176,.488),(.180,-.110,.468),(.197,.0,.463),(.214,.120,.474),(.228,.190,.470),(.239,.233,.432),(.246,.250,.350),(.253,.262,.170),(.258,.270,.006)]
        wd=[(.024,.0118,.5,0,1),(.022,.0112,.7,0,1),(.020,.0106,.9,0,.5),(.022,.0110,1,0,.35),(.024,.0116,1,-.1,.2),(.023,.0120,1,-.3,0),(.020,.0114,1,-.4,0),(.0155,.0106,1,-.5,0),(.0115,.0100,1,-.5,0)]
    else:
        y0=lambda x,z:ey*float(yb(np.array(x/ex),np.array(z-dz)))
        tras=[(.191,y0(.191,.980),.980),(.175,y0(.175,.910),.910),(.156,y0(.156,.845),.845),(.148,-.155,.790),(.160,-.172,.735),(.176,-.192,.620),(.194,-.212,.380),(.208,-.228,.170),(.219,-.241,.006)]
        wt=[(-.012,-.0160,1,.3,0),(.018,.0072,1,.3,0),(.022,.0100,1,.3,0),(.025,.0128,1,.2,0),(.023,.0130,1,-.1,.3),(.020,.0125,1,-.3,0),(.016,.0118,1,-.4,0),(.0135,.0110,1,-.5,0),(.012,.0105,1,-.5,0)]
        dela=[(.148,-.151,.788),(.155,-.095,.768),(.170,.0,.763),(.184,.103,.770),(.195,.165,.761),(.203,.200,.715),(.208,.212,.600),(.216,.226,.300),(.223,.238,.006)]
        wd=[(.020,.0115,.5,0,1),(.018,.0110,.7,0,1),(.017,.0105,.8,0,.7),(.018,.0110,.8,0,.6),(.020,.0115,.9,-.1,.3),(.020,.0118,1,-.3,0),(.018,.0115,1,-.4,0),(.015,.0110,1,-.5,0),(.012,.0105,1,-.5,0)]
    for P,W in((tras,wt),(dela,wd)):
        a,r=cinta(P,W); pat+= [(a,r),(a*[-1,1,1],r)]
    if alta:                           # descansapies: aro a 30 cm (adelante) y 38 cm (lados y atras)
        for A,B in(((-.216,.226,.30),(.216,.226,.30)),((.214,.224,.36),(.196,-.214,.36)),((-.214,.224,.36),(-.196,-.214,.36)),((-.196,-.214,.36),(.196,-.214,.36))):
            t=np.linspace(0,1,170)[:,None]; pat.append((np.array(A)*(1-t)+np.array(B)*t,np.full(170,.0100)))
    P=np.vstack([p for p,_ in pat]); r=np.concatenate([q for _,q in pat]); return casc,(P,r)
def dist(q,S):
    P,r=S; R=np.round(r,4); D=np.full(len(q),9.)
    for a in np.unique(R): D=np.minimum(D,cKDTree(P[R==a]).query(q,workers=3)[0]-a)
    return D
def malla(alta):
    A,B=forma(alta); T=np.vstack([A[0],B[0]]); lo=T.min(0)-.03; hi=T.max(0)+.03; lo[2]=-.012
    ax=[np.arange(lo[i],hi[i],VOX) for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1); sh=G.shape[:3]; Q=G.reshape(-1,3)
    # solo cerca de la pieza
    near=cKDTree(T[::3]).query(Q,workers=3,distance_upper_bound=.045)[0]<.045; D=np.full(len(Q),.05); q=Q[near]
    a,b=dist(q,A),dist(q,B); k=.022; h=np.clip(k-np.abs(a-b),0,None)/k; D[near]=np.minimum(a,b)-h*h*h*k/6
    D=np.maximum(D,-(Q[:,2]))      # apoyo plano en el piso
    v,f,_,_=measure.marching_cubes(D.reshape(sh),0,spacing=(VOX,)*3); v+=lo; return v.astype('f4'),f[:,::-1].astype('i4')
if __name__=='__main__':
    for n,al in(('silla',False),('silla_alta',True)):
        v,f=malla(al); np.savez_compressed(f'{OUT}/{n}.npz',v=v,f=f); print(n,v.shape,f.shape,'min',v.min(0).round(3),'max',v.max(0).round(3))
