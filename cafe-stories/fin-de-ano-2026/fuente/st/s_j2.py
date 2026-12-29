# Jueves 2: tu primer evento de 2027. 70 sillas reales del Hangar que se acomodan solas, y luego la sala de verdad
from lib import *
GRAIN=.0105
A=S+'/bl/out_s/'; X=8.113; DW=.46                          # cambio a la foto, en el compas
_c={}
def fr(n):
    n=31 if n<31 else 70 if 70<n<92 else 130 if 130<n<149 else min(n,193)
    if n not in _c:
        if len(_c)>3: _c.pop(next(iter(_c)))
        _c[n]=load(A+'s%04d.jpg'%n)
    return _c[n]
im=grade(load(CAFE+'drive-download-20261209T213540Z-1-001/HERS6149.jpg',maxside=3400),sat=.92,con=1.05,exp=1.26); hh,ww=im.shape[:2]; SB=max(W/ww,H/hh)*1.004
G1=smooth_grad([(0,.72),(330,.62),(560,.34),(760,0)]); G1b=smooth_grad([(1380,0),(1560,.62),(1920,.86)])
GT=smooth_grad([(0,.86),(330,.76),(560,.50),(800,0)]); GB=smooth_grad([(1100,0),(1300,.58),(1480,.88),(1920,.97)])
def sillas(t,dy=0.):
    k=1.0+.040*sm(t/8.6)*1.0; a=fr(int(round(t*30))); return warp(a,W/2-.5,1045+(H/2-.5-1045-dy)/k,k,border=cv2.BORDER_REPLICATE)
def foto(t,dy=0.):
    k=max(1.075-.052*outC((t-X)/5.5)-.002*(t-X),1.0); s=SB*k; return warp(im,ww*.452,hh*.478-dy/s,s,border=cv2.BORDER_REPLICATE)
def bg(t,f):
    if t<X-DW/2: return shade(sillas(t)*VIG,np.maximum(G1,G1b))
    if t>=X+DW/2: return shade(foto(t)*VIG,np.maximum(GT,GB))
    u=io((t-X+DW/2)/DW); v=abs(io((t-X+DW/2+1/60)/DW)-io((t-X+DW/2-1/60)/DW))*H*.60; o=u*H
    a=shade(sillas(t)*VIG,np.maximum(G1,G1b)); b=shade(foto(t)*VIG,np.maximum(GT,GB)); n=int(round(o)); x=np.concatenate([a[n:],b[:n]],0) if 0<n<H else (a if n<=0 else b)
    return vblur(x.astype(np.float32),v)
