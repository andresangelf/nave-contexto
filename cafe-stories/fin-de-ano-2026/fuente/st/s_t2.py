# Martes 2: espresso si vas de paso, filtrado si te quedas. Pantalla partida que se mueve
from lib import *
GRAIN=.0105
A=load(CAFE+'drive-download-20261209T213540Z-1-001/HERS5701.jpg',maxside=2900); A=grade(A,sat=.92,con=1.06)
B=load(S+'/ph/prod12.jpg',maxside=2300); B=grade(B,sat=.92,con=1.05,exp=.93)
ka=A.shape[1]/1400.; kb=B.shape[1]/330.
sa=.30*7888/A.shape[1]; sb=.42*3200/B.shape[1]
FA=np.array([662,470.])*ka; FB=np.array([172,226.])*kb
# chorros: cauce con brillo que baja
def rope(pts,w):
    m=np.zeros(A.shape[:2],np.float32); p=np.array(pts,np.float32)*ka
    c=np.zeros(A.shape[:2],np.uint8); cv2.polylines(c,[np.int32(p*8)],False,255,int(w*ka),cv2.LINE_AA,3); return c.astype(np.float32)/255
y=luma(A); gold=np.clip((A[...,0]-A[...,2]-.22)/.18,0,1)
rs=np.maximum(rope([(640,262),(642,330),(643,420),(645,500),(647,592)],26),rope([(750,186),(747,280),(744,380),(742,458)],20))
rs=cv2.GaussianBlur(rs*gold,(0,0),1.6)
x0,x1,y0,y1=int(600*ka),int(790*ka),int(170*ka),int(610*ka); RS=rs[y0:y1,x0:x1]; RA=None
gy,gx=np.mgrid[0:RS.shape[0],0:RS.shape[1]].astype(np.float32)
# la gota: se quita la que estaba congelada y se dibujan gotas que caen y se pierden tras el borde
dx0,dx1,dy0,dy1=int(626*ka),int(668*ka),int(568*ka),int(606*ka)
drop=A[dy0:dy1,dx0:dx1].copy(); da=np.clip((drop[...,0]-drop[...,2]-.24)/.16,0,1); da=cv2.GaussianBlur(da,(0,0),.9)
_m=np.zeros(A.shape[:2],np.uint8); _m[dy0:dy1,dx0:dx1]=(cv2.dilate(da,np.ones((9,9)))>.08)*255
_c=(A[int(500*ka):int(660*ka),int(560*ka):int(740*ka)]*255).astype(np.uint8); _k=_m[int(500*ka):int(660*ka),int(560*ka):int(740*ka)]
_c=cv2.inpaint(_c[...,::-1].copy(),_k,7,cv2.INPAINT_TELEA)[...,::-1].astype(np.float32)/255
A[int(500*ka):int(660*ka),int(560*ka):int(740*ka)]=np.where(_k[...,None]>0,_c,A[int(500*ka):int(660*ka),int(560*ka):int(740*ka)])
rs[dy0-4:]=0
def drops(A2,t):
    T=.21; n0=int(t/T)
    for q in range(n0-1,n0+1):
        r=np.random.default_rng(50+max(q,0)); p=t-(q+.35*r.random())*T
        if p<0 or p>.17: continue
        yy=-26*ka+(170*p+2600*p*p)*ka; xx=(r.random()-.5)*2.2*ka; k=cl(p/.03); bl=int((170+5200*p)*ka/60)|1
        dd=cv2.warpAffine(drop,np.float32([[1,0,xx],[0,1,yy%1]]),(drop.shape[1],drop.shape[0]+60),borderMode=cv2.BORDER_REPLICATE); aa=cv2.warpAffine(da,np.float32([[1,0,xx],[0,1,yy%1]]),(drop.shape[1],drop.shape[0]+60))
        aa=cv2.blur(aa,(1,max(1,bl)))*k; y0=dy0+int(np.floor(yy)); h_=aa.shape[0]
        gyy=(np.arange(h_)+y0)/ka; occ=np.clip((621-gyy)/5,0,1)[:,None]; aa=(aa*occ)[...,None]
        col=drop[da>.6].mean(0) if (da>.6).any() else np.array([.85,.5,.1])
        A2[y0:y0+h_,dx0:dx1]=A2[y0:y0+h_,dx0:dx1]*(1-aa)+(.45*np.clip(dd,0,1)+.55*col)*aa
    return A2
RA=A[y0:y1,x0:x1].copy(); RS=rs[y0:y1,x0:x1]
def flow(t):
    N=noise(9); v=gy/ka
    d=samp(N,gx*.05+10,v*1.9-900*t)*1.15*ka*np.clip(v/90,.15,1)
    r=cv2.remap(RA,gx+d*.55,gy,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT_101)
    b=1+.16*samp(N,gx*.9+77,v*2.6-1250*t)
    r=np.clip(r*b[...,None],0,1); m=RS[...,None]; A2=A.copy(); A2[y0:y1,x0:x1]=RA*(1-m)+r*m; return drops(A2,t)
# superficie del filtrado: onda leve
ex,ey,ea,eb=(158*kb,205*kb,62*kb,34*kb)
by0,by1,bx0,bx1=int(ey-eb*1.3),int(ey+eb*1.3),int(ex-ea*1.2),int(ex+ea*1.2)
qy,qx=np.mgrid[by0:by1,bx0:bx1].astype(np.float32); rr=np.sqrt(((qx-ex)/ea)**2+((qy-ey)/eb)**2); em=np.clip((1-rr)/.16,0,1)
def ripple(t):
    d=em*1.5*np.sin(rr*15-t*4.2)*(.5+.5*np.cos(rr*2)); B2=B.copy()
    B2[by0:by1,bx0:bx1]=cv2.remap(B,qx+d*(qx-ex)/ea,qy+d*(qy-ey)/eb,cv2.INTER_CUBIC); return B2
def Ln(t):
    a=1330.; a=mix(a,620.,io5((t-1.72)/.62)); return mix(a,960.,io5((t-3.72)/.62))
GT=smooth_grad([(0,.82),(320,.74),(600,.56),(840,0)]); GB=smooth_grad([(1100,0),(1390,.66),(1520,.86),(1700,.93),(1920,.96)])
def bg(t,f):
    L=Ln(t); z=1+.035*t/10
    ya=604+(L-960)*(.39 if L>960 else .54); yb=L+(1920-L)*.44
    a=warp(flow(t),FA[0],FA[1]-(ya-(H-1)/2)/(sa*z),sa*z)
    b=warp(ripple(t),FB[0],FB[1]-(yb-(H-1)/2)/(sb*z),sb*z)
    a=screen(a,steam(t,W,H,(560,ya+30),240,520,seed=3)*.42); b=screen(b,steam(t+3,W,H,(520,yb-70),230,560,seed=5)*.50)
    v=abs(Ln(t+1/60)-Ln(t-1/60))*.5; a=vblur(a,v); b=vblur(b,v)
    a=shade(a*VIG,GT); b=shade(b*VIG,GB)
    yy=np.arange(H,dtype=np.float32)[:,None,None]; m=np.clip(L-yy+.5,0,1)
    x=a*m+b*(1-m)
    ln=np.clip(3.0-abs(yy-L)+.5,0,1); return x*(1-ln)+np.array([1,.961,.933],np.float32)*ln
