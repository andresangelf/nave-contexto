# resplandor de las luces y ajuste del naranja en las vistas interiores: brillo.py entrada.png salida.jpg
import sys,numpy as np,cv2
a=cv2.imread(sys.argv[1],cv2.IMREAD_UNCHANGED).astype('f4')[...,:3]/65535; h,w=a.shape[:2]; k=w/2400
L=a.min(2); m=np.clip((L-.80)/.16,0,1); yy,xx=np.mgrid[0:h,0:w]; x0,x1,y0,y1=[float(v)*k for v in (sys.argv[3].split(',') if len(sys.argv)>3 else (640,950,470,720))]
s=((xx>x0)&(xx<x1)&(yy>y0)&(yy<y1)).astype('f4'); G=lambda z,q: cv2.GaussianBlur(z,(0,0),q*k)
let_=m*s; res=m*(1-s); o=1-(1-a)*(1-.10*G(res,16)[...,None]*np.array([.90,.97,1.],'f4'))
hal=(.55*G(let_,7)+.55*G(let_,20))[...,None]*np.array([.36,.80,1.],'f4'); o=1-(1-o)*(1-np.clip(hal,0,.9)*.62)
o=np.clip(o,0,1); mx,mn=o.max(2),o.min(2); S=(mx-mn)/np.maximum(mx,1e-4); hue=60*(o[...,1]-o[...,0])/np.maximum(mx-mn,1e-4)*(o[...,2]>=mx-1e-6)      # el naranja de las sillas sale mas amarillo y saturado que en las fotos: se corrige un poco
q=np.clip((S-.62)/.24,0,1)*np.clip((hue-2)/6,0,1)*np.clip((27-hue)/5,0,1); q=cv2.GaussianBlur(q.astype('f4'),(0,0),.8*k)
o[...,0]+=.060*q*o[...,2]; o[...,1]*=1-.075*q; o[...,2]*=1-.015*q
o+=np.random.default_rng(2).normal(0,.0035,(h,w,1)); cv2.imwrite(sys.argv[2],(np.clip(o,0,1)*255+.5).astype('u1'),[1,95])
