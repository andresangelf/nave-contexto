# Une lo que deja exportar.py (glb, textura de luz y datos) en visor/datos/<id>.js, que el navegador puede abrir desde una carpeta local
import sys,json,base64,numpy as np,cv2
ID,TMP,DEST=sys.argv[1:4]; J=json.load(open(f'{TMP}/{ID}.json')); b64=lambda b: base64.b64encode(b).decode(); out={'poligono':J['poligono'],'corte':J['corte'],'luz':{}}
for n in J['texturas']:
    a=np.load(f'{TMP}/{ID}_{n}.npy').astype('f4')[::-1]; a=np.nan_to_num(np.clip(a,0,50)); lum=a.max(2); esc=float(np.percentile(lum[lum>0],99.7))
    x=np.clip(a/esc,0,1); x=np.where(x<=.0031308,x*12.92,1.055*np.power(np.maximum(x,1e-8),1/2.4)-.055); im=(x[...,::-1]*255+.5).astype('u1')
    im=cv2.fastNlMeansDenoisingColored(im,None,2.2,3,5,13)                    # quita el grano que deja el horneado
    ok,j=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,88]); out['luz'][n]={'escala':esc,'img':'data:image/jpeg;base64,'+b64(j.tobytes())}; print(ID,n,'escala',round(esc,2),'MB',round(len(j)/1e6,2))
    cv2.imwrite(f'{TMP}/{ID}_{n}_ver.jpg',cv2.resize(im,(1000,1000),interpolation=cv2.INTER_AREA))
out['glb']=b64(open(f'{TMP}/{ID}.glb','rb').read()); open(f'{DEST}/{ID}.js','w').write('NAVE_LISTO('+json.dumps(ID)+','+json.dumps(out)+')')
