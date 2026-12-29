# techo, viga, tragaluz, recepcion y luces del Hangar: solo para las vistas a la altura de los ojos (lo ejecuta hangar.py)
def madera():
    M=bpy.data.materials.new('madera'); M.use_nodes=True; nt=M.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); br=nt.nodes.new('ShaderNodeTexBrick')
    for k,v in(('Scale',1.),('Brick Width',2.3),('Row Height',.085),('Mortar Size',.0032),('Mortar Smooth',.1),('Bias',-.1)): br.inputs[k].default_value=v
    br.offset=.37; br.inputs['Color1'].default_value=(*lin('8f6a3a'),1); br.inputs['Color2'].default_value=(*lin('c49a5a'),1); br.inputs['Mortar'].default_value=(*lin('24130a'),1); nt.links.new(tc.outputs['Object'],br.inputs['Vector'])
    mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.6,34,1); no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.; no.inputs['Detail'].default_value=6; nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],no.inputs['Vector'])
    ra=nt.nodes.new('ShaderNodeValToRGB'); ra.color_ramp.elements[0].position=.32; ra.color_ramp.elements[0].color=(.55,.50,.46,1); ra.color_ramp.elements[1].position=.66; ra.color_ramp.elements[1].color=(1.12,1.08,1.02,1); nt.links.new(no.outputs['Fac'],ra.inputs[0])
    mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1.; nt.links.new(br.outputs['Color'],mx.inputs[6]); nt.links.new(ra.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],b.inputs['Base Color'])
    bm=nt.nodes.new('ShaderNodeBump'); bm.inputs['Strength'].default_value=.5; bm.inputs['Distance'].default_value=.004; bm.invert=True; nt.links.new(br.outputs['Fac'],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); b.inputs['Roughness'].default_value=.30; b.inputs['Coat Weight'].default_value=.25; b.inputs['Coat Roughness'].default_value=.12; return M
tq=lambda y:H0+PEND*y; yv0,yv1=YV
def plano_(n_,v,m): return obj(n_,mesh(n_,v,[(3,2,1,0)]),m)
plano_('techo madera',[(-8.4,-.05,tq(-.05)),(3.4,-.05,tq(-.05)),(3.4,yv0,tq(yv0)),(-8.4,yv0,tq(yv0))],madera())
caja('viga',-7.6,0,yv0,yv1,HV,HN,Mpar); caja('sobre viga',-8.4,0,yv0,yv0+.06,HN,tq(yv0)+.05,Mpar)
tx0,tx1,ty0,ty1=-3.80,-1.65,6.62,7.92; Mtec=mat('techo plano','1c2846',.5,bump=(7,.08,.01))
for a_ in((-7.2,tx0,yv1,8.4),(tx1,.1,yv1,8.4),(tx0,tx1,yv1,ty0),(tx0,tx1,ty1,8.4)): caja('techo plano',a_[0],a_[1],a_[2],a_[3],HN,HN+.04,Mtec)
for a_ in((tx0-.02,tx0,ty0,ty1),(tx1,tx1+.02,ty0,ty1),(tx0,tx1,ty0-.02,ty0),(tx0,tx1,ty1,ty1+.02)): caja('canto',a_[0],a_[1],a_[2],a_[3],HN-.012,HN+.16,Mbla)
plano_('tragaluz',[(tx0,ty0,HN+.15),(tx1,ty0,HN+.15),(tx1,ty1,HN+.15),(tx0,ty1,HN+.15)],luz_mat('dia','f4f7ff',num('dia',5.)))
area(((tx0+tx1)/2,(ty0+ty1)/2,HN+.10),((tx0+tx1)/2-.4,(ty0+ty1)/2-1.2,0),2.0,num('wdia',120),(.90,.95,1),1.2)
Mlam=luz_mat('lampara','fff3e0',num('lam',7.))
for x_ in(-.95,-3.17,-5.40):
    for y_ in(1.10,3.08,4.72):
        z_=tq(y_); o_=torno('aro',[(0,-.004),(.092,-.004),(.112,-.006),(.116,0)],Mbla,48,(x_,y_,z_)); o_.rotation_euler[0]=math.atan(PEND); o_=torno('luz',[(0,-.0065),(.090,-.0065)],Mlam,48,(x_,y_,z_)); o_.rotation_euler[0]=math.atan(PEND)
        area((x_,y_,z_-.02),(x_,y_,0),.18,num('wlam',13),(1,.93,.82))
for x_,y_ in((-5.4,6.2),(-5.4,7.6),(-.8,6.2)): torno('luz',[(0,-.006),(.095,-.006),(.112,-.004),(.115,0)],Mlam,48,(x_,y_,HN)); area((x_,y_,HN-.03),(x_,y_,0),.18,num('wlam',13),(1,.93,.82))
# claridad que entra por el vidrio de arriba del letrero
plano_('claridad',[(3.3,-.2,2.2),(3.3,6,2.2),(3.3,6,3.6),(3.3,-.2,3.6)],luz_mat('cl','e9e4f2',num('cl',1.6))); area((1.6,2.6,2.62),(-1.2,2.4,3.4),2.6,num('wcl',26),(.80,.86,1),.5)
# recepcion detras de la entrada: ladrillo amarillo, mostrador rojo y piso claro, como en la foto. No es una medida, solo lo que se alcanza a ver
w_=Vector((-u.y,u.x)); w_=w_ if w_.dot(Vector((-3,4.7))-p)<0 else -w_
R_=lambda s_,t_: p+u*s_+w_*t_
def ladrillo(n_,d):
    M=mat(n_,'e8b24c',.6); nt=M.node_tree; b=nt.nodes['Principled BSDF']; tc=nt.nodes.new('ShaderNodeTexCoord'); dp=nt.nodes.new('ShaderNodeVectorMath'); dp.operation='DOT_PRODUCT'; dp.inputs[1].default_value=(d.x,d.y,0); se=nt.nodes.new('ShaderNodeSeparateXYZ'); co_=nt.nodes.new('ShaderNodeCombineXYZ'); br=nt.nodes.new('ShaderNodeTexBrick')
    for k,v in(('Scale',1.),('Brick Width',.40),('Row Height',.20),('Mortar Size',.006),('Mortar Smooth',.2)): br.inputs[k].default_value=v
    br.inputs['Color1'].default_value=(*lin('e6ae48'),1); br.inputs['Color2'].default_value=(*lin('edbb5c'),1); br.inputs['Mortar'].default_value=(*lin('c98f35'),1)
    nt.links.new(tc.outputs['Object'],dp.inputs[0]); nt.links.new(tc.outputs['Object'],se.inputs[0]); nt.links.new(dp.outputs['Value'],co_.inputs[0]); nt.links.new(se.outputs['Z'],co_.inputs[1]); nt.links.new(co_.outputs[0],br.inputs['Vector']); nt.links.new(br.outputs['Color'],b.inputs['Base Color'])
    bm=nt.nodes.new('ShaderNodeBump'); bm.invert=True; bm.inputs['Strength'].default_value=.4; bm.inputs['Distance'].default_value=.006; nt.links.new(br.outputs['Fac'],bm.inputs['Height']); nt.links.new(bm.outputs[0],b.inputs['Normal']); return M
LU,LW=ladrillo('ladrillo u',u),ladrillo('ladrillo w',w_); Mpr=mat('piso recepcion','dcc3a0',.35)
prisma('piso rec',[R_(0,.02),R_(9,.02),R_(9,4.2),R_(0,4.2)],-.02,-.002,Mpr); prisma('muro rec',[R_(0,4.2),R_(9,4.2),R_(9,4.3),R_(0,4.3)],0,3.0,LU); prisma('muro rec2',[R_(9,.0),R_(9.1,.0),R_(9.1,4.3),R_(9,4.3)],0,3.0,LW); prisma('muro rec3',[R_(0,.13),R_(0,4.3),R_(-.1,4.3),R_(-.1,.13)],0,3.0,LW); prisma('techo rec',[R_(0,.13),R_(9,.13),R_(9,4.3),R_(0,4.3)],3.0,3.05,Mbla)
prisma('mostrador',[R_(2.75,1.5),R_(4.9,1.5),R_(4.9,2.05),R_(2.75,2.05)],.06,1.0,mat('mostrador','cf3a22',.35)); prisma('cubierta',[R_(2.72,1.47),R_(4.93,1.47),R_(4.93,2.08),R_(2.72,2.08)],1.0,1.035,Mbla); prisma('zocalo',[R_(2.80,1.55),R_(4.85,1.55),R_(4.85,2.0),R_(2.80,2.0)],0,.06,Mneg2)
m_=R_(4.6,2.3); area((m_.x,m_.y,2.95),(m_.x,m_.y,0),3.4,num('wrec',330),(1,.86,.64),6.)
if VISTA=='fondo':                            # el techo plano del fondo recibe el rebote del tragaluz
    l_=area((-3.3,6.6,.95),(-3.3,6.6,3),2.6,num('wcielo',26),(.86,.93,1)); l_.visible_glossy=False
    rc=bpy.data.collections.new('solo techo'); [rc.objects.link(o_) for o_ in sc.collection.objects if o_.name.startswith('techo plano') or o_.name.startswith('canto')]; l_.light_linking.receiver_collection=rc
# relleno suave
area((-3.4,3.0,2.62),(-3.4,3.0,0),3.6,num('wrel',46),(1,.95,.90)); area((-3.4,6.9,2.50),(-3.4,6.6,0),2.2,num('wrel2',18),(.95,.97,1))
