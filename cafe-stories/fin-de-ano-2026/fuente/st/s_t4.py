# Martes 4: tres postres, el plato queda en el mismo lugar y cambia el postre
from lib import *
GRAIN=.0105
P=[(HOME+'/Desktop/NAVEPOSTRES-4.jpg.jpeg',.506,.513,.727,1.),(HOME+'/Desktop/NAVEPOSTRES-6.jpg.jpeg',.512,.502,.703,1.),(HOME+'/Desktop/POSTRES/NAVEPOSTRES1.jpeg',.511,.541,.742,.97)]
I=[]
for p,cx,cy,w,e in P:
    im=grade(load(p,maxside=2350),sat=.93,con=1.06,exp=e); hh,ww=im.shape[:2]; I.append((im,cx*ww,cy*hh,968/(w*ww)))
C=[2.0,4.0]; D=.46       # cambios en el compas
GT=smooth_grad([(0,.84),(330,.72),(560,.50),(800,0)]); GB=smooth_grad([(1130,0),(1330,.74),(1500,.90),(1920,.96)])
def one(i,t,dx=0):
    im,cx,cy,s=I[i]; t0=[-.4,2,4][i]; z=s*(1+.045*outC((t-t0)/9)+.004*(t-t0))
    return warp(im,cx-dx/z,cy-(985-(H-1)/2)/z,z)
def bg(t,f):
    j=sum(t>=c+D/2 for c in C); x=None
    for q,c in enumerate(C):
        if c-D/2<=t<c+D/2:
            k=io((t-c+D/2)/D); v=abs(io((t-c+D/2+1/60)/D)-io((t-c+D/2-1/60)/D))*W*.62; o=k*W
            a=one(q,t,-o); b=one(q+1,t,W-o); u=np.arange(W,dtype=np.float32)[None,:,None]; m=np.clip(W-o-u+.5,0,1); x=hblur(a*m+b*(1-m),v)
    if x is None: x=one(j,t)
    return shade(x*VIG,np.maximum(GT,GB))
