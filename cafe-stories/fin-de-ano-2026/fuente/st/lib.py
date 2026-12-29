import numpy as np,cv2,os,io,json
from PIL import Image,ImageCms,ImageOps
Image.MAX_IMAGE_PIXELS=None
W,H,FPS=1080,1920,30
HOME=os.path.expanduser('~')
S=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAFE=HOME+'/Desktop/NAVE Café/'
cl=lambda x,a=0.,b=1.:max(a,min(b,x)); mix=lambda a,b,k:a+(b-a)*k
outE=lambda x:1. if x>=1 else 0. if x<=0 else 1-2**(-10*x)
outC=lambda x:1-(1-cl(x))**3
out5=lambda x:1-(1-cl(x))**5
def io(x): x=cl(x); return 4*x**3 if x<.5 else 1-(-2*x+2)**3/2
def io5(x): x=cl(x); return 16*x**5 if x<.5 else 1-(-2*x+2)**5/2
sm=lambda x:(lambda x:x*x*(3-2*x))(cl(x))
def load(p,maxside=None):
    """foto en sRGB, float32 0..1"""
    im=Image.open(p); im=ImageOps.exif_transpose(im)
    if maxside and im.format=='JPEG': im.draft('RGB',(maxside,maxside))
    icc=im.info.get('icc_profile')
    if icc:
        import io as _io
        try: im=ImageCms.profileToProfile(im,ImageCms.ImageCmsProfile(_io.BytesIO(icc)),ImageCms.createProfile('sRGB'),outputMode='RGB')
        except Exception as e: print('icc',e)
    im=im.convert('RGB')
    if maxside and max(im.size)>maxside:
        k=maxside/max(im.size); im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS)
    return np.asarray(im,np.float32)/255
lin=lambda x:np.power(np.clip(x,0,1),2.2)
gam=lambda x:np.power(np.clip(x,0,1),1/2.2)
def luma(x): return x@np.array([.2126,.7152,.0722],np.float32)
def grade(x,sat=.9,con=1.05,exp=1.,piv=.42):
    x=x*exp; y=luma(x)[...,None]; x=y+(x-y)*sat
    return np.clip((x-piv)*con+piv,0,1).astype(np.float32)
def warp(img,cx,cy,s,w=W,h=H,inter=cv2.INTER_CUBIC,border=cv2.BORDER_REFLECT_101,rot=0):
    """(cx,cy) punto de la imagen que cae al centro; s = px de salida por px de imagen"""
    c,sn=np.cos(np.radians(rot))/s,np.sin(np.radians(rot))/s
    M=np.array([[c,-sn,cx-c*(w-1)/2+sn*(h-1)/2],[sn,c,cy-sn*(w-1)/2-c*(h-1)/2]],np.float64)
    return cv2.warpAffine(img,M,(w,h),flags=inter|cv2.WARP_INVERSE_MAP,borderMode=border)
def grad(stops,h=H):
    y=np.arange(h); ys,a=zip(*stops); v=np.interp(y,ys,a)
    return v.astype(np.float32)[:,None,None]
def smooth_grad(stops,h=H):
    """interpolacion suave entre paradas"""
    y=np.arange(h,dtype=np.float32); out=np.zeros(h,np.float32)
    for (y0,a0),(y1,a1) in zip(stops,stops[1:]):
        m=(y>=y0)&(y<=y1); k=(y[m]-y0)/max(1,y1-y0); k=k*k*(3-2*k); out[m]=a0+(a1-a0)*k
    out[y<stops[0][0]]=stops[0][1]; out[y>stops[-1][0]]=stops[-1][1]
    return out[:,None,None]
INK=np.array([4,19,28],np.float32)/255
def shade(img,a,col=INK): return img*(1-a)+col*a
_yy,_xx=np.mgrid[0:H,0:W].astype(np.float32)
VIG=(1-.24*np.clip(((_xx-W/2)/(W*.78))**2+((_yy-H/2)/(H*.62))**2,0,1.4))[...,None].astype(np.float32)
_G=None
def grain(f,sig=.013):
    """grano fino tipo 16 mm, monocromo, distinto en cada cuadro"""
    global _G
    if _G is None:
        r=np.random.default_rng(7); g=r.normal(0,1,(H+256,W+256)).astype(np.float32)
        g=cv2.GaussianBlur(g,(0,0),.75); g+=.55*cv2.GaussianBlur(r.normal(0,1,g.shape).astype(np.float32),(0,0),1.5)
        _G=g/g.std()
    r=np.random.default_rng(1000+f); dy,dx=r.integers(0,256,2); g=_G[dy:dy+H,dx:dx+W]
    if r.random()<.5: g=g[:,::-1]
    return (g*sig)[...,None]
def add_grain(x,f,sig=.013):
    y=luma(x)[...,None]; return x+grain(f,sig)*(.45+1.1*np.sqrt(np.clip(y,0,1))*(1-.45*y))
# --- vapor: ruido que sube y se deforma
_N={}
def noise(seed,n=512):
    if seed not in _N:
        r=np.random.default_rng(seed); s=np.zeros((n,n),np.float32)
        for sg,a in((44,1.),(20,.55),(9,.28),(4,.12)):
            q=cv2.GaussianBlur(np.tile(r.normal(0,1,(n,n)).astype(np.float32),(3,3)),(0,0),sg)[n:2*n,n:2*n]; s+=a*q/q.std()
        s=(s-s.mean())/s.std(); _N[seed]=np.pad(s,((0,1),(0,1)),mode='wrap')
    return _N[seed]
def samp(N,u,v,n=512):
    return cv2.remap(N,np.mod(u,n).astype(np.float32),np.mod(v,n).astype(np.float32),cv2.INTER_LINEAR)
def steam(t,w,h,base,wid,rise,seed=1,sp=1.,q=3):
    """alfa de vapor 0..1 sobre lienzo w x h. base=(x,y) boca de la taza, wid=semiancho, rise=altura"""
    ww,hh=w//q,h//q; y,x=np.mgrid[0:hh,0:ww].astype(np.float32)*q
    k=(base[1]-y)/rise; X=(x-base[0])/wid
    A=noise(seed); B=noise(seed+50)
    wx=samp(B,x*.55+37*t*sp,y*.42+95*t*sp)*.34*np.clip(k*1.4,0,1)+.10*np.sin(k*5-2.1*t*sp)*np.clip(k,0,1)
    U=(X+wx)
    n=samp(A,U*wid*.62+200,y*.23+118*t*sp)+.55*samp(B,U*wid*1.25+90,y*.40+190*t*sp)
    a=np.clip((n+.30)/2.3,0,1); spread=.62+.75*np.clip(k,0,1)
    e=np.exp(-(U/spread)**2*1.5)*np.clip(k/.10,0,1)*np.clip((1-k)/.62,0,1)**1.35
    a=cv2.GaussianBlur(a*e,(0,0),2.2/q*2)
    return cv2.resize(a.astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC)[...,None]
def screen(x,a,col=(.95,.965,.98)): return x+(1-x)*np.clip(a,0,1)*np.array(col,np.float32)
def hblur(x,k):
    k=int(k)|1
    return x if k<3 else cv2.blur(x,(k,1),borderType=cv2.BORDER_REFLECT_101)
def vblur(x,k):
    k=int(k)|1
    return x if k<3 else cv2.blur(x,(1,k),borderType=cv2.BORDER_REFLECT_101)
