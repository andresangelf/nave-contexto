# shots.py pieza columnas ancho t1 t2 ... -> sheets/<pieza>_v.jpg leido del mp4 final, sin archivos temporales
import sys,subprocess,numpy as np,cv2
import os; S=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); p,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); T=sys.argv[4:]; h=round(w*16/9)
V='scale=%d:%d:in_range=tv:out_range=pc:in_color_matrix=bt709:flags=area,format=bgr24'%(w,h)
P=[subprocess.Popen(['ffmpeg','-v','error','-ss',t,'-i',f'{S}/st/out/{p}.mp4','-frames:v','1','-vf',V,'-f','rawvideo','-'],stdout=subprocess.PIPE) for t in T]
F=[]
for t,q in zip(T,P):
    b=q.communicate()[0]
    if len(b)<w*h*3: print('sin cuadro en',t); b=bytes(w*h*3)
    f=np.frombuffer(b,np.uint8)[:w*h*3].reshape(h,w,3).copy(); cv2.rectangle(f,(0,0),(70,24),(0,0,0),-1); cv2.putText(f,t,(5,18),0,.55,(255,255,255),1,16); F.append(f)
while len(F)%c: F.append(np.zeros((h,w,3),np.uint8))
R=[np.hstack([np.pad(f,((0,4),(0,4),(0,0))) for f in F[i:i+c]]) for i in range(0,len(F),c)]
cv2.imwrite(f'{S}/sheets/{p}_v.jpg',np.vstack(R),[1,90])
