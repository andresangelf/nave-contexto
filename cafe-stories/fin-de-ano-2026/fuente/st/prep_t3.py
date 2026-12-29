# toma fija -> camara rapida: promedia los cuadros de cada paso (estela natural) y alinea las tomas entre si
import sys,os,subprocess,numpy as np,cv2
D=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,D);from lib import *
V=HOME+'/Downloads/USOS DE SALA/IMG_%s.MOV'
def frames(n,ss,d,w=W,h=H):
    p=subprocess.Popen(['ffmpeg','-v','error','-hwaccel','videotoolbox','-ss',str(ss),'-t',str(d),'-i',V%n,'-vf',f'fps=30,scale={w}:{h}:flags=area','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
    while True:
        b=p.stdout.read(w*h*3)
        if len(b)<w*h*3:break
        yield np.frombuffer(b,np.uint8).reshape(h,w,3)
def ref(n,ss): return next(frames(n,ss,.2))
def align(src,dst):
    s=cv2.SIFT_create(6000);g=lambda x:cv2.cvtColor(x,cv2.COLOR_RGB2GRAY);m=np.zeros((H,W),np.uint8);m[:900]=255
    k1,d1=s.detectAndCompute(g(src),m);k2,d2=s.detectAndCompute(g(dst),m)
    q=[a for a,b in cv2.BFMatcher().knnMatch(d1,d2,k=2) if a.distance<.75*b.distance]
    M,i=cv2.findHomography(np.float32([k1[a.queryIdx].pt for a in q]),np.float32([k2[a.trainIdx].pt for a in q]),cv2.RANSAC,3);return M,int(i.sum()),len(q)
n,ss,N,step,out=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
os.makedirs(out,exist_ok=True);R=ref('1373',4.);a=ref(n,ss+1)
if n=='1373':Mh=np.eye(3)
else:
    Mh,i,q=align(a,R);print(n,'inliers',i,'/',q,np.round(Mh,3).tolist())
# color: iguala techo y pared (zona alta) a la toma de referencia
za=cv2.warpPerspective(a,Mh,(W,H),borderMode=cv2.BORDER_REFLECT_101)[520:800,60:480].reshape(-1,3).astype(np.float32);zr=R[520:800,60:480].reshape(-1,3).astype(np.float32);G=np.clip(zr.mean(0)/za.mean(0),.8,1.25);print(n,'ganancia',np.round(G,3))
acc=None;c=0;k=0
for x in frames(n,ss,N*step/30+.4):
    x=lin(x.astype(np.float32)/255);acc=x if acc is None else acc+x;c+=1
    if c==step:
        y=gam(acc/step)*G
        if n!='1373':y=cv2.warpPerspective(y,Mh,(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT_101)
        cv2.imwrite(f'{out}/{k:04d}.jpg',cv2.cvtColor(np.clip(y*255+.5,0,255).astype(np.uint8),cv2.COLOR_RGB2BGR),[1,92]);k+=1;acc=None;c=0
        if k==N:break
print(n,k,'cuadros')
