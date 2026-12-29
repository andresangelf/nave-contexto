# Texturas de Voyager medidas en las fotos: ladrillo pintado (31 x 10 cm) y alfombra en losetas de 24 pulgadas con la veta alternada. Uso: texturas.py carpeta
import sys,numpy as np,cv2
OUT=sys.argv[1]; rng=np.random.default_rng(6)
def ruido(h,w,sy,sx,r=rng):        # ruido suave normalizado
    k=max(1,int(min(sy,sx)/3)); a=r.normal(size=(h//k+8,w//k+8)).astype('f4'); a=cv2.GaussianBlur(a,(0,0),sigmaX=max(sx/k,.01),sigmaY=max(sy/k,.01)); a=cv2.resize(a,(w+8*k,h+8*k),interpolation=cv2.INTER_CUBIC)[4*k:4*k+h,4*k:4*k+w]; return (a-a.mean())/a.std()
def ladrillo(nom,W,H,sem,px=.002,L=.31,A=.10,grieta=.5):
    r=np.random.default_rng(sem); w,h=int(W/px),int(H/px); y,x=np.mgrid[0:h,0:w].astype('f4')*px; z=H-y+0; x=x+.0022*ruido(h,w,40,40,r); z=z+.0016*ruido(h,w,22,60,r)
    f=np.floor(z/A).astype(int); xs=x/L+.5*(f%2); c=np.floor(xs).astype(int); nf,nc=f.max()+3,c.max()+3; f0,c0=np.clip(f,0,nf-1),np.clip(c,0,nc-1)
    u=(xs-c)*L; v=z-f*A; d=np.minimum(np.minimum(u,L-u),np.minimum(v,A-v)*1.0); ju=(.0052+.0016*r.normal(size=(nf,nc)))[f0,c0].clip(.002,.009)
    s=np.clip((d-ju)/.0075,0,1); s=s*s*(3-2*s); alt=(r.normal(size=(nf,nc))*.0009)[f0,c0]; inc=(r.normal(size=(nf,nc))*.012)[f0,c0]*(v-A/2)+(r.normal(size=(nf,nc))*.004)[f0,c0]*(u-L/2)
    q=.0062*s+(alt+inc)*s+.00040*ruido(h,w,9,11,r)+.00016*ruido(h,w,2,2,r)                                      # altura en metros
    g=np.clip(1.25-np.abs(v-ju*.55)/.0022,0,1)*(ruido(h,w,3,34,r)>(1.05-grieta))                                 # hilo oscuro bajo algunas hiladas
    g=np.maximum(g,np.clip(1.2-np.abs(u-ju*.5)/.0020,0,1)*(ruido(h,w,14,8,r)>1.5-grieta)); g=cv2.GaussianBlur(g.astype('f4'),(0,0),.7)
    t=1+(r.normal(size=(nf,nc))*.012)[f0,c0]+.010*ruido(h,w,60,60,r); t=t*(1-.55*g)*(1-.07*(1-s)); q-=.004*g
    q=(q+.006)/.018; cv2.imwrite(f'{OUT}/{nom}_h.png',(np.clip(q,0,1)*65535).astype('u2')); cv2.imwrite(f'{OUT}/{nom}_c.png',(np.clip(t/1.08,0,1)*255+.5).astype('u1')); print(nom,w,h)
def alfombra(nom,W,H,ox,oy,px=.002,S=.6096):
    w,h=int(W/px),int(H/px); n=int(round(S/px)); im=np.zeros((h,w,3),'f4'); al=np.zeros((h,w),'f4')
    P=np.array([[.021,.023,.034],[.031,.033,.045],[.060,.066,.084],[.083,.088,.106],[.058,.046,.064],[.085,.056,.066],[.145,.066,.044],[.175,.082,.054]],'f4'); linea=np.array([.30,.135,.070],'f4')     # RGB lineal: azul noche, pizarra, morado, oxido
    N=int(np.ceil(W/S))+3; M=int(np.ceil(H/S))+3
    for i in range(-3,N):
        for j in range(-3,M):
            r=np.random.default_rng(2000+i*97+j*13); m=n+12; u=np.arange(m)
            def hilos(largo): q=ruido(m//2+2,m,.35,largo,r); return np.repeat(q,2,0)[:m]                                # cada hilera de hilo (4 mm) cambia de color por su cuenta
            banda=ruido(m,m,15,170,r)*.80+ruido(m,m,5,80,r)*.40+hilos(46)*.95+hilos(16)*.45; val=np.clip(.40+.135*(banda+r.normal()*.55),0,1)            # filas = a traves de la veta, columnas = a lo largo
            tono=np.clip(.47+.20*(ruido(m,m,22,210,r)+r.normal()*.45)+.21*hilos(60),0,1)
            idx=val*5.2; a=np.clip(idx.astype(int),0,4); fr=(idx-a)[...,None]; orden_frio=np.array([0,0,1,2,3,3]); orden_cal=np.array([0,1,4,5,6,7]); fr=np.clip(fr,0,1)
            fri=P[orden_frio[a]]*(1-fr)+P[orden_frio[np.minimum(a+1,5)]]*fr; cal=P[orden_cal[a]]*(1-fr)+P[orden_cal[np.minimum(a+1,5)]]*fr; k=np.clip((tono-.5)*3.2+.5,0,1)[...,None]; c=fri*(1-k)+cal*k
            for _ in range(r.integers(2,5)):
                b=r.uniform(.05,.95)*m; an=r.uniform(.8,1.5); e=np.clip(an+.5-np.abs(u-b),0,1)[:,None]*np.clip(.75+.25*ruido(m,m,2,30,r),0,1); c=c*(1-e[...,None])+linea*e[...,None]
            hilo=1+.16*np.sin(2*np.pi*u/2.6)[:,None]+.10*ruido(m,m,.8,5,r); c=c*np.clip(hilo,.5,1.5)[...,None]; pel=.5+.22*np.sin(2*np.pi*u/2.6)[:,None]+.10*ruido(m,m,.8,2.4,r)
            borde=np.minimum(np.minimum(u,n-1-u)[:,None],np.minimum(u,n-1-u)[None]).astype('f4'); s=np.clip((borde+1.2)/2.2,.0,1); c=c*(.72+.28*s)[...,None]; pel=pel-.5*(1-s)
            if (i+j)%2: c=c.transpose(1,0,2); pel=pel.T; 
            x0,y0=int(round((ox+i*S)/px)),int(round((oy+j*S)/px))                                                    # y hacia arriba en la sala; la imagen se guarda volteada al final
            a0,b0=max(0,x0),max(0,y0); a1,b1=min(w,x0+n),min(h,y0+n)
            if a1>a0 and b1>b0: im[b0:b1,a0:a1]=c[b0-y0:b1-y0,a0-x0:a1-x0]; al[b0:b1,a0:a1]=pel[b0-y0:b1-y0,a0-x0:a1-x0]
    s=np.where(im<=.0031308,im*12.92,1.055*np.clip(im,0,1)**(1/2.4)-.055); cv2.imwrite(f'{OUT}/{nom}_c.png',(s[::-1,:,::-1]*255+.5).astype('u1')); cv2.imwrite(f'{OUT}/{nom}_h.png',(np.clip(al[::-1],0,1)*255).astype('u1')); print(nom,w,h)
if __name__=='__main__':
    q=sys.argv[2:] or ['crema','naranja','alfombra']
    if 'crema' in q: ladrillo('crema',6.4,3.4,3,grieta=.45)
    if 'naranja' in q: ladrillo('naranja',2.6,3.0,8,grieta=.75)
    if 'alfombra' in q: alfombra('alfombra',6.6,5.4,.70,1.21)          # origen de la imagen: X=-0.20, Y=-0.92
