import sys,numpy as np,soundfile as sf
f=sys.argv[1];t0=float(sys.argv[2]);t1=float(sys.argv[3]);st=float(sys.argv[4])
a,sr=sf.read(f,start=0,dtype='float32');a=a if a.ndim>1 else a[:,None];m=a.mean(1);print('sr',sr,'dur %.2f'%(len(m)/sr),'pico %.2f'%abs(m).max())
h=int(st*sr);x=m[int(t0*sr):int(t1*sr)];n=len(x)//h;e=20*np.log10(np.sqrt((x[:n*h].reshape(n,h)**2).mean(1))+1e-6)
print(' '.join('%.2f:%d'%(t0+i*st,v) for i,v in enumerate(e)))
