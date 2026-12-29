# posiciones de las 365 tazas: espiral de girasol con separacion minima y asas que no chocan
import numpy as np,json,sys
N=365; CC=5.92; R0=4.32; DM=10.35; D1=12.6                # cm: radio de taza, distancia minima, primer anillo
n=np.arange(1,N); a=n*np.pi*(3-np.sqrt(5)); r=CC*np.sqrt(n+3.4); P=np.r_[[[0.,0.]],np.stack([r*np.cos(a),r*np.sin(a)],1)]
P0=P.copy()
for k in range(900):
    d=P[:,None]-P[None]; L=np.hypot(d[...,0],d[...,1])+np.eye(N)*1e6; mn=np.full((N,N),DM); mn[0,:]=mn[:,0]=D1; o=np.clip(mn-L,0,None); F=(d/L[...,None]*o[...,None]).sum(1)*.35; F[0]=0; P+=F; P[1:]+=(P0[1:]-P[1:])*.004*(1-k/900)
d=P[:,None]-P[None]; L=np.hypot(d[...,0],d[...,1])+np.eye(N)*1e6; print('separacion minima',L.min(),'primer anillo',L[0].min(),'radio total',np.hypot(*P.T).max()+R0)
E=np.linspace(0,2*np.pi,144,endpoint=False); th=np.arctan2(P[:,1],P[:,0])+np.radians(38); th[0]=np.radians(-38); LA=7.45; W=.72
def seg(p,q,c):
    v=q-p; u=np.clip(((c-p)@v)/(v@v),0,1); return np.hypot(*(p+u[...,None]*v-c).T)
def holg(i,e,TH):
    di=np.array([np.cos(e),np.sin(e)]); p,q=P[i]+di*(R0-.2),P[i]+di*LA; j=np.where((L[i]<17))[0]; m=(seg(p,q,P[j])-R0-W).min()
    for k in j:
        dk=np.array([np.cos(TH[k]),np.sin(TH[k])]); s=np.linspace(R0,LA,7)[:,None]; A=P[i]+di*s; B=P[k]+dk*s; m=min(m,np.hypot(*(A[:,None]-B[None]).transpose(2,0,1)).min()-2*W)
    return m
pref=th.copy()
for it in range(3):
    for i in range(1,N):
        best=None
        for e in E:
            h=holg(i,e,th); dv=abs((e-pref[i]+np.pi)%(2*np.pi)-np.pi); c=max(0,.30-h)*12+dv*.35
            if best is None or c<best[0]: best=(c,e,h)
        th[i]=best[1]
print('holgura minima de las asas',min(holg(i,th[i],th) for i in range(N)))
json.dump([[round(float(x),4),round(float(y),4),round(float(t),4)] for (x,y),t in zip(P,th)],open(sys.argv[1],'w'))
