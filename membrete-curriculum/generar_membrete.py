from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
C=dict(crema="FFF5EE",espacio="012436",ignicion="E55C41",ambar="EFA441",acero="798E91",petroleo="005A88")
rgb=lambda h:RGBColor.from_string(h)
F="Calibri"; M="Consolas"
d=Document()
s=d.sections[0]; s.page_width=Cm(21.59); s.page_height=Cm(27.94)
s.left_margin=s.right_margin=Cm(2); s.top_margin=Cm(3.4); s.bottom_margin=Cm(2.4)
s.header_distance=Cm(1.2); s.footer_distance=Cm(1)
st=d.styles["Normal"]; st.font.name=F; st.font.size=Pt(10.5); st.font.color.rgb=rgb(C["espacio"])
st.element.rPr.rFonts.set(qn("w:eastAsia"),F)
def run(p,t,size=None,bold=False,color=None,font=None,sp=None):
    r=p.add_run(t); r.bold=bold
    if size:r.font.size=Pt(size)
    if color:r.font.color.rgb=rgb(color)
    if font:
        r.font.name=font; r._r.get_or_add_rPr().rFonts.set(qn("w:eastAsia"),font)
    if sp is not None:
        e=OxmlElement("w:spacing"); e.set(qn("w:val"),str(sp)); r._r.get_or_add_rPr().append(e)
    return r
def border(p,side,color,sz=8,space=4):
    pPr=p._p.get_or_add_pPr(); b=OxmlElement("w:pBdr"); e=OxmlElement("w:"+side)
    for k,v in dict(val="single",sz=str(sz),space=str(space),color=color).items(): e.set(qn("w:"+k),v)
    b.append(e); pPr.append(b)
def sp(p,b=0,a=0): p.paragraph_format.space_before=Pt(b); p.paragraph_format.space_after=Pt(a)
# header
h=s.header; p=h.paragraphs[0]; sp(p)
p.paragraph_format.tab_stops.add_tab_stop(Cm(17.59),alignment=2)
run(p,"NΛVE",22,True,C["espacio"],sp=60); run(p,"  SYSTEMS",10,True,C["petroleo"],sp=80)
run(p,"\t\t· · · · · · · ·",12,True,C["ambar"],M)
p2=h.add_paragraph(); sp(p2,0,0); border(p2,"bottom",C["acero"],6,2)
run(p2,"Curriculum vitae",8.5,False,C["acero"],M)
# footer
f=s.footer; p=f.paragraphs[0]; sp(p); border(p,"top",C["acero"],6,6)
p.paragraph_format.tab_stops.add_tab_stop(Cm(17.59),alignment=2)
run(p,"nave.company",8.5,False,C["petroleo"],M)
run(p,"  ·  [correo@nave.company]  ·  [+503 0000 0000]",8.5,False,C["acero"],M)
# body
def title(t):
    p=d.add_paragraph(); sp(p,12,4); border(p,"bottom",C["ignicion"],8,2)
    run(p,t.upper(),10,True,C["espacio"],sp=40)
def line(l,r,bold=True):
    p=d.add_paragraph(); sp(p,4,0); p.paragraph_format.tab_stops.add_tab_stop(Cm(17.59),alignment=2)
    run(p,l,11,bold); run(p,"\t"+r,9,False,C["acero"],M)
def sub(t):
    p=d.add_paragraph(); sp(p,0,2); run(p,t,10,False,C["petroleo"])
def bullet(t):
    p=d.add_paragraph(style="List Bullet"); sp(p,0,1); run(p,t,10.5)
p=d.add_paragraph(); sp(p,0,0); run(p,"[Nombre y apellido]",26,True,C["espacio"])
p=d.add_paragraph(); sp(p,0,2); run(p,"[Cargo o perfil profesional]",13,False,C["ignicion"])
p=d.add_paragraph(); sp(p,0,6); run(p,"[correo]  ·  [teléfono]  ·  [ciudad, país]  ·  [LinkedIn o portafolio]",9,False,C["acero"],M)
title("Perfil")
p=d.add_paragraph(); sp(p,2,0); run(p,"[Dos o tres líneas: quién eres, qué haces y qué valor aportas. Escribe en primera persona implícita, con verbos de acción.]")
title("Experiencia")
for _ in range(2):
    line("[Cargo]  ·  [Empresa]","[MM/AAAA – MM/AAAA]"); sub("[Ciudad, país]")
    bullet("[Logro o responsabilidad con resultado medible]"); bullet("[Logro o responsabilidad con resultado medible]")
title("Educación")
line("[Título o programa]  ·  [Institución]","[AAAA – AAAA]")
title("Habilidades")
p=d.add_paragraph(); sp(p,2,0); run(p,"[Habilidad 1]  ·  [Habilidad 2]  ·  [Habilidad 3]  ·  [Habilidad 4]  ·  [Habilidad 5]")
title("Idiomas y certificaciones")
p=d.add_paragraph(); sp(p,2,0); run(p,"[Idioma — nivel]  ·  [Certificación — año]")
d.save("/mnt/project-files/membrete-curriculum/NAVE_Membrete_Curriculum.docx")
