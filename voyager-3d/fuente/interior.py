# techo de madera, cortinas, aire acondicionado, lamparas y luces: solo para las vistas a la altura de los ojos (lo ejecuta voyager.py)
bg.inputs[1].default_value=.0; yt=lambda x: crema(x)
def plano_(nm,v,m): return obj(nm,mesh(nm,v,[(0,1,2,3)]),m)
plano_('techo',[(PN-.05,-AL-.05,cielo(PN-.05)),(PN-.05,A1+.2,cielo(PN-.05)),(LX+.05,A1+.2,cielo(LX+.05)),(LX+.05,-AL-.05,cielo(LX+.05))],Mmad)
def moldura(p,q,g=.022):                                               # moldura oscura entre muro y techo
    d=(Vector(q)-Vector(p)); L_=d.length; u=d/L_; o=Vector((-u.y,u.x))*g; v=[]
    for a in(Vector(p),Vector(q)):
        for s in(0,1): x=a+o*s; v+=[(x.x,x.y,cielo(max(a.x,PN))-TR),(x.x,x.y,cielo(max(a.x,PN))+.01)]
    obj('moldura',mesh('moldura',v,[(2,6,7,3),(0,4,6,2),(0,2,3,1),(4,5,7,6)]),Mmol)
for i in range(n_): moldura(SALA[i],SALA[(i+1)%n_])
# cortinas grises de dos hojas en su barra
Mcor=mat('cortina',OP.get('cor','6f686d'),.62,bump=(1300,.18,.0008),spec=.35); zb=2.74; xb=LX-.10
def cortina(y0,y1,z0a,z0b,sem,ojales):
    r=random.Random(sem); n=int((y1-y0)/.006); m=46; v=[]; fa=r.uniform(0,6); amp=[r.uniform(.6,1.25) for _ in range(ojales+2)]
    for j in range(m+1):
        t=j/m
        for i in range(n+1):
            s=i/n; fase=s*ojales*math.pi+fa; a=amp[min(int(s*ojales),ojales)]*(1-s*ojales%1)+amp[min(int(s*ojales)+1,ojales+1)]*(s*ojales%1); y=y0+(y1-y0)*s+.016*t*math.sin(s*9+fa)+(.5-s)*.05*math.sin(t*2.2)
            x=xb+(.030+.012*t)*a*math.sin(fase+.35*t*math.sin(s*7+sem))+.006*math.sin(s*40+t*5+sem)*t; z=zb+.035-(zb+.035-(z0a+(z0b-z0a)*s)-.010*math.sin(s*5+sem))*t; v.append((x,y,z))
    f=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(m) for i in range(n)]; obj('cortina',mesh('cortina',v,f,True),Mcor)
    for k in range(ojales): yy=y0+(y1-y0)*(k+.5)/ojales; o=torno('ojal',[(.021,-.0015),(.032,-.0015),(.033,.0),(.032,.0015),(.021,.0015),(.021,-.0015)],Mpla,28,(xb+.004*(-1)**k,yy,zb)); o.rotation_euler=(math.pi/2,0,.5*(-1)**k)
cortina(1.50,2.76,.66,.60,2,8); cortina(2.70,3.84,.50,.47,5,7); tubo('barra',[(xb,1.44,zb),(xb,3.90,zb)],.0125,Mneg)
for y in(1.44,3.90): torno('remate',[(0,-.03),(.022,-.02),(.026,0),(.022,.02),(0,.03)],Mneg,24,(xb,y,zb)).rotation_euler=(math.pi/2,0,0)
for y in(1.52,3.82): tubo('mensula',[(xb,y,zb),(LX,y,zb)],.007,Mneg)
plano_('ventana',[(LX-.004,1.53,.80),(LX-.004,3.80,.80),(LX-.004,3.80,2.70),(LX-.004,1.53,2.70)],luz_mat('dia','dfe9ff',num('dia',7)))
# aire acondicionado
ac=[caja('ac',LX-.205,LX,1.66,2.50,2.755,3.03,Mblt,.028),caja('ac rej',LX-.208,LX-.17,1.70,2.46,2.752,2.775,mat('rejilla','c9c9c6',.5),.004),caja('ac linea',LX-.2065,LX-.2,1.68,2.48,2.838,2.841,mat('linea','bdbdb8',.5))]
# lamparas lineales colgadas y detector
Mlam=luz_mat('lampara','fff1de',num('lam',5.))
def lampara(x0,x1,y,z):
    pol=[(-.035,.030),(.035,.030),(.026,-.012),(-.026,-.012)]; v=[(x,y+a,z+b) for x in(x0,x1) for a,b in pol]; obj('lampara',mesh('l',v,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)]),Mblt); plano_('difusor',[(x0+.05,y-.0235,z-.0128),(x0+.05,y+.0235,z-.0128),(x1-.05,y+.0235,z-.0128),(x1-.05,y-.0235,z-.0128)],Mlam)
    for s in(-1,1): plano_('difusor lado',[(x0+.05,y+s*.0268,z-.010),(x1-.05,y+s*.0268,z-.010),(x1-.05,y+s*.0345,z+.024),(x0+.05,y+s*.0345,z+.024)][::s],Mlam)
    for x in(x0+.10,x1-.10): tubo('cable',[(x,y,z+.03),(x,y,cielo(x))],.0022,Mneg2)
    area(((x0+x1)/2,y,z-.03),((x0+x1)/2,y,0),x1-x0-.1,num('wlam',42),(1,.94,.85),.05); area(((x0+x1)/2,y,z+.05),((x0+x1)/2,y,4),x1-x0-.1,num('wsub',15),(1,.93,.83),.05)
lampara(2.02,3.24,1.70,2.655); lampara(4.44,5.66,1.72,2.66); torno('detector',[(0,-.045),(.03,-.045),(.062,-.035),(.068,-.012),(.068,0)],Mblt,40,(3.87,1.66,cielo(3.87)))
# focos cilindricos que banan los muros de la TV y de la ventana
for x,y,hx in((1.50,.86,0),(1.46,2.42,0),(5.05,.84,LX),(5.08,2.62,LX)):
    z=cielo(x); q=torno('foco',[(0,-.145),(.026,-.145),(.028,-.150),(.031,-.150),(.031,-.03),(.031,0)],Mneg,28,(x,y,z)); torno('luz',[(0,-.1465),(.0255,-.1465)],luz_mat('foco luz','ffe2b0',num('flu',9)),24,(x,y,z)); foco((x,y,z-.17),(hx,y,1.55 if hx else 1.75),num('lavav',85) if hx else num('lava',55),(1,.84,.62),72,.75,.02)
# relleno suave que hace las veces del rebote
area((3.0,1.75,2.72),(3.0,1.75,0),2.4,num('wrel',44),(1,.96,.91)); area((.62,-.42,2.55),(.62,-.42,0),.7,num('went',13),(1,.93,.84))
