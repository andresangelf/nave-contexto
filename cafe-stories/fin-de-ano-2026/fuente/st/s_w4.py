# Miercoles 3: salas segun cuantos son. Cada cambio abre el plano hacia una sala mas grande
from lib import *
GRAIN=.0105
SA=HOME+'/Downloads/Salas/Export/'
def prep(p,sat,con,exp,mx=None): return grade(load(p,maxside=mx),sat=sat,con=con,exp=exp)
P=[prep(SA+'IMG_1226.jpg',.80,1.02,.98),prep(SA+'IMG_1232.jpg',.78,1.04,1.12),prep(CAFE+'drive-download-20261209T213540Z-1-001/HERS6149.jpg',.90,1.05,1.04,3000)]
C=[(.500,.500),(.500,.500),(.500,.475)]     # centro del encuadre en cada foto
B=[]
for im,(u,v) in zip(P,C):
    h,w=im.shape[:2]; B.append((im,u*w,v*h,max(W/w,H/h)*1.004))
T=[3.0,6.0]; D=.52
GT=smooth_grad([(0,.86),(330,.76),(520,.50),(760,0)]); GB=smooth_grad([(980,0),(1230,.72),(1460,.92),(1920,.97)])
def one(i,t,z=1.):
    im,cx,cy,s=B[i]; t0=[-.5,3.,6.][i]; k=max(1.065-.050*outC((t-t0)/5)-.0035*(t-t0),1.0)   # el plano sigue abriendo despacio
    return warp(im,cx,cy,s*k*z)
def zoomblur(i,t,z0,z1,n=9):
    a=np.zeros((H,W,3),np.float32)
    for q in range(n): a+=lin(one(i,t,z0*(z1/z0)**((q+.5)/n)))
    return gam(a/n)
def bg(t,f):
    i=sum(t>=c for c in T); x=None
    for q,c in enumerate(T):
        if abs(t-c)<D/2:
            # A se aleja, B llega desde muy cerca y se asienta
            def zz(u): k=io((u-c+D/2)/D); return .62**k,2.1**(1-k)
            a0,b0=zz(t-1/60); a1,b1=zz(t+1/60); m=sm((t-c+.085)/.17)
            if m<=0: x=zoomblur(q,t,a0,a1)
            elif m>=1: x=zoomblur(q+1,t,b0,b1)
            else: x=zoomblur(q,t,a0,a1)*(1-m)+zoomblur(q+1,t,b0,b1)*m
    if x is None: x=one(i,t)
    return shade(x*VIG,np.maximum(GT,GB))
