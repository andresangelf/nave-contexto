import numpy as np, sys
from PIL import Image, ImageDraw, ImageFont, ImageEnhance
W_,H=1080,1920; T='/tmp/w/'
BG=np.array([4,19,28],np.float32)
im=Image.open(T+sys.argv[1]).convert('RGB')
im=ImageEnhance.Color(im).enhance(0.9)
f=np.asarray(im).astype(np.float32)
y=np.arange(H,dtype=np.float32)[:,None]
xx=np.linspace(-1,1,W_,dtype=np.float32)[None,:]; yy=np.linspace(-1,1,H,dtype=np.float32)[:,None]
vig=1-0.22*np.clip((xx**2*0.9+yy**2*0.5)-0.25,0,1)
g=np.maximum(0.72*np.clip(1-y/560,0,1)**1.3, 0.93*np.clip((y-900)/(1700-900),0,1)**0.7)
g=np.repeat(g,W_,1)
edge=0.55*np.clip((xx**2*1.0+yy**2*0.35)-0.55,0,1)**0.9
g=np.maximum(g,edge)[...,None]
f=f*(1-g)+BG*g
img=Image.fromarray(np.clip(f,0,255).astype(np.uint8)).convert('RGBA')
# trama de puntos ámbar 50% esquina superior derecha
tr=Image.new('RGBA',(W_,H),(0,0,0,0)); td=ImageDraw.Draw(tr)
S=36; cx,cy=W_+20,200
import math
for j in range(0,16):
    for i in range(0,16):
        px=W_-i*S+ (S/2 if j%2 else 0); py=j*S+10+110
        d=math.hypot(px-cx,py-cy)/ (S*13)
        r=7.5*max(0,1-d)**1.3
        if r>0.8 and not (px>790 and 235<py<350): td.ellipse([px-r,py-r,px+r,py+r],fill=(239,164,65,128))
img=Image.alpha_composite(img,tr)
yy2,xx2=np.mgrid[0:H,0:W_].astype(np.float32)
blob=np.clip(1-(((xx2-675)/110)**2+((yy2-1262)/125)**2),0,1)**0.45*1.0
bl=Image.fromarray((blob*255).astype(np.uint8))
dark=Image.new('RGBA',(W_,H),(4,19,28,255)); dark.putalpha(bl)
img=Image.alpha_composite(img,dark)
d=ImageDraw.Draw(img)
CREMA='#FFF5EE'; AMB='#EFA441'
lg=Image.open(T+'logo_claro.png').convert('RGBA'); lg=lg.resize((420,round(lg.height*420/lg.width)),Image.LANCZOS)
a=np.asarray(lg).copy(); a[:,int(a.shape[1]*0.70):,:3]=(239,164,65); lg=Image.fromarray(a)
img.alpha_composite(lg,(96,268))
mono=ImageFont.truetype(T+'LeniaMono-Medium.ttf',30)
def sp(x,yy,t,font,fill,tr=4,right=False):
    w=sum(font.getlength(c)+tr for c in t)-tr
    if right: x=x-w
    for c in t: d.text((x,yy),c,font=font,fill=fill); x+=font.getlength(c)+tr
sp(984,268,'SALAS',mono,CREMA,6,True)
hf=ImageFont.truetype(T+'StanderdVF.ttf',128); hf.set_variation_by_axes([700])
lines=['Tu próxima','misión merece','la mejor sala.']
yb=1190
for k,t in enumerate(lines):
    x=96
    for c in t: d.text((x,yb+k*114),c,font=hf,fill=CREMA); x+=hf.getlength(c)-3.5
d.line([96,1590,984,1590],fill=(255,245,238,70),width=2)
sp(96,1622,'CON CAFÉ, AGUA, TV, AIRE Y PIZARRA',ImageFont.truetype(T+'LeniaMono-Medium.ttf',29),CREMA,4)
out=img.convert('RGB'); out.save(T+sys.argv[2],quality=95)
out.crop((0,240,1080,1680)).save(T+'check2.png')
