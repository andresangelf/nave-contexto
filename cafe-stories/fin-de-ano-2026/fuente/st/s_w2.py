# Miercoles 2: como llegar. Vuelo nocturno sobre el mapa; el punto de llegada se abre en la fachada
# mapa: colaboradores de OpenStreetMap. Coordenadas en metros desde Nave Cafe, x al este, y al norte
from lib import *
from scipy.interpolate import PchipInterpolator as PC
GRAIN=.0105
F=1500.; CX,CY=540.,1010.
BEAT=.4959; T0=.016                                  # rejilla de la musica
D=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/croquis/data.json'))
def dense(p,step=6.):
    p=np.asarray(p,np.float64); o=[p[0]]
    for a,b in zip(p,p[1:]):
        n=max(1,int(np.ceil(np.linalg.norm(b-a)/step))); o+=[a+(b-a)*(i+1)/n for i in range(n)]
    return np.array(o)
# --- ruta con esquinas suaves
RW=np.array([[430,-133],[380,-127],[299,-120],[210,-110],[62,-95],[69,-12],[0,-6.3]],np.float64)
def rounded(P,r=11.,n=10):
    o=[P[0]]
    for a,b,c in zip(P,P[1:],P[2:]):
        u=(a-b)/np.linalg.norm(a-b); v=(c-b)/np.linalg.norm(c-b); k=min(r,np.linalg.norm(a-b)/2,np.linalg.norm(c-b)/2); A,C=b+u*k,b+v*k
        o+=[(1-t)**2*A+2*t*(1-t)*b+t*t*C for t in np.linspace(0,1,n)]
    return np.array(o+[P[-1]])
RT=dense(rounded(RW),2.); RS=np.r_[0,np.cumsum(np.linalg.norm(np.diff(RT,axis=0),axis=1))]; LEN=RS[-1]
def at(s): return np.array([np.interp(s,RS,RT[:,0]),np.interp(s,RS,RT[:,1])])
s1=RS[np.argmin(np.linalg.norm(RT-RW[4],axis=1))]; s2=RS[np.argmin(np.linalg.norm(RT-RW[5],axis=1))]
PROG=PC([-1,0,1.9,3.98,4.75,5.97,6.7,7.70,20],[18,24,190,s1,s1+22,s2,s2+26,LEN,LEN])
# --- camara: objetivo, rumbo, inclinacion y distancia
def raw(t): return at(float(PROG(t))+34*(1-sm((t-6.2)/1.4)))
def tgt(t):
    w=np.exp(-np.linspace(-1.6,1.6,17)**2/2); q=np.array([raw(t+x*.34) for x in np.linspace(-1.6,1.6,17)]); return (q*w[:,None]).sum(0)/w.sum()
HD=PC([-1,0,2.6,4.7,5.6,7.2,20],[166,165,160,112,114,142,146]); PT=PC([-1,0,2.6,4.6,7.4,20],[36,37,41,47,56,58]); DS=PC([-1,0,2.2,4.4,7.6,9.5,20],[262,254,218,186,166,150,146])
def cam(t):
    x,y=tgt(t); return x,y,float(HD(t)),float(PT(t)),float(DS(t))
def basis(c):
    x,y,h,p,d=c; h,p=np.radians(h),np.radians(p); u=np.array([np.cos(h),np.sin(h),0]); r=np.array([np.sin(h),-np.cos(h),0]); z=np.array([0,0,1.])
    C=np.array([x,y,0])-d*np.cos(p)*u+d*np.sin(p)*z; return C,r,np.sin(p)*u+np.cos(p)*z,np.cos(p)*u-np.sin(p)*z
def proj(P,B,z=0.):
    P=np.asarray(P,np.float64); C,r,up,d=B; v=np.concatenate([P,np.full(P.shape[:-1]+(1,),z)],-1)-C if P.shape[-1]==2 else P-C
    zc=v@d; q=np.maximum(zc,1.); return np.stack([CX+F*(v@r)/q,CY-F*(v@up)/q],-1),zc
def export(p,dur):
    json_=[[round(v,4) for v in cam(f/30)] for f in range(round(dur*30))]; open(p,'w').write('window.CAM='+json.dumps(json_)+';window.F=%g;window.CX=%g;window.CY=%g;'%(F,CX,CY))
# --- calles como tiras de cuadrilateros y discos en metros
RING=np.stack([np.cos(np.linspace(0,2*np.pi,14,endpoint=False)),np.sin(np.linspace(0,2*np.pi,14,endpoint=False))],1)
def strip(p,w):
    p=np.asarray(p); d=np.diff(p,axis=0); n=np.stack([-d[:,1],d[:,0]],1)/np.linalg.norm(d,axis=1)[:,None]*w/2
    return np.stack([p[:-1]+n,p[1:]+n,p[1:]-n,p[:-1]-n],1),p[:,None]+RING[None]*w/2
WD={1:6.2,2:8.0,3:8.6}; RD={k:[] for k in WD}
for r in D['roads']:
    p=dense(r['p'],9.); q,c=strip(p,WD[r['w']]); RD[r['w']].append((q,c))
RD={k:(np.concatenate([a for a,_ in v]),np.concatenate([b for _,b in v])) for k,v in RD.items()}
def paint(m,polys,B,val=255,z=0.,near=24.):
    s,zc=proj(polys,B,z); ok=(zc.min(1)>near)&(s[...,0].max(1)>-60)&(s[...,0].min(1)<W+60)&(s[...,1].max(1)>-60)&(s[...,1].min(1)<H+60)
    for q in np.round(s[ok]*16).astype(np.int32): cv2.fillConvexPoly(m,q,val,cv2.LINE_AA,4)
    return m
def layer(polys,B): m=np.zeros((H,W),np.uint8); [paint(m,p,B) for p in polys]; return m.astype(np.float32)/255
# --- trafico por carriles, en el sentido de la via
way={r['id']:r['p'] for r in D['roads']}
WEST=dense(way[671417333]+way[671417328][1:]+way[674011297][1:],5.); EAST=dense(way[671751934]+way[674011299][1:]+way[671417326][1:]+way[671417337][1:],5.)
def flow(P,seed,n,v):
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; r=np.random.default_rng(seed); s0=np.sort(r.uniform(0,s[-1],n)); vv=r.uniform(.9,1.1,n)*v; lt=r.uniform(-1.9,1.9,n)
    def pos(t):
        q=np.mod(s0+vv*t,s[-1]); a=np.stack([np.interp(q,s,P[:,0]),np.interp(q,s,P[:,1])],1); b=np.stack([np.interp(q+4,s,P[:,0]),np.interp(q+4,s,P[:,1])],1); d=b-a; d/=np.maximum(np.linalg.norm(d,axis=1),1e-6)[:,None]; n_=np.stack([-d[:,1],d[:,0]],1); return a+n_*lt[:,None],d,n_
    return pos
CARS=[(flow(EAST,3,34,24.),1.),(flow(WEST,5,30,22.),.55)]
# --- colores
hx=lambda h:np.array([int(h[i:i+2],16) for i in(1,3,5)],np.float32)/255
ESP,IGN,CRE=hx('#012436'),hx('#E55C41'),hx('#FFF5EE')
GR=ESP*.86; RC={1:hx('#0D3A51'),2:hx('#124A66'),3:hx('#19607F')}
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
GT=smooth_grad([(0,.93),(340,.86),(560,.62),(800,0)]); GB=smooth_grad([(1180,0),(1420,.72),(1560,.90),(1920,.96)])
DOF=np.maximum(smooth_grad([(330,1),(760,0)]),smooth_grad([(1300,0),(1700,1)]))
# --- fachada al anochecer
FA=grade(load(CAFE+'drive-download-20261209T214239Z-1-001/NAVEINANOCH-31.jpg',maxside=2600),sat=.92,con=1.07,exp=1.12,piv=.36); fk=2600/1800
_l=luma(FA)[...,None]; cool=np.array([.80,.98,1.20],np.float32); FA=np.clip(FA*(cool*(1-np.clip((_l-.42)/.25,0,1))+np.clip((_l-.42)/.25,0,1)),0,1).astype(np.float32)
FS=1.235/fk; FX,FY=952*fk,558*fk; FYO=985           # el centro del rotulo cae en (540, FYO)
def facade(t):
    k=1+.20*(1-out5((t-TO)/1.1))+.016*sm((t-TO)/5); s=FS*k; x=warp(FA,FX,FY+((H-1)/2-FYO)/s,s,inter=cv2.INTER_CUBIC if k<1.02 else cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)
    return shade(x*VIG,np.maximum(smooth_grad([(0,.93),(330,.84),(560,.50),(740,0)]),smooth_grad([(1220,0),(1430,.70),(1570,.92),(1920,.97)])))
TP=T0+16*BEAT; TO=T0+17*BEAT                          # cae el pin, se abre el pin
PINR,PINUP=62.,128.
NAV=np.array([0.,-6.3])
def mapa(t):
    c=cam(t); B=basis(c); C,r,up,d=B
    dx=(xx-CX)/F; dy=-(yy-CY)/F; rz=d[2]+dy*up[2]; k=np.minimum(-C[2]/np.minimum(rz,-1e-3),4000.); gx=C[0]+k*(d[0]+dx*r[0]+dy*up[0]); gy=C[1]+k*(d[1]+dx*r[1]+dy*up[1])   # punto del suelo
    fade=np.clip(1-(k-230)/520,0,1)**1.4; px=F/k                                                        # px por metro
    a=8.; u=np.abs(np.mod(gx+a/2,a)-a/2); v=np.abs(np.mod(gy+a/2,a)-a/2); dd=np.sqrt(u*u+v*v); dot=np.clip((.62-dd)*px*.8+.5,0,1)*np.clip((px-1.8)/2.2,0,1)
    x=np.empty((H,W,3),np.float32); x[:]=INK; g=GR+(hx('#1C5572')-GR)*(dot*.75)[...,None]
    for kk in(1,2,3): m=layer(RD[kk],B)[...,None]; g=g*(1-m)+RC[kk]*m
    # edificios de referencia con volumen bajo
    for nm in('paseo','galaxy'):
        P=np.array(D['b'][nm]); a0,_=proj(P,B,0.); a1,zc=proj(P,B,8.)
        if zc.min()>24:
            m=np.zeros((H,W),np.uint8); q=np.stack([a0[:-1],a0[1:],a1[1:],a1[:-1]],1)
            for w_ in np.round(q*16).astype(np.int32): cv2.fillPoly(m,[w_],255,cv2.LINE_AA,4)
            m=m[...,None]/255.; g=g*(1-m)+hx('#0A2F43')*m; m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.round(a1*16).astype(np.int32)],255,cv2.LINE_AA,4); m=m[...,None]/255.; g=g*(1-m)+hx('#1B5068')*m
    # Fuentes Beethoven: ondas de agua
    cb=np.array([251.8,-90.8])
    if proj(cb[None],B)[1][0]>30:
        rr=np.sqrt((gx-cb[0])**2+(gy-cb[1])**2); w_=np.clip((13.5-rr)*px*.5+.5,0,1); wave=.5+.5*np.cos((rr-6.5*t)*2*np.pi/4.6); g=g*(1-w_[...,None]*.9)+(hx('#1F6E8E')+(CRE-hx('#1F6E8E'))*(.46*wave**3)[...,None])*w_[...,None]*.9
    x=x*(1-fade[...,None])+g*fade[...,None]
    # trafico: luces calidas con brillo
    li=np.zeros((H,W),np.uint8)
    for pos,am in CARS:
        p,dr,n_=pos(t); q=np.stack([p-dr*2.6+n_*.75,p+dr*2.6+n_*.75,p+dr*2.6-n_*.75,p-dr*2.6-n_*.75],1); paint(li,q,B,int(255*am))
    li=li.astype(np.float32)/255*fade; gl=cv2.GaussianBlur(cv2.resize(li,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),3.2); gl=cv2.resize(gl,(W,H)); x=x+(1-x)*np.clip(li*.80+gl*1.5,0,1)[...,None]*hx('#FFE3C2')
    # ruta pendiente punteada y ruta recorrida
    s=float(PROG(t)); ds=np.arange(np.ceil(s/9)*9,LEN-2,9.); da=[]
    for q0 in ds: pq=np.array([at(q0),at(q0+4.2)]); da.append(strip(pq,1.7)[0])
    if da: m=(layer([np.concatenate(da)],B)*fade)[...,None]*.62; x=x*(1-m)+CRE*m
    P=np.array([at(q) for q in np.r_[np.arange(0,s,3.),s]]); q,cc=strip(P,4.4); rm=layer((q,cc),B)*np.clip(fade*1.25,0,1)
    gl=cv2.resize(cv2.GaussianBlur(cv2.resize(rm,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),6.5),(W,H))[...,None]; x=x+(1-x)*np.clip(gl*.62,0,1)*IGN; m=rm[...,None]; x=x*(1-m)+IGN*1.04*m
    # cabeza de la ruta: luz crema con halo
    hd=at(s); e=1-sm((t-TP+.30)/.25); br=1+.10*np.cos(2*np.pi*(t-T0)/BEAT)
    if e>0:
        (hs,),_=proj(hd[None],B); hal=np.exp(-((xx-hs[0])**2+((yy-hs[1])*1.35)**2)/(2*(46*br)**2))[...,None]*.55*e; x=x+(1-x)*hal*hx('#FFC9A8')
        for rr,col in((5.6,IGN*1.04),(3.7,CRE)): m=layer(((hd+RING*rr*e)[None],),B)[...,None]; x=x*(1-m)+col*m
    # el pin toca el suelo: anillo que se expande sobre el mapa
    for q0 in(TP,TP+BEAT/2):
        w_=(t-q0)/.85
        if 0<w_<1:
            rr=np.sqrt((gx-NAV[0])**2+(gy-NAV[1])**2); R_=3+30*outC(w_); th=.4+1.5*(1-w_); m=(np.clip((th-np.abs(rr-R_))*px*.6+.5,0,1)*(1-w_)**1.3)[...,None]; x=x*(1-m)+IGN*1.04*m
    b=cv2.GaussianBlur(cv2.resize(x,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),(0,0),3.4); x=x*(1-DOF)+cv2.resize(b,(W,H))*DOF
    return shade(x*VIG,np.maximum(GT,GB)),B
def pin(t):
    """centro de la cabeza del pin en pantalla"""
    (p,),_=proj(NAV[None],basis(cam(t))); return p[0],p[1]-PINUP
def bg(t,f):
    if t<TO: return mapa(t)[0]
    k=(t-TO)/1.12; R_=PINR+2150*(1-(1-cl(k))**2); fa=facade(t)
    if k>=1: return fa
    mp_,_=mapa(t); px_,py_=pin(TO); dd=np.sqrt((xx-px_)**2+(yy-py_)**2); a=np.clip(R_-dd+.5,0,1)[...,None]; th=8+26*np.sin(np.pi*min(1,k*1.05))
    ring=np.clip(th-np.abs(dd-R_-th*.2)+.5,0,1)[...,None]; x=mp_*(1-a)+fa*a; return x*(1-ring)+IGN*1.04*ring
if __name__=='__main__': export(os.path.dirname(os.path.abspath(__file__))+'/w2cam.js',12.9); print('ruta',round(LEN),'m; esquinas',round(s1),round(s2),'pin en',[round(v) for v in pin(TO)],'TP %.3f TO %.3f'%(TP,TO))
