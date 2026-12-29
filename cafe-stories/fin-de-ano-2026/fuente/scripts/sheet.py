import sys
from PIL import Image, ImageDraw, ImageFont
out, cols, w, *files = sys.argv[1:]
cols=int(cols); w=int(w)
ims=[]
for f in files:
    im=Image.open(f).convert('RGB'); h=round(im.height*w/im.width); ims.append((f.split('/')[-1].rsplit('.',1)[0], im.resize((w,h), Image.LANCZOS)))
rows=[ims[i:i+cols] for i in range(0,len(ims),cols)]
H=sum(max(i.height for _,i in r)+4 for r in rows)
sheet=Image.new('RGB',(cols*(w+4),H),(30,30,30)); d=ImageDraw.Draw(sheet); font=ImageFont.truetype('/System/Library/Fonts/Helvetica.ttc',24)
y=0
for r in rows:
    x=0
    for n,i in r:
        sheet.paste(i,(x,y)); d.rectangle((x,y,x+16*len(n)+10,y+30),fill=(0,0,0)); d.text((x+5,y+2),n,font=font,fill=(255,255,255)); x+=w+4
    y+=max(i.height for _,i in r)+4
sheet.save(out,quality=85)
