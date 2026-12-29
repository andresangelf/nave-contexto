# Hace los renders y los datos del visor, uno por uno. Lo que ya existe se salta; para rehacerlo, borralo o usa rehacer=1.
# Uso: python hacer.py renders|visor [ids...] [tex=2560 s=16 ancho=1600 rehacer=1]     ids: atlantis_reunion, hangar_coctel...
# Necesita: python con bpy (pip install bpy), numpy, opencv y shapely. Antes, una vez: salas/preparar.sh
import sys,os,json,subprocess,time
AQ=os.path.dirname(os.path.abspath(__file__)); RAIZ=os.path.dirname(AQ); TMP=os.environ.get('TMP3D','/tmp/salas3d'); os.makedirs(TMP,exist_ok=True)
OP=dict(a.split('=') for a in sys.argv[2:] if '=' in a); IDS=[a for a in sys.argv[2:] if '=' not in a]; rehacer=OP.get('rehacer')=='1'
S=json.load(open(AQ+'/salas/salas.json')); SALA=AQ+'/salas/sala.py'; HANGAR=os.path.join(os.path.dirname(RAIZ),'hangar-3d','fuente','hangar.py')
LUGAR={'alto':'desde_arriba','entrada':'desde_la_entrada','fondo':'desde_el_fondo'}
def corre(*a):
    r=subprocess.run([sys.executable,'-W','ignore',*map(str,a)],capture_output=True,text=True)
    if r.returncode or 'Traceback' in r.stdout+r.stderr: print((r.stdout+r.stderr)[-1500:],flush=True); return False
    return True
def avisa(q,t,ok): print(q,'listo' if ok else 'FALLO',round(time.time()-t),'s',flush=True)
if sys.argv[1]=='renders':
    W=int(OP.get('ancho',1600)); MU=OP.get('s',14); trab=[(k,d,v) for v in LUGAR for k in S for d in S[k]['dist']]
    for k,d,v in trab:
        n=S[k]['nombre']; fin=f'{RAIZ}/renders/{n}/{n}_{d}_{LUGAR[v]}.jpg'
        if (IDS and f'{k}_{d}' not in IDS and k not in IDS) or (os.path.exists(fin) and not rehacer): continue
        t=time.time(); os.makedirs(os.path.dirname(fin),exist_ok=True); png=f'{TMP}/r_{k}_{d}_{v}.png'; e=-.1 if k=='garage' and v!='alto' else .35 if v!='alto' else .2
        ok=corre(SALA,'--',k,d,v,png,f'w={W}',f'h={round(W*(.8 if v=="alto" else 2/3))}',f's={MU}','th=.06',f'dec={.25 if v=="alto" else .4}',f'e={e}')
        ok=ok and (corre(AQ+'/salas/fondo.py',png,fin,'FFF5EE') if v=='alto' else corre(AQ+'/salas/brillo.py',png,fin,'0,0,0,0')); avisa(fin.split('/')[-1],t,ok)
else:
    trab={f'{k}_{d}':(SALA,k,d,'entrada','x.png','dec=.03') for k in S for d in S[k]['dist']}; trab.update({f'hangar_{d}':(HANGAR,d,'fondo','x.png','dec=.05') for d in('coctel','auditorio','escuela')})
    for i,(g,*a) in trab.items():
        k=i.split('_')[0]; fin=f'{RAIZ}/visor/datos/{i}.js'
        if (IDS and i not in IDS and k not in IDS) or (os.path.exists(fin) and not rehacer): continue
        t=time.time(); avisa(i,t,corre(AQ+'/exportar.py','--',i,g,TMP,f'tex={OP.get("tex",2560)}',f's={OP.get("s",16)}',f'tmp={TMP}','--',*a) and corre(AQ+'/empacar.py',i,TMP,RAIZ+'/visor/datos'))
