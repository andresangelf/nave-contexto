# luz de la vista desde arriba: fondo transparente, sombra suave en el piso y los focos que banan el muro de la TV (la ejecuta voyager.py)
sc.render.film_transparent=True; bg.inputs[0].default_value=(.94,.96,1,1); bg.inputs[1].default_value=num('amb',.42)
me=mesh('sombra',[(-40,-40,-.191),(40,-40,-.191),(40,40,-.191),(-40,40,-.191)],[(0,1,2,3)]); o=obj('sombra',me,mat('s','ffffff',1)); o.is_shadow_catcher=True
area((3.0,1.6,8.5),(3.0,1.6,0),5.5,num('cenital',400),(1,.97,.93)); area((9.5,-7.0,9.0),(3.0,1.8,.5),3.0,num('llave',1050),(1,.94,.86)); area((-3.0,-8,7),(2.5,2.0,.5),4,num('rell',300),(.90,.94,1))
for y in(.98,2.55): foco((.95,y,2.72),(.0,y,1.75),num('lava',16),(1,.88,.70),78)
