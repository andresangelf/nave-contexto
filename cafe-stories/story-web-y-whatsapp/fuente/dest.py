from PIL import Image,ImageDraw,ImageFont
import numpy as np,subprocess,json
R='/home/user/nave-contexto/ig-systems/salas-5x4/00_Portadas_destacadas/'
a=np.array(Image.open(R+'salas_v2/Destacada_Salas_9x16.png').convert('RGB')).astype(float)
yy,xx=np.mgrid[:1920,:1080];d=np.hypot(xx-540,yy-960)
# centro limpio: perfil radial del fondo, sin el símbolo
r=d.astype(int);prof=np.array([np.percentile(a[r==k],20,axis=0) for k in range(292)])
q=np.arange(292);ok=((q>45)&(q<112))|((q>158)&(q<285));prof=np.stack([np.polyval(np.polyfit(q[ok],prof[ok,c],3),q) for c in range(3)],1);k=np.ones(9)/9
prof=np.stack([np.convolve(np.pad(prof[:,c],4,'edge'),k,'valid') for c in range(3)],1);m=r<286;a[m]=prof[r[m]]
# semitono de Ignición a Crema
dk=np.array([4,19,28.]);ig=np.array([229,92,65.]);o=d>303;al=((a-dk)@(ig-dk)/((ig-dk)@(ig-dk))).clip(0,1)
al[al<.06]=0;a[o]=(a+al[...,None]*(np.array([255,245,238.])*.92-ig))[o]
Image.fromarray(a.clip(0,255).astype('uint8')).save('dbase.png')
