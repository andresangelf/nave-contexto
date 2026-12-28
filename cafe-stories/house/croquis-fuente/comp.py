from PIL import Image;import subprocess,numpy as np,json,sys
E={int(k):v for k,v in json.load(open('edge.json')).items()};edge=lambda n:1920 if n<290 else E.get(n,0)
fr=1080*1920*3;SH=238
src=subprocess.Popen(['ffmpeg','-v','error','-i','in/llegada.mp4','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
out=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r','30','-i','-','-i','mix_final.wav','-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-c:v','libx264','-preset','slow','-crf','16','-profile:v','high','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-c:a','aac','-b:a','256k','-af','loudnorm=I=-14:TP=-1:LRA=11,aresample=48000' if 0 else 'anull','-movflags','+faststart','-t','20.8','NAVE_Cafe_llegada_croquis.mp4'],stdin=subprocess.PIPE)
F=[np.frombuffer(src.stdout.read(fr),np.uint8).reshape(1920,1080,3) for _ in range(386)]
end=F[330];M=lambda l:np.asarray(Image.open(f'croquis/frames/{max(0,min(159,l)):04d}.png').convert('RGB'))
for n in range(624):
    if n<290: x=F[n]
    elif n<290+SH:
        e=edge(n);m=M(n-290)
        x=m if e==0 else np.concatenate([F[n][:e],m[:1920-e]])
    else:
        k=n-SH;e=edge(k);x=end if e==0 else np.concatenate([M(159)[1920-e:],end[:1920-e]])
    out.stdin.write(x.tobytes())
out.stdin.close();out.wait()
