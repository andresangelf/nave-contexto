# Viernes 3: solo falta la sala. La lista de enero se escribe en la pizarra y al marcar la sala el plano se abre
from lib import *
import traza
GRAIN=.0105
D=4.5; F1='/System/Library/Fonts/Supplemental/Bradley Hand Bold.ttf'
im=grade(load(HOME+'/Downloads/Salas/Export/IMG_1230.jpg'),sat=.84,con=1.03,exp=1.22); hh,ww=im.shape[:2]
Q=np.array([(363.2,1052.2),(581.8,1052.2),(581.8,1226.2),(364.4,1258.4)],np.float32)       # marco de la pizarra en la foto
CW,CH=2180,1880                                           # lienzo de la pizarra, 10 px por px de foto
def _pizarra():
    # luz real de la pizarra: superficie suave ajustada donde no hay nada escrito
    Hm=cv2.getPerspectiveTransform(np.array([(0,0),(CW,0),(CW,CH),(0,CH)],np.float32),Q); a=cv2.warpPerspective(im,Hm,(CW//10,CH//10),flags=cv2.WARP_INVERSE_MAP|cv2.INTER_AREA) if 0 else cv2.warpPerspective(im,cv2.getPerspectiveTransform(Q,np.array([(0,0),(CW/10,0),(CW/10,CH/10),(0,CH/10)],np.float32)),(CW//10,CH//10))
    h,w=a.shape[:2]; yy,xx=np.mgrid[0:h,0:w].astype(np.float32); u,v=xx/w-.5,yy/h-.5; B=np.stack([np.ones_like(u),u,v,u*u,u*v,v*v,u**3,v**3,u*u*v,u*v*v],-1); ok=(xx>12)&(xx<w-14)&(yy>9)&(yy<h-14); l=luma(a); loc=cv2.GaussianBlur(l,(0,0),6); ok&=l>loc-.012
    for _ in range(4):
        c=[np.linalg.lstsq(B[ok],a[...,k][ok],rcond=None)[0] for k in range(3)]; fit=np.stack([B@q for q in c],-1); ok&=(l-luma(fit))>-.020
    s=cv2.resize(fit,(CW,CH),interpolation=cv2.INTER_CUBIC); s=np.clip(s,0,.985)
    # marco de aluminio dibujado: borde claro, linea interior oscura y bandeja abajo
    Y,X=np.mgrid[0:CH,0:CW].astype(np.float32); de=np.minimum(np.minimum(X,CW-1-X),np.minimum(Y,CH-1-Y)); al=np.array([.80,.765,.70],np.float32)*(.62+.38*luma(s)[...,None])
    pro=.72+.42*np.exp(-((de-13)/7)**2)-.20*np.exp(-((de-30)/6)**2); fr=al*pro[...,None]; k=np.clip((44-de)/2+.5,0,1)[...,None]; s=s*(1-.30*np.exp(-np.clip(de-44,0,None)/9)[...,None])
    s=s*(1-k)+fr*k
    for cx,cy in((0,0),(CW,0),(0,CH),(CW,CH)):
        d=np.maximum(abs(X-cx),abs(Y-cy)); e=np.clip((78-d)/2+.5,0,1)[...,None]; s=s*(1-e)+np.array([.50,.48,.46],np.float32)*(.55+.45*luma(s)[...,None])*e*(1.0-.0*d[...,None])
    return s.astype(np.float32),fit
PZ,_=_pizarra()
AZ=np.array([.035,.105,.235],np.float32); IG=np.array([.898,.300,.200],np.float32)
def pon(m,t,x,y):
    M=np.zeros((CH,CW),np.float32); Tm=np.full((CH,CW),9.,np.float32); h,w=m.shape; M[y:y+h,x:x+w]=m; Tm[y:y+h,x:x+w]=t; return M,Tm
_e=[]                                                     # (mascara, mapa, inicio, fin, color)
def palabra(tx,size,x,y,t0,t1): m,t=traza.palabra(tx,F1,size); _e.append((*pon(m,t,x,y),t0,t1,AZ))
def linea(p,an,t0,t1,col=AZ): m,t=traza.trazo(p,an,CH,CW); _e.append((m,t,t0,t1,col))
palabra('Enero',430,190,120,-2,-1); linea([(236,612),(520,590),(900,596),(1262,574)],24,-2,-1)
Y3=(780,1115,1450); XB=300
for i,y in enumerate(Y3): linea([(XB,y+4),(XB+182,y-4),(XB+190,y+186),(XB+4,y+194),(XB-4,y-14)],19,-2,-1)
palabra('Idea',330,600,Y3[0]-92,.22,.80); palabra('Equipo',330,600,Y3[1]-92,1.12,1.84); palabra('Sala',330,600,Y3[2]-52,2.30,2.92)
def tick(y): return [(XB+30,y+92),(XB+84,y+158),(XB+150,y+48),(XB+262,y-78)]
linea(tick(Y3[0]),27,.88,1.04); linea(tick(Y3[1]),27,1.914,2.08); linea(tick(Y3[2]),36,D-.05,D+.12,IG)
TI=[(m,t,a,b,c) for m,t,a,b,c in _e]
_cache={}
def pizarra(t):
    x=PZ
    k=tuple(round(float(cl((t-a)/(b-a))),3) for _,_,a,b,_ in TI)
    if k in _cache: return _cache[k]
    x=PZ.copy(); 
    for (m,tm,a,b,c),u in zip(TI,k):
        if u<=0: continue
        al=m*np.clip((u*1.03-tm)/.03,0,1)*.90; al=al[...,None]; x=x*(1-al)+(c*.86+.14*x)*al
    _cache.clear(); _cache[k]=x; return x
# camara: acercamiento puro alrededor de un punto fijo, de la pizarra a la sala completa
bx,by=473.,1152.; S0,S1=4.30,1.055; P0=np.array([540.,1052.]); P1=np.array([540+(bx-ww/2)*S1-0*S1,960+(by-hh/2-8)*S1])
def esc(t):
    e=io((t-D-.10)/1.30) if t>D-.3 else 0.; pre=1-.045*cl(t/D); s=S0*pre; s2=S1*(1.0-.030*outC((t-D-1.2)/7)) if t>D+1.2 else S1
    return s*(s2/s)**e
_k=S1/S0; FX=(P1-P0*_k)/(1-_k)
def one(t):
    s=esc(t); p=FX+(P0-FX)*(s/S0); M=np.array([[s,0,p[0]-s*bx],[0,s,p[1]-s*by]],np.float64)
    x=cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_CUBIC if s>1.3 else cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); b=1.05*max(0,s-1.1)
    if b>.15: x=cv2.GaussianBlur(x,(0,0),b)
    q=Q*s+M[:,2].astype(np.float32); c=pizarra(t); f=max(1,min(8,int(CW/(218*s)/1.6))); 
    if f>1: c=cv2.resize(c,(CW//f,CH//f),interpolation=cv2.INTER_AREA)
    h,w=c.shape[:2]; Hm=cv2.getPerspectiveTransform(np.array([(0,0),(w,0),(w,h),(0,h)],np.float32)-.5,q); y=cv2.warpPerspective(c,Hm,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); m=cv2.warpPerspective(np.ones((h,w),np.float32),Hm,(W,H),flags=cv2.INTER_LINEAR)[...,None]
    return np.clip(x,0,1)*(1-m)+y*m
G1=smooth_grad([(0,.86),(330,.78),(560,.52),(700,.10),(800,0)]); B1=smooth_grad([(1480,0),(1640,.66),(1920,.88)]); B2=smooth_grad([(1130,0),(1340,.62),(1480,.88),(1920,.97)])
def bg(t,f):
    v=abs(np.log(esc(t+1/60)/esc(t-1/60)))*900; n=int(cl(v/5,1,9)); x=sum(one(t+(i-(n-1)/2)/n*.55/30) for i in range(n))/n
    e=sm((t-D-.35)/.9); return shade(x*VIG,np.maximum(G1,B1*(1-e)+B2*e))
