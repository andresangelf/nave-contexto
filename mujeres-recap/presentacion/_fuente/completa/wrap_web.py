import base64, glob, re
B = lambda b: base64.b64encode(b).decode()
tpl = open('/tmp/build/template.html').read()
fonts = re.findall(r'@font-face\{.*?\}(?=\n)', tpl)
fonts = '\n'.join(fonts)
fi = {
 '{{FONT_INTER_LATIN}}': B(open('/tmp/fonts/NGSwv5HMAFg6IuGlBNMjxLsH8ahuQ2e8.woff2','rb').read()),
 '{{FONT_INTER_EXT}}': B(open('/tmp/fonts/NGSwv5HMAFg6IuGlBNMjxLsJ8ahuQ2e8Smg.woff2','rb').read()),
 '{{FONT_MONO}}': B(open('/tmp/fonts/tDbv2o-flEEny0FZhsfKu5WU4zr3E_BX0PnT8RD8yKwBNntkaToggR7BYRbKPxDcwgknk-4.woff2','rb').read()),
}
for k, v in fi.items(): fonts = fonts.replace(k, v)
logo = open('/tmp/build/assets/logo.svg').read()
mir = ''
cec = ''
dor = sorted(glob.glob('/tmp/merge/dj/*.jpg'))
dimgs = ''.join(f'<img class="ds" data-i="{i}" src="d/{i+1:02d}.jpg" alt="Lámina {i+1}">' for i, f in enumerate(dor))
aud = ''
vid = ''

html = f'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Recap 2026 · Presentación completa · NAVE Café</title>
<style>
{fonts}
:root{{--espacio:#012436;--crema:#FFF5EE;--ambar:#EFA441;--ignicion:#E55C41;--senal:#0067DE;--ease:cubic-bezier(.2,.75,.15,1)}}
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{height:100%;background:#000;overflow:hidden}}
body{{font-family:"NV Sans","Inter Tight",system-ui,sans-serif;color:var(--crema)}}
body.hide-cursor{{cursor:none}}
.sec{{position:fixed;inset:0;visibility:hidden;opacity:0;transition:opacity .9s ease,visibility 0s linear .9s}}
.sec.on{{visibility:visible;opacity:1;transition:opacity .9s ease}}
iframe{{position:absolute;inset:0;width:100%;height:100%;border:0;background:#000}}
/* loop */
.loop{{background:var(--espacio);overflow:hidden;cursor:pointer}}
.loop canvas{{position:absolute;inset:0;width:100%;height:100%}}
.loop .ring{{position:absolute;left:50%;top:50%;border-radius:50%;border:1px solid rgba(255,245,238,.1);transform:translate(-50%,-50%)}}
.loop .r1{{width:70vmin;height:70vmin;animation:spin 40s linear infinite}}
.loop .r2{{width:104vmin;height:104vmin;border-style:dashed;border-color:rgba(255,245,238,.07);animation:spin 90s linear infinite reverse}}
.loop .r3{{width:140vmin;height:140vmin;border-color:rgba(255,245,238,.05);animation:spin 140s linear infinite}}
.loop .ring i{{position:absolute;left:50%;top:-6px;width:12px;height:12px;margin-left:-6px;border-radius:50%;background:var(--c,var(--ambar));box-shadow:0 0 24px var(--c,var(--ambar))}}
.loop .r2 i{{--c:var(--ignicion);top:-5px;width:10px;height:10px}}
.loop .r3 i{{--c:var(--senal);top:-5px;width:10px;height:10px}}
@keyframes spin{{to{{transform:translate(-50%,-50%) rotate(360deg)}}}}
.loop .mid{{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:3.2vmin}}
.loop .logo{{width:44vmin;height:auto;color:var(--crema);--logo-cafe:var(--ambar);animation:breathe 6s ease-in-out infinite}}
@keyframes breathe{{0%,100%{{opacity:.92;transform:scale(1)}}50%{{opacity:1;transform:scale(1.025)}}}}
.loop .cap{{font-family:"NV Mono","JetBrains Mono",monospace;text-transform:uppercase;letter-spacing:.22em;font-size:1.7vmin;color:rgba(255,245,238,.66);font-weight:600}}
.loop .big{{font-size:7vmin;font-weight:700;letter-spacing:-.04em;line-height:1}}
.loop .big b{{color:var(--ambar);font-weight:700}}
.loop .sub{{font-size:2.6vmin;font-weight:500;color:rgba(255,245,238,.8);letter-spacing:-.01em}}
.loop .mid>*{{opacity:0;transform:translateY(16px);transition:opacity 1.2s var(--ease),transform 1.4s var(--ease)}}
.loop.on .mid>*{{opacity:1;transform:none}}
.loop.on .mid>*:nth-child(2){{transition-delay:.25s}}
.loop.on .mid>*:nth-child(3){{transition-delay:.45s}}
.loop.on .mid>*:nth-child(4){{transition-delay:.65s}}
.loop .bar{{position:absolute;left:50%;bottom:7vmin;width:22vmin;height:2px;margin-left:-11vmin;background:rgba(255,245,238,.12);overflow:hidden}}
.loop .bar::after{{content:"";position:absolute;inset:0;width:30%;background:var(--ambar);animation:sweep 3.2s ease-in-out infinite}}
@keyframes sweep{{0%{{transform:translateX(-100%)}}100%{{transform:translateX(340%)}}}}
/* dorita */
.vid{{background:#000}}.vid video{{position:absolute;inset:0;width:100%;height:100%;object-fit:contain;background:#000}}
.dor{{background:#000;display:grid;place-items:center;cursor:pointer}}
.dor .ds{{position:absolute;inset:0;width:100%;height:100%;object-fit:contain;opacity:0;transition:opacity .6s ease}}
.dor .ds.on{{opacity:1}}
#menu{{position:fixed;inset:0;background:rgba(1,36,54,.94);z-index:50;display:none;align-items:center;justify-content:center}}
#menu.vis{{display:flex}}
#menu ol{{list-style:none;display:flex;flex-direction:column;gap:10px;min-width:560px}}
#menu button{{width:100%;text-align:left;font:600 22px "NV Sans",sans-serif;background:rgba(255,245,238,.06);color:var(--crema);border:0;padding:18px 24px;cursor:pointer}}
#menu button.cur{{background:var(--ambar);color:var(--espacio)}}
#menu h4{{padding-left:52px;font:600 14px "NV Mono",monospace;letter-spacing:.16em;text-transform:uppercase;color:var(--ambar);margin-bottom:16px}}
#mbtn{{position:fixed;top:12px;left:12px;z-index:60;width:44px;height:44px;border:0;border-radius:50%;background:rgba(1,36,54,.55);color:#FFF5EE;font-size:20px;opacity:.35;cursor:pointer}}#mbtn:hover{{opacity:1}}
#menu ol{{max-height:86vh;overflow:auto}}@media(max-width:700px){{#menu ol{{min-width:0;width:88vw}}#menu button{{font-size:16px;padding:14px 16px}}}}
#hint{{max-width:92vw;text-align:center;position:fixed;bottom:14px;left:50%;transform:translateX(-50%);font:600 12px "NV Mono",monospace;letter-spacing:.12em;text-transform:uppercase;color:rgba(255,245,238,.7);background:rgba(1,36,54,.8);padding:8px 16px;z-index:40;transition:opacity 1s;pointer-events:none}}
</style></head><body>
<div id="secs"></div>
<div id="menu"><div><h4>Ir a · tecla M</h4><ol id="mlist"></ol></div></div>
<button id="mbtn" aria-label="Secciones">☰</button>
<div id="hint">→ avanzar · F pantalla completa · M menú de secciones</div>
<template id="tpl-dor">{dimgs}<audio id="d15" src="d15.mp3" preload="auto"></audio></template>
<template id="tpl-vid"><video id="bvid" src="bienvenida.mp4" playsinline preload="auto"></video></template>
<template id="tpl-logo">{logo}</template>
<script>
{{
const SECS=[
 {{t:'loop',name:'Bienvenida',cap:'Miércoles 16 dic · NAVE Café',big:'<b>Recap</b> 2026',sub:'Agradezco, aprendo y cambio.'}},
 {{t:'vid',name:'Video de bienvenida'}},
 {{t:'loop',name:'Inicio · Mirian Alas',cap:'Recap 2026',big:'Mirian Alas',sub:'CEO y Co-Founder de NAVE'}},
 {{t:'frame',name:'Mirian · Agradezco, aprendo y cambio',src:'mirian.html',kind:'mirian'}},
 {{t:'loop',name:'Cierre · Mirian',cap:'Recap 2026 · NAVE Café'}},
 {{t:'loop',name:'Inicio · Cecy de Díaz',cap:'Recap 2026',big:'Cecy de Díaz',sub:'No moriré, sino que viviré'}},
 {{t:'frame',name:'Cecy · No moriré, sino que viviré',src:'cecy.html',kind:'cecy'}},
 {{t:'loop',name:'Cierre · Cecy',cap:'Recap 2026 · NAVE Café'}},
 {{t:'loop',name:'Inicio · Dorita Ocampo',cap:'Recap 2026',big:'Dorita Ocampo',sub:'Los tiempos de Dios son perfectos'}},
 {{t:'dor',name:'Dorita · Los tiempos de Dios'}},
 {{t:'loop',name:'Cierre · Dorita',cap:'Recap 2026 · NAVE Café'}},
 {{t:'loop',name:'Final',cap:'Recap 2026 · Agradezco, aprendo y cambio',big:'Gracias',sub:'Nos vemos en 2027.'}}
];
const dec=id=>new TextDecoder().decode(Uint8Array.from(atob(document.getElementById(id).textContent.trim()),c=>c.charCodeAt(0)));
const logo=document.getElementById('tpl-logo').innerHTML;
const root=document.getElementById('secs');
let cur=0,dIdx=0;
const els=SECS.map((s,i)=>{{
  const d=document.createElement('section');d.className='sec';
  if(s.t==='loop'){{
    d.classList.add('loop');
    d.innerHTML=`<canvas></canvas><span class="ring r3"><i></i></span><span class="ring r2"><i></i></span><span class="ring r1"><i></i></span><div class="mid">${{logo}}${{s.big?`<div class="big">${{s.big}}</div>`:''}}${{s.sub?`<div class="sub">${{s.sub}}</div>`:''}}<div class="cap">${{s.cap||''}}</div></div><span class="bar"></span>`;
    d.addEventListener('click',()=>next());
  }}else if(s.t==='vid'){{
    d.classList.add('vid');d.innerHTML=document.getElementById('tpl-vid').innerHTML;d.addEventListener('click',()=>next());
  }}else if(s.t==='frame'){{
    const f=document.createElement('iframe');f.setAttribute('allow','fullscreen');f.setAttribute('allowfullscreen','');
    f.src=s.src;d.appendChild(f);s.f=f;
    f.addEventListener('load',()=>hook(s));
  }}else{{
    d.classList.add('dor');d.innerHTML=document.getElementById('tpl-dor').innerHTML;
    d.addEventListener('click',e=>{{(e.clientX<innerWidth*.18)?prev():next()}});
  }}
  root.appendChild(d);return d;
}});
const dsl=()=>[...els[SECS.findIndex(s=>s.t==='dor')].querySelectorAll('.ds')];
const aud=()=>document.getElementById('d15');
function showDor(i){{const a=dsl();dIdx=Math.max(0,Math.min(a.length-1,i));a.forEach((im,k)=>im.classList.toggle('on',k===dIdx));const au=aud();if(dIdx===a.length-1&&SECS[cur].t==='dor'){{au.currentTime=0;au.play().catch(()=>{{}})}}else au.pause()}}
function deckOf(s){{
  const w=s.f&&s.f.contentWindow;if(!w)return null;
  if(s.kind==='mirian')return w.__deck;
  return {{atEnd:()=>w.eval('current===slides.length-1'),atStart:()=>w.eval('current===0'),toEnd:()=>w.eval('goToSlide(slides.length-1)'),toStart:()=>w.eval('goToSlide(0)')}};
}}
function show(n,fromEnd){{
  n=Math.max(0,Math.min(SECS.length-1,n));
  els[cur].classList.remove('on');cur=n;els[cur].classList.add('on');
  const s=SECS[cur];
  if(s.t==='dor'){{showDor(fromEnd?dsl().length-1:0)}}else{{try{{aud().pause()}}catch(e){{}}}}
  const bv=document.getElementById('bvid');if(bv){{if(s.t==='vid'){{bv.currentTime=0;bv.play().catch(()=>{{}})}}else bv.pause()}}
  if(s.t==='frame'){{const dk=deckOf(s);try{{dk&&(fromEnd?dk.toEnd():dk.toStart())}}catch(e){{}}setTimeout(()=>{{s.f.focus();s.f.contentWindow&&s.f.contentWindow.focus()}},50)}}
  else{{window.focus();document.body.focus()}}
  document.querySelectorAll('#mlist button').forEach((b,k)=>b.classList.toggle('cur',k===cur));
  try{{history.replaceState(null,'','#s'+(cur+1))}}catch(e){{}}
}}
function next(){{const s=SECS[cur];if(cur===0&&window.__vidDone){{show(2,false);return}}if(s.t==='dor'&&dIdx<dsl().length-1){{showDor(dIdx+1);return}}if(cur<SECS.length-1)show(cur+1,false)}}
function prev(){{const s=SECS[cur];if(s.t==='dor'&&dIdx>0){{showDor(dIdx-1);return}}if(cur>0)show(cur-1,true)}}
const NEXT=['ArrowRight','PageDown',' ','Enter','ArrowDown'],PREV=['ArrowLeft','PageUp','Backspace','ArrowUp'];
function fs(){{document.fullscreenElement?document.exitFullscreen():document.documentElement.requestFullscreen().catch(()=>{{}})}}
const menu=document.getElementById('menu');
function common(e){{
  const k=e.key;
  if(k==='f'||k==='F'){{e.preventDefault();e.stopImmediatePropagation();fs();return true}}
  if(k==='m'||k==='M'){{e.preventDefault();e.stopImmediatePropagation();menu.classList.toggle('vis');return true}}
  if(k==='p'||k==='P'){{e.stopImmediatePropagation();return true}}
  if(menu.classList.contains('vis')&&k==='Escape'){{menu.classList.remove('vis');return true}}
  if(e.shiftKey&&k==='ArrowRight'){{e.preventDefault();e.stopImmediatePropagation();if(cur<SECS.length-1)show(cur+1,false);return true}}
  if(e.shiftKey&&k==='ArrowLeft'){{e.preventDefault();e.stopImmediatePropagation();if(cur>0)show(cur-1,true);return true}}
  return false;
}}
function hook(s){{
  const w=s.f.contentWindow;
  w.addEventListener('keydown',e=>{{
    if(SECS[cur]!==s)return;
    if(common(e))return;
    const dk=deckOf(s);if(!dk)return;
    try{{
      if(NEXT.includes(e.key)&&dk.atEnd()){{e.preventDefault();e.stopImmediatePropagation();next()}}
      else if(PREV.includes(e.key)&&dk.atStart()){{e.preventDefault();e.stopImmediatePropagation();prev()}}
    }}catch(err){{}}
  }},true);
  w.addEventListener('mousemove',wake);
}}
window.__navNext=()=>next();window.__navPrev=()=>prev();
document.getElementById('mbtn').onclick=e=>{{e.stopPropagation();menu.classList.toggle('vis')}};menu.addEventListener('click',e=>{{if(e.target===menu)menu.classList.remove('vis')}});
let tx=null;addEventListener('touchstart',e=>{{tx=e.touches[0].clientX}},{{passive:true}});addEventListener('touchend',e=>{{if(tx==null||SECS[cur].t==='frame')return;const dx=e.changedTouches[0].clientX-tx;if(Math.abs(dx)>50)(dx<0?next():prev());tx=null}});
const bv0=document.getElementById('bvid');if(bv0)bv0.addEventListener('ended',()=>{{window.__vidDone=true;if(SECS[cur].t==='vid')show(0,false)}});window.__navPrev=()=>prev();
addEventListener('keydown',e=>{{
  if(common(e))return;
  if(SECS[cur].t==='frame')return;
  if(NEXT.includes(e.key)){{e.preventDefault();next()}}else if(PREV.includes(e.key)){{e.preventDefault();prev()}}
  else if(e.key==='Home')show(0)
}},true);
const ml=document.getElementById('mlist');
SECS.forEach((s,i)=>{{const li=document.createElement('li');const b=document.createElement('button');b.textContent=`${{String(i+1).padStart(2,'0')}} · ${{s.name}}`;b.onclick=()=>{{menu.classList.remove('vis');show(i,false)}};li.appendChild(b);ml.appendChild(li)}});
/* stars on each loop */
const loops=els.filter((e,i)=>SECS[i].t==='loop').map(e=>{{const c=e.querySelector('canvas');return {{e,c,x:c.getContext('2d'),st:Array.from({{length:180}},()=>({{x:Math.random(),y:Math.random(),r:Math.random()*1.5+.3,s:Math.random()*.00006+.00001,p:Math.random()*6.28}}))}}}});
let last=performance.now();
function draw(t){{const dt=t-last;last=t;for(const L of loops){{if(!L.e.classList.contains('on'))continue;const W=L.c.width=innerWidth,H=L.c.height=innerHeight;for(const s of L.st){{s.x-=s.s*dt;if(s.x<0)s.x=1;L.x.globalAlpha=Math.max(.06,.3+.35*Math.sin(t/1400+s.p));L.x.fillStyle='#FFF5EE';L.x.beginPath();L.x.arc(s.x*W,s.y*H,s.r,0,6.283);L.x.fill()}}}}requestAnimationFrame(draw)}}
requestAnimationFrame(draw);
let idle;function wake(){{document.body.classList.remove('hide-cursor');clearTimeout(idle);idle=setTimeout(()=>document.body.classList.add('hide-cursor'),2200)}}
addEventListener('mousemove',wake);
if(matchMedia('(pointer:coarse)').matches){{document.getElementById('hint').textContent='Girá el teléfono · tocá o deslizá para avanzar · ☰ secciones';}}
setTimeout(()=>document.getElementById('hint').style.opacity=0,7000);
const h=parseInt((location.hash.match(/s(\\d+)/)||[])[1]);
els[0].classList.add('on');cur=0;if(h>1)show(h-1,false);else show(0,false);
}}
</script></body></html>'''
open('/home/user/recapfull/index.html', 'w').write(html)
print(len(html)//1024, 'KB')
