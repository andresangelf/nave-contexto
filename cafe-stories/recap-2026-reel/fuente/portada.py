# portada del reel: el contador en 23 días, con el centro libre para el recorte 3:4 de la cuadrícula
import comp as C,numpy as np
from PIL import Image
C.setv('L2'); im=C.sc3('A',178)*1.25; t=99
im=C.mono(im,9,'BITÁCORA 2026',0,330,30,C.CR,.95,align='c')
im=C.cap(im,t,[[('Nuestro',0,0),('2026',0,1)]],100,1420,150,align='c'); im=C.mono(im,9,'DEL 8 AL 30 DE DICIEMBRE',0,1630,28,C.CR,.95,align='c')
Image.fromarray((np.clip(C.film(im,1,5,grain=.7),0,1)*255).astype(np.uint8)).save('portada.png')
