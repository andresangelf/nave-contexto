import numpy as np,subprocess,json
from scipy.signal import butter,sosfilt,sosfiltfilt,fftconvolve
SR=48000;DUR=57.0;N=int(DUR*SR);from scipy.interpolate import PchipInterpolator
AN=np.array(json.load(open('/tmp/w/tiempos.json')));_T=np.linspace(-1,58,59001);_t=PchipInterpolator(AN[:,0],AN[:,1])(_T);Q=lambda t:float(np.interp(t,_t,_T))  # tiempo interno -> segundo del video
A='/tmp/au/';B=60/110*4;r=np.random.default_rng(3)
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
for b in(12,28,60,68):
    t=b*B;w=mo[int((t-.12)*SR):int((t+.12)*SR)];q=np.array([w[i:i+96].max() for i in range(0,len(w)-96,96)]);d=np.diff(np.log(q+1e-3));print('compás',b,'entrada a',round((np.argmax(np.convolve(d,np.ones(5),'same'))*96/SR-.12)*1000),'ms')
x=.012
y=.045  # el corte va un poco antes del golpe
add(M,cut(m,8*B,12*B+x),0,3.5,.01,x)                     # gancho sin bajo
add(M,cut(m,12*B-x,20*B-y+x),4*B-x,0,x,x)                 # pasos 1 y 2
add(M,cut(m,28*B-y-x,32*B-y+x),12*B-y-x,0,x,x)            # paso 3
add(M,cut(m,60*B-y-x,71.4*B),16*B-y-x,0,x,3.2)            # paso 4, pago y cierre: el tema se resuelve solo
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
at('light',.12,-15);at('hit',1.1,-15);at('light',2.1,-17,.2);at('hit',3.28,-14);at('light',4.1,-17,-.2);at('hit',5.38,-15)
for i in range(4):at('bub',4.8+i*.17,-15,(i-1.5)*.25,1+i*.12)
_at,_add=at,add
def at(k,t,*a,**q):_at(k,Q(t),*a,**q)
def add(b,x,t,*a,**q):_add(b,x,Q(t),*a,**q)
at('light',6.0,-17,-.2);at('hit',7.0,-10);_add(S,sub(),4*B,-9)
u='cafe.nave.company'
for i in range(len(u)):add(S,tick(r.uniform(1900,2700)),7.72+(i+.5)/len(u)*1.75,-27+r.uniform(-2,1),pan=r.uniform(-.2,.2))
for t in(10.05,22.3,29.05):at('light',t,-17)
for i in range(3):at('light',15.2+i*.13,-20,(i-1)*.3,1.1+i*.1)
at('light',19.0,-18)
for i,t in enumerate((10.32,11.36,12.0,12.72,13.6,17.98,20.45,30.32)):at('sel',t+.01,-9 if i>3 else -13);
for t in(10.32,11.36,12.0,12.72):
    for j in range(4):add(S,tick(1500+j*160,.012),t+.16+j*.075,-27)
for i in range(3):at('glass',16.56+i*.1,-17,(i-1)*.3,1+i*.12)
at('hit',13.95,-9);at('hit',20.85,-9);at('light',18.3,-16,.2)
for a,b,n in((22.72,23.3,14),(23.5,23.95,9),(24.2,24.75,18)):
    for i in range(n):add(S,tick(r.uniform(1900,2700)),a+(i+.5)/n*(b-a),-27+r.uniform(-2,1),pan=r.uniform(-.2,.2))
at('light',25.75,-15)
for i in range(16):add(S,tick(2900,.01),25.65+(i/16)**.8*.72,-27)
for i in range(2):add(S,tick(1400,.02),27.38+i,-21)
at('glass',26.4,-15);at('sting',30.6,-8);add(S,sub(.9,110,40),30.545,-7);at('pos',31.0,-14)
for i in range(12):add(S,tick(1200+i*70,.012),31.35+i*.045,-25)
at('light',33.7,-16);at('light',36.0,-14,.2);at('light',35.6,-18,-.2);at('glass',37.05,-15);at('hit',38.98,-10);at('light',42.75,-16);at('glass',43.55,-18)
at,add=_at,_add
# voz: Luisa, versión pausada, con aire entre frases
v=ld('v3.mp3').mean(1);v=sosfilt(butter(2,75,'high',fs=SR,output='sos'),v);v=v+sosfilt(butter(2,[2500,6500],'band',fs=SR,output='sos'),v)*.2
e=np.sqrt(sosfiltfilt(butter(2,12,fs=SR,output='sos'),v**2).clip(1e-9));th=db(-22);v=v*np.where(e>th,(th/e)**.45,1)*db(5)
seg=[(0,1.5,.2),(1.5,5.6,.3),(5.6,8.0,.2),(8.0,8.95,.42),(8.95,16.2,.55),(16.2,17.2,1.12),(17.2,19.9,1.35),(19.9,23.9,1.85),(23.9,24.8,2.5),(24.8,27.8,2.75),(27.8,31.3,3.25),(31.3,32.2,4.0),(32.2,33.1,4.25),(33.1,35.95,4.75),(35.95,38.2,5.5),(38.2,41.0,5.95),(41.0,42.6,6.7),(42.6,44.47,7.0)]
D=np.zeros(N,np.float32)
for a,b,o in seg:
    y=v[int(a*SR):int(b*SR)].copy();n=int(.02*SR);y[:n]*=np.linspace(0,1,n);y[-n:]*=np.linspace(1,0,n);i=int((a+o)*SR);D[i:i+len(y)]+=y
ir=r.standard_normal((int(.4*SR),2))*np.exp(-np.arange(int(.4*SR))/SR*14)[:,None];ir=sosfilt(butter(2,[300,4200],'band',fs=SR,output='sos'),ir,axis=0)
wet=np.stack([fftconvolve(D,ir[:,i])[:N] for i in(0,1)],1);wet*=np.sqrt((D**2).mean()/(wet**2).mean())*db(-24)
V=(D[:,None]+wet).astype(np.float32)
s=sosfiltfilt(butter(1,2.2,fs=SR,output='sos'),(np.abs(V).max(1)>db(-34)).astype(np.float32)).clip(0,1);s=np.clip(s*1.5,0,1)[:,None]
mid=sosfiltfilt(butter(2,[350,4500],'band',fs=SR,output='sos'),M,axis=0)*s*.3
mu=(M-mid)*10**(-6*s/20)*db(-9.5);sf=S*10**(-2.5*s/20);X=V+mu+sf
f=int(.35*SR);X[-f:]*=np.linspace(1,0,f)[:,None]
rm=lambda b:[round(20*np.log10(np.sqrt((b[int(i*SR):int((i+3)*SR)]**2).mean())+1e-6)) for i in range(0,54,3)]
print('voz',rm(V));print('mus',rm(mu));print('sfx',rm(sf))
X.astype(np.float32).tofile('/tmp/x.f32');io=['ffmpeg','-hide_banner','-y','-f','f32le','-ar','48000','-ac','2','-i','/tmp/x.f32']
o=subprocess.run(io+['-af','loudnorm=I=-14:TP=-1.2:LRA=9:print_format=json','-f','null','-'],capture_output=True,text=True).stderr;j=json.loads(o[o.rindex('{'):o.rindex('}')+1])
subprocess.run(io+['-af',f"volume={-14-float(j['input_i'])+.2}dB,alimiter=limit=0.74:attack=3:release=60:level=0:asc=1",'-c:a','pcm_s24le',A+'mezcla.wav'],capture_output=True)
o=subprocess.run(['ffmpeg','-hide_banner','-i',A+'mezcla.wav','-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr;print(o[o.rindex('Summary'):])
