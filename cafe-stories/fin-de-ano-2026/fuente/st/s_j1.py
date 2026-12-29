# Jueves 1: gracias por entrar. La camara entra por la puerta y llega a la taza
from lib import *
GRAIN=.0105
D=4.18                                                    # golpe del bajo
KA=1.6; UP=430                                            # px por unidad de foto (1000 de ancho) y cielo que se agrega arriba
_p=S+'/ph/puerta.jpg'; _w=int(1000*KA)
def _build():
    a=load(_p,maxside=2600); h=round(a.shape[0]*_w/a.shape[1]); a=cv2.resize(a,(_w,h),interpolation=cv2.INTER_AREA)
    m=cv2.imread(S+'/ph/m/puerta_o.png',0); p=cv2.imread(S+'/ph/m/puerta_p.png',0); m=np.maximum(cv2.resize(m,(_w,h),interpolation=cv2.INTER_AREA),((cv2.resize(p,(_w,h),interpolation=cv2.INTER_AREA)>150)*255).astype(np.uint8))
    # huecos chicos dentro de las personas: se rellenan; los espacios entre piernas se quedan
    n,l,st,_=cv2.connectedComponentsWithStats((m<128).astype(np.uint8)); 
    for i in range(1,n):
        if st[i,4]<2600*KA*KA/1.6: m[l==i]=255
    al=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),1.5); al=np.clip((al-.30)/.55,0,1)
    a=grade(a,sat=.90,con=1.05,exp=1.0)
    # placa sin personas: solo importa junto a sus bordes
    k=.5; q=cv2.resize(a,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); mk=cv2.dilate((cv2.resize(m,(q.shape[1],q.shape[0]))>20).astype(np.uint8),np.ones((9,9)))
    f=cv2.inpaint((q[...,::-1]*255).astype(np.uint8),mk,5,cv2.INPAINT_TELEA)[...,::-1].astype(np.float32)/255
    f=cv2.resize(f,(_w,h),interpolation=cv2.INTER_CUBIC); mb=cv2.GaussianBlur(cv2.dilate((m>20).astype(np.float32),np.ones((15,15))),(0,0),3)[...,None]; bg=a*(1-mb)+f*mb
    # cielo: sigue el mismo degradado hacia arriba
    n=int(UP*KA); top=cv2.GaussianBlur(a[:40].mean(0,keepdims=True),(0,0),60); sl=(a[260:300].mean((0,1))-a[0:40].mean((0,1)))/260; y=np.arange(n,0,-1,dtype=np.float32)[:,None,None]; sky=np.clip(top-sl*y*.55,0,1)
    pr=np.concatenate([a*al[...,None],al[...,None]],2); pad=np.zeros((n,_w,4),np.float32)
    return np.concatenate([sky,bg]).astype(np.float32),np.concatenate([pad,pr]).astype(np.float32)
A,P=_build()
_l=load(CAFE+'drive-download-20261209T213540Z-1-001/HERS5731.jpg',maxside=5200); KB=_l.shape[1]/1000; _y0=int(430*KB); B=grade(_l[_y0:int(1260*KB),int(60*KB):int(900*KB)],sat=.90,con=1.05,exp=1.0); del _l
_hx,_hy=(447-60)*KB,825*KB-_y0
DX,DY=545*KA,(815+UP)*KA
Z1,ZE=1.055,12.5
def prog(t):
    if t<D-.50: return 0.
    if t<D: return .80*((t-D+.50)/.50)**3
    return .80+.20*outE((t-D)/.75)
def zoom(t):
    z1=1.012+(Z1-1.012)*sm(min(t,D)/(D+.6))*1.0
    return z1*np.exp(np.log(ZE/Z1)*prog(t))
_yy2,_xx2=np.mgrid[0:H//4,0:W//4].astype(np.float32)*4
def one(t):
    e=prog(t); z=zoom(t); px,py=mix(589,540,sm(e*1.25)),mix(1241,1010,sm(e*1.25)); out=None
    s=1.08*z/KA
    if e<.98:
        out=warp(A,DX+(W/2-.5-px)/s,DY+(H/2-.5-py)/s,s,inter=cv2.INTER_AREA if s<.8 else cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)*(1-.55*sm(e*1.8))
    if e>.02:
        sb=2.86*(z/ZE)*(1+.055*outC(max(0,t-D)/8.5)*(t>D))/KB; b=warp(B,_hx+(W/2-.5-540)/sb,_hy+(H/2-.5-1010)/sb,sb,inter=cv2.INTER_AREA if sb<.8 else cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)
        if out is None: out=b
        else:
            r=165*z; d=np.hypot((_xx2-px),(_yy2-py)*.92); m=cv2.resize(np.clip((r-d)/(r*.42),0,1),(W,H),interpolation=cv2.INTER_LINEAR); m=(m*m*(3-2*m)*sm((e-.02)/.34))[...,None]; out=out*(1-m)+b*m
    zp=1.012*(z/1.012)**1.9; fa=1-sm((z/Z1-1.25)/1.6)
    if fa>0:
        s=1.08*zp/KA; q=warp(P,DX+(W/2-.5-px)/s,DY+(H/2-.5-py)/s,s,inter=cv2.INTER_AREA if s<.8 else cv2.INTER_LINEAR,border=cv2.BORDER_CONSTANT); out=out*(1-q[...,3:]*fa)+q[...,:3]*fa*(1-.35*sm(e*2))
    return out
G1=smooth_grad([(0,.34),(640,.26),(900,0)]); G2=smooth_grad([(0,.80),(360,.72),(640,.50),(860,0)]); GB=smooth_grad([(1240,0),(1500,.72),(1660,.88),(1920,.94)])
def bg(t,f):
    v=abs(np.log(zoom(t+.02)/zoom(max(0,t-.02))))/.04
    n=1 if v<.25 else int(cl(4+v*1.5,5,14)); x=sum(one(t+(i-(n-1)/2)/max(1,n)*.62/30) for i in range(n))/n if n>1 else one(t)
    e=prog(t); g=mix(1.,0.,sm(e*1.6)); x=shade(x*VIG,np.maximum(G1*g+G2*(1-g),GB))
    if t>D+.2: x=screen(x,steam(t,W,H,(520,900),330,640,seed=9)*.20*sm((t-D-.2)/1.2)*(1-G2))
    return x
