# python -I mix.py <pieza>: corta la musica, suma efectos y deja -14 LUFS
import sys,os,json,subprocess,re
D=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,D);os.chdir(D)
import numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,resample_poly
SR=48000;name=sys.argv[1];sp=json.load(open('audio.json'))[name];DUR=sp['dur'];N=int(DUR*SR)
def rd(p,s,d):
    i=sf.info(p);a,_=sf.read(p,start=max(0,int(round(s*i.samplerate))),frames=int(round(d*i.samplerate))+8,dtype='float64',always_2d=True)
    if a.shape[1]==1:a=np.repeat(a,2,1)
    if i.samplerate!=SR:a=resample_poly(a,SR,i.samplerate) if i.samplerate%SR else resample_poly(a,1,i.samplerate//SR)
    return a
m=np.zeros((N,2))
for seg in sp['music']:   # [archivo, desde, en, duracion, fundido_entrada, fundido_salida]
    f,s,at,d,fi,fo=seg;x=rd(f'../mus/{f}',s,d)[:int(d*SR)];n=len(x);w=np.ones(n)
    if fi:q=int(fi*SR);w[:q]*=np.sin(np.linspace(0,np.pi/2,q))
    if fo:q=int(fo*SR);w[-q:]*=np.cos(np.linspace(0,np.pi/2,q))
    j=int(round(at*SR));n=min(n,N-j);m[j:j+n]+=x[:n]*w[:n,None]
m*=10**(sp.get('mgain',0)/20)
for h in sp.get('hp',[]):    # [t0,t1,fc] pasa altos por tramo con cruce corto
    t0,t1,fc=h;y=sosfilt(butter(4,fc,'hp',fs=SR,output='sos'),m,axis=0);w=np.zeros(N);a,b=int(t0*SR),int(t1*SR);w[a:b]=1;q=int(.012*SR)
    w=np.convolve(w,np.ones(q)/q,'same')[:,None];m=m*(1-w)+y*w
for e in sp.get('sfx',[]):  # {f,from,at,dur,db,env:[[t,v]..],hp,lp,pan}
    x=rd(f"../mus/{e['f']}",e['from'],e['dur']);x=x[:int(e['dur']*SR)];t=np.arange(len(x))/SR
    if 'hp' in e:x=sosfilt(butter(2,e['hp'],'hp',fs=SR,output='sos'),x,axis=0)
    if 'lp' in e:x=sosfilt(butter(2,e['lp'],'lp',fs=SR,output='sos'),x,axis=0)
    ev=e.get('env',[[0,0],[.004,1],[e['dur']-.05,1],[e['dur'],0]]);a,b=zip(*ev);x=x*np.interp(t,a,b)[:,None]*10**(e['db']/20)
    j=int(round(e['at']*SR));n=min(len(x),N-j);m[j:j+n]+=x[:n]
q=int(sp.get('fin',.4)*SR);m[-q:]*=np.cos(np.linspace(0,np.pi/2,q))[:,None];q=int(.003*SR);m[:q]*=np.linspace(0,1,q)[:,None]
sf.write(f'snd/{name}_pre.wav',m,SR,subtype='FLOAT')
def meas(p):
    r=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',p,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr
    r=r[r.rfind('Summary'):];return float(re.search(r'I:\s+(-?[\d.]+)',r)[1]),float(re.search(r'Peak:\s+(-?[\d.]+)',r)[1])
g=0;T=sp.get('lufs',-14)
for k in range(4):
    if k==0:I,_=meas(f'snd/{name}_pre.wav');g=T-I
    subprocess.run(['ffmpeg','-y','-v','error','-i',f'snd/{name}_pre.wav','-af',f'volume={g:.2f}dB,aresample=192000,alimiter=limit=0.84:attack=2:release=60:level=false,aresample=48000','-c:a','pcm_s24le',f'snd/{name}.wav'],check=True)
    I,P=meas(f'snd/{name}.wav')
    if abs(I-T)<.25:break
    g+=T-I
os.remove(f'snd/{name}_pre.wav');print(name,'LUFS',I,'pico real',P,'dBTP, ganancia %.1f'%g)
