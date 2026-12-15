from PIL import Image, ImageOps
import numpy as np, sys
U='/mnt/user-data/uploads/'
BG=(4,19,28)
W,H=1080,1920
def grad(top_a, top_end, bot_start, bot_a):
    y=np.arange(H)[:,None].astype(float)
    a=np.zeros((H,1))
    a=np.maximum(a, top_a*np.clip(1-y/top_end,0,1)**1.3)
    a=np.maximum(a, bot_a*np.clip((y-bot_start)/(H-bot_start),0,1)**1.2)
    a=np.repeat(a,W,1)
    g=np.zeros((H,W,4),np.uint8); g[...,:3]=BG; g[...,3]=(a*255).astype(np.uint8)
    return Image.fromarray(g,'RGBA')
def single(src, cx, scaleH, top=0):
    im=ImageOps.exif_transpose(Image.open(U+src)).convert('RGB')
    s=scaleH/im.height; im=im.resize((round(im.width*s),scaleH),Image.LANCZOS)
    x0=int(min(max(cx*im.width-W/2,0),im.width-W))
    return im.crop((x0,top,x0+W,top+H))
def group(src):
    im=ImageOps.exif_transpose(Image.open(U+src)).convert('RGB')
    s=W/im.width; im=im.resize((W,round(im.height*s)),Image.LANCZOS)
    canvas=Image.new('RGB',(W,H),BG); y0=H-im.height
    # fade photo top into background
    m=np.ones((im.height,W)); f=260
    m[:f]=np.linspace(0,1,f)[:,None]**1.5
    canvas.paste(im,(0,y0),Image.fromarray((m*255).astype(np.uint8),'L'))
    return canvas
jobs=[('01_postres_resumen',lambda: group('21231eaf-POSTRES_NAVE_2.jpeg'),(0.55,900,1250,0.92)),
      ('02_cheesecake',lambda: single('d1faca58-NAVEPOSTRES-4.jpg.jpeg',0.5,2250),(0.72,1150,1250,0.92)),
      ('03_pastel_de_zanahoria',lambda: single('44f9a329-NAVEPOSTRES1.jpeg',0.5,2250),(0.72,1150,1250,0.92)),
      ('04_pie_de_higo',lambda: single('c2d0fbaa-NAVEPOSTRES-6.jpg.jpeg',0.5,2250),(0.75,1150,1250,0.92))]
for i,(k,fn,g) in enumerate(jobs,1):
    base=fn().convert('RGBA')
    base=Image.alpha_composite(base,grad(*g))
    base=Image.alpha_composite(base,Image.open(f'/tmp/ov{i}.png').convert('RGBA'))
    out=f'/mnt/project-files/ig-systems/postres/Postres_{k}_story_9x16.png'
    base.convert('RGB').save(out); print(out)
    base.convert('RGB').resize((540,960)).save(f'/tmp/prev{i}.jpg',quality=85)
