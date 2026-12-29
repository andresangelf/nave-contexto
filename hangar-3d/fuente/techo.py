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
# recepcion detras de la puerta de vidrio
Mrec=mat('ladrillo calido','e9b04a',.8,em='e9a63c',es=num('rec',.55)); Mpr=mat('piso recepcion','d8b98c',.4); w_=Vector((-u.y,u.x)); w_=w_ if w_.dot(Vector((-3,4.7))-p)<0 else -w_
r0,r1=p-u*1.2,q+u*1.6; prisma('piso rec',[r0+w_*.02,r1+w_*.02,r1+w_*3,r0+w_*3],-.02,-.002,Mpr); prisma('muro rec',[r0+w_*3,r1+w_*3,r1+w_*3.1,r0+w_*3.1],0,3.2,Mrec); prisma('muro rec2',[r0,r0-u*.1,r0-u*.1+w_*3,r0+w_*3],0,3.2,Mrec); prisma('muro rec3',[r1,r1+u*.1,r1+u*.1+w_*3,r1+w_*3],0,3.2,Mrec); prisma('techo rec',[r0+w_*.1,r1+w_*.1,r1+w_*3.1,r0+w_*3.1],3.2,3.25,Mbla)
c0=p+u*.1+w_*1.9; prisma('mostrador',[c0,c0+u*1.5,c0+u*1.5+w_*.5,c0+w_*.5],0,1.02,mat('mostrador','d8431f',.4)); m_=(r0+r1)/2+w_*1.5; area((m_.x,m_.y,3.0),(m_.x,m_.y,0),1.4,num('wrec',70),(1,.80,.50))
# relleno suave
area((-3.4,3.0,2.62),(-3.4,3.0,0),3.6,num('wrel',46),(1,.95,.90)); area((-3.4,6.9,2.50),(-3.4,6.6,0),2.2,num('wrel2',18),(.95,.97,1))
