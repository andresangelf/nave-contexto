# Escritura a mano: convierte una palabra o un trazo en un mapa de tiempo (en que momento pasa el plumon por cada pixel)
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
def adelgaza(m):
    """Zhang-Suen"""
    a=np.pad((m>0).astype(np.uint8),1); 
    while True:
        ch=0
        for st in(0,1):
            p2,p3,p4,p5,p6,p7,p8,p9=[np.roll(np.roll(a,-dy,0),-dx,1) for dy,dx in((-1,0),(-1,1),(0,1),(1,1),(1,0),(1,-1),(0,-1),(-1,-1))]
            q=[p2,p3,p4,p5,p6,p7,p8,p9]; B=sum(x.astype(int) for x in q); A=sum(((q[i]==0)&(q[(i+1)%8]==1)).astype(int) for i in range(8))
            c=(p2*p4*p6==0)&(p4*p6*p8==0) if st==0 else (p2*p4*p8==0)&(p2*p6*p8==0)
            d=(a==1)&(B>=2)&(B<=6)&(A==1)&c; n=int(d.sum()); ch+=n; a[d]=0
        if not ch: return a[1:-1,1:-1]
def orden(sk):
    """recorre cada letra desde su extremo mas a la izquierda y arriba, siguiendo derecho en los cruces"""
    n,l,st,_=cv2.connectedComponentsWithStats(sk.astype(np.uint8),connectivity=8); O=[]
    for i in sorted(range(1,n),key=lambda i:st[i,0]+.25*st[i,2]):
        ys,xs=np.where(l==i); P=set(zip(ys.tolist(),xs.tolist()))
        nb=lambda p:[(p[0]+dy,p[1]+dx) for dy in(-1,0,1) for dx in(-1,0,1) if (dy or dx) and (p[0]+dy,p[1]+dx) in P]
        ex=[p for p in P if len(nb(p))==1] or list(P); s=min(ex,key=lambda p:p[1]+.55*p[0]); S=[(s,(0,1))]; vis=set()
        while S:
            p,d=S.pop()
            if p in vis: continue
            vis.add(p); O.append(p); c=[q for q in nb(p) if q not in vis]
            c.sort(key=lambda q:(q[0]-p[0])*d[0]+(q[1]-p[1])*d[1]); S+= [(q,(.7*d[0]+.3*(q[0]-p[0]),.7*d[1]+.3*(q[1]-p[1]))) for q in c]
        O.append(None)
    return O
def palabra(tx,font,size,esc=4):
    """devuelve (mascara 0-1, mapa de tiempo 0-1) de una palabra"""
    f=ImageFont.truetype(font,size); x0,y0,x1,y1=f.getbbox(tx); pd=size//6; im=Image.new('L',(x1-x0+2*pd,y1-y0+2*pd)); ImageDraw.Draw(im).text((pd-x0,pd-y0),tx,font=f,fill=255); m=np.asarray(im).astype(np.float32)/255
    h,w=m.shape; s=cv2.resize(m,(w//esc,h//esc),interpolation=cv2.INTER_AREA)>.5; O=orden(adelgaza(s)); return m,_mapa(O,h,w,esc)
def _mapa(O,h,w,esc):
    t=0.; z=np.full((h//esc+1,w//esc+1),255,np.uint8); T={}
    for p in O:
        if p is None: t+=size_gap(h,esc); continue
        z[p]=0; T[p]=t; t+=1
    d,l=cv2.distanceTransformWithLabels(z,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); lut=np.zeros(l.max()+1,np.float32)
    for p,v in T.items(): lut[l[p]]=v/max(t,1)
    k=lut[l]; return cv2.resize(k,(w,h),interpolation=cv2.INTER_NEAREST) if esc==1 else cv2.GaussianBlur(cv2.resize(k,None,fx=esc,fy=esc,interpolation=cv2.INTER_NEAREST)[:h,:w],(0,0),esc*.35)
def size_gap(h,esc): return h/esc*.18
def trazo(pts,an,h,w):
    """linea a mano alzada por puntos: (mascara, mapa de tiempo) en un lienzo h x w"""
    p=np.array(pts,np.float64); n=len(p); Q=[]
    for i in range(n-1):
        a,b,c,d=p[max(i-1,0)],p[i],p[i+1],p[min(i+2,n-1)]
        for u in np.linspace(0,1,max(8,int(np.hypot(*(c-b))/3)),endpoint=False): Q.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    Q.append(p[-1]); Q=np.array(Q); L=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; L/=L[-1]
    m=np.zeros((h,w),np.float32); t=np.full((h,w),2.,np.float32); dm=np.full((h,w),1e9,np.float32); y0,y1=int(max(0,Q[:,1].min()-an*2)),int(min(h,Q[:,1].max()+an*2)); x0,x1=int(max(0,Q[:,0].min()-an*2)),int(min(w,Q[:,0].max()+an*2)); yy,xx=np.mgrid[y0:y1,x0:x1].astype(np.float32)
    for (x,y),v in zip(Q[::2],L[::2]):
        r=an/2*(1+.10*np.sin(9*v+1)); d=np.hypot(xx-x,yy-y); a=np.clip(r-d+.7,0,1); s=m[y0:y1,x0:x1]; np.maximum(s,a,out=s); tt=t[y0:y1,x0:x1]; k=a>0; tt[k&(tt>v)]=v
    return m,t
