# texturas del tablero: una por glifo, tarjeta oscura con el número en crema
from PIL import Image,ImageDraw,ImageFont
import os,random
os.makedirs('fl',exist_ok=True)
W,H=512,760
f=ImageFont.truetype('../fonts/St700.ttf',640); g=ImageFont.truetype('../fonts/St700.ttf',470)
def card(ch,font,col,name):
    im=Image.new('RGB',(W,H),(9,20,30)); d=ImageDraw.Draw(im)
    random.seed(name)
    for _ in range(2600):
        x,y=random.random()*W,random.random()*H; v=random.randint(-5,7); d.point((x,y),(9+v if v>0 else 9,20+v,30+v))
    if ch.strip():
        d.text((W/2,H/2+ (font.getbbox('0',anchor='ms')[1]*-.5)),ch,font=font,fill=col,anchor='ms')
    im.save('fl/%s.png'%name)
for n in '0123456789': card(n,f,(255,245,238),'d'+n)
for n in 'MESDIA ': card(n,g,(239,90,60),'l'+(n if n!=' ' else '_'))
card('Í',g,(239,90,60),'lII')
