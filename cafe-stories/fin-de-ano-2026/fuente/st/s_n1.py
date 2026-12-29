# Arte de año nuevo: el neon de la casa
from lib import *
GRAIN=.009
_i=load(S+'/ph/hou_nuevo.png'); _i=grade(_i,sat=.96,con=1.05,exp=1.02,piv=.40)
TOP=smooth_grad([(0,.70),(200,.42),(380,0)]); BOT=smooth_grad([(1250,0),(1440,.70),(1600,.93),(1920,.98)])
def bg(t,f): return shade(warp(_i,121*1.5+809.5,1439.5,2/3)*(.5+.5*VIG),np.maximum(TOP,BOT))
