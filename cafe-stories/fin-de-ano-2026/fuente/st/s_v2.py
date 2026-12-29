# Viernes 2: esa platica pendiente cabe en un cafe. Llega la segunda taza y se asienta en el golpe
from lib import *
GRAIN=.0095
D=4.02; KP=1.32; S0=1.12; UP=300                          # golpe; px por unidad guardada; px por unidad en pantalla; pared que se agrega arriba
CX,CY=500.,800.; SX,SY=540.,1136.
def vs(x): x=np.clip(x,0,1); return x*x*(3-2*x)
PLATO=[(165,402),(100,419),(45,455),(16,505),(21,552),(55,592),(110,630),(180,662),(260,690),(350,708),(440,716),(530,716),(610,706),(680,689),(738,662),(779,624),(796,580),(789,540),(760,505),(715,472),(662,447),(560,470),(400,520),(250,470)]
def _corte(l,m,w,h):
    """recorte de la segunda taza: arriba por contraste con el marmol, el plato con una curva limpia"""
    P=np.array(PLATO,np.float64)/(2*KP)+(480,630); n=len(P); C=[]
    for i in range(n):
        p0,p1,p2,p3=P[i-1],P[i],P[(i+1)%n],P[(i+2)%n]
        for u in np.linspace(0,1,14,endpoint=False): C.append(.5*(2*p1+(p2-p0)*u+(2*p0-5*p1+4*p2-p3)*u*u+(3*p1-p0-3*p2+p3)*u**3))
    e=4; z=np.zeros((h*e,w*e),np.uint8); cv2.fillPoly(z,[np.round((np.array(C)*KP+.5)*e).astype(np.int32)],255); pl=cv2.GaussianBlur(cv2.resize(z,(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255,(0,0),.7)
    ls=cv2.GaussianBlur(l,(0,0),.8); lu=np.clip((.66-ls)/.26,0,1); b=(m>.5).astype(np.uint8); k=np.ones((3,3),np.uint8); fuera=cv2.dilate(b,k,iterations=9)>0; dentro=cv2.erode(b,k,iterations=9).astype(np.float32); yy,xx=np.mgrid[0:h,0:w].astype(np.float32)/KP
    hueco=((xx>758)&(xx<790)&(yy>684)&(yy<726)&(ls>.42)).astype(np.uint8); dentro*=1-cv2.dilate(hueco,k,iterations=3)
    tz=np.maximum(lu*fuera*np.clip((800-yy)/4,0,1),cv2.GaussianBlur(dentro,(0,0),1.)*np.clip((868-yy)/4,0,1)); return np.maximum(tz,pl)*(xx>466)
def _build():
    a=load(S+'/ph/prod80.jpg',maxside=2600); w=int(1000*KP); h=round(a.shape[0]*w/a.shape[1]); a=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA)
    a0=a.copy(); m=cv2.resize(cv2.imread(S+'/ph/m/80_o.png',0),(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255
    yy,xx=np.mgrid[0:h,0:w].astype(np.float32)/KP
    # cafe en las dos tazas
    for cx,cy,rx,ry,g,lv in((305.,687.,111.,32.,.6,12.),(647.,680.,108.,32.,.4,12.)):
        def ell(dy,fx,fy):
            c,s=np.cos(np.radians(g)),np.sin(np.radians(g)); u=xx-cx; v=yy-cy-dy; return np.hypot((u*c+v*s)/(rx*fx),(-u*s+v*c)/(ry*fy)),(u*c+v*s)/(rx*fx),(-u*s+v*c)/(ry*fy)
        o,_,_=ell(0,.955,.90); c,u,v=ell(lv,.925,.88); k=np.clip((1-o)*rx*KP*.12+.5,0,1)*np.clip((1-c)*rx*KP*.12+.5,0,1)
        ed=np.exp(-((1-c)/.035)**2)*(v<.15); refl=np.exp(-((u-.30)/.30)**2-((v+.10)/.40)**2)
        col=np.stack([.085+.32*ed+.34*refl,.040+.185*ed+.31*refl,.022+.090*ed+.25*refl],-1); a=a*(1-k[...,None])+col*k[...,None]
    # placa sin la segunda taza ni su sombra: solo se rellena con marmol de alrededor
    rg=(xx>466)&(m>.02); rg=cv2.dilate(rg.astype(np.uint8),np.ones((11,11)))>0; sh=(xx>462)&(xx<836)&(yy>770)&(yy<972)&(yy>700); ml=cv2.dilate(((m>.06)&(xx<466)).astype(np.uint8),np.ones((3,3)))>0; hole=((rg|sh)&(xx>461))|((xx>425)&(xx<475)&(yy>778)&(yy<884)&~ml)
    good=((~hole)&(yy>618)&(m<.02)).astype(np.float32); q=.4; ws,hs=int(w*q),int(h*q); gs=cv2.resize(good,(ws,hs),interpolation=cv2.INTER_AREA); gs=(gs>.98).astype(np.float32); s=cv2.resize(a,(ws,hs),interpolation=cv2.INTER_AREA)
    out=np.zeros_like(s); W_=np.zeros((hs,ws,1),np.float32)
    for sg,wt in((5,1.),(14,.06),(38,.004),(95,.0003)): out+=wt*cv2.GaussianBlur(s*gs[...,None],(0,0),sg); W_+=wt*cv2.GaussianBlur(gs,(0,0),sg)[...,None]
    f=cv2.resize(out/np.maximum(W_,1e-7),(w,h),interpolation=cv2.INTER_CUBIC); rng=np.random.default_rng(3); tx=a[int(1000*KP):int(1180*KP),int(200*KP):int(600*KP)]; f=f+0
    mk=np.maximum(cv2.GaussianBlur(hole.astype(np.float32),(0,0),2.2*KP),cv2.GaussianBlur(hole.astype(np.float32),(0,0),.7))*(1-cv2.GaussianBlur(ml.astype(np.float32),(0,0),.6)); mk=mk[...,None]; pl=a*(1-mk)+f*mk
    # sombra de la segunda taza como capa que multiplica
    ra=np.clip(luma(a)/np.maximum(luma(pl),1e-3),0,1.02); win=vs((xx-462)/22)*(1-vs((xx-800)/30))*vs((yy-800)/26)*(1-vs((yy-945)/25)); 
    inm=(cv2.dilate((m>.02).astype(np.uint8),np.ones((7,7)))>0)&(xx>466); w0=(~inm).astype(np.float32); num=np.zeros_like(ra); den=np.zeros_like(ra)
    for sg,wt in((2.5,1.),(8,.03),(25,.001),(70,.00003)): num+=wt*cv2.GaussianBlur(ra*w0,(0,0),sg); den+=wt*cv2.GaussianBlur(w0,(0,0),sg)
    fl=num/np.maximum(den,1e-12); core=cv2.GaussianBlur((((xx-648)/118)**2+((yy-870)/27)**2<1).astype(np.float32),(0,0),9); fl=fl*(1-core)+np.minimum(fl,.44)*core; ra=np.where(inm,fl,ra); ra=1-(1-cv2.GaussianBlur(ra,(0,0),.8*KP))*win
    ra=1-(1-ra[...,None])*np.array([1.025,1.0,.945],np.float32)
    al=_corte(cv2.cvtColor(a0,cv2.COLOR_RGB2GRAY),m,w,h)
    g=lambda x:grade(x,sat=.92,con=1.05,exp=1.0)
    pl=g(np.clip(pl,0,1)); fg=g(np.clip(a,0,1))
    # pared hacia arriba: siguen los marcos de la ventana
    n=int(UP*KP); top=cv2.GaussianBlur(pl[:int(26*KP)].mean(0,keepdims=True),(0,0),2.0); sky=np.repeat(top,n,0); jn=np.linspace(0,1,int(26*KP))[:,None,None]; pl[:int(26*KP)]=top*(1-jn)+pl[:int(26*KP)]*jn
    pl=np.concatenate([sky,pl]); z4=lambda x,c:np.concatenate([np.full((n,)+x.shape[1:],c,np.float32),x.astype(np.float32)])
    return pl.astype(np.float32),z4(ra,1.),z4(np.concatenate([fg*al[...,None],al[...,None]],2),0.)
PL,RA,MG=_build()
def off(t):
    """desplazamiento de la segunda taza en unidades de foto: llega por la derecha y baja a la mesa justo en el golpe"""
    u=D-t
    if u<=0: return 0.,0.
    x=700*(min(u,1.25)/1.25)**1.75; k=min(u/.40,1.); return x,118*(1-(1-k)**1.7)
def mat(z,dx,dy,rot=0.,px=0.,py=0.):
    s=S0*z/KP; r=np.radians(rot); c,sn=np.cos(r)*s,np.sin(r)*s; ax,ay=px*KP,(py+UP)*KP; X=SX+(px+dx-CX)*S0*z; Y=SY+(py+dy-CY)*S0*z
    return np.array([[c,-sn,X-c*ax+sn*ay],[sn,c,Y-sn*ax-c*ay]],np.float64)
def one(t):
    q=t-D; z=1.0+.030*sm(t/D)*(t<D)+((.030+.034*outC(q/8.5)) if t>=D else 0); s=S0*z/KP
    x=cv2.warpAffine(PL,mat(z,0,0),(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    dx,h=off(t); wob=.55*np.exp(-9*q)*np.sin(46*q) if q>0 else 0
    if dx<690:
        r=cv2.warpAffine(RA,mat(z,dx-.62*h,-.036*dx+.10*h),(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=(1.,1.,1.))
        if h>1: r=1-(1-cv2.GaussianBlur(r,(0,0),.6+.16*h))*(1-.35*min(1,h/118))
        tab=np.clip((yy_-(SY+(612-CY)*S0*z))/6,0,1); x=x*(1-(1-r)*tab[...,None])     # la sombra solo cae sobre la mesa
        m=cv2.warpAffine(MG,mat(z,dx,-.036*dx-h,wob,640,890),(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT); x=x*(1-m[...,3:])+m[...,:3]
    return x
yy_=np.mgrid[0:H,0:W][0].astype(np.float32)
GT=smooth_grad([(0,.80),(330,.70),(620,.52),(860,.10),(980,0)])
def bg(t,f):
    a,b=off(t-1/60),off(t+1/60); v=np.hypot(a[0]-b[0],a[1]-b[1])*S0; n=int(cl(v/1.8,1,28)); ts=[t+(i-(n-1)/2)/n*.55/30 for i in range(n)]; ts=[min(k,D-1e-4) if t<D else max(k,D) for k in ts]; x=sum(one(k) for k in ts)/n
    q=t-D; z=1.03; sx=lambda px:SX+(px-CX)*S0*z; sy=lambda py:SY+(py-CY)*S0*z
    x=screen(x,steam(t+2,W,H,(sx(305),sy(672)),96,400,seed=4)*.34,(.96,.96,.95))
    if q>0: x=screen(x,steam(t+7,W,H,(sx(647),sy(666)),96,400,seed=8)*.34*sm(q/1.1),(.96,.96,.95))
    return shade(x*(1-(1-VIG)*.6),GT)
