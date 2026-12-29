# Miercoles 4: el ultimo cafe de 2026. Un dia entero de luz sobre la mesa, la taza hace de reloj de sol
from lib import *
GRAIN=.0105
KZ=.55                                   # escala de trabajo respecto a la foto de 3200 px
A0=load(S+'/ph/prod09.jpg'); A0=cv2.resize(A0,None,fx=KZ,fy=KZ,interpolation=cv2.INTER_AREA)
A0=grade(A0,sat=.94,con=1.05,exp=1.05,piv=.40); hh,ww=A0.shape[:2]
P3=3.0*KZ                                # vista previa de 1066 px -> trabajo
q=np.float32([[440,546],[1390,813],[525,1478],[-504,855]])*P3
HT=cv2.getPerspectiveTransform(np.float32([[0,0],[1,0],[1,1],[0,1]]),q)   # mesa unitaria -> foto
inv=np.linalg.inv(HT)
def tab(x,y): p=inv@np.array([x*P3,y*P3,1.]); return p[:2]/p[2]
CB=tab(638,858); RB=np.linalg.norm(tab(700,858)-tab(576,858))/2; RT=RB*1.43; HM=RB*2.55   # base de la taza, radios y altura
R_=np.array([1,-1])/2**.5; F_=np.array([1,1])/2**.5
# --- mascaras
yL=luma(A0)
def poly(pts,b=1.2):
    m=np.zeros((hh,ww),np.float32); cv2.fillPoly(m,[np.int32(np.array(pts)*P3*8)],1.,cv2.LINE_8,3); return cv2.GaussianBlur(m,(0,0),b)
table=poly([(440,546),(1390,813),(525,1482),(-504,859)])
box=np.zeros((hh,ww),np.uint8); box[int(684*P3):int(886*P3),int(548*P3):int(786*P3)]=1
dark=((yL<.47)&(box>0)).astype(np.uint8); dark=cv2.morphologyEx(dark,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)))
n,lab,st,_=cv2.connectedComponentsWithStats(dark); k=1+int(np.argmax(st[1:,4])); mug=(lab==k).astype(np.uint8)
body=np.zeros_like(mug); cv2.fillPoly(body,[np.int32(np.array([(553,716),(560,700),(590,690),(642,686),(695,690),(726,700),(733,716),(722,770),(703,862),(690,874),(640,881),(592,874),(578,862),(563,790)])*P3)],1)
body=cv2.erode(body,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(23,23))); mug=np.maximum(mug*box,body); mug=cv2.GaussianBlur(mug.astype(np.float32),(0,0),1.1)
book=poly([(156,1000),(322,866),(720,950),(716,990),(604,1137),(158,1024)],1.0)
free=table*(1-mug)*(1-book)
# pestanas de color del cuaderno: se apagan para que no distraigan. Sombra de contacto bajo la taza
gy0,gx0=np.mgrid[0:hh,0:ww].astype(np.float32)/P3
tabm=np.clip(1.6*np.exp(-(((gx0-150)/17)**2+((gy0-1009)/20)**2)),0,1)[...,None]; A0=A0*(1-tabm*.9)+luma(A0)[...,None]*tabm*.9*.96
ao=np.clip(cv2.GaussianBlur(mug,(0,0),5.5)*1.7,0,1)*(1-mug)*np.clip((gy0-820)/30,0,1); A0=A0*(1-.34*ao[...,None])
# normal horizontal del cuerpo de la taza (u: -1 izquierda, 1 derecha)
gy,gx=np.mgrid[0:hh,0:ww].astype(np.float32)/P3
hw=np.interp(gy[:,0],[700,866],[90,61]).astype(np.float32)[:,None]; xc=np.interp(gy[:,0],[700,866],[643,638]).astype(np.float32)[:,None]
U=np.clip((gx-xc)/hw,-1,1); NZ=np.sqrt(1-U*U); inside=np.clip((726-gy)/6,0,1)*np.clip(1-((gx-643)/86)**2-((gy-717)/29)**2,0,.12)/.12
# --- luz
KH=np.array([7,8.5,12,15,16.8,17.6,18.15,19.])
AI=np.array([.44,.58,.72,.62,.44,.31,.20,.16]); AC=np.array([[.80,.93,1.12],[.88,.97,1.07],[.97,1,1.02],[1,.99,.97],[1.0,.92,.92],[.84,.85,1.05],[.62,.80,1.22],[.58,.80,1.28]])
SI=np.array([.62,.74,.60,.74,.88,.50,0,0]); SC=np.array([[1.18,.90,.60],[1.10,.98,.82],[1.04,1,.95],[1.10,.98,.80],[1.28,.80,.44],[1.34,.60,.30],[1.3,.5,.3],[1,1,1]])
it=lambda h,v:np.array([np.interp(h,KH,v[:,c]) for c in range(3)],np.float32) if v.ndim==2 else float(np.interp(h,KH,v))
TL=6.10                                   # la lampara se enciende en el compas
def hour(t): return 7+12*cl(t/TL)
CV=900; X0,X1=-.35,1.55                    # lienzo de la mesa en planta
sc=CV/(X1-X0); topx=lambda p:(np.asarray(p)-X0)*sc
Mt=HT@np.array([[1/sc,0,X0],[0,1/sc,X0],[0,0,1.]])
def geom(h):
    a=(h-7)/12; psi=np.radians(10+160*sm(a)*.35+160*a*.65); el=np.radians(np.interp(h,[7,9,12,15,17,18],[15,31,60,34,14,8])); return psi,el
def sun(h):
    """visibilidad del sol en planta: ventana con parteluces por sombra de la taza, con penumbra"""
    psi,el=geom(h); d=np.cos(psi)*R_+np.sin(psi)*F_; ct=1/np.tan(el); acc=np.zeros((CV,CV),np.float32); N=15
    for i in range(N):
        a=(i+.5)/N; ang=(a-.5)*np.radians(4.6); ce=ct*(1+((i*7)%N/N-.5)*.13); dd=np.array([d[0]*np.cos(ang)-d[1]*np.sin(ang),d[0]*np.sin(ang)+d[1]*np.cos(ang)])
        m=np.zeros((CV,CV),np.uint8); th=np.linspace(0,2*np.pi,40,endpoint=False); ring=np.stack([np.cos(th),np.sin(th)],1)
        pts=[CB+ring*(RB+(RT-RB)*z)+dd*ce*HM*z for z in np.linspace(0,1,7)]; hull=cv2.convexHull(np.float32(topx(np.concatenate(pts)))); cv2.fillConvexPoly(m,np.int32(hull*16),255,cv2.LINE_AA,4)
        for p in np.linspace(0,1,13):     # asa, hacia la derecha de la imagen
            b=np.pi*(p-.5); r=RT*.92+RB*.95*np.cos(b); z=HM*(.60+.30*np.sin(b)); c=CB+R_*r*.96+F_*r*.05+dd*ce*z; cv2.circle(m,tuple(int(v) for v in topx(c)*16),int(RB*.17*sc*16),255,-1,cv2.LINE_AA,4)
        acc+=m
    sh=1-acc/(255.*N); sh=cv2.GaussianBlur(sh,(0,0),1.6)
    # ventana: tres por dos hojas, se desliza de derecha a izquierda
    g=np.arange(CV,dtype=np.float32)/sc+X0; Xg,Yg=np.meshgrid(g,g); r=(Xg-.5)*R_[0]+(Yg-.5)*R_[1]; fw=(Xg-.5)*F_[0]+(Yg-.5)*F_[1]
    c0=.50*np.cos(psi); sk=.45*np.cos(psi); e=.016+.010*ct; u=r-c0-sk*fw; v=fw+.10
    ed=lambda x,a:np.clip((x-a)/e*.5+.5,0,1); win=ed(u,-.80)*ed(-u,-.80)*ed(v,-.92)*ed(-v,-.92)
    for b in(-.27,.27): win*=1-.86*np.exp(-((u-b)/(.014+.5*e))**2)
    win*=1-.86*np.exp(-((v+.16)/(.014+.5*e))**2)
    return cv2.warpPerspective(sh*win,Mt,(ww,hh),flags=cv2.INTER_LINEAR,borderValue=0).astype(np.float32),psi,el
WALL=np.clip((620-gy)/60,0,1)*(1-table)
def light(h):
    ai,ac,si,sc_=it(h,AI),it(h,AC),it(h,SI),it(h,SC)
    amb=(ai*ac)[None,None,:]*np.ones((hh,ww,1),np.float32)
    if si<=.002: return amb
    V,psi,el=sun(h); ce=np.cos(el)
    nl=np.clip(-U*np.cos(psi)*ce-NZ*np.sin(psi)*ce*.75,0,1)*1.5+.10; nl=np.where(inside>0,nl*(1-inside)+.55*inside,nl)
    on=V*table*(1-mug)*(1-book*.35)+nl*mug+.10*(1-table)*(1-mug)
    return amb+on[...,None]*(si*sc_)[None,None,:]
GT=smooth_grad([(0,.88),(330,.78),(600,.52),(820,0)]); GB=smooth_grad([(1230,0),(1450,.70),(1600,.90),(1920,.97)])
SX,SY=1560*KZ,2357*KZ; S0=.408/KZ
def bg(t,f):
    if t<TL: x=lin(A0)*light(hour(t))**1.25
    else:
        k=outE((t-TL)/.42); x=lin(A0)
        if k<1: x=x*(light(19.)**1.25*(1-k)+k)
    z=S0*(1+.050*sm(t/11.6)); x=warp(x.astype(np.float32),SX+16*KZ*(t/11.5),SY,z); x=gam(x)
    if t>TL+.2:                            # vuelve el tiempo real: el cafe humea
        mx=(643*P3-SX)*z+(W-1)/2; my=(712*P3-SY)*z+(H-1)/2; a=steam(t,520,560,(260,520),74,400,seed=11,sp=.62)*.40*sm((t-TL-.2)/1.4)
        x0,y0=int(mx-260),int(my-520); x[y0:y0+560,x0:x0+520]=screen(x[y0:y0+560,x0:x0+520],a)
    return shade(x*VIG,np.maximum(GT,GB))
