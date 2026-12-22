"""Aplana cada página exportada de Figma: un solo fondo de imagen + trazos vectoriales de color sólido + capa de texto.
Uso: python aplanar_pdf.py salida.pdf 01.pdf 02.pdf ... (PDF por frame de Figma, 1224x1584; requiere pikepdf, pypdfium2 y pillow).
Sin máscaras, degradados ni formularios anidados, para que Vista Previa, Safari y los demás visores la dibujen igual."""
import pikepdf,sys,io,re,zlib
from pikepdf import Name,Dictionary,Array,Operator
import pypdfium2 as pdfium
from PIL import Image
I=(1,0,0,1,0,0)
def mul(m,n): a,b,c,d,e,f=m;A,B,C,D,E,F=n; return (a*A+b*C,a*B+b*D,c*A+d*C,c*B+d*D,e*A+f*C+E,e*B+f*D+F)
def pt(m,x,y): return (m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5])
num=lambda v:('%.4f'%v).rstrip('0').rstrip('.') or '0'
FULL=(0,0,1224,1584)
def trivial(s):
    if str(s.S)!='/Alpha': return False
    ops=[o for o in pikepdf.parse_content_stream(s.G)]
    paint=[o for o in ops if str(o.operator) in('f','S','B','Do','sh','f*')]
    pts=[tuple(map(float,o.operands)) for o in ops if str(o.operator) in('m','l')]
    return len(paint)==1 and not any(str(o.operator)=='c' for o in ops) and pts and min(p[0] for p in pts)<=0 and min(p[1] for p in pts)<=0 and max(p[0] for p in pts)>=1224 and max(p[1] for p in pts)>=1584
def pagina(src):
    d=pikepdf.open(src);p=d.pages[0];items=[];texto=[];quita={};streams={}
    def walk(obj,res,ctm,simple,clip,key,top):
        ops=pikepdf.parse_content_stream(obj);streams[key]=(obj,ops)
        st=[];cur=dict(m=ctm,col=None,simple=simple,clip=clip);path=[];pend=None;bt=None;bxs=[]
        def box(): 
            if not bxs: return FULL
            return (min(x for x,_ in bxs)-1,min(y for _,y in bxs)-1,max(x for x,_ in bxs)+1,max(y for _,y in bxs)+1)
        for i,o in enumerate(ops):
            op=str(o.operator);a=o.operands
            if op=='q': st.append(dict(cur))
            elif op=='Q': cur=st.pop()
            elif op=='cm': cur['m']=mul(tuple(map(float,a)),cur['m'])
            elif op=='scn': cur['col']=None if any(isinstance(x,Name) for x in a) else tuple(float(x) for x in a)
            elif op in('m','l','c'):
                v=list(map(float,a));path.append(' '.join(num(x) for x in v)+' '+op);bxs+=[pt(cur['m'],v[j],v[j+1]) for j in range(0,len(v),2)]
            elif op=='h': path.append('h')
            elif op=='W': pend=box()
            elif op=='n':
                if pend: cur['clip']=pend;pend=None
                path=[];bxs=[]
            elif op in('f','f*'):
                ok=cur['simple'] and cur['clip'] is None and cur['col'] is not None and len(cur['col'])==3
                items.append(dict(ok=ok,bb=box(),key=key,i=i,s=f"q {' '.join(num(x) for x in cur['m'])} cm {' '.join(num(x) for x in cur['col'])} scn {' '.join(path)} {op} Q" if ok else ''))
            elif op in('S','B','s','b','sh'): items.append(dict(ok=False,bb=box() if op!='sh' else FULL,key=key,i=i))
            elif op=='gs':
                g=res.ExtGState[str(a[0])];s=g.get('/SMask')
                if s is not None and not isinstance(s,Name) and not trivial(s): cur['simple']=False
                if float(g.get('/ca',1))<1 or str(g.get('/BM','/Normal'))!='/Normal': cur['simple']=False
            elif op=='Do':
                x=res.XObject[str(a[0])]
                if x.Subtype=='/Form':
                    assert '/Matrix' not in x
                    if cur['simple']: walk(x,x.Resources,cur['m'],True,cur['clip'],key+(i,),False)
                    else:
                        k0=len(items);walk(x,x.Resources,cur['m'],False,cur['clip'],key+(i,),False);dentro=items[k0:];del items[k0:]
                        if dentro: bb=(min(q['bb'][0] for q in dentro),min(q['bb'][1] for q in dentro),max(q['bb'][2] for q in dentro),max(q['bb'][3] for q in dentro));items.append(dict(ok=False,bb=bb,key=key,i=i,img=any(q.get('img') for q in dentro)))
                else:
                    c=[pt(cur['m'],*q) for q in((0,0),(1,0),(0,1),(1,1))];bb=(min(x for x,_ in c),min(y for _,y in c),max(x for x,_ in c),max(y for _,y in c))
                    if cur['clip']: k=cur['clip'];bb=(max(bb[0],k[0]),max(bb[1],k[1]),min(bb[2],k[2]),min(bb[3],k[3]))
                    items.append(dict(ok=False,bb=bb,key=key,i=i,img=True))
            elif op=='BT': bt=[f"q {' '.join(num(x) for x in cur['m'])} cm BT"]
            elif op=='ET': texto.append(' '.join(bt)+' ET Q');bt=None
            elif bt is not None and op in('Tm','Tf','TJ','Tj','Td','Tc','Tw'):
                assert top; bt.append(pikepdf.unparse_content_stream([o]).decode('latin1'))
    walk(p,p.Resources,I,True,None,(),True)
    fijos=[];sube=[]
    cruza=lambda a,b:a[0]<b[2] and b[0]<a[2] and a[1]<b[3] and b[1]<a[3]
    for it in reversed(items):
        if it['ok'] and not any(cruza(it['bb'],b) for b in fijos): sube.append(it)
        else: fijos.append(it['bb'])
    sube.reverse()
    for it in sube: quita.setdefault(it['key'],set()).add(it['i'])
    for k,(obj,ops) in streams.items():
        if k in quita:
            b=pikepdf.unparse_content_stream([o for j,o in enumerate(ops) if j not in quita[k]])
            if k==(): p.Contents=d.make_stream(b)
            else: obj.write(b)
    b=io.BytesIO();d.save(b);foto=any(it.get('img') for it in items)
    return d,b.getvalue(),[it['s'] for it in sube],texto,p,foto,(len(items),len(sube))
def main(srcs,out,titulos):
    w=pikepdf.new();icc=None
    for n,src in enumerate(srcs,1):
        _d,base,vec,texto,op,foto,cnt=pagina(src)
        W,H=(3060,3960) if foto else (3400,4400)
        im=pdfium.PdfDocument(base)[0].render(scale=W/1224).to_pil().convert('RGB').resize((W,H)) if True else None
        cs=op.Resources.ColorSpace.C1
        cs=w.copy_foreign(cs) if cs.is_indirect else w.copy_foreign(op.obj.Resources).ColorSpace.C1
        if foto:
            b=io.BytesIO();im.save(b,'JPEG',quality=92,subsampling=0,optimize=True);s=pikepdf.Stream(w,b.getvalue());s.Filter=Name.DCTDecode
        else:
            s=pikepdf.Stream(w,im.tobytes())
        s.Type=Name.XObject;s.Subtype=Name.Image;s.Width=W;s.Height=H;s.BitsPerComponent=8;s.ColorSpace=cs;s.Interpolate=True
        fonts=w.copy_foreign(w.make_indirect(Dictionary()) if False else op.obj.Resources.Font) if op.obj.Resources.Font.is_indirect else Dictionary({k:w.copy_foreign(v) for k,v in op.obj.Resources.Font.items()})
        c='q 612 0 0 792 0 0 cm /Fondo Do Q\nq 0.5 0 0 0.5 0 0 cm /C1 cs\n'+'\n'.join(vec)+'\n'+'\n'.join(texto)+'\nQ'
        pg=Dictionary(Type=Name.Page,MediaBox=[0,0,612,792],Contents=w.make_stream(c.encode('latin1')),Resources=Dictionary(XObject=Dictionary(Fondo=w.make_indirect(s)),Font=fonts,ColorSpace=Dictionary(C1=cs)))
        w.pages.append(pikepdf.Page(w.make_indirect(pg)))
        print(n,'foto' if foto else 'plana','trazos/vector',cnt,len(texto))
    with w.open_outline() as o:
        for i,t in enumerate(titulos): o.root.append(pikepdf.OutlineItem(t,i))
    w.docinfo['/Title']='LIFTOFF 2027 · Brief interno';w.docinfo['/Author']='NAVE';w.Root.Lang=pikepdf.String('es-SV')
    w.save(out,compress_streams=True,object_stream_mode=pikepdf.ObjectStreamMode.generate,recompress_flate=True)
if __name__=='__main__':
    T=['Portada','Propósito','Personas','Crecimiento y Capital','Escala y Liderazgo','Charla final','El día','La bitácora','La nave y los niveles','La casa','Línea gráfica','Salva a tu nave','Cierre']
    main(sorted(sys.argv[2:]),sys.argv[1],T)
