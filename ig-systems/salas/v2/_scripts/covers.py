from PIL import Image, ImageDraw, ImageFont
import os, shutil
D='/mnt/project-files/ig-systems/salas/v2'; os.makedirs(D,exist_ok=True)
strip=Image.open('/tmp/work/covers.png').convert('RGB')
names=['Artemis','Voyager','Atlantis','Founders']; covs=[]
for i,n in enumerate(names):
    c=strip.crop((i*1080,0,i*1080+1080,1920)); c.save(f'{D}/Destacada_Sala_{n}_9x16.png'); covs.append((n,c))
for f in sorted(os.listdir('/tmp/work/out')): shutil.copy(f'/tmp/work/out/{f}',f'{D}/{f}')
ref='/mnt/project-files/ig-systems/destacadas/'
tray=[('Horarios',Image.open(ref+'Destacada_Horarios_9x16.png').convert('RGB')),('Parqueo',Image.open(ref+'Destacada_Parqueo_9x16.png').convert('RGB'))]+covs
S=220; P=Image.new('RGB',(len(tray)*(S+60)+60,S+120),(250,250,250)); d=ImageDraw.Draw(P)
try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22)
except: font=ImageFont.load_default()
for i,(n,im) in enumerate(tray):
    c=im.crop((0,420,1080,1500)).resize((S,S),Image.LANCZOS)
    m=Image.new('L',(S*4,S*4),0); ImageDraw.Draw(m).ellipse((0,0,S*4-1,S*4-1),fill=255); m=m.resize((S,S),Image.LANCZOS)
    x=60+i*(S+60); P.paste(c,(x,30),m)
    w=d.textlength(n,font=font); d.text((x+S/2-w/2,S+45),n,fill=(30,30,30),font=font)
P.save(f'{D}/Destacadas_salas_vista_previa_circulo.png')
print(sorted(os.listdir(D)))
