# Jueves 4: cuenta regresiva. Diez fotos del cafe, una por golpe, y el neon de la casa se enciende cuando cae el bajo
from lib import *
GRAIN=.0105
B=.49180; D=4.958; T0=D-10*B                              # compas de 122 bpm; golpe del bajo
C1=CAFE+'drive-download-20261209T213540Z-1-001/'; C2=CAFE+'drive-download-20261209T214239Z-1-001/'
# foto, punto de interes (fraccion de la foto), donde cae en pantalla, ancho visible (fraccion), exposicion
P=[(S+'/ph/prod09.jpg',.60,.600,560,735,.800,1.05),(C1+'HERS5701.jpg',.505,.500,545,745,.285,1.),(S+'/ph/prod13.jpg',.50,.475,540,730,.700,1.02),(HOME+'/Desktop/NAVEPOSTRES-4.jpg.jpeg',.506,.500,540,790,.700,1.),
   (S+'/ph/prod44.jpg',.52,.530,540,730,.780,1.24),(C1+'HERS5731.jpg',.447,.560,540,765,.560,1.),(S+'/ph/prod12.jpg',.500,.440,540,720,.640,.96),(HOME+'/Desktop/POSTRES/NAVEPOSTRES1.jpeg',.511,.520,540,770,.680,.97),
   (S+'/ph/prod02.jpg',.300,.790,545,872,.560,1.34),(S+'/ph/prod02.jpg',.510,.400,540,735,.720,1.08),(S+'/ph/prod84.jpg',.500,.560,540,772,.985,1.04)]
I=[]
for p,cx,cy,sx,sy,vw,e in P:
    im=load(p,maxside=5600 if vw<.4 else 2600); im=grade(im,sat=.90,con=1.06,exp=e); hh,ww=im.shape[:2]; s=1080/(vw*ww)
    k=s*1.16                                              # se guarda cerca del tamano final
    if k<.92: im=cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); s/=k; hh,ww=im.shape[:2]
    # solo se guarda lo que se ve
    X0=int(max(0,min(cx*ww-sx/s,ww-W/s)-6)); Y0=int(max(0,cy*hh-sy/s-6)); X1=int(min(ww,X0+W/s+14)); Y1=int(min(hh,Y0+H/s+14)); im=im[Y0:Y1,X0:X1].copy()
    I.append((im,cx*ww-X0,cy*hh-Y0,sx,sy,s))
def ph(i,z,q=0.):
    im,cx,cy,sx,sy,s=I[i]; s=s*z; hh,ww=im.shape[:2]; x=cx+(W/2-.5-sx)/s; y=cy+(H/2-.5-sy)/s
    hw,hh2=W/2/s,H/2/s; x=min(max(x,hw),ww-hw) if ww>2*hw else ww/2; y=max(y,hh2)     # arriba y a los lados nunca se sale de la foto
    return warp(im,x,y,s,inter=cv2.INTER_AREA if s<.8 else cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)
GT=smooth_grad([(0,.62),(300,.46),(470,.18),(700,0)]); GB=smooth_grad([(820,0),(1050,.50),(1330,.80),(1650,.92),(1920,.96)])
def idx(t): return int(min(9,max(0,np.floor((t-T0+1e-4)/B))))
SOMB=(.02+.98*np.clip((np.arange(H,dtype=np.float32)-70)/170,0,1)**1.5)[:,None,None]
def bg(t,f):
    if t<D-1e-3:
        i=idx(t); q=t-(T0+i*B); r=.05+.012*i; x=ph(i,1.0+r*(q+.03)); x=x*(1+.05*np.exp(-max(q,0)/.07))
        if i==8: x=x*SOMB                                  # tapa el borde del letrero que asoma arriba
    else:
        q=t-D; x=ph(10,1.075-.055*outE(q/1.1)+.022*outC(q/8)); on=1-np.exp(-(q+.012)/.07); x=x*(.28+.72*on)
        g=cv2.GaussianBlur(cv2.resize(np.maximum(x-.62,0),(W//4,H//4),interpolation=cv2.INTER_AREA),(0,0),22); g=cv2.resize(g,(W,H),interpolation=cv2.INTER_LINEAR); x=x+g*(.75+1.6*np.exp(-q/.28))
    return shade(np.clip(x,0,1.4)*VIG,np.maximum(GT,GB))
