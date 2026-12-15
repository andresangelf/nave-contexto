import numpy as np, sys
from PIL import Image, ImageOps, ImageEnhance
W,H=1080,1920; BG=np.array([4,19,28],np.float32)
x0=int(sys.argv[1]); out=sys.argv[2]
b=np.asarray(Image.open('/tmp/work/intro/black.png').convert('RGB')).astype(np.float32)
w=np.asarray(Image.open('/tmp/work/intro/white.png').convert('RGB')).astype(np.float32)
a=1-np.clip((w-b).mean(2)/255,0,1)
col=np.where(a[...,None]>1e-3,b/np.maximum(a[...,None],1e-3),0)
im=ImageOps.exif_transpose(Image.open('/mnt/user-data/uploads/b625241b-NAVESHOOT1-78.jpg')).convert('RGB')
im=im.resize((round(im.width*H/im.height),H),Image.LANCZOS).crop((x0,0,x0+W,H))
im=ImageEnhance.Color(im).enhance(0.95)
f=np.asarray(im).astype(np.float32)
y=np.arange(H,dtype=np.float32)[:,None]
g=np.maximum(0.72*np.clip(1-y/520,0,1)**1.2, 0.93*np.clip((y-1080)/(1640-1080),0,1)**0.85)[...,None]
f=f*(1-g)+BG*g
f=f*(1-a[...,None])+col*a[...,None]
o=Image.fromarray(np.clip(f,0,255).astype(np.uint8)); o.save(out,quality=93,subsampling=0)
