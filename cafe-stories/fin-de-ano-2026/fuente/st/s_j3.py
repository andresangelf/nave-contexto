# Jueves 3: esta noche, brinda con cafe. Dos tazas se encuentran en el golpe y el cafe que salta se queda flotando
from lib import *
GRAIN=.0105
D=3.985; KP=1.9                                           # golpe del bajo; px por unidad de foto (1000 de ancho)
def _build():
    a=load(S+'/ph/prod82.jpg',maxside=3600); w=int(1000*KP); h=round(a.shape[0]*w/a.shape[1]); a=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA)
    m=cv2.resize(cv2.imread(S+'/ph/m/82_o.png',0),(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255
    # cafe dentro de las tazas, que en la foto estan vacias
    q=KP/2.549; X0,Y0=250*KP,740*KP; yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
    def ell(cx,cy,rx,ry,g):
        c,s=np.cos(np.radians(g)),np.sin(np.radians(g)); u=(xx-X0-cx*q); v=(yy-Y0-cy*q); return np.hypot((u*c+v*s)/(rx*q),(-u*s+v*c)/(ry*q)),(u*c+v*s)/(rx*q),(-u*s+v*c)/(ry*q)
    for cx,cy,rx,ry,g,lv in((424,224,273,93,-2.0,58),(987,186,265,76,6.4,50)):
        o,_,_=ell(cx,cy,rx,ry,g); c,u,v=ell(cx,cy+lv,rx*.955,ry*.95,g)
        op=np.clip((1-o)*rx*q*.10+.5,0,1); ins=np.clip((1-c)*rx*q*.10+.5,0,1); k=op*ins
        ed=np.exp(-((1-c)/.028)**2)*(v<.1); refl=np.exp(-((u+.42)/.30)**2-((v+.25)/.42)**2)
        col=np.stack([.070+.30*ed+.20*refl,.034+.175*ed+.155*refl,.020+.085*ed+.105*refl],-1); a=a*(1-k[...,None])+col*k[...,None]
    # corte entre las dos tazas
    ys=np.array([0,795,803,815,830,860,890,924,960,1499.])*KP; xs=np.array([524,524,526,531,533,533.5,532.5,530.5,528,528.])*KP; xs_=np.interp(yy[:,0],ys,xs)[:,None]
    m=np.clip((cv2.GaussianBlur(m,(0,0),1.3)-.42)/.46,0,1); sp=np.clip(xs_-xx+.5,0,1)
    # placa: pared lisa y borde recto de la mesa
    k=.4; s=cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); hs,ws=s.shape[:2]; mk=cv2.dilate((cv2.resize(m,(ws,hs))>.02).astype(np.uint8),np.ones((13,13)))
    yl,xl=np.mgrid[0:hs,0:ws].astype(np.float32)/(KP*k); edge=1058-.100*(xl-240)
    def fill(reg):
        g=((mk==0)&reg).astype(np.float32); v=s*g[...,None]; out=np.zeros_like(s); W_=np.zeros((hs,ws,1),np.float32)
        for sg,wt in((6,1.),(16,.05),(40,.004),(110,.0003)): b=cv2.GaussianBlur(v,(0,0),sg); c=cv2.GaussianBlur(g,(0,0),sg)[...,None]; out+=wt*b; W_+=wt*c
        return out/np.maximum(W_,1e-6)
    wall,tab=fill(yl<edge-6),fill(yl>edge+6); e=np.clip((yl-edge)/9+.5,0,1)[...,None]; pl=wall*(1-e)+tab*e; f=cv2.GaussianBlur(mk.astype(np.float32),(0,0),3)[...,None]; pl=s*(1-f)+pl*f
    pl=cv2.resize(pl,(w,h),interpolation=cv2.INTER_CUBIC)
    # noche: el fondo baja y se enfria, manos y tazas quedan con luz calida
    y=luma(pl)[...,None]; pl=y+(pl-y)*.78; pl=lin(pl)*np.array([.215,.250,.300],np.float32); yn=(yy/KP)[...,None]; xn=(xx/KP)[...,None]
    pl=pl*(1+1.25*np.exp(-((xn-520)/330)**2-((yn-905)/250)**2)*np.array([1.15,.92,.66],np.float32)); pl=gam(pl)
    fg=lin(grade(a,sat=.90,con=1.06))*np.array([1.06,.95,.84],np.float32)*(1.10-.62*np.clip((np.abs(xn-528)-250)/330,0,1)**1.2); fg=gam(fg)
    mk2=lambda al:np.concatenate([fg*al[...,None],al[...,None]],2).astype(np.float32)
    return pl.astype(np.float32),mk2(m*sp),mk2(m*(1-sp))
PL,LH,RH=_build()
CX,CY=530.,905.                                           # punto de contacto en la foto
SX,SY=540.,1050.; S0=1.30
def gap(t):
    """separacion de cada mano, en unidades de foto. Se acercan en dos tiempos y chocan en el golpe"""
    if t>=D: q=t-D; return 9*np.exp(-5.5*q)*abs(np.sin(15*q))
    u=np.clip((t-(D-1.05))/1.05,0,1); base=158-10*np.sin(1.55*t+.3)*(1-u); a=.20*sm(u/.62); b=np.clip((u-.52)/.48,0,1)**2.7
    return base*(1-a)*(1-b)
def hand(P,t,side,z,ox,oy):
    g=gap(t); w=1-np.clip((t-D+.4)/.4,0,1); fl=2.2*np.sin(1.3*t+(0 if side<0 else 1.7))*w
    dx,dy=(-g*.97,g*.36) if side<0 else (g*1.0,-g*.10); rot=(-1 if side<0 else 1)*(-.020*g); rot+=(1.6*np.exp(-6*(t-D))*np.sin(17*(t-D)) if t>D else 0)*side
    s=S0*z/KP; ax,ay=(300,935) if side<0 else (760,850)     # gira alrededor de la mano
    # M: foto -> pantalla
    r=np.radians(rot); c,sn=np.cos(r)*s,np.sin(r)*s; px=SX+ox+(ax+dx-CX)*S0*z; py=SY+oy+(ay+dy+fl-CY)*S0*z; M=np.array([[c,-sn,px-c*ax*KP+sn*ay*KP],[sn,c,py-sn*ax*KP-c*ay*KP]],np.float64)
    return cv2.warpAffine(P,M,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT)
def one(t):
    q=t-D; z=1.0+.035*sm(t/D)*(t<D)+(.035+.030*np.exp(-6*q)+.030*outC(q/8.0) if t>=D else 0); ox=oy=0.
    if q>0: ox,oy=5*np.exp(-9*q)*np.sin(41*q),7*np.exp(-9*q)*np.sin(33*q+.6)
    s=S0*z/KP; zb=1+(z-1)*.6; sb=S0*zb/KP; x=warp(PL,CX*KP+(W/2-.5-SX-ox*.6)/sb,CY*KP+(H/2-.5-SY-oy*.6)/sb,sb,inter=cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)
    r=hand(RH,t,1,z,ox,oy); x=x*(1-r[...,3:])+r[...,:3]; l=hand(LH,t,-1,z,ox,oy); return x*(1-l[...,3:])+l[...,:3]
# gotas: salen de las dos tazas y pierden velocidad hasta quedar flotando
_r=np.random.default_rng(12); DR=[]
# radio, x e y de salida respecto al contacto, velocidad y retraso
for r0,x0,y0,vx,vy,dl in[(27,-118,-128,-250,-470,0),(15,-92,-140,60,-640,.012),(11,-168,-132,-560,-400,.02),(33,96,-138,330,-330,0),(8,-60,-142,130,-790,.03),(18,140,-150,640,-560,.015),(13,58,-140,-60,-420,.01),(6,112,-150,430,-800,.045),(20,-150,-126,-660,-640,.02),(6,-186,-120,-900,-480,.05),(7,84,-146,120,-760,.04),(9,-40,-138,-20,-270,.0),(5,164,-150,860,-420,.05),(5,-110,-140,-330,-800,.06),(10,176,-146,760,-230,.03)]: DR.append((r0,x0,y0,vx,vy,dl,_r.random(6)))
def drop_img(r,ang,st):
    """esfera de cafe: nucleo oscuro, borde ambar por transparencia y reflejo de ventana"""
    R=int(np.ceil(r*st*1.15))+3; ss=3; g=(np.arange(-R*ss,R*ss+ss)+.5)/ss-.5; X,Y=np.meshgrid(g,g); c,s=np.cos(ang),np.sin(ang); u=(X*c+Y*s)/(r*st); v=(-X*s+Y*c)/(r/np.sqrt(st)); d2=u*u+v*v; al=np.clip((1-np.sqrt(d2))*r*1.2+.5,0,1)
    nx,ny=X/r,Y/r; n2=np.clip(nx*nx+ny*ny,0,.999); nz=np.sqrt(1-n2); fr=(1-nz)**3
    cau=np.exp(-((nx-.42)**2+(ny-.50)**2)/.10)*.85+np.exp(-((np.sqrt(n2)-.90)/.09)**2)*np.clip(.35+.65*(nx*.6+ny*.8),0,1)*.55
    col=np.stack([.050+.62*cau+.22*fr,.020+.235*cau+.20*fr,.010+.050*cau+.21*fr],-1)
    win=np.exp(-(((nx+.40)/.17)**4+((ny+.46)/.22)**4))*(np.abs(nx+.40)>.022)+.35*np.exp(-((nx+.55)**2+(ny+.05)**2)/.012)
    col=col+win[...,None]*np.array([1.,.93,.82])*.95; o=np.concatenate([np.clip(col,0,1)*al[...,None],al[...,None]],2).astype(np.float32)
    return cv2.resize(o,(o.shape[1]//ss,o.shape[0]//ss),interpolation=cv2.INTER_AREA)
def drops(x,t):
    for r0,x0_,y0_,vx,vy,dl,rn in DR:
        q=t-D-dl
        if q<=0: continue
        k=3.4; e=(1-np.exp(-k*q))/k; px=SX+x0_+vx*e+9*np.sin(.7*q+6*rn[1])*sm(q/1.5)+4*q*(rn[4]-.5); py=SY+y0_+vy*e+8*np.sin(.9*q+6*rn[2])*sm(q/1.5)-3.0*q
        v=np.hypot(vx,vy)*np.exp(-k*q); st=1+min(.9,v/900)+.16*np.exp(-1.4*q)*np.sin(13*q+6*rn[3]); ang=np.arctan2(vy,vx) if v>40 else np.arctan2(vy,vx); rr=r0*sm((q+.03)/.12)
        if rr<1.5: continue
        o=drop_img(rr,ang,max(.8,st)); n=o.shape[0]; fx,fy=px-n/2,py-n/2; ix,iy=int(np.floor(fx)),int(np.floor(fy)); o=cv2.warpAffine(o,np.array([[1,0,fx-ix],[0,1,fy-iy]],np.float32),(n+1,n+1))
        if r0<8: o=cv2.GaussianBlur(o,(0,0),.9)
        x0,y0=max(ix,0),max(iy,0); x1,y1=min(ix+n+1,W),min(iy+n+1,H)
        if x1<=x0 or y1<=y0: continue
        w=o[y0-iy:y1-iy,x0-ix:x1-ix]; x[y0:y1,x0:x1]=x[y0:y1,x0:x1]*(1-w[...,3:])+w[...,:3]
    return x
GT=smooth_grad([(0,.70),(420,.60),(640,.36),(900,0)]); GB=smooth_grad([(1250,0),(1480,.66),(1650,.86),(1920,.94)])
Yg,Xg=np.mgrid[0:H,0:W].astype(np.float32)
def bg(t,f):
    v=abs(gap(t+.017)-gap(max(0,t-.017)))/.034 if abs(t-D)>.02 else 0; n=int(cl(v*S0/30/3,1,12)); ts=[t+(i-(n-1)/2)/n*.55/30 for i in range(n)]; ts=[min(z,D-1e-4) if t<D else max(z,D) for z in ts]
    x=sum(one(z) for z in ts)/n
    g=gap(t)*S0; a=.30+.30*sm((t-D)/1.2)*(t>D)
    x=screen(x,steam(t,W,H,(SX-145-g*.97,SY-120+g*.36),105,430,seed=4)*a*.8,(.93,.93,.92)); x=screen(x,steam(t+5,W,H,(SX+135+g,SY-135-g*.1),105,430,seed=8)*a*.8,(.93,.93,.92))
    if t>=D: x=x+np.exp(-(t-D)/.10)*.10*np.exp(-(((Xg-SX)/520)**2+((Yg-SY)/520)**2))[...,None]*np.array([1,.82,.55],np.float32)
    x=shade(x*VIG,np.maximum(GT,GB)); return drops(x.astype(np.float32),t)
