# pone el render con transparencia sobre un fondo de la marca: fondo.py entrada.png salida.png color [viñeta]
import sys,numpy as np,cv2
a=cv2.imread(sys.argv[1],cv2.IMREAD_UNCHANGED).astype('f4')/65535; c=sys.argv[3].lstrip('#'); bg=np.array([int(c[i:i+2],16)/255 for i in(4,2,0)],'f4'); h,w=a.shape[:2]
yy,xx=np.mgrid[0:h,0:w]; r=np.hypot((xx-w/2)/(w/2),(yy-h*.5)/(h/2)); v=1-float(sys.argv[4] if len(sys.argv)>4 else .10)*np.clip(r-.35,0,1.2)**1.6
B=bg[None,None]*v[...,None]; al=a[...,3:]; m_=np.percentile(al[:40],20); al=np.clip((al-m_)/(1-m_),0,1); o=a[...,:3]*al+B*(1-al) 
o+=np.random.default_rng(1).normal(0,.004,(h,w,1)); cv2.imwrite(sys.argv[2],(np.clip(o,0,1)*255+.5).astype('u1'))
