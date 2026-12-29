# instante exacto del primer golpe de bombo despues de t
import sys,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt
f=sys.argv[1]
for t in map(float,sys.argv[2:]):
    i=sf.info(f);sr=i.samplerate;a,_=sf.read(f,start=int((t-.3)*sr),stop=int((t+.7)*sr),dtype='float32');m=a.mean(1)
    x=sosfilt(butter(2,[30,120],'bp',fs=sr,output='sos'),m);h=48;e=np.sqrt(np.convolve(x**2,np.ones(240)/240,'same'))[::h]
    d=np.diff(np.log(e+1e-4));w=np.convolve(d,np.ones(6),'same');j=np.argsort(w)[::-1]
    out=[]
    for q in j:
        if all(abs(q-z)>120 for z in out): out.append(q)
        if len(out)>=3: break
    print(f.split('/')[-1],t,'golpes',[round(t-.3+q*h/sr,4) for q in sorted(out)])
