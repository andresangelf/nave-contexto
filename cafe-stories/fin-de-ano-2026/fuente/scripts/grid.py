# rejilla fina: promedia el transitorio de bombo plegado al pulso para hallar el instante exacto del golpe
import sys,numpy as np,soundfile as sf
from scipy.signal import butter,sosfiltfilt
f,bpm,t0,t1=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),float(sys.argv[4])
i=sf.info(f);sr=i.samplerate;a,_=sf.read(f,start=int(t0*sr),stop=int(t1*sr),dtype='float32');m=a.mean(1)
def env(lo,hi,h=48):
    s=butter(3,[lo,hi],'bp',fs=sr,output='sos');x=sosfiltfilt(s,m);n=len(x)//h;return np.sqrt((x[:n*h].reshape(n,h)**2).mean(1)),sr/h
for nm,lo,hi in(('bombo',35,130),('clic',1500,8000)):
    e,fr=env(lo,hi);best=None
    for b in np.arange(bpm-.6,bpm+.601,.01):
        p=60/b*fr;k=int(len(e)/p);j=(np.arange(int(p))[:,None]+p*np.arange(k)[None]).astype(int);q=e[np.minimum(j,len(e)-1)].mean(1);c=q.max()/q.mean()
        if best is None or c>best[0]:best=(c,b,q,p)
    c,b,q,p=best;d=np.diff(np.concatenate([q[-8:],q]));d=np.convolve(d,np.ones(4),'same')[7:];o=int(np.argmax(d))/fr
    n0=np.ceil((t0-o-t0)/(60/b));print(f.split('/')[-1],nm,'bpm %.2f'%b,'contraste %.2f'%c,'golpe en t=%.3f + n*%.4f'%(t0+o,60/b))
