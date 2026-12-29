# analiza un wav: tempo, fase del pulso, compas fuerte y energia por compas
import sys,numpy as np,soundfile as sf,json
from scipy.signal import butter,sosfiltfilt
f=sys.argv[1]; bpm=float(sys.argv[2])
a,sr=sf.read(f,dtype='float32'); m=a.mean(1)
hop=240 # 5 ms
def env(lo,hi):
    if lo is None: s=butter(4,hi,'lp',fs=sr,output='sos')
    elif hi is None: s=butter(4,lo,'hp',fs=sr,output='sos')
    else: s=butter(4,[lo,hi],'bp',fs=sr,output='sos')
    x=sosfiltfilt(s,m); n=len(x)//hop
    return np.sqrt((x[:n*hop].reshape(n,hop)**2).mean(1)+1e-12)
low=env(None,110); mid=env(300,3000); hi=env(6000,None)
on=lambda e:np.maximum(0,np.diff(np.log(e+1e-4),prepend=np.log(e[0]+1e-4)))
k=on(low)
fr=sr/hop
best=None
for b in np.arange(bpm-1.2,bpm+1.21,.02):
    p=60/b*fr
    ph=np.arange(0,p,1)
    idx=(ph[:,None]+p*np.arange(int((len(k)-p)/p))[None]).round().astype(int)
    s=k[np.minimum(idx,len(k)-1)].mean(1); j=s.argmax()
    if best is None or s[j]>best[0]: best=(s[j],b,ph[j]/fr)
_,b,ph=best; beat=60/b; bar=4*beat
nb=int((len(m)/sr-ph)/bar)
E=[]
for i in range(nb):
    i0=int((ph+i*bar)*fr); i1=int((ph+(i+1)*bar)*fr)
    E.append([20*np.log10(x[i0:i1].mean()+1e-6) for x in (low,mid,hi)])
E=np.array(E)
# fase del compas: cambios de energia media en multiplos de 4 pulsos
nov=[]
for q in range(4):
    v=[]
    for i in range(1,nb-1):
        t=ph+q*beat+i*bar; c=int(t*fr); w=int(bar*fr)
        if c-w<0 or c+w>len(mid): continue
        v.append(sum(abs(np.log(x[c:c+w].mean()+1e-5)-np.log(x[c-w:c].mean()+1e-5)) for x in(low,mid,hi)))
    nov.append(np.sort(v)[-10:].mean())
q=int(np.argmax(nov))
print(f.split('/')[-1],'bpm %.2f'%b,'fase %.3f'%ph,'compas+%d'%q,'nov',np.round(nov,2))
row=lambda x:' '.join('%d'%v for v in np.round(x))
print(' low',row(E[:,0]));print(' mid',row(E[:,1]));print(' hi ',row(E[:,2]))
