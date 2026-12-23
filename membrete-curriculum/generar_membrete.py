from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
C=dict(crema="FFF5EE",espacio="012436",ignicion="E55C41",ambar="EFA441",acero="798E91",petroleo="005A88")
rgb=lambda h:RGBColor.from_string(h)
F="Standerd Medium"; M="Lenia Mono"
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
    if not font: font="Standerd" if bold else "Standerd Medium"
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
from docx.opc.part import Part
from docx.opc.packuri import PackURI
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from lxml import etree
def add_svg(r,hpart):
    blob=open("/tmp/mk/logo/logo_clean.svg","rb").read()
    part=Part(PackURI("/word/media/nave_systems_logo.svg"),"image/svg+xml",blob,hpart.package)
    rid=hpart.relate_to(part,RT.IMAGE)
    blip=r._r.xpath(".//a:blip")[0]
    ext=etree.fromstring('<a:extLst xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><a:ext uri="{96DAC541-7B7A-43D3-8B79-37D633B846F1}"><asvg:svgBlip xmlns:asvg="http://schemas.microsoft.com/office/drawing/2016/SVG/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" r:embed="%s"/></a:ext></a:extLst>'%rid)
    blip.append(ext)
# header
h=s.header; p=h.paragraphs[0]; sp(p)
p.paragraph_format.tab_stops.add_tab_stop(Cm(17.59),alignment=2)
r=p.add_run(); r.add_picture("/tmp/mk/logo/logo.png",width=Cm(5.6))
add_svg(r,h.part)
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
ft=d.part.part_related_by(RT.FONT_TABLE); root=etree.fromstring(ft.blob)
W="http://schemas.openxmlformats.org/wordprocessingml/2006/main"
for n,a in (("Standerd","Calibri"),("Standerd Medium","Calibri"),("Lenia Mono","Consolas")):
    e=etree.SubElement(root,"{%s}font"%W); e.set("{%s}name"%W,n)
    al=etree.SubElement(e,"{%s}altName"%W); al.set("{%s}val"%W,a)
    etree.SubElement(e,"{%s}charset"%W).set("{%s}val"%W,"00")
    etree.SubElement(e,"{%s}family"%W).set("{%s}val"%W,"modern" if n=="Lenia Mono" else "swiss")
import uuid
def odttf(path):
    g=uuid.uuid4(); key=bytes.fromhex(g.hex)[::-1]
    b=bytearray(open(path,"rb").read())
    for i in range(32): b[i]^=key[i%16]
    return bytes(b),"{%s}"%str(g).upper()
RNS="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
EMB=[("Standerd Medium","embedRegular","/tmp/mk/emb_StanderdMedium_Regular.ttf"),("Standerd","embedBold","/tmp/mk/emb_Standerd_Bold.ttf"),("Lenia Mono","embedRegular","/tmp/mk/emb_LeniaMono_Regular.ttf"),("Lenia Mono","embedBold","/tmp/mk/emb_LeniaMono_Bold.ttf")]
fonts={f.get("{%s}name"%W):f for f in root}
for i,(n,tag,path) in enumerate(EMB,1):
    blob,key=odttf(path)
    part=Part(PackURI("/word/fonts/font%d.odttf"%i),"application/vnd.openxmlformats-officedocument.obfuscatedFont",blob,d.part.package)
    rid=ft.relate_to(part,"http://schemas.openxmlformats.org/officeDocument/2006/relationships/font")
    e=etree.SubElement(fonts[n],"{%s}%s"%(W,tag)); e.set("{%s}id"%RNS,rid); e.set("{%s}fontKey"%W,key)
se=d.settings.element
etree.SubElement(se,"{%s}embedTrueTypeFonts"%W)
# schema order: embedTrueTypeFonts must come early in settings
se.remove(se[-1]); e2=etree.Element("{%s}embedTrueTypeFonts"%W)
z=se.find("{%s}zoom"%W); (z.addnext(e2) if z is not None else se.insert(0,e2))
ft._blob=etree.tostring(root,xml_declaration=True,encoding="UTF-8",standalone=True)
d.save("/mnt/project-files/membrete-curriculum/NAVE_Membrete_Curriculum.docx")
