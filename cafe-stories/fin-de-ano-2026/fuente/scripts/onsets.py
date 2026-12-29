# picos y ataques de cada efecto: para alinear el golpe exacto con la imagen
import sys,numpy as np,soundfile as sf
for f in sys.argv[1:]:
    a,sr=sf.read(f,dtype='float32',always_2d=True); m=np.abs(a).max(1); h=int(sr*.005); n=len(m)//h; e=m[:n*h].reshape(n,h).max(1)
    th=e.max()*.25; on=[i for i in range(1,n) if e[i]>=th and e[max(0,i-8):i].max()<th*.8]
    print(f.split('/')[-1],'dur %.3f'%(len(m)/sr),'pico %.2f en %.3f'%(m.max(),m.argmax()/sr),'ataques',[round(i*.005,3) for i in on][:24])
