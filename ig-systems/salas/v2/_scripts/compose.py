import numpy as np, sys
from PIL import Image, ImageEnhance, ImageFilter
W,H=1080,1920
BG=np.array([4,19,28],np.float32)
EXP='/tmp/salas_zip/Salas/Export/'
OUT=sys.argv[1]
b=np.asarray(Image.open('/tmp/work/ov/black.png').convert('RGB')).astype(np.float32)
w=np.asarray(Image.open('/tmp/work/ov/white.png').convert('RGB')).astype(np.float32)
a=1-np.clip((w-b).mean(2)/255,0,1)
col=np.where(a[...,None]>1e-3,b/np.maximum(a[...,None],1e-3),0)
ov=np.dstack([np.clip(col,0,255),a*255]).astype(np.uint8)
rooms=[('Artemis',0,'IMG_1225','IMG_1226'),('Voyager',1,'IMG_1231','IMG_1232'),('Atlantis',2,'IMG_1229','IMG_1230'),('Founders',3,'IMG_1227','IMG_1228'),('Garage',5,'IMG_1248','IMG_1249'),('Hangar',6,'IMG_1246','IMG_1247')]  # slot 4 = Eagle (sin fotos aún)
y=np.arange(H,dtype=np.float32)[:,None]
def grad(ta,te,bs,ba,be=1.15):
    g=np.maximum(ta*np.clip(1-y/te,0,1)**1.4, ba*np.clip((y-bs)/(1700-bs),0,1)**be)
    return np.repeat(g,W,1)
xx=np.linspace(-1,1,W,dtype=np.float32)[None,:]; yy=np.linspace(-1,1,H,dtype=np.float32)[:,None]
vig=1-0.22*np.clip((xx**2*0.9+yy**2*0.5)-0.25,0,1)
G={1:grad(0.70,640,1060,0.92,0.95),2:grad(0.62,560,1020,0.92,0.9)}
GX={('Garage',2):grad(0.62,560,840,0.95,0.8),('Garage',1):grad(0.72,640,980,0.93,0.9)}  # fotos más claras
prevs=[]
for name,i,p1,p2 in rooms:
    for s,p in ((1,p1),(2,p2)):
        im=Image.open(EXP+p+'.jpg').convert('RGB').resize((W,H),Image.LANCZOS)
        im=ImageEnhance.Color(im).enhance(0.88); im=ImageEnhance.Contrast(im).enhance(1.05)
        f=np.asarray(im).astype(np.float32)*vig[...,None]*0.97
        g=GX.get((name,s),G[s])[...,None]; f=f*(1-g)+BG*g
        k=(2*i+s-1)*W; o=ov[:,k:k+W].astype(np.float32); oa=o[...,3:4]/255
        f=f*(1-oa)+o[...,:3]*oa
        out=Image.fromarray(np.clip(f,0,255).astype(np.uint8))
        fn=f'{OUT}/Sala_{name}_{s}_story_9x16.jpg'; out.save(fn,quality=93,subsampling=0); prevs.append(out.resize((360,640)))
sheet=Image.new('RGB',(370*len(prevs)-10,640),(240,240,240))
for j,pv in enumerate(prevs): sheet.paste(pv,(j*370,0))
sheet.save('/tmp/work/sheet.jpg',quality=88)
