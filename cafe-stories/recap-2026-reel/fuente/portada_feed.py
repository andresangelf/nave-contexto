# portada para el feed: una sola composición 9:16 cuyo centro 3:4 (1080x1440) es lo que se ve en la cuadrícula
import comp as C,numpy as np
from PIL import Image
C.setv('L2'); t=99
im=C.sc3('D',70)*1.32
import cv2
M=np.float32([[1.0,0,0],[0,1.0,-150]]); im=cv2.warpAffine(im,M,(C.W,C.H),borderMode=cv2.BORDER_REPLICATE)
y=np.arange(C.H); g=np.clip((y-930)/260,0,1)[:,None,None]; h=np.clip((y-1480)/250,0,1)[:,None,None]; im=im*(1-.66*g)*(1-.97*h)
im=C.mono(im,9,'BITÁCORA 2026',0,345,34,C.CR,.95,align='c')
im=C.cap(im,t,[[('Un',0,0),('año',0,0),('en',0,0)]],100,1050,170,align='c')
im=C.cap(im,t,[[('23',0,0),('días.',0,1)]],100,1225,250,align='c')
im=C.mono(im,9,'NAVE CAFÉ',0,1560,34,C.CR,.95,align='c')
o=Image.fromarray((np.clip(C.film(im,1,5,grain=.7),0,1)*255).astype(np.uint8))
o.save('portada_9x16.png'); o.crop((0,240,1080,1680)).save('portada_feed.png')
