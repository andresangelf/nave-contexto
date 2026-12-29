# barrido suave sintetizado: ruido con banda que sube y baja, paneo de derecha a izquierda
import numpy as np,soundfile as sf
from scipy.signal import stft,istft
sr=48000;r=np.random.default_rng(4);d=.62;n=int(d*sr)
def mk(seed):
    x=np.random.default_rng(seed).normal(0,1,n+4096);f,t,Z=stft(x,sr,nperseg=1024,noverlap=896);k=t/t[-1]
    fc=320*2**(2.7*np.sin(np.pi*np.clip(k,0,1))**1.2);g=np.exp(-(np.log2(np.maximum(f,20)[:,None]/fc[None]))**2/(2*.62**2));_,y=istft(Z*g,sr,nperseg=1024,noverlap=896);return y[:n]
t=np.linspace(0,1,n);e=np.exp(-((t-.46)/.19)**2);a,b=mk(1),mk(2);p=np.clip((t-.2)/.6,0,1)
L=(a*.7+b*.3)*e*np.sqrt(.35+.65*p);R=(a*.3+b*.7)*e*np.sqrt(1-.65*p);y=np.stack([L,R],1);y/=abs(y).max()*1.1;sf.write('../mus/sfx/whoosh.wav',y,sr,subtype='PCM_24')
