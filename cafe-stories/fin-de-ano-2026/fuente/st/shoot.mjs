// node shoot.mjs <pieza> [t1,t2,...]  -> cuadros PNG con alfa en $OV/$SLOT/
// NM = carpeta donde esta instalado playwright-core, OV = carpeta temporal de cuadros
import fs from 'fs';import path from 'path';import os from 'os';import {createRequire} from 'module';import {pathToFileURL} from 'url';
const {chromium}=createRequire(process.env.NM?path.join(process.env.NM,'x.js'):import.meta.url)('playwright-core');
const [,,name,ts]=process.argv,dir=path.resolve(process.env.OV||'ov',process.env.SLOT||'cur');fs.mkdirSync(dir,{recursive:true}); // carpeta fija: se sobrescribe, no crece
const exe=os.homedir()+'/Library/Caches/ms-playwright/chromium_headless_shell-1259/chrome-headless-shell-mac-arm64/chrome-headless-shell';
const b=await chromium.launch({executablePath:exe,args:['--force-color-profile=srgb','--allow-file-access-from-files','--font-render-hinting=none']});
const mk=async()=>{const p=await b.newPage({viewport:{width:1080,height:1920},deviceScaleFactor:1});p.on('pageerror',e=>{console.error('ERR',e.message);process.exitCode=1});await p.goto(pathToFileURL(path.resolve(name+'.html')).href);await p.evaluate(()=>document.fonts.ready.then(()=>Promise.all([...document.fonts].map(f=>f.load()))));
 const c=await p.context().newCDPSession(p);await c.send('Emulation.setDefaultBackgroundColorOverride',{color:{r:0,g:0,b:0,a:0}});return{p,c}};
const w0=await mk();const DUR=await w0.p.evaluate(()=>window.DUR),N=Math.round(DUR*30);
const fr=ts?ts.split(',').map(t=>Math.round(+t*30)):[...Array(N).keys()];
const map={};let last=null,todo=[];
// estado repetido = mismo cuadro
for(const f of fr){const k=await w0.p.evaluate(f=>{seek(f/30);return document.body.innerHTML.length+'|'+(window.KEY?window.KEY(f/30):f)},f);if(k===last&&!ts)map[f]=todo.at(-1);else{todo.push(f);map[f]=f;last=k}}
const W=ts?1:Math.min(3,todo.length);const ps=[w0];while(ps.length<W)ps.push(await mk());let i=0;
await Promise.all(ps.map(async({p,c})=>{while(i<todo.length){const f=todo[i++];await p.evaluate(f=>seek(f/30),f);const r=await c.send('Page.captureScreenshot',{format:'png',optimizeForSpeed:true,captureBeyondViewport:false});fs.writeFileSync(`${dir}/${String(f).padStart(4,'0')}.png`,Buffer.from(r.data,'base64'))}}));
fs.writeFileSync(dir+'/map.json',JSON.stringify({name,dur:DUR,map}));await b.close();console.log(name,DUR+'s',fr.length,'cuadros,',todo.length,'capturas');
