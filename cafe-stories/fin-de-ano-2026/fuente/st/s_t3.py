# Martes 3: una hora de sala en camara rapida, camara fija
from lib import *
GRAIN=.0105
rd=lambda p:cv2.cvtColor(cv2.imread(p),cv2.COLOR_BGR2RGB).astype(np.float32)/255
SEG=[('t3a',0.0,72),('t3b',2.0,78),('t3c',4.0,72),('t3d',6.0,170)]; X=5   # cuadros de fundido a cada lado del compas
TV=rd(S+'/st/seq/t3d/0010.jpg')[620:1000,690:1080]; tm=np.zeros((380,390),np.float32)
cv2.fillPoly(tm,[np.array([[716-690,729-620],[1027-690,703-620],[1032-690,925-620],[722-690,916-620]],np.int32)],1.); tm=cv2.dilate(tm,np.ones((13,13)))
tm=cv2.GaussianBlur(tm,(0,0),2.2)[...,None]
def shot(i,f):
    n,t0,N=SEG[i]; k=int(cl(f-round(t0*30)+(X if i else 0),0,N-1)); x=rd(f'{S}/st/seq/{n}/{k:04d}.jpg')
    if n=='t3c': x[620:1000,690:1080]=x[620:1000,690:1080]*(1-tm)+TV*tm
    return x
GT=smooth_grad([(0,.86),(330,.74),(600,.56),(860,0)]); GB=smooth_grad([(1150,0),(1400,.66),(1560,.88),(1920,.96)])
def bg(t,f):
    i=max(j for j,s in enumerate(SEG) if f>=round(s[1]*30)-(X if j else 0)); a=shot(i,f)
    if i and f<round(SEG[i][1]*30)+X:
        k=sm((f-round(SEG[i][1]*30)+X+.5)/(2*X)); a=gam(lin(shot(i-1,f))*(1-k)+lin(a)*k)
    a=grade(a,sat=.9,con=1.08,exp=.95); z=1.004+.03*t/11.5
    a=warp(a,539.5,1010+(959.5-1010)/z,z)
    return shade(a*VIG,np.maximum(GT,GB))
