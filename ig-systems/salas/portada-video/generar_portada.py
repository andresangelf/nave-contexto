from PIL import Image, ImageDraw, ImageFont
W='/tmp/w/'
im=Image.open(W+'base.png').convert('RGB'); d=ImageDraw.Draw(im)
def vf(size,w):
    f=ImageFont.truetype(W+'StanderdVF.ttf',size); f.set_variation_by_axes([w]); return f
mono=ImageFont.truetype(W+'LeniaMono-Bold.ttf',38)
def label(x,y,t,f,bg,fg,px=34,py=18):
    b=d.textbbox((0,0),t,font=f); w=b[2]-b[0]; h=b[3]-b[1]
    d.rectangle([x,y,x+w+2*px,y+h+2*py+ (0)],fill=bg); d.text((x+px-b[0],y+py-b[1]),t,font=f,fill=fg); return y+h+2*py
CREMA,NAVY,AMB,IGN='#FFF5EE','#012436','#EFA441','#E55C41'
x=80; y=1290
y=label(x,y,'SALAS PRIVADAS · NAVE CAFÉ',mono,AMB,NAVY,28,14)+14
f=vf(104,800)
y=label(x,y,'Tu próxima reunión',f,CREMA,NAVY)+10
y=label(x,y,'merece una sala.',f,IGN,CREMA)
im.save(W+'Portada_Salas_9x16.png')
im.crop((0,240,1080,1680)).save(W+'check_3x4.png')
lg=Image.open(W+'logo.png').convert('RGBA')
im=Image.open(W+'Portada_Salas_9x16.png').convert('RGBA')
im.alpha_composite(lg,(80,290)); im=im.convert('RGB')
im.save(W+'Portada_Salas_9x16.png'); im.crop((0,240,1080,1680)).save(W+'check_3x4.png')
