# Miercoles 1: pide tu filtrado en Chemex. Tres detalles de cerca y la cafetera completa en el golpe del bajo
# cada pase de luz viene de Blender en lineal; aqui las luces se encienden por turno con el compas
import OpenEXR
from lib import *
GRAIN=.0095
T0=.043; B=.5; CA,CB,CD=T0+3*B,T0+6*B,T0+8*B
def ex(n):
    x=np.maximum(OpenEXR.File(f'{S}/bl/out/{n}.exr').channels()['RGB'].pixels.astype(np.float32),0); h,w=x.shape[:2]
    return x if (w,h)==(W,H) else cv2.resize(x,(W,H),interpolation=cv2.INTER_CUBIC if w<W else cv2.INTER_AREA)
COOL=np.array([.62,.85,1.06],np.float32); WARM=np.array([1.08,.82,.60],np.float32); WHT=np.array([1.02,.97,.90],np.float32)
_e={}
def E(n,c):
    if n not in _e:
        x=np.minimum(ex(n),6)*c; g=cv2.resize(np.clip(x-.55,0,3),(W//4,H//4),interpolation=cv2.INTER_AREA); g=.6*cv2.GaussianBlur(g,(0,0),5)+.4*cv2.GaussianBlur(g,(0,0),18)
        _e[n]=(x+.28*cv2.resize(g,(W,H),interpolation=cv2.INTER_LINEAR)).astype(np.float32)
    return _e[n]
tone=lambda x:np.clip((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0,1)
GT=smooth_grad([(0,.72),(380,.60),(640,0)]); GB=smooth_grad([(1330,0),(1560,.62),(1700,.82),(1920,.92)])
BASE=lin(INK)*.95
# golpe de luz: sube en un cuadro y cae
hit=lambda t,tb,d:0. if t<tb-1/60 else np.exp(-(t-tb)/d)
GT3=smooth_grad([(0,.84),(430,.82),(610,.72),(820,0)])
def look(x,z,cy=1000,dx=0,dy=0,g=None):
    if z!=1 or dx or dy: x=warp(x,W/2-.5-dx/z,cy-.5+(H/2-cy-dy)/z,z,inter=cv2.INTER_LINEAR,border=cv2.BORDER_REPLICATE)
    return shade(gam(tone(x)+BASE),np.maximum(GT if g is None else g,GB),INK*.85)
SEQ=('t2','t3','t1','t4','t0','t5')
def bg(t,f):
    b=lambda n:T0+n*B
    if t<CA-1/60:
        x=E('borde_izq',COOL)*(.35+.85*hit(t,b(0),.45)+.4*hit(t,b(2),.45))+E('borde_der',WARM)*(.18+.85*hit(t,b(1),.45))+E('borde_t2',WHT)*(.25+.8*hit(t,b(2),.4)); return look(x,1.0+.05*(t+.2)/CA)
    if t<CB-1/60:
        q=(t-CA)/(CB-CA); x=E('collar_frente',WHT)*(.55+.55*hit(t,b(3),.5)+.35*hit(t,b(5),.5))+E('collar_der',WARM)*(.30+.9*hit(t,b(4),.45))+E('collar_izq',COOL)*(.16+.45*hit(t,b(5),.45)); return look(x,1.06+.05*q,cy=0)
    if t<CD-1/60:
        q=(t-CB)/(CD-CB); x=E('base_panel',WHT)*(.10+.42*outC(q*1.15))+E('base_izq',COOL)*(.25+.7*hit(t,b(6),.4))+E('base_der',WARM)*(.2+.7*hit(t,b(7),.4)); return look(x,1.05+.05*q,cy=0,g=GT3)
    q=t-CD; a=.30+.70*outE(q/.42)
    x=E('todo_panel',WHT)*.46*a+E('todo_frente',WHT)*.75*a+E('todo_arriba',WHT)*.55*a+E('todo_t1',COOL)*.30*a+E('todo_t4',WARM)*.30*a
    n=int((t-CD+1/60)/B)
    for i in range(max(0,n-2),n+1): x=x+E('todo_'+SEQ[i%6],COOL if SEQ[i%6] in('t0','t1','t2') else WARM)*1.05*hit(t,CD+i*B,.34)
    x=look(x,.905+.032*outC(q/7.5),cy=1500,dx=128,dy=14)
    return screen(x,steam(t,W,H,(668,740),195,440,seed=7)*.20*sm(q/1.6))
