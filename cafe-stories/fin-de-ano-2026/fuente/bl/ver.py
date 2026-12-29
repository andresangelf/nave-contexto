# ver.py salida.jpg carpeta nombre[*factor]... : mira EXR lineales en una hoja
import sys,cv2,numpy as np,OpenEXR
o,d,*n=sys.argv[1:]; R=[]
for x in n:
    k=1.
    if '*' in x: x,k=x.split('*'); k=float(k)
    a=np.maximum(OpenEXR.File(f'{d}/{x}.exr').channels()['RGB'].pixels.astype(np.float32),0)*k; print(x,a.shape,'max %.2f p99 %.3f media %.4f'%(a.max(),np.percentile(a,99),a.mean())); a=(a*(2.51*a+.03))/(a*(2.43*a+.59)+.14); R.append((np.clip(a,0,1)**(1/2.2)*255).astype(np.uint8)[...,::-1])
cv2.imwrite(o,np.hstack(R),[1,92])
