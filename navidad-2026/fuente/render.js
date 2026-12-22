// node render.js salida.mp4            -> loop completo (20 s, 30 fps)
// node render.js --fotos carpeta 0 .25 -> cuadros sueltos
const fs=require('fs'),path=require('path'),{spawn}=require('child_process'),{chromium}=require('playwright');
const FPS=30,SEG=20,N=FPS*SEG,a=process.argv.slice(2);
(async()=>{const b=await chromium.launch(),pg=await b.newPage();pg.on('pageerror',e=>console.error(e));
await pg.goto('file://'+path.join(__dirname,'escena.html'));
await pg.evaluate(([t,l])=>init(t,l),[JSON.parse(fs.readFileSync(__dirname+'/trazos.json')),fs.readFileSync(__dirname+'/logo_crema.svg','utf8')]);
const f=async p=>Buffer.from((await pg.evaluate(p=>frame(p),p)).split(',')[1],'base64');
if(a[0]=='--fotos'){for(const p of a.slice(2))fs.writeFileSync(path.join(a[1],`f_${p}.jpg`),await f(+p))}
else{const ff=spawn('ffmpeg',['-v','error','-y','-f','image2pipe','-c:v','mjpeg','-r',FPS,'-i','-','-vf','scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p','-c:v','libx264','-preset','medium','-crf','16','-tune','animation','-g','30','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-movflags','+faststart',a[0]],{stdio:['pipe','inherit','inherit']});
for(let i=0;i<N;i++)if(!ff.stdin.write(await f(i/N)))await new Promise(r=>ff.stdin.once('drain',r));
ff.stdin.end();await new Promise(r=>ff.on('close',r))}
await b.close()})();
