# nivel de graves (35-130 Hz) y de agudos en pasos finos, para ubicar la entrada del bombo
import sys,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt
f=sys.argv[1];t0,t1,st=map(float,sys.argv[2:5]); i=sf.info(f);sr=i.samplerate;a,_=sf.read(f,start=int((t0-.2)*sr),stop=int(t1*sr),dtype='float32',always_2d=True);m=a.mean(1);k=int(.2*sr)
for nm,lo,hi in(('graves',35,130),('agudos',5000,14000)):
    x=sosfilt(butter(3,[lo,hi],'bp',fs=sr,output='sos'),m)[k:];h=int(st*sr);n=len(x)//h;e=20*np.log10(np.sqrt((x[:n*h].reshape(n,h)**2).mean(1))+1e-6)
    print(f.split('/')[-1],nm,' '.join('%.2f:%d'%(t0+j*st,v) for j,v in enumerate(e)))
