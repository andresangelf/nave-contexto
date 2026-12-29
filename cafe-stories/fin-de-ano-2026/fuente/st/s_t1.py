# Martes 1: el rotulo de neon se enciende a las 7:00
from lib import *
GRAIN=.0105
SC=1.12                      # resolucion de trabajo sobre el cuadro
_i=load(S+'/ph/prod84.jpg')
# retoque: reflejo de una lampara sobre la placa EST. 2026
def clean(im):
    x0,y0=980,1280; c=(im[y0:y0+480,x0:x0+560]*255).astype(np.uint8).copy(); K=4
    pm=np.zeros((480,560),np.uint8); cv2.fillPoly(pm,[np.array([[180,152],[250,158],[262,196],[300,222],[338,262],[380,318],[352,332],[316,320],[262,262],[214,236],[196,196]],np.int32)],255)
    c=cv2.inpaint(c[...,::-1].copy(),pm,11,cv2.INPAINT_TELEA)[...,::-1].copy()
    n=np.random.default_rng(3).normal(0,5,c.shape[:2]+(1,)); q=cv2.GaussianBlur(pm,(0,0),2)[...,None]/255.
    c=np.clip(c+n*q,0,255)
    st=np.zeros((480*K,560*K),np.uint8)
    def poly(pts,w): cv2.polylines(st,[np.int32(np.array(pts)*K)],False,255,w*K,cv2.LINE_AA)
    a=[(267,222),(262,205),(246,196),(228,198),(212,212),(209,232),(217,250),(236,262),(254,274),(265,292),(262,314),(248,328),(230,332),(212,328),(203,316)]
    b=[]
    for i in range(len(a)-1):  # catmull-rom
        p0,p1,p2,p3=[np.array(a[max(0,min(len(a)-1,j))],float) for j in (i-1,i,i+1,i+2)]
        for u in np.linspace(0,1,8,endpoint=False): b.append(.5*((2*p1)+(-p0+p2)*u+(2*p0-5*p1+4*p2-p3)*u*u+(-p0+3*p1-3*p2+p3)*u**3))
    b.append(np.array(a[-1],float)); poly(b,14); poly([(329,178),(346,302)],14)
    st=cv2.resize(st,(560,480),interpolation=cv2.INTER_AREA); st=cv2.GaussianBlur(st,(0,0),1.1)[...,None]/255.
    z=np.zeros((480,560,1)); z[150:345,192:372]=1; st=st*cv2.GaussianBlur(z,(0,0),1)[...,None]
    c=c*(1-st)+np.array([188,176,188.])*st
    im=im.copy(); im[y0:y0+480,x0:x0+560]=(c/255).astype(np.float32); return im
_i=clean(_i); _w=round(1280*SC); _h=round(1920*SC)
_i=cv2.resize(_i,(_w,_h),interpolation=cv2.INTER_AREA)
_i=grade(_i,sat=.95,con=1.04)
EXT=round(330*SC); _i=np.concatenate([_i,_i[-EXT-1:-1][::-1]],0)
on=lin(_i); hh,ww=on.shape[:2]
y=luma(_i); k=SC*.4         # 3200 px -> trabajo
box=lambda x0,y0,x1,y1:(slice(int(y0*k),int(y1*k)),slice(int(x0*k),int(x1*k)))
def let(b):
    m=np.zeros((hh,ww),np.float32); m[b]=np.clip((y[b]-.60)/.22,0,1); return cv2.GaussianBlur(m,(0,0),1.2)
mN=let(box(500,1560,2800,2660)); mC=let(box(840,2640,2220,3440))
def blur(m,s):
    d=max(1,int(s/6)); 
    if d>1: q=cv2.resize(m,(ww//d,hh//d),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q,(0,0),s/d),(ww,hh),interpolation=cv2.INTER_CUBIC)
    return cv2.GaussianBlur(m,(0,0),s)
def glow(m): return sum(a*blur(m,s*SC) for a,s in((.9,14),(1.2,42),(1.5,110),(1.3,230)))
gN,gC=glow(mN),glow(mC); g=gN+gC
wN=(gN/(g+1e-4))[...,None]; wC=1-wN
R=1/(1+5.2*g)[...,None]     # cuanto queda de pared sin la luz del rotulo
m=np.clip(mN+mC,0,1)[...,None]
amb=np.array([.62,.76,1.0],np.float32)
off=on*R*.42*amb
# letras apagadas: acrilico blanco sin luz, con su volumen
yl=lin(y)[...,None]; face=(.028+.050*np.clip((yl-.35)/.65,0,1))*np.array([.86,.95,1.05],np.float32)
off=off*(1-m)+face*m
off=off.astype(np.float32); on=on.astype(np.float32)
bloom=blur(on*m,26*SC)*.32
lit=on+bloom
dN=((lit-off)*wN).astype(np.float32); dC=((lit-off)*wC).astype(np.float32); full=lit.astype(np.float32)
T0=2.0
def curve(t,seq):
    """encendido con parpadeo: (dt,valor)"""
    if t<0: return 0.
    v=0.
    for a,b in seq:
        if t>=a: v=b
    last=seq[-1][0]
    return v if t<last else mix(.72,1.,outC((t-last)/.45))
SEQN=((0,.9),(.066,.12),(.2,.72)); SEQC=((0,.62),(.066,.08),(.2,.72))   # un solo parpadeo por palabra
TOP=smooth_grad([(0,.62),(250,.34),(520,0)]); BOT=smooth_grad([(990,0),(1190,.66),(1480,.91),(1920,.97)])
def bg(t,f):
    s=1/SC*(1+.050*sm(t/10.5)*1.0)
    cx=(640+13)*SC; cy=(960+290)*SC
    kN=curve(t-T0,SEQN); kC=curve(t-T0-.5,SEQC)
    hum=1-.012*(np.sin(t*2*np.pi*7.3)*.5+.5) if t>3 else 1.
    if kN>=1 and kC>=1: x=full
    else: x=off+dN*kN+dC*kC
    x=warp(x,cx,cy,s)*hum
    x=gam(x); x=shade(x*VIG,np.maximum(TOP,BOT)); return x
