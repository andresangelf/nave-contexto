# Extiende la musica 4 compases y quita el efecto de barrido que caeria sin transicion
import soundfile as sf,numpy as np
from scipy.signal import butter,sosfiltfilt,correlate
a,sr=sf.read('in/a48.wav');o,_=sf.read('mix.wav');m=a.mean(1);mo=o.mean(1)
sh=(238*1600+67)/sr; b=sh/16
rms=lambda x,t,w=.012:np.sqrt((x[int((t-w)*sr):int((t+w)*sr)]**2).mean())
lo=sosfiltfilt(butter(4,2500,'lp',fs=sr,output='sos'),m)
best=[]
for t0 in np.arange(8.40,8.72,.004):
  for d in (1,2):
    t1=t0+d*b
    if t1<9.18: continue
    for k in (-8,-4,4,-12):
      s0,s1=t0+k*b,t1+k*b
      if s0<.1 or s1>12.4 or any(s0<w+.25 and s1>w-.25 for w in(2.97,8.9,9.92)): continue
      # nivel bajo en los cortes y continuidad entre lo que sale y lo que entra
      c=rms(m,t0)+rms(m,s0)+rms(m,t1)+rms(m,s1)
      i,j,n=int(t0*sr),int(s0*sr),int(d*b*sr);q=np.corrcoef(lo[i:i+n],lo[j:j+n])[0,1]
      best.append((c-.05*q,round(t0,3),d,k,round(q,2),round(c,3)))
best.sort();print(best[:6]);_,t0,d,k,_,_=best[0]
i=int((t0+sh)*sr);n=int(d*b*sr);j=int((t0+k*b)*sr);f=int(.01*sr);w=np.ones(n+f);w[:f]=np.linspace(0,1,f);w[-f:]=np.linspace(1,0,f)
o[i:i+n+f]=o[i:i+n+f]*(1-w[:,None])+a[j:j+n+f]*w[:,None]
sf.write('mix_final.wav',o,sr,subtype='FLOAT')
h=sosfiltfilt(butter(6,16800,'hp',fs=sr,output='sos'),o.mean(1));nn=int(.1*sr);e=np.sqrt(np.add.reduceat(h**2,np.arange(0,len(h),nn))/nn)
print('efectos en',[round(q*.1,1) for q,x in enumerate(e) if x>10**(-56/20)])
