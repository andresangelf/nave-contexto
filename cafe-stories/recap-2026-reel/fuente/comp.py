# Montaje del reel: fotos, 3D y tipografía cinética con acabado de 16 mm. python3 comp.py VOZ salida [t0 t1] | hoja t,t,t
import numpy as np,cv2,sys,os,math,json,functools,subprocess
from PIL import Image,ImageDraw,ImageFont,ImageOps
cv2.setNumThreads(1)
W,H,FPS=1080,1920,24
F='/home/user/w/fonts/'; FO='/home/user/w/fotos/'; OUT='/home/user/w/b/out/'
def hx(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in(0,2,4)],np.float32)/255
CR,NI,ES,TU,IG,AM,AC,PE=[hx(x) for x in('FFF5EE','D7E1E2','012436','210A05','E55C41','EFA441','798E91','005A88')]
K='doce d365 pero nues cupo v23 v23e hou idea ocho abri prog ent plan equi sue fue aqui seg cond esc taza pens tec cons esto desp estas v27 nave feliz no orb end'.split()
VO={'L1':[2.0,3.28,5.50,5.76,6.68,7.76,9.14,10.55,11.32,13.65,14.64,15.88,17.34,19.2,20.69,22.14,24.53,26.12,27.32,28.96,30.04,31.35,32.24,33.66,34.4,36.2,37.4,38.47,39.36,41.04,42.48,44.07,44.88,45.6],
'L2':[2.0,3.2,5.5,5.76,6.64,7.6,8.92,10.0,10.96,13.2,14.24,15.28,16.86,18.7,19.98,21.42,23.81,25.24,26.44,28.16,29.24,30.55,31.44,32.7,33.44,35.33,36.52,37.59,38.48,40.24,41.68,43.27,44.08,44.8],
'G':[1.84,3.12,5.49,5.68,6.48,7.4,8.8,10.4,11.04,13.49,14.56,15.76,17.18,19.1,20.38,21.76,24.23,25.68,26.8,28.32,29.36,30.88,31.84,33.18,33.92,35.76,37.16,38.37,39.12,41.04,42.52,43.99,44.8,45.44],
'B':[2.0,3.28,5.79,6.0,6.96,8.08,9.5,10.4,11.4,13.65,14.64,15.68,17.28,19.02,20.37,21.6,23.89,25.4,26.6,28.24,29.36,30.85,31.76,33.28,34.08,35.64,37.0,38.2,39.04,40.8,42.32,43.91,44.72,45.44]}
c=None; END=0
def setv(v):
    global c,END,SH
    c=dict(zip(K,VO[v])); SH=shots(); END=SH_['fin']+5.0
ss=lambda x:(lambda x:x*x*(3-2*x))(min(1,max(0,x)))
eo=lambda x:1-(1-min(1,max(0,x)))**4
ex=lambda x:1 if x>=1 else (0 if x<=0 else 1-2**(-10*x))
# ---------- fuentes de imagen
@functools.lru_cache(8)
def photo(n):
    im=ImageOps.exif_transpose(Image.open(FO+n+'.jpg')).convert('RGB'); a=np.asarray(im,np.float32)/255; return a
@functools.lru_cache(3)
def r3(s,f):
    return cv2.cvtColor(cv2.imread(OUT+'%s/%04d.png'%(s,f)),cv2.COLOR_BGR2RGB)
@functools.lru_cache(8)
def have(s): return sorted(int(x[:4]) for x in os.listdir(OUT+s) if x[0]!='t' and x.endswith('.png'))
def sc3(s,f):
    h=have(s)
    if not h: return np.ones((H,W,3),np.float32)*.1
    f=max(h[0],min(h[-1],f)); a=max(x for x in h if x<=f+1e-6); b=min(x for x in h if x>=f-1e-6)
    A=r3(s,a)
    if a==b or f-a<.05: im=A
    elif b-f<.05: im=r3(s,b)
    else:
        B=r3(s,b); u=(f-a)/(b-a); g=lambda x:cv2.cvtColor(x,cv2.COLOR_RGB2GRAY); d=cv2.DISOpticalFlow_create(1); fl=d.calc(g(A),g(B),None); h_,w_=fl.shape[:2]; X,Y=np.meshgrid(np.arange(w_,dtype=np.float32),np.arange(h_,dtype=np.float32))
        p=cv2.remap(A,X-fl[...,0]*u,Y-fl[...,1]*u,1,borderMode=1); q=cv2.remap(B,X+fl[...,0]*(1-u),Y+fl[...,1]*(1-u),1,borderMode=1); im=cv2.addWeighted(p,1-u,q,u,0)
    return cv2.resize(im,(W,H),interpolation=cv2.INTER_CUBIC).astype(np.float32)/255
_clips={}
def clip(path,t,crop):
    # crop=(x,y,w,h) en la fuente
    k=(path,round(t*24)); 
    if k not in _clips:
        _clips.clear(); r=subprocess.run(['ffmpeg','-v','error','-ss','%.3f'%t,'-i',path,'-frames:v','1','-vf','crop=%d:%d:%d:%d,scale=%d:%d:flags=lanczos'%(crop[2],crop[3],crop[0],crop[1],W,H),'-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout; _clips[k]=np.frombuffer(r,np.uint8).reshape(H,W,3).astype(np.float32)/255
    return _clips[k].copy()
def kb(n,cx,cy,z,rot=0,dx=0,dy=0):
    # encuadre: centro en fracción de la foto, z = alto visible relativo al máximo 9:16
    a=photo(n); h,w=a.shape[:2]; m=min(h,w*16/9); s=H/(m/z); M=cv2.getRotationMatrix2D((cx*w,cy*h),rot,s); M[0,2]+=W/2-cx*w+dx; M[1,2]+=H/2-cy*h+dy
    src=a
    return cv2.warpAffine(src,M,(W,H),flags=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
def solid(col): return np.ones((H,W,3),np.float32)*col
def dots(im,col,a,step=54,off=0,r=2.2):
    # patrón de puntos de la marca
    l=np.zeros((H,W),np.float32); 
    for y in range(int(-step+off%step),H+step,step):
        for x in range(27,W,step): cv2.circle(l,(x*16,int(y*16)),int(r*16),1,-1,cv2.LINE_AA,4)
    return mix(im,col,l*a)
def mix(im,col,al): al=al[...,None] if al.ndim==2 else al; return im*(1-al)+col*al
def line(im,pts,col,a,th=3,closed=False):
    l=np.zeros((H,W),np.uint8); cv2.polylines(l,[np.int32(np.array(pts)*16)],closed,255,th,cv2.LINE_AA,4); return mix(im,col,l.astype(np.float32)/255*a)
# ---------- tipografía
@functools.lru_cache(64)
def font(n,s): return ImageFont.truetype(F+n+'.ttf',s)
@functools.lru_cache(400)
def word(t,n,s,ls):
    f=font(n,s); xs=[f.getlength(t[:i])+(i*ls+(.035 if t[0]=='T' and i>0 and n[:2]=='St' else 0))*s for i in range(len(t)+1)]; w=int(xs[-1]-ls*s)+1; asc=int(s*.98); h=int(s*1.28); p=8
    im=Image.new('L',(w+2*p,h),0); d=ImageDraw.Draw(im)
    for i,ch in enumerate(t):
        l=Image.new('L',im.size,0); ImageDraw.Draw(l).text((p+xs[i],asc),ch,font=f,fill=255,anchor='ls'); im=Image.fromarray(np.maximum(np.asarray(im),np.asarray(l)))
    return np.asarray(im,np.float32)/255,w,p
def put(im,al,x,y,col,a=1,clip_=None):
    h,w=al.shape; xi,yi=int(math.floor(x)),int(math.floor(y)); fx,fy=x-xi,y-yi
    if fx>.02 or fy>.02: al=cv2.warpAffine(al,np.float32([[1,0,fx],[0,1,fy]]),(w+1,h+1)); h+=1;w+=1
    if clip_: 
        yy=np.arange(yi,yi+h); al=al*((yy>=clip_[0])&(yy<clip_[1]))[:,None]
    x0,y0,x1,y1=max(0,xi),max(0,yi),min(W,xi+w),min(H,yi+h)
    if x1<=x0 or y1<=y0: return
    q=(al[y0-yi:y1-yi,x0-xi:x1-xi]*a)[...,None]; im[y0:y1,x0:x1]=im[y0:y1,x0:x1]*(1-q)+col*q
LS=-.032
def cap(im,t,lines,x,y,s,out=None,col=CR,n='St640',lh=1.06,bk=IG,shade=0,align='l'):
    # lines: [[(palabra,t_inicio,bloque?)...]]; cada palabra sube desde una máscara; el bloque se abre de izquierda a derecha
    if t<min(w[1] for l in lines for w in l)-.05: return im
    o=0 if out is None else ex((t-out)/.22)
    if o>=1: return im
    if shade: 
        g=np.clip(1-np.abs((np.arange(H)-(y+s*len(lines)*.5))/(s*len(lines)*.5+330)),0,1)**1.2*shade*(1-o); im=im*(1-g[:,None,None])
    for i,l in enumerate(lines):
        yy=y+i*s*lh; ws=[word(w[0],n,s,LS) for w in l]; sp=s*.215; tot=sum(w[1] for w in ws)+sp*(len(ws)-1); xx=x if align=='l' else (W-tot)/2
        for (tx,t0,b),(al,w,p) in zip(l,ws):
            k=ex((t-t0+.06)/.42); 
            if k>0:
                top,bot=yy,yy+s*1.2
                if b:
                    bw=int((w+s*.24)*ex((t-t0+.08)/.30)); Y0,Y1=int(yy+s*.13),int(yy+s*1.17); X0=int(xx-s*.12)
                    up=int((Y1-Y0)*o); im[max(0,Y0):max(0,Y1-up),max(0,X0):min(W,X0+bw)]=bk
                    al2=al.copy(); al2[:,max(0,int(X0+bw-xx+p)):]=0; put(im,al2,xx-p,yy+(1-k)*s*1.1-o*s*1.2,CR if bk is IG else ES,1,(max(Y0,0),Y1-up))
                else: put(im,al,xx-p,yy+(1-k)*s*1.15-o*s*1.2,col,1,(top-s*.02,bot))
            xx+=w+sp
    return im
def mono(im,t,tx,x,y,s=26,col=CR,a=1,t0=-9,align='l',n='LeniaMedium',ls=.14):
    k=int(max(0,min(len(tx),(t-t0)*42)))
    if k<=0: return im
    al,w,p=word(tx,n,s,ls); fr=word(tx[:k],n,s,ls)[1]; al=al.copy(); al[:,int(fr+p):]=0; put(im,al,(x if align=='l' else (W-w)/2 if align=='c' else x-w)-p,y,col,a); return im
# ---------- luz y grano
def glow(im,th=.62,am=.5,col=(1,.42,.18),sg=26):
    s=cv2.resize(im,(W//4,H//4),interpolation=cv2.INTER_AREA); l=np.clip(s@np.float32([.3,.59,.11])-th,0,1)/(1-th); b=cv2.GaussianBlur(l,(0,0),sg/4); b2=cv2.GaussianBlur(l,(0,0),sg); b=cv2.resize(b*.65+b2*.6,(W,H)); return 1-(1-np.clip(im,0,1))*(1-np.clip(b[...,None]*np.array(col,np.float32)*am,0,1))
G=None
def film(im,t,fi,warm=0,grain=1.):
    global G
    im=glow(np.clip(im,0,1),.74,.34)
    # curva con hombro y tono partido: sombras hacia Espacio, luces hacia Crema
    im=np.clip(im,0,1); l=(im@np.float32([.3,.59,.11]))[...,None]; im=l+(im-l)*.93; im=im*1.10; im=im+.16*(im-.42)*im*(1-im)*4*.9; im=np.clip(im,0,1); im=np.where(im>.8,.8+(im-.8)*.88,im)
    im=im*(1-.0*l)+ (1-l)**3*np.float32([.008,.022,.036]); im=im*(1+(l**2)*np.float32([.02,.0,-.045]))
    im=im*(VG if grain>.8 else 1-(1-VG)*.45)
    if G is None: rg=np.random.default_rng(7); G=[cv2.GaussianBlur(rg.standard_normal((H//1+160,W+160,1)).astype(np.float32),(0,0),1.25)*2.6 for _ in range(3)]+[cv2.GaussianBlur(rg.standard_normal((H+160,W+160,3)).astype(np.float32),(0,0),1.6)*2.8]
    q=np.random.default_rng(fi+11); a,b=q.integers(0,160,2); g=G[fi%3][a:a+H,b:b+W].reshape(H,W,1); a,b=q.integers(0,160,2); gc=G[3][a:a+H,b:b+W]
    l=np.clip(im@np.float32([.3,.59,.11]),0,1)[...,None]; amp=.052*grain*(.35+1.5*np.sqrt(l)*(1-l*.85)); im=im+(g*.8+gc*.42)*amp
    # polvo y pelos
    for _ in range(q.poisson(.8)):
        x,y=q.integers(0,W),q.integers(0,H); cv2.circle(im,(int(x),int(y)),int(q.integers(1,4)),(1,.97,.9) if q.random()<.6 else (.02,.02,.02),-1,cv2.LINE_AA)
    return np.clip(im,0,1)
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); VG=(1-.36*np.clip((((xx-W/2)/(W*.78))**2+((yy-H/2)/(H*.66))**2),0,1.3)**1.5)[...,None]; del yy
def weave(im,t,amp=1):
    dx=amp*(1.6*math.sin(t*7.1)+1.1*math.sin(t*17.3+1)); dy=amp*(1.9*math.sin(t*9.7+2)+1.3*math.sin(t*23.1)); return cv2.warpAffine(im,np.float32([[1.006,0,dx-3],[0,1.006,dy-6]]),(W,H),borderMode=cv2.BORDER_REPLICATE)
def leak(im,k,side=1,seed=0):
    if k<=0: return im
    X=xx/W if side>0 else 1-xx/W; Y=np.arange(H,dtype=np.float32)[:,None]/H
    b=np.clip(X-(1.05-.9*k)+.22*np.sin(Y*3.1+seed)+.08*np.sin(Y*9+seed*2),0,1)[...,None]; return 1-(1-np.clip(im,0,1))*(1-np.clip(b*np.float32([1.9,.75,.22]),0,1))
def shake(im,a,fi,z=1.03):
    if a<=.2: return im
    q=np.random.default_rng(fi*3+1); dx,dy=q.uniform(-a,a,2); M=cv2.getRotationMatrix2D((W/2,H/2),q.uniform(-a,a)*.03,z); M[0,2]+=dx; M[1,2]+=dy; return cv2.warpAffine(im,M,(W,H),borderMode=cv2.BORDER_REPLICATE)
def whip(im,k,ax=1):
    n=int(abs(k)*220)
    if n<4: return im
    s=cv2.resize(im,(W//2,H//2)); return cv2.resize(cv2.blur(s,(n//2,1) if ax==0 else (1,n//2)),(W,H))
SYM=json.load(open('/home/user/w/b/sym.json'))[0]
def sympts(cx,cy,S): return [((x-58)/116*S+cx,(y-58)/116*S+cy) for x,y in SYM]
def hud(im,t,tag,a=.9,col=CR,regla=True):
    # marca de instrumento: regla a la derecha y etiqueta
    im=mono(im,9,tag,100,262,24,col,a)
    for i in range(25 if regla else 0):
        y=560+i*32+ (t*40)%32; L=26 if (i-int(t*40//32))%5==0 else 13
        im[int(y):int(y)+2,W-72-L:W-72]=im[int(y):int(y)+2,W-72-L:W-72]*(1-.55*a)+col*.55*a
    return im
# ---------- planos
def s_cont(t,u,fi):
    f=min(118,74+(t-c['d365']-.42)*24); 
    if t<.95: f=88-28*eo(t/.95)            # arranca girando y cae en 12 MESES
    elif f<61.5: f=60+1.5*(t-.95)/(c['d365']-.95)
    im=sc3('A',f)*1.18; k=t-c['doce']+.04; z=1.0+.03*t+(.20*ex(k/.25) if 0<k<c['d365']-c['doce']-.12 else 0); M=cv2.getRotationMatrix2D((W*.56,H*.37),0,z); im=cv2.warpAffine(im,M,(W,H),borderMode=1)
    if 0<k<.1: im=im*(1+.8*(1-k/.1))
    im=hud(im,t,'BITÁCORA 2026',regla=False)
    im=cap(im,t,[[('Los',.10,0),('años',.28,0)],[('normales',.62,1)]],100,1385,132,c['doce']-.14)
    im=cap(im,t,[[('o',c['d365']-.1,0),('365',c['d365'],0),('días.',c['d365']+1.1,0)]],100,1400,132); return im
def s_punt(t,u,fi):
    im=solid(ES); n=0; cols=15; g=58; x0=(W-(cols-1)*g)/2; z=1+.10*ss(u)+.0; 
    on=(t-c['nues']-.15)/(c['v23']-.45-c['nues']-.15)*23; L1=np.zeros((H,W),np.float32); L2=L1.copy(); oy=300
    for d in range(365):
        r,q=divmod(d,cols); x=x0+q*g; y=oy+r*50; x=(x-W/2)*z+W/2; y=(y-1450)*z+1450
        a=ex((t-c['pero']-.0+.25-r*.012)/.25)
        if 341<=d<=363 and d-341<on: rr=8+7*(1-ss((on-(d-341))/3)) ; cv2.circle(L2,(int(x*16),int(y*16)),int((rr+3)*16),1,-1,cv2.LINE_AA,4)
        elif a>.05: cv2.circle(L1,(int(x*16),int(y*16)),int(6*a*16),1,-1,cv2.LINE_AA,4)
    im=mix(im,NI,L1*.26); im=mix(im,IG,L2)
    im=cap(im,t,[[('Pero',c['pero'],0),('el',c['pero']+.12,0)],[('nuestro…',c['nues'],0)],[('cupo',c['cupo'],0),('en',c['cupo']+.3,0)],[('tan',c['cupo']+.46,0),('solo',c['cupo']+.62,0)]],100,520,164,shade=0); return im
def s_23(t,u,fi):
    f=150+(t-c['v23']-.62)*24; im=sc3('A',min(199,max(112,f)))*1.2
    k=t-c['v23']-.62; im=shake(im,16*math.exp(-k*9) if k>0 else 0,fi)
    if k>0: im=im*(1+.9*math.exp(-k*10))
    im=hud(im,t,'08.12.26 A 30.12.26',regla=False); return im
def s_hou(t,u,fi):
    k=t-c['hou']; im=kb('6149',.52,.44,1.32+.10*u,-.6+.6*u); 
    fl=0 if k<-.10 else (1 if k>.62 else [0,1,.25,0,.9,.1,1,.55,1,.85,1,1,.7,1,1,1,1,1,1][min(18,int((k+.10)*25))])
    base=im*np.float32([.16,.20,.27]); m=np.clip((im.max(2)-.60)/.3,0,1)*(np.abs(np.arange(H)-H*.42)<H*.30)[:,None]; m=cv2.GaussianBlur(m.astype(np.float32),(0,0),2)[...,None]
    im=base*(.25+.75*fl)*(.6 if k<.0 else 1)+im*fl*(.72)
    im=glow(im,.6,.8*fl,(1,.74,.38),40)
    return cap(im,t,[[('Tuvimos',c['idea'],0)],[('una',c['idea']+.45,0),('idea.',c['idea']+.75,1)]],100,1330,150,shade=.55)
def plume(im,t,k,fi):
    # fuego: ruido que baja y se ensancha, sumado como luz
    if k<=0: return im
    q=np.random.default_rng(5); h,w=240,135; 
    n=np.zeros((h,w),np.float32)
    for o,(sc,am) in enumerate(((6,1),(12,.6),(26,.35))):
        N=q.standard_normal((int(sc*2.2),int(sc*1.4))).astype(np.float32); N=cv2.resize(N,(w,h*6),interpolation=cv2.INTER_CUBIC); s=int((t*(760+260*o))%(h*4)); n+=am*N[h*5-s:h*6-s]
    Y,X=np.mgrid[0:h,0:w].astype(np.float32); Y/=h; X=X/w-.60; wd=.16+.75*np.clip(Y-.45,0,1); b=np.exp(-(X/wd)**2)*np.clip((Y-.42)*3.2,0,1.25)*(.75+.42*n); b=np.clip(b*k,0,1.6)+1e-6
    b=cv2.resize(cv2.GaussianBlur(b,(0,0),1.4),(W,H),interpolation=cv2.INTER_LINEAR)[...,None]; f=np.clip(np.concatenate([b*1.55,b**1.7*.80,b**3*.36],2),0,1.2); return 1-(1-np.clip(im,0,1))*(1-np.clip(f,0,1))
def s_ign(t,u,fi):
    f=(t-SH_['ign'])*24; im=sc3('C',f); k=ss((f-19)/9)*1.0; im=glow(im,.55,.9*k,(1,.50,.18),60); im=plume(im,t,k,fi); im=shake(im,11*k,fi)
    im=hud(im,t,'T+00:00:00',regla=False); return cap(im,t,[[('8',c['ocho']+.05,0),('de',c['ocho']+.27,0)],[('diciembre',c['ocho']+.42,1)]],100,1300,164,shade=.35)
def s_lis(t,u,fi):
    im=kb('6047',.45-.02*u,.545,1.18+.13*eo(u),1.2-1.2*u); return cap(im,t,[[('abrimos',c['abri'],0)],[('la',c['abri']+.4,0),('puerta',c['abri']+.56,1)]],100,1330,150,shade=.6)
BI='/home/user/nave-contexto/cafe-bienvenida/NAVE_Cafe_Bienvenida_v2_1080p_ligero.mp4'; US='/mnt/project-files/usos-de-sala/NAVE_Cafe_usos_de_sala_story.mp4'
def orbit(im,t,cx,cy,R,sq,rot,a,col=CR,sat=AM,sp=1.6,ph=0,th=2,front=None):
    p=[(cx+R*math.cos(q)*math.cos(rot)-R*sq*math.sin(q)*math.sin(rot),cy+R*math.cos(q)*math.sin(rot)+R*sq*math.sin(q)*math.cos(rot)) for q in np.linspace(0,2*math.pi,160)]
    im=line(im,p,col,a,th,True); q=t*sp+ph; x,y=cx+R*math.cos(q)*math.cos(rot)-R*sq*math.sin(q)*math.sin(rot),cy+R*math.cos(q)*math.sin(rot)+R*sq*math.sin(q)*math.cos(rot)
    l=np.zeros((H,W),np.float32); cv2.circle(l,(int(x*16),int(y*16)),11*16,1,-1,cv2.LINE_AA,4); return mix(im,sat,l*min(1,a*2))
def s_esp(t,u,fi):
    im=clip(BI,.36+u*.62,(600-int(40*u),60,int(500),int(889))); im=cv2.warpAffine(im,cv2.getRotationMatrix2D((W*.5,H*.35),0,1.0+.06*u),(W,H),borderMode=1)
    im=orbit(im,t,W*.48,H*.36,430*(.7+.3*eo(u*2)),.30,-.28,.8*min(1,u*5)); return cap(im,t,[[('al',c['prog']-.2,0),('programa',c['prog'],0)],[('espacial.',c['prog']+.36,1)]],100,1330,138,shade=.6)
def s_ent(t,u,fi):
    im=kb('6086',.48,.60-.05*u,1.12+.22*u,-.8+.8*u); return cap(im,t,[[('Y',c['ent'],0),('entraste',c['ent']+.1,0)],[('tú.',c['ent']+.72,1)]],100,1300,176,shade=.6)
def s_plan(t,u,fi):
    im=clip(US,4.35+(t-SH_['plan']),(40,760,480,853)); return cap(im,t,[[('Con',c['plan'],0),('un',c['plan']+.12,0)],[('plan.',c['plan']+.28,1)]],100,1330,160,shade=.6)
def s_equi(t,u,fi):
    im=clip(US,11.2+(t-c['equi']+.2),(219,480,756,1344))if False else clip(US,8.05+(t-c['equi']+.2)*1.0,(170,712,676,1202)); return cap(im,t,[[('Con',c['equi'],0),('tu',c['equi']+.1,0)],[('equipo.',c['equi']+.22,1)]],100,1330,160,shade=.6)
def s_sue(t,u,fi):
    a=kb('31',.55,.52,1.06+.10*u,-1); im=a*1.05
    q=np.random.default_rng(3); l=np.zeros((H,W),np.float32)
    for i in range(150):
        x,y=q.integers(0,W),q.integers(0,900); b=q.random(); m=a[min(H-1,y),x]; 
        if m.max()<.44 and y<760-.62*x: cv2.circle(l,(int(x*16+u*200),int(y*16)),int((1+2.2*b**4)*16),float(.4+.6*b)*(.7+.3*math.sin(t*9+i)),-1,cv2.LINE_AA,4)
    im=mix(im,CR,np.clip(l,0,1)*min(1,u*3)); return cap(im,t,[[('O',c['sue'],0),('únicamente',c['sue']+.1,0)],[('con',c['sue']+.9,0),('un',c['sue']+1.02,0)],[('sueño.',c['sue']+1.16,1)]],100,1220,142,shade=.55)
def s_fue(t,u,fi):
    k=int((t-SH_['fue'])/.27); T=[('6047',.45,.52,1.25),('5701',.45,.5,1.1),('60',.5,.5,1.05),('6001',.30,.55,1.05),('BAR',0,0,0),('5731',.5,.5,1.12)][k%6]
    im=clip(BI,16.0+(t-SH_['fue'])*.8,(1100,0,607,1080)) if T[0]=='BAR' else kb(T[0],T[1],T[2],T[3]+.04*((t-SH_['fue'])/.27%1))
    im=im*.80; 
    return cap(im,t,[[('Pero',c['fue'],0),('fuese',c['fue']+.13,0)],[('lo',c['fue']+.52,0),('que',c['fue']+.66,0)],[('fuese,',c['fue']+.84,1)]],100,760,176,shade=.4)
def s_aqui(t,u,fi):
    im=kb('hangar',.40+.03*u,.50,1.04+.12*u,.5-.5*u)*1.1; return cap(im,t,[[('aquí',c['aqui'],0)],[('encontraste',c['aqui']+.3,1)]],100,1330,150,shade=.6)
def s_seg(t,u,fi):
    im=kb('6001',.42+.05*u,.52,1.04+.05*u); return cap(im,t,[[('y',c['seg'],0),('seguirás',c['seg']+.14,0)],[('encontrando',c['seg']+.78,1)]],100,1330,150,shade=.6)
def s_cond(t,u,fi):
    # escalar: la palabra sube por peldaños
    im=solid(IG); im=dots(im,CR,.20,54,-(t-c['cond'])*120)
    im=cap(im,t,[[('las',c['cond'],0)],[('condiciones',c['cond']+.16,0)],[('para',c['cond']+.9,0)]],100,420,150)
    n=6; e=t-c['esc']+.12
    for i in range(n):
        k=ex((e-i*.055)/.40)
        if k<=0: continue
        s=int(84+i*29); al,w,p=word('escalar.','St640',s,LS); y=1590-i*(94+i*12); a=[.16,.24,.36,.52,.74,1][i]; put(im,al,100-p+(1-k)*0,y+(1-k)*s*1.1,CR if i<5 else ES,a,(y-6,y+s*1.25))
    return im
def s_esp2(t,u,fi):
    im=kb('5701',.47,.52,1.02+.12*u,-1.5+u); return cap(im,t,[[('Una',c['taza']-.1,0),('taza',c['taza'],0)],[('de',c['taza']+.36,0),('café',c['taza']+.5,1)]],100,1330,150,c['pens']-.12,shade=.5)
def s_taza(t,u,fi):
    im=sc3('B',4+(t-SH_['taza'])*24)*1.12
    im=cap(im,t,[[('Una',c['taza']-.9,0),('taza',c['taza']-.9,0)],[('de',c['taza']-.9,0),('café',c['taza']-.9,1)]],100,1330,150,c['pens']-.12,shade=.5)
    return cap(im,t,[[('para',c['pens'],0)],[('pensarlo.',c['pens']+.2,1)]],100,1330,160,shade=.5)
def trama(k,cx,cy,S,t,g=22,rm=9.6):
    Y,X=np.mgrid[0:H,0:W].astype(np.float32); X-=cx; Y-=cy; gy=g*.8660254; D=np.zeros((H,W),np.float32)
    for m in(0,1):   # dos retículas intercaladas
        px=np.round((X-m*g/2)/g)*g+m*g/2; py=(np.round((Y-m*gy)/(2*gy))*2+m)*gy
        f=((px-py)/1.4142+S*.56)/(S*1.12)            # 0 abajo a la izquierda, 1 arriba a la derecha
        q=np.clip((k*1.45-f)/.45,0,1); r=rm*(q*q*(3-2*q))*(1+.22*np.sin(np.pi*q))*(1+.05*np.sin(f*9-t*7))
        D=np.maximum(D,np.clip(r-np.hypot(X-px,Y-py)+.5,0,1)*(r>.3))
    return D
def s_tec(t,u,fi):
    # plano de construcción del símbolo
    im=solid(ES); g=cv2.UMat
    for i in range(0,W+1,90): im[:,max(0,i-1):i+1]+=np.float32([.0,.045,.065])
    o=int((t*30)%90)
    for j in range(-90,H+90,90): y=j+o; im[max(0,y-1):max(0,y+1)]+=np.float32([.0,.045,.065])
    cx,cy,S=W/2,790,620; P=sympts(cx,cy,S); e=ss((t-SH_['tec']-.05)/1.35); n=int(len(P)*e)
    for r in(S*.5,S*.305,S*.72): 
        q=ss((t-SH_['tec'])/.8); im=line(im,[(cx+r*math.cos(a),cy+r*math.sin(a)) for a in np.linspace(-1.57,-1.57+6.283*q,140)],NI,.34,2)
    for a in(45,-45,90,0): d=S*.78*ss((t-SH_['tec'])/.6); v=(math.cos(math.radians(a))*d,math.sin(math.radians(a))*d); im=line(im,[(cx-v[0],cy-v[1]),(cx+v[0],cy+v[1])],NI,.26,2)
    k=(t-c['cons']-.25)/.85
    if k>0:   # la trama llena el símbolo: puntos al tresbolillo que crecen al paso de una onda a 45°
        l=np.zeros((H,W),np.uint8); cv2.fillPoly(l,[np.int32(np.array(P)*16)],255,cv2.LINE_AA,4); im=mix(im,IG,l.astype(np.float32)/255*trama(k,cx,cy,S,t))
    if n>1: im=line(im,P[:n],CR,1,5); l=np.zeros((H,W),np.float32); cv2.circle(l,(int(P[n-1][0]*16),int(P[n-1][1]*16)),13*16,1,-1,cv2.LINE_AA,4); im=mix(im,AM,l*(1 if e<1 else 0))
    im=mono(im,t,'NAVE SYSTEMS',100,262,24,CR,.9,SH_['tec']); im=mono(im,t,'Ø 116  R 58  45°',W-100,cy+S*.60,22,NI,.8,SH_['tec']+.3,'r')
    im=cap(im,t,[[('Tecnología',c['tec'],1)]],100,1330,150)
    return cap(im,t,[[('para',c['cons'],0),('construirlo.',c['cons']+.22,0)]],100,1500,122)
def s_mon(t,u,fi):
    d=(c['desp']-.05-SH_['mon'])/7; k=min(6,int((t-SH_['mon'])/d)); v=((t-SH_['mon'])/d)%1
    T=[('6086',.48,.58,1.3),('5731',.5,.52,1.2),('60',.52,.5,1.1),('SALA',),('hangar-2',.52,.55,1.1),('6047',.45,.55,1.5),('31',.6,.45,1.25)][k]
    im=clip(US,12.4+v*d,(330,712,676,1202)) if T[0]=='SALA' else kb(T[0],T[1],T[2],T[3]*(1+.10*v),(1-v)*(1.5 if k%2 else -1.5))
    im=im*(1.0+.5*max(0,1-v*4)); return cap(im,t,[[('Esto',c['esto'],0),('fue',c['esto']+.2,0)],[('tan',c['esto']+.44,0),('solo',c['esto']+.74,0)]],100,1300,164,shade=.6)
def s_des(t,u,fi):
    f=26+(t-SH_['des'])*24*1.0; im=sc3('C',min(79,f)); im=glow(im,.55,1.0,(1,.50,.18),60); im=plume(im,t,1.0+.35*u,fi); im=shake(im,17,fi,1.04+.10*u); im=im*(1+.8*math.exp(-u*14))
    return cap(im,t,[[('el',c['desp']-.1,0)],[('despegue.',c['desp'],1)]],100,1300,186,shade=.3)
def s_27(t,u,fi):
    im=solid(IG); im=dots(im,CR,.20,54,(t-c['estas'])*70)
    im=cap(im,t,[[('¿Estás',c['estas'],0),('listo',c['estas']+.33,0)],[('para',c['estas']+.64,0),('el',c['estas']+.77,0)]],100,520,150)
    k=ex((t-c['v27']-.25)/.5); s=352; e=ex((t-c['v27']+.12)/.4); y=900
    al,w,p=word('202','St640',s,-.06); x=(W-word('2027?','St640',s,-.06)[1])/2-6; put(im,al,x-p,y+(1-e)*s*1.2,ES,1,(y,y+s*1.14))
    for ch,o in(('6',-k*s*1.2),('7',(1-k)*s*1.2)): al2,_,_=word(ch,'St640',s,-.06); put(im,al2,x+w+(-.06*s)-p,y+(1-e)*s*1.2+o,ES if ch=='6' else CR,1,(y,y+s*1.14))
    q=ex((t-c['v27']-.55)/.35); al3,_,_=word('?','St640',s,-.06); put(im,al3,x+word('2027','St640',s,-.06)[1]-.06*s-p,y+(1-q)*s*1.2,CR,1,(y,y+s*1.14)); return im
def s_orb(t,u,fi):
    im=sc3('D',(t-SH_['orb'])/(SH_['fin']-SH_['orb'])*99)*1.32
    im=mono(im,t,'NAVE CAFÉ TE DESEA',0,1325,34,CR,1 if t<c['no']-.12 else 0,c['nave']+.05,'c'); im=cap(im,t,[[('un',c['feliz']-.16,0),('feliz',c['feliz'],0)],[('año',c['feliz']+.46,0),('nuevo.',c['feliz']+.72,1)]],100,1400,150,c['no']-.15,align='c')
    im=cap(im,t,[[('¡No',c['no'],0),('te',c['no']+.16,0),('pierdas',c['no']+.32,0)],[('la',c['no']+.68,0),('órbita!',c['orb'],1)]],100,1390,146,c['end']+.75,align='c',shade=.45)
    q=float(np.clip((t-(SH_['fin']-1.9))/1.85,0,1))   # amanece desde el horizonte hasta la tarjeta crema
    if q<=0: return im
    Y,X=np.mgrid[0:H,0:W].astype(np.float32); d=np.hypot((X-W*.62)*.8,Y-1130)/1500; e=q**2.1*1.45
    a=np.clip((e-d)/.55,0,1); a=(a*a*(3-2*a))[...,None]; h=np.clip((e+.30*min(1,q*3)-d)/.75,0,1)[...,None]**2
    im=im*(1+.8*h)+np.float32([1,.46,.14])*h*.55*(1-a); return np.clip(im,0,1.3)*(1-a)+CR*a
@functools.lru_cache(1)
def logo():
    p='/tmp/logo_cafe.png'; return np.asarray(Image.open(p).convert('RGBA'),np.float32)/255
def s_fin(t,u,fi):
    im=solid(CR); k=t-SH_['fin']; im=orbit(im,t,W/2,860,470*(.6+.4*eo(k/1.0)),.36,-.32,.85*min(1,k*4),ES,IG,1.9,2.2,3)
    im=orbit(im,t,W/2,860,600*(.6+.4*eo(k/1.2)),.36,-.32,.30*min(1,k*4),ES,AM,-1.3,.4,2)
    L=logo(); s=.90+.10*ex(k/.6); w=int(780*s); h=int(w*L.shape[0]/L.shape[1]); q=cv2.resize(L,(w,h),interpolation=cv2.INTER_AREA); x,y=(W-w)//2,860-h//2; a=q[...,3:]*min(1,k*7)
    m=np.zeros((H,W),np.uint8); cv2.ellipse(m,(W//2,860),(455,190),0,0,360,255,-1); m=cv2.GaussianBlur(m,(0,0),1)[...,None].astype(np.float32)/255; im=im*(1-m)+CR*m
    im[y:y+h,x:x+w]=im[y:y+h,x:x+w]*(1-a)+q[...,:3]*a
    im=mono(im,t,'NOS VEMOS EL 2 DE ENERO, 7:00 A. M.',0,1330,27,ES,1,SH_['fin']+.35,'c',ls=.08); return mono(im,t,'#242, PASAJE LOS PINOS, COLONIA ESCALÓN',0,1390,22,ES,.75,SH_['fin']+.6,'c',ls=.06)
SH_={}; BAR=(36.52-12.95)/9; HIT=(12.95,36.52)   # música a 91,6 PPM
def shots():
    k=c; L=[('cont',0,s_cont),('punt',k['pero']-.18,s_punt),('v23',k['v23']-.42,s_23),('hou',k['hou']-.55,s_hou),('ign',k['ocho']-1.0,s_ign),('lis',k['abri']-.10,s_lis),('esp',k['prog']-.28,s_esp),('ent',k['ent']-.25,s_ent),('plan',k['plan']-.22,s_plan),('equi',k['equi']-.2,s_equi),('sue',k['sue']-.2,s_sue),('fue',k['fue']-.12,s_fue),('aqui',k['aqui']-.12,s_aqui),('seg',k['seg']-.12,s_seg),('cond',k['cond']-.12,s_cond),('esp2',k['taza']-.35,s_esp2),('taza',k['taza']+.42,s_taza),('tec',k['tec']-.18,s_tec),('mon',k['esto']-.25,s_mon),('des',k['desp']-.12,s_des),('v27',k['estas']-.15,s_27),('orb',k['nave']-.35,s_orb),('fin',HIT[1]+4*BAR,s_fin)]
    SH_.clear(); SH_.update({a:b for a,b,_ in L}); return L
SH=[]
HARD={'ign','des','v27','cond','fin','v23'}
WH={'esp','plan','equi','sue','aqui','seg'}
def frame(fi):
    t=fi/FPS; i=max(j for j,s in enumerate(SH) if s[1]<=t+1e-6); n,a,fn=SH[i]; b=SH[i+1][1] if i+1<len(SH) else END; im=fn(t,(t-a)/(b-a),fi).astype(np.float32); d=t-a
    if n in WH and d<.14: im=whip(im,(1-d/.14)*.9,1)
    if i+1<len(SH) and SH[i+1][0] in WH and b-t<.09: im=whip(im,(1-(b-t)/.09)*.6+.2,1)
    if n in('lis','ent','fue','esp2','mon','orb') and d<.40: im=leak(im,(1-d/.40)**1.4*1.1,1 if i%2 else -1,i)
    if n in('lis','v27','aqui','des') and d<.09: im=im+.55*(1-d/.09)
    im=weave(np.clip(im,0,1.2).astype(np.float32),t,.5 if n=='fin' else 1)
    im=film(im,t,fi,grain=.45 if n=='fin' else (.7 if n in('v27','cond') else 1))
    if t<.30: im=im*ss(t/.3)
    if n=='hou' and d<.18: im=im*0
    return (np.clip(im,0,1)*255+.5).astype(np.uint8)
if __name__=='__main__':
    setv(sys.argv[1]); N=int(round(END*FPS))
    if sys.argv[2]=='hoja':
        ts=[float(x) for x in sys.argv[3].split(',')]; w=int(sys.argv[4]) if len(sys.argv)>4 else 270; h=w*16//9; n=len(ts); co=min(n,int(sys.argv[5]) if len(sys.argv)>5 else 8); o=Image.new('RGB',(co*w,-(-n//co)*h))
        for k,t in enumerate(ts): o.paste(Image.fromarray(frame(int(t*FPS))).resize((w,h),Image.LANCZOS),(k%co*w,k//co*h))
        o.save(sys.argv[6] if len(sys.argv)>6 else '/home/user/w/b/hoja.jpg',quality=92)
    else:
        j,m=map(int,sys.argv[3].split('/')); a,b=N*j//m,N*(j+1)//m
        p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r','24','-i','-','-c:v','libx264','-preset','fast','-crf','14','-threads','1','-pix_fmt','yuv420p',sys.argv[2]+'_%d.mp4'%j],stdin=subprocess.PIPE)
        for f in range(a,b): p.stdin.write(frame(f).tobytes())
        p.stdin.close(); p.wait(); print('listo',j)
