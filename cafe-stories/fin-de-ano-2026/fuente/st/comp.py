# python -I comp.py <pieza> [--still t1,t2] : fondo (python) + capa de texto (chrome) + audio -> mp4
import sys,os,json,subprocess
D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D); os.chdir(D)
import numpy as np,cv2,importlib,multiprocessing as mp
cv2.setNumThreads(1)
name=sys.argv[1]; still=sys.argv[3] if len(sys.argv)>3 and sys.argv[2] in('--still','--png') else None; PNG='--png' in sys.argv
mod=importlib.import_module('s_'+name); from lib import *
OV=os.path.join(os.environ.get('OV','ov'),os.environ.get('SLOT','cur')); M=json.load(open(f'{OV}/map.json')); assert M['name']==name,'capa de otra pieza'; DUR=M['dur']; N=round(DUR*30); mp_={int(k):v for k,v in M['map'].items()}
_c={}
def ov(f):
    k=mp_[f]
    if k not in _c:
        _c.clear(); o=cv2.cvtColor(cv2.imread(f'{OV}/{k:04d}.png',cv2.IMREAD_UNCHANGED),cv2.COLOR_BGRA2RGBA).astype(np.float32)/255
        _c[k]=(o[...,:3]*o[...,3:],1-o[...,3:])
    return _c[k]
def frame(f):
    x=mod.bg(f/30,f); x=add_grain(x,f,getattr(mod,'GRAIN',.013)) if getattr(mod,'GRAIN',.013) else x
    c,ia=ov(f); x=np.clip(x,0,1)*ia+c
    r=np.random.default_rng(f).random((H,W,1),dtype=np.float32)-.5 # tramado contra bandas
    return np.clip(x*255+r+.5,0,255).astype(np.uint8)
if __name__=='__main__':
    if still:
        for t in still.split(','):
            f=int(float(t)*30+.5)
            if PNG: cv2.imwrite(f'out/{name}.png',cv2.cvtColor(frame(f),cv2.COLOR_RGB2BGR),[cv2.IMWRITE_PNG_COMPRESSION,9]); continue
            cv2.imwrite(f'out/{name}_{float(t):05.2f}.jpg',cv2.cvtColor(frame(f),cv2.COLOR_RGB2BGR),[1,93])
        sys.exit()
    au=f'snd/{name}.wav'; out=f'out/{name}.mp4'
    cmd=['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','30','-i','-']
    if os.path.exists(au): cmd+=['-i',au,'-map','0:v','-map','1:a','-c:a','aac','-b:a','256k','-ar','48000']
    cmd+=['-vf','scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p','-c:v','libx264','-preset','medium','-crf','19','-maxrate',os.environ.get('MAXR','12M'),'-bufsize','18M','-threads','3','-profile:v','high','-g','30','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-movflags','+faststart','-t',str(DUR),out]
    p=subprocess.Popen(cmd,stdin=subprocess.PIPE)
    with mp.get_context('fork').Pool(3) as pool:
        for x in pool.imap(frame,range(N),chunksize=2): p.stdin.write(x.tobytes())
    p.stdin.close(); sys.exit(p.wait())
