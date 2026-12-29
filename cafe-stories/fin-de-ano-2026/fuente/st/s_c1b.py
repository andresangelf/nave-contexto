# Arte de cerrado: fachada al anochecer con el rotulo encendido
from lib import *
GRAIN=.009
Z=.47
_i=load(CAFE+'drive-download-20261209T214239Z-1-001/NAVEINANOCH-31.jpg',maxside=3600); K=_i.shape[1]/6000
y=luma(_i)[...,None]
_i=grade(_i,sat=.92,con=1.10,exp=1.06,piv=.30)
# sombras hacia el azul de marca, sin tocar el rotulo
sh=np.clip(1-y/.42,0,1)**1.3; _i=np.clip(_i*(1-sh*.42)+(_i*np.array([.70,.92,1.16],np.float32))*sh*.42,0,1)
_i=np.concatenate([_i,np.repeat(_i[-1:],int(900*K),0)],0)
TOP=smooth_grad([(0,.42),(420,0)]); BOT=smooth_grad([(930,0),(1180,.72),(1420,.95),(1920,.985)])
def bg(t,f):
    s=Z/K; x=warp(_i,3170*K,(2010+455)*K,s); return shade(x*VIG,np.maximum(TOP,BOT))
