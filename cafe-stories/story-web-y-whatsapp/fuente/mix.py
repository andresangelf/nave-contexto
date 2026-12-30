import numpy as np,subprocess,json,sys
ENE='enero' in sys.argv;OUT='mezcla_story'+('_enero' if ENE else '')+'.wav'
from scipy.signal import butter,sosfilt,sosfiltfilt,fftconvolve
SR=48000;DUR=33.5;N=int(DUR*SR);A='/tmp/au/';B=60/110*4;r=np.random.default_rng(3)
def ld(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',A+f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
db=lambda x:10**(x/20);z=lambda:np.zeros((N,2),np.float32)
def add(bus,x,t,g=0,fi=0,fo=0,pan=0):
    x=np.array(x,np.float32)
    if x.ndim==1:x=np.stack([x,x],1)
    for f,d in((fi,1),(fo,-1)):
        n=min(len(x),int(f*SR))
        if n>1:
            e=np.sin(np.linspace(0,np.pi/2,n))[:,None]
            if d>0:x[:n]*=e
            else:x[-n:]*=e[::-1]
    i=int(t*SR)
    if i<0:x=x[-i:];i=0
    n=min(len(x),N-i)
    if n>0:bus[i:i+n]+=x[:n]*db(g)*np.array([1-max(0,pan),1+min(0,pan)],np.float32)
M,S,V=z(),z(),z();m=ld('zephyr.wav');cut=lambda x,a,b:x[int(max(a,0)*SR):int(b*SR)]
# rejilla: comprobar que el compás cae donde se corta
mo=np.abs(m).max(1)
for b in(12,64,68):
    t=b*B;w=mo[int((t-.12)*SR):int((t+.12)*SR)];q=np.array([w[i:i+96].max() for i in range(0,len(w)-96,96)]);d=np.diff(np.log(q+1e-3));print('compás',b,'entrada a',round((np.argmax(np.convolve(d,np.ones(5),'same'))*96/SR-.12)*1000),'ms')
x=.012
y=.045
add(M,cut(m,10*B,12*B+x),0,1.2,.01,x)                    # gancho sin bajo
add(M,cut(m,12*B-x,20*B-y+x),2*B-x,0,x,x)                 # sitio web y giro a WhatsApp
add(M,cut(m,64*B-y-x,71*B),10*B-y-x,0,x,2.6)              # elegir, confirmar y cierre: el tema se resuelve solo
W={k:ld(k+'.mp3') for k in('hit','light','sting','sel','bub','glass','pos')}
pk=lambda k:np.argmax(np.abs(W[k]).max(1))/SR
for k in W:print(k,'pico',round(pk(k),3),round(20*np.log10(np.abs(W[k]).max()),1))
for k in W:W[k]/=np.abs(W[k]).max()
def at(k,t,g,pan=0,f=1.):
    y=W[k]
    if f!=1:
        n=int(len(y)/f);y=np.stack([np.interp(np.arange(n)*f,np.arange(len(y)),y[:,c]) for c in(0,1)],1)
    add(S,y,t-pk(k)/f,g,0,.02,pan)
def tick(f=2400,d=.02):
    n=int(d*3*SR);t=np.arange(n)/SR;return (np.sin(2*np.pi*f*t)*.5+r.standard_normal(n)*.35)*np.exp(-t/d*3)
def sub(d=.7,f0=95,f1=42):
    n=int(d*SR);t=np.arange(n)/SR;f=f1+(f0-f1)*np.exp(-t*14);return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*5.5)
at('light',.12,-15);at('hit',1.4,-15);at('light',1.7,-15);at('bub',2.1,-15,-.3);at('bub',2.24,-14,.3,1.12);at('sel',2.86,-11);at('hit',3.0,-9);at('glass',3.05,-15,.2)
at('light',4.35,-14);at('hit',4.75,-9);add(S,sub(),2*B,-9)
u='cafe.nave.company'
for i in range(len(u)):add(S,tick(r.uniform(1900,2700)),4.75+(i+.5)/len(u)*1.7,-27+r.uniform(-2,1),pan=r.uniform(-.2,.2))
at('light',6.7,-17)
for i in range(3):at('light',6.98+i*.13,-20,(i-1)*.3,1.1+i*.1);at('glass',8.95+i*.1,-18,(i-1)*.3,1+i*.12)
for t in(10.96,11.99):at('sel',t,-9)
at('light',11.35,-17);at('sting',12.3,-9);add(S,sub(.9,110,40),12.2,-8)
for i in range(12):add(S,tick(1200+i*70,.012),12.85+i*.04,-26)
at('light',15.45,-12);at('hit',15.6,-9);add(S,sub(),7*B,-9)
at('bub',16.9,-11,0,.9);at('light',18.3,-18)
for t,f in((18.72,1.15),(19.68,1.22),(20.3,1.3),(22.62,1.2),(24.32,1.2)):at('bub',t+.03,-13,.25,f)
for t in(21.35,23.42,25.22):at('bub',t+.03,-14,-.25,.85)
at('sel',26.47,-9);at('bub',26.5,-9,.2,1.35);at('glass',27.1,-13);at('pos',27.1,-14)
at('light',28.3,-13);at('hit',28.5,-10);at('light',28.75,-18,-.2);at('light',29.55,-18,.2)
at('light',30.6,-16);at('glass',31.5,-18)
# voz: Luisa, versión pausada, con aire entre frases
def voz(x):
    v=sosfilt(butter(2,75,'high',fs=SR,output='sos'),x);v=v+sosfilt(butter(2,[2500,6500],'band',fs=SR,output='sos'),v)*.2
    e=np.sqrt(sosfiltfilt(butter(2,12,fs=SR,output='sos'),v**2).clip(1e-9));th=db(-22);return v*np.where(e>th,(th/e)**.45,1)*db(5)
k=.94;subprocess.run(['ffmpeg','-v','error','-y','-i',A+'s2.mp3','-af',f'atempo={k}','-ar',str(SR),A+'s2l.wav'])
v1=voz(ld('s1.mp3').mean(1));v2=voz(ld('s2l.wav').mean(1)*db(-.7))
# (toma, desde, hasta, entra en): s1 = voz de la v1, s2 = frases nuevas, un poco más pausadas
ini=[(v2,11.05/k,12.75/k,.25),(v2,12.75/k,14.08/k,2.07)] if ENE else [(v2,0,1.47/k,.32),(v2,1.47/k,2.99/k,2.03)]
seg=ini+[(v1,a,b,a+o) for a,b,o in[(3.65,9.2,.65),(9.2,12.65,.9),(12.65,14.15,1.25),(14.15,16.5,1.2),(16.5,19.72,1.5),(19.72,20.99,1.9),(20.99,22.18,2.5),(22.18,24.0,3.0),(24.0,26.0,4.25)]]+[(v2,8.5/k,10.95/k,30.45)]
D=np.zeros(N,np.float32)
for v,a,b,o in seg:
    y=v[int(a*SR):int(b*SR)].copy();n=int(.02*SR);y[:n]*=np.linspace(0,1,n);y[-n:]*=np.linspace(1,0,n);i=int(o*SR);D[i:i+len(y)]+=y
ir=r.standard_normal((int(.4*SR),2))*np.exp(-np.arange(int(.4*SR))/SR*14)[:,None];ir=sosfilt(butter(2,[300,4200],'band',fs=SR,output='sos'),ir,axis=0)
wet=np.stack([fftconvolve(D,ir[:,i])[:N] for i in(0,1)],1);wet*=np.sqrt((D**2).mean()/(wet**2).mean())*db(-24)
V=(D[:,None]+wet).astype(np.float32)
s=sosfiltfilt(butter(1,2.2,fs=SR,output='sos'),(np.abs(V).max(1)>db(-34)).astype(np.float32)).clip(0,1);s=np.clip(s*1.5,0,1)[:,None]
mid=sosfiltfilt(butter(2,[350,4500],'band',fs=SR,output='sos'),M,axis=0)*s*.3
mu=(M-mid)*10**(-6*s/20)*db(-9.5);sf=S*10**(-2.5*s/20);X=V+mu+sf
f=int(.35*SR);X[-f:]*=np.linspace(1,0,f)[:,None]
rm=lambda b:[round(20*np.log10(np.sqrt((b[int(i*SR):int((i+3)*SR)]**2).mean())+1e-6)) for i in range(0,30,3)]
print('voz',rm(V));print('mus',rm(mu));print('sfx',rm(sf))
X.astype(np.float32).tofile('/tmp/x.f32');io=['ffmpeg','-hide_banner','-y','-f','f32le','-ar','48000','-ac','2','-i','/tmp/x.f32']
o=subprocess.run(io+['-af','loudnorm=I=-14:TP=-1.2:LRA=9:print_format=json','-f','null','-'],capture_output=True,text=True).stderr;j=json.loads(o[o.rindex('{'):o.rindex('}')+1])
subprocess.run(io+['-af',f"volume={-14-float(j['input_i'])+.2}dB,alimiter=limit=0.74:attack=3:release=60:level=0:asc=1",'-c:a','pcm_s24le',A+OUT],capture_output=True)
o=subprocess.run(['ffmpeg','-hide_banner','-i',A+OUT,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr;print(o[o.rindex('Summary'):])
