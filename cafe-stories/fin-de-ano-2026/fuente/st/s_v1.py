# Viernes 1: 365 cafes por delante. La espiral se sirve del centro hacia afuera y en el golpe la camara baja a la primera taza
import OpenEXR
from scipy.spatial import cKDTree
from lib import *
GRAIN=.0095
D=4.10; CX,CY=540.,1076.; C0,C1,C2=3.86,99.,104.            # golpe; centro en pantalla; px por cm al inicio, al llegar y al final
def ex(n):
    x=np.maximum(OpenEXR.File(f'{S}/bl/out_v1/{n}.exr').channels()['RGB'].pixels.astype(np.float32),0)
    x=np.where(x<.0031308,x*12.92,1.055*np.power(np.maximum(x,1e-6),1/2.4)-.055).astype(np.float32); np.clip(x,0,1,out=x)
    w=np.clip((x[...,2:]-x[...,:1])/.020,0,1); x*=1-w*(1-np.array([.50,.92,1.10],np.float32))      # la mesa va al azul Espacio, las tazas quedan calidas
    return grade(x,sat=.97,con=1.05,exp=1.0,piv=.40)
# nivel: px por cm del encuadre, px reales por cm
LV=[(4.,8.,ex('L3')),(12.,18.,ex('L2')),(36.,54.,ex('L1')),(100.,150.,ex('L0'))]; UNO=ex('L3uno')
def orilla(x):
    h,w=x.shape[:2]; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None],np.minimum(np.arange(h),np.arange(h)[::-1])[:,None])/(.045*w); k=np.clip(e,0,1)[...,None].astype(np.float32); k=k*k*(3-2*k); m=np.median(x[::37,:40].reshape(-1,3),0)
    b=cv2.resize(cv2.GaussianBlur(cv2.resize(np.minimum(x,m*1.05)*.5+m*.5,(w//16,h//16),interpolation=cv2.INTER_AREA),(0,0),14),(w,h),interpolation=cv2.INTER_LINEAR); return x*k+b*(1-k)
LV[0]=(4.,8.,orilla(LV[0][2])); UNO=orilla(UNO)
def pluma(im):
    h,w=im.shape[:2]; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None]/(.10*w),np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]/(.10*w)); return np.clip(e,0,1).astype(np.float32)
FE=pluma(LV[1][2])
# cada pixel sabe a que taza pertenece
P=np.array(json.load(open(S+'/bl/tazas365.json')),np.float64); N=len(P); yy,xx=np.mgrid[0:H,0:W]; q=np.stack([(xx-CX)/4.,-(yy-CY)/4.],-1).reshape(-1,2)
d,i=cKDTree(P[:,:2]).query(q,workers=1); DI=d.reshape(H,W).astype(np.float32); ID=i.reshape(H,W); del d,i,q
T1,TD,EX=.45,3.0,.425; TF=T1+TD*(np.arange(N)/(N-1))**EX; TF[0]=-9
def M(im,eff,c,rot,cy=CY):
    """matriz que pone un nivel en pantalla con c px por cm y giro de camara"""
    k=c/eff; h,w=im.shape[:2]; ox,oy=(CX+.5)*w/W-.5,(CY+.5)*h/H-.5; r=np.radians(rot); a,b=np.cos(r)*k,np.sin(r)*k; return np.array([[a,-b,CX-a*ox+b*oy],[b,a,cy-b*ox-a*oy]],np.float64)
def wp(im,m,k,b=cv2.BORDER_REPLICATE): return cv2.warpAffine(im,m,(W,H),flags=cv2.INTER_AREA if k<.6 else cv2.INTER_LINEAR,borderMode=b)
def cam(t):
    u=cl((t-(D-.38))/.38); e=.20*u**2.6 if t<D else .20+.80*outE((t-D)/.95); c=np.exp(mix(np.log(C0*(1+.028*cl(t/D))),np.log(C1),e))
    if t>D: c*=(C2/C1)**outC((t-D-.4)/8)
    return c,-16*(1-io5(cl((t+.6)/(D+1.35)))),mix(1098.,CY,e)
def llenas(t):
    a=np.clip((t-TF)/.24,0,1); a=1-(1-a)**3; r=(a*4.55)[ID]; k=np.clip((r-DI)/.30+.5,0,1)*(a[ID]>0); fin=np.clip((t-TF-.16)/.14,0,1)[ID]; br=(.62*np.exp(-np.clip(t-TF-.10,0,None)/.13)*(t>TF))[ID]*np.clip((4.0-DI)/.35+.5,0,1); br[ID==0]=0
    return np.maximum(k,fin).astype(np.float32),br.astype(np.float32)
CREMA=np.array([1.,.92,.78],np.float32)
def one(t,ll=None):
    c,rot,cy=cam(t); n=0
    while n<3 and c>=LV[n+1][0]: n+=1
    b,eff,im=LV[n]; m=M(im,eff,c,rot,cy); x=wp(im,m,c/eff)
    if ll is not None:
        k,br=ll; m1=M(k,4.,c,rot,cy); k=wp(k,m1,1)[...,None]; br=wp(br,m1,1)[...,None]; x=wp(UNO,m,c/eff)*(1-k)+(x+(1-x)*br*CREMA)*k
    if n<3 and c>LV[n+1][0]*.42:                              # el nivel mas fino entra por el centro
        b2,e2,i2=LV[n+1]; m2=M(i2,e2,c,rot,cy); a=cv2.warpAffine(FE,m2,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT)[...,None]; a=a*a*(3-2*a); x=x*(1-a)+wp(i2,m2,c/e2)*a
    return x
GT=smooth_grad([(0,.50),(330,.40),(560,.26),(690,0)]); GB=smooth_grad([(1470,0),(1610,.55),(1720,.72),(1920,.84)])
GT2=smooth_grad([(0,.72),(420,.62),(600,.42),(730,0)])
def bg(t,f):
    a,b=cam(t-1/60),cam(t+1/60); v=abs(np.log(b[0]/a[0]))*820+abs(np.radians(b[1]-a[1]))*600; n=int(cl(v/9,1,40)); ll=llenas(t) if t<D+.02 and t-TF[-1]<.5 else None
    x=sum(one(t+(i-(n-1)/2)/n*.52/30,ll) for i in range(n))/n
    q=t-D
    if q>.4: x=screen(x,steam(t+3,W,H,(560,1180),330,640,seed=11)*.15*sm((q-.4)/1.4),(1.,.97,.92))
    e=sm((q-.05)/.5); return shade(np.clip(x,0,1)*VIG,np.maximum(GT*(1-e)+GT2*e,GB))
