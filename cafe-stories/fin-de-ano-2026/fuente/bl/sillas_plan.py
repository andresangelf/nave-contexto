# Coreografia de las 70 sillas del Hangar: auditorio, escuela, coctel y 2027. Escribe un JSON con la pose de cada silla y mesa por cuadro
# python sillas_plan.py salida.json
import sys,json,numpy as np
from scipy.optimize import linear_sum_assignment
FPS=30; B=.50422; T0=.045; BAR=4*B; D=T0+3*BAR           # D = golpe del bajo
T1,T2=T0+BAR,T0+2*BAR; END=T0+4*BAR+.25; N=int(np.ceil(END*FPS))+1
# --- formaciones: x derecha, y hacia el escenario (arriba), giro 0 = mirando al escenario
def auditorio():
    P=[]
    for r in range(7):
        for c in range(5):
            for s in(-1,1): P.append((s*(.86+c*.62),(3-r)*.98,0))
    return P
def escuela():
    return [((c-2)*1.30+s*.30,(3-r)*1.14-.30,0) for r in range(7) for c in range(5) for s in(-1,1)]
def mesas(): return [((c-2)*1.30,(3-r)*1.14+.27) for r in range(7) for c in range(5)]
def coctel():
    P=[]; k=0
    for q,n in((1,3),(0,4),(-1,3)):
        for i in range(n):
            cx,cy=(i-(n-1)/2)*2.24,q*2.30; a0=k*.45; k+=1
            for j in range(7): a=a0+2*np.pi*j/7; P.append((cx+.74*np.cos(a),cy+.74*np.sin(a),a+np.pi/2))
    return P
G={'2':['11111','00001','00001','11111','10000','10000','11111'],'0':['11111','10001','10001','10001','10001','10001','11111'],'7':['11111','10001','00001','00001','00001','00001','00001']}
def anio():
    p=.565; P=[]
    for g,ox,oy in(('2',-1,1),('0',1,1),('2',-1,-1),('7',1,-1)):
        for r,l in enumerate(G[g]):
            for c,v in enumerate(l):
                if v=='1': P.append((ox*(2*p+.60)+(c-2)*p,oy*(3*p+.58)+(3-r)*p,0))
    return P
F=[np.array(f(),float) for f in(auditorio,escuela,coctel,anio)]; print([len(f) for f in F]); assert all(len(f)==70 for f in F)
# cada silla toma el lugar mas cercano de la formacion siguiente
S=[F[0]]
for f in F[1:]:
    a=S[-1]; c=((a[:,None,:2]-f[None,:,:2])**2).sum(-1); i,j=linear_sum_assignment(c); S.append(f[j])
S=np.array(S)                                              # 4 x 70 x 3
for k in range(1,4): d=S[k][:,2]-S[k-1][:,2]; S[k][:,2]=S[k-1][:,2]+(d+np.pi)%(2*np.pi)-np.pi
MOV=[(T1-.86,T1),(T2-.86,T2),(D-1.10,D)]; LIFT=[.55,.60,1.15]
rng=np.random.default_rng(7); R=rng.random((3,70,4))
sm=lambda x:np.clip(x,0,1)**3*(np.clip(x,0,1)*(np.clip(x,0,1)*6-15)+10)
def pose(t):
    p=S[0].copy(); z=np.zeros(70); tx=np.zeros(70); ty=np.zeros(70)
    for k,(a,b) in enumerate(MOV):
        if t<a: break
        A,Bq=S[k],S[k+1]; dist=np.hypot(*(Bq-A)[:,:2].T); late=.20*R[k,:,0]      # salen escalonadas, aterrizan juntas en el golpe
        u=np.clip((t-a-late)/(b-a-late),0,1); e=sm(u); p=A+(Bq-A)*e[:,None]
        # deriva como sin gravedad: sube, se inclina apenas y baja justo en el golpe
        h=np.sin(np.pi*u)**1.2*LIFT[k]*(.55+.75*R[k,:,1]); z=h; w=np.sin(np.pi*u)
        tx=(R[k,:,2]-.5)*.55*w; ty=(R[k,:,3]-.5)*.55*w
        if t>b:                                             # rebote minimo al tocar el piso
            q=t-b; z=np.full(70,.018*np.exp(-q*16)*np.abs(np.sin(q*26)))
    return np.stack([p[:,0],p[:,1],z,tx,ty,p[:,2]],1)
M=np.array(mesas()); side=np.where(np.arange(35)%5<2,-1,1); mid=np.arange(35)%5==2; side[mid]=np.where((np.arange(35)//5)[mid]%2==0,-1,1)
def mesa(t):
    r=(np.arange(35)//5); la=.035*(6-r)
    u=np.clip((t-(T1-1.02)-la)/(1.02-la-.0),0,1); v=np.clip((t-(T2-.98)-.03*r)/.80,0,1)
    x=M[:,0]+side*7.6*(1-u)**3+side*7.6*v**2.4
    return np.stack([x,M[:,1]],1)
# camara: pixeles por metro y giro. Queda fija entre movimientos: la deriva lenta se agrega en el video
PXM=[118,97,103,93]; ROT=[-7,4,-5,0]
def cam(t):
    p,r=PXM[0],ROT[0]
    for k,(a,b) in enumerate(MOV):
        e=sm((t-a+.05)/(b-a+.05)); p+=(PXM[k+1]-PXM[k])*e; r+=(ROT[k+1]-ROT[k])*e
    return float(p),float(r)
T=[i/FPS for i in range(N)]
json.dump({'fps':FPS,'n':N,'golpe':D,'sillas':[np.round(pose(t),4).tolist() for t in T],'mesas':[np.round(mesa(t),4).tolist() for t in T],'cam':[cam(t) for t in T]},open(sys.argv[1],'w'))
# distancia minima entre sillas que comparten altura, para saber si se cruzan
w=9
for i,t in enumerate(T):
    q=pose(t); d=np.hypot(q[:,None,0]-q[None,:,0],q[:,None,1]-q[None,:,1])+np.abs(q[:,None,2]-q[None,:,2])*1.0+np.eye(70)*9; w=min(w,d.min())
print('cuadros',N,'golpe %.3f'%D,'separacion minima %.2f m'%w)
