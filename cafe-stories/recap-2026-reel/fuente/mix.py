# Mezcla: voz, música (Bring Them Home, de Hampus Naeselius, 90 PPM en sol mayor) y efectos
import numpy as np,subprocess,json,sys
from scipy.signal import butter,sosfilt,sosfiltfilt
import comp as C
C.setv('L2'); c=C.c; SR=48000; END=round(C.END*24)/24; N=int(END*SR); A='/home/user/w/au/'
def ld(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',A+f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
db=lambda x:10**(x/20)
def add(bus,x,t,g=0,fi=0,fo=0,pan=0):
    x=x.copy()
    if fi: n=min(len(x),int(fi*SR)); x[:n]*=np.linspace(0,1,n)[:,None]**1.3
    if fo: n=min(len(x),int(fo*SR)); x[-n:]*=np.linspace(1,0,n)[:,None]**1.3
    i=int(t*SR); 
    if i<0: x=x[-i:]; i=0
    n=min(len(x),N-i); 
    if n>0: bus[i:i+n]+=x[:n]*db(g)*np.array([1-max(0,pan),1+min(0,pan)])
z=lambda:np.zeros((N,2),np.float32)
M,S,V=z(),z(),z(); cut=lambda x,a,b:x[int(a*SR):int(b*SR)]
h1,h2=C.HIT; B=C.BAR; R=(8/3)/B
def ldm(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',A+f,'-af',f'rubberband=tempo={R:.6f}:transients=smooth:pitchq=quality','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
m=ldm('bth.mp3')
# 1) del segundo 24 al 61 de la pista, seguido: piano y cuerdas, y el tema entra en la ignición
# 2) los cuatro últimos compases y el acorde final de verdad, que cae con el logo y se apaga solo
def onset(t):
    y=np.abs(cut(m,t-.25,t+.25)).max(1); w=int(.004*SR); q=np.array([y[i:i+w].max() for i in range(0,len(y)-w,w)]); d=np.diff(np.log(q+1e-3)); d=np.convolve(d,np.ones(4),'same'); return t-.25+(np.argmax(d)+1)*w/SR
s1=37.333/R; s2=133.333/R; o1,o2,o3=[onset(x/R) for x in(37.333,133.333,144.0)]; print('tempo',R,'golpes',s1,o1,s2,o2,144/R,o3)
F=C.SH_['fin']
add(M,cut(m,s1-h1,s1+(h2-h1)+.03),0,3.0,.25,.10)
add(M,cut(m,s2-.05,s2+(END-h2)),h2-.05,2.0,.03,2.6)
# cresta inversa antes de cada entrada
boom,wh,rk,neon,proj,sc,es=[ld(x+'.mp3') for x in('boom','whoosh','rock','neon','proj','scis','espr')]
pk=lambda x:np.argmax(np.abs(x).max(1))/SR
rv=lambda x,d:x[int(pk(x)*SR):int((pk(x)+d)*SR)][::-1]
for h,g in((h1,-9),(h2,-6)): add(S,rv(boom,1.1),h-1.1,g,.7,.02)
# proyector
L=len(proj); k=0
while k*(L/SR-.3)<END: add(S,proj,k*(L/SR-.3),-31,.3,.3); k+=1
add(S,cut(proj,0,2.2),0,-19,.02,1.6)
# paletas del contador, sintetizadas
r=np.random.default_rng(2)
def flap(p=1.):
    n=int(.05*SR); t=np.arange(n)/SR; x=r.standard_normal(n)*np.exp(-t*220); x=sosfilt(butter(2,[700*p,5200*p],'band',fs=SR,output='sos'),x)*1.6+np.sin(2*np.pi*190*p*t)*np.exp(-t*110)*.5; return np.stack([x,x],1).astype(np.float32)
for i in range(5):
    for q in range(3): add(S,flap(r.uniform(.8,1.25)),c['d365']+.42+(-9+i*2.6+q*1.3+3)/24,-15+r.uniform(-3,1),pan=(q-1)*.3)
for i in range(5): add(S,flap(.8),c['d365']+.42+(-2+i*2.2+3)/24,-18,pan=(i-2)*.15)
for i in range(14):
    for q in range(3): 
        t=c['v23']+.62+(-26+i*2.3+(i/13)**3*6+q*.5+3)/24
        if t>C.SH_['v23']: add(S,flap(r.uniform(.8,1.25)),t,-14+r.uniform(-3,1),pan=(q-1)*.3)
add(S,flap(.5),c['v23']+.74,-3); add(S,boom[int((pk(boom)-.02)*SR):],c['v23']+.72,-9,0,1.5)
for i in range(9):
    add(S,flap(r.uniform(.8,1.25)),.04+i*.075+(i/9)**2*.2,-13+r.uniform(-3,1),pan=(i%3-1)*.3)
add(S,flap(.5),c['doce']-.03,-9); add(S,boom[int((pk(boom)-.02)*SR):],0.02,-12,0,1.5)
# 23 puntos
for i in range(23):
    n=int(.06*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*(880*2**(i/23))*t)*np.exp(-t*70); add(S,np.stack([x,x],1).astype(np.float32),c['nues']+.15+i/23*(c['v23']-.6-c['nues']),-29+i*.25,pan=(i%5-2)*.2)
add(S,cut(neon,0,1.9),c['hou']-.12,-3,.01,.8)
add(S,boom[int((pk(boom)-.02)*SR):],h1-.02,-8,0,1.5); add(S,boom[int((pk(boom)-.02)*SR):],h2-.02,-5,0,1.5)
p=pk(rk); add(S,cut(rk,max(0,p-.4),p+2.6),h1-min(.4,p),-14,.05,1.6); add(S,cut(rk,max(0,p-.4),p+3.2),h2-min(.4,p),-10,.05,2.)
add(S,sc,c['abri']+.30,-6)
q=pk(wh)
for n in C.WH|{'mon','cond','v27','orb','ent'}: add(S,cut(wh,max(0,q-.5),q+.5),C.SH_[n]-min(.5,q),-9,.1,.3,pan=.3 if hash(n)%2 else -.3)
add(S,cut(es,6,7.6),C.SH_['esp2']-.1,-7,.1,.6)
for i in range(7): add(S,flap(.7),C.SH_['mon']+i*(c['desp']-.05-C.SH_['mon'])/7,-14)
add(S,flap(.5),c['v27']+.42,-6); add(S,cut(wh,max(0,q-.5),q+.5),C.SH_['fin']-min(.5,q),-15,.1,.3)
# voz: limpieza, compresión suave y un poco de sala
v=ld('v2.mp3').mean(1); v=sosfilt(butter(2,75,'high',fs=SR,output='sos'),v); pr=sosfilt(butter(2,[2500,6500],'band',fs=SR,output='sos'),v); v=v+pr*.22
env=np.sqrt(sosfiltfilt(butter(2,12,fs=SR,output='sos'),v**2).clip(1e-9)); th=db(-22); g=np.where(env>th,(th/env)**.45,1); v=v*g*db(5)
ir=r.standard_normal((int(.5*SR),2))*np.exp(-np.arange(int(.5*SR))/SR*11)[:,None]; ir=sosfilt(butter(2,[300,4200],'band',fs=SR,output='sos'),ir,axis=0); from scipy.signal import fftconvolve
wet=np.stack([fftconvolve(v,ir[:,i])[:len(v)] for i in(0,1)],1); wet*=np.sqrt((v**2).mean()/(wet**2).mean())*db(-21)
add(V,(v[:,None]+wet).astype(np.float32),0)
# la música se aparta de la voz
e=np.abs(V).max(1); a=np.zeros(N,np.float32); s=sosfiltfilt(butter(1,2.2,fs=SR,output='sos'),(e>db(-34)).astype(np.float32)).clip(0,1); s=np.clip(s*1.5,0,1)
duck=(10**(-7.5*s/20))[:,None]; mid=sosfiltfilt(butter(2,[350,4500],'band',fs=SR,output='sos'),M,axis=0)*(s[:,None]*.30)
X=V+(M-mid)*duck*db(-2)+S*(10**(-2.5*s/20))[:,None]
f=int(.25*SR); X[-f:]*=np.linspace(1,0,f)[:,None]
for n,b in(('voz',V),('musica',M*duck*db(-2)),('sfx',S)): 
    print(n,[round(20*np.log10(np.sqrt((b[int(i*SR):int((i+3)*SR)]**2).mean())+1e-6)) for i in range(0,int(END),3)])
X.astype(np.float32).tofile('/tmp/x.f32')
io=['ffmpeg','-hide_banner','-y','-f','f32le','-ar','48000','-ac','2','-i','/tmp/x.f32']
o=subprocess.run(io+['-af','loudnorm=I=-14:TP=-1.2:LRA=9:print_format=json','-f','null','-'],capture_output=True,text=True).stderr; j=json.loads(o[o.rindex('{'):o.rindex('}')+1]); print({k:j[k] for k in('input_i','input_tp','input_lra')})
gain=-14-float(j['input_i'])
subprocess.run(io+['-af',f'volume={gain+.1}dB,alimiter=limit=0.79:attack=3:release=60:level=0:asc=1','-ar','48000','-c:a','pcm_s24le',A+'mezcla.wav'],capture_output=True)
o=subprocess.run(['ffmpeg','-hide_banner','-i',A+'mezcla.wav','-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr; print(o[o.rindex('Summary'):])
