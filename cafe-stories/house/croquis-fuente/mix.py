# Empalme musical: repite 4 compases exactos (7.933 s = 238 cuadros)
import soundfile as sf,numpy as np
a,sr=sf.read('in/a48.wav');m=a.mean(1);N=238*1600
best=[]
for T in np.arange(10.6,12.0,.005):
    i=int(T*sr);w=int(.02*sr)
    lv=np.sqrt((m[i-w:i+w]**2).mean())+np.sqrt((m[i-N-w:i-N+w]**2).mean());best.append((lv,T))
best.sort();print(best[:5])
# alineacion fina alrededor del empalme
from scipy.signal import correlate
i=int(best[0][1]*sr);x=m[i:i+sr//2];y=m[i-N-400:i-N+400+sr//2-0]
c=correlate(y,x,'valid');k=c.argmax()-400;print('ajuste fino',k,'muestras')
f=int(.012*sr);r=np.linspace(0,1,f)[:,None]
s=i-N+k
tail=a[s:];o=np.concatenate([a[:i],a[i:i+f]*(1-r)+tail[:f]*r,tail[f:]])
n=int(624*1600);o=o[:n] if len(o)>=n else np.pad(o,((0,n-len(o)),(0,0)))
fd=int(.03*sr);o[-fd:]*=np.linspace(1,0,fd)[:,None]
sf.write('mix.wav',o,sr,subtype='FLOAT');print(len(o)/sr,np.abs(o).max(),best[0][1])
