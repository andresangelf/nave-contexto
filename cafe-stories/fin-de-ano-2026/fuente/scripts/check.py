# saltos, cuadros repetidos y volumen del mp4 final
import sys,subprocess,re,numpy as np
for f in sys.argv[1:]:
    w,h=270,480;p=subprocess.run(['ffmpeg','-v','error','-i',f,'-vf',f'scale={w}:{h}:flags=area','-f','rawvideo','-pix_fmt','gray','-'],capture_output=True).stdout
    x=np.frombuffer(p,np.uint8).reshape(-1,h,w).astype(np.float32);d=np.abs(np.diff(x,axis=0)).mean((1,2));md=np.median(d)
    big=[(round((i+1)/30,2),round(float(v),1)) for i,v in enumerate(d) if v>max(6*md,6)];rep=[round((i+1)/30,2) for i,v in enumerate(d) if v<.02]
    r=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',f,'-af','ebur128=peak=true','-f','null','-'],capture_output=True,text=True).stderr;r=r[r.rfind('Summary'):]
    print(f.split('/')[-1],len(x),'cuadros, dif mediana %.2f'%md,'| cambios grandes',big[:14],'| repetidos',rep[:10],'| LUFS',re.search(r'I:\s+(-?[\d.]+)',r)[1],'pico',re.search(r'Peak:\s+(-?[\d.]+)',r)[1])
