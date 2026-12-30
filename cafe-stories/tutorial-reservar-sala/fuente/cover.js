const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--font-render-hinting=none']});const p=await b.newPage({viewport:{width:1080,height:1920}});await p.goto('http://localhost:8099/');await p.evaluate(()=>window.go);
await p.evaluate(()=>{seekI(31.9);
// portada: pase + título, dentro del recorte 3:4 de la cuadrícula
[...document.querySelectorAll('.hl')].forEach(h=>h.style.visibility='hidden');document.querySelectorAll('.tap,.rip').forEach(e=>e.style.opacity=0);
const st=document.getElementById('st');[...st.children].forEach(e=>{if(e.querySelector&&e.querySelector('.nd'))e.style.visibility='hidden'});
const h=document.createElement('div');h.className='hl';h.style.cssText='top:300px;font-size:124px;color:#FFF5EE;line-height:1.08';h.innerHTML='Reserva tu sala<br>en <span style="background:#012436;border-radius:8px;padding:0 .12em .04em">4 pasos</span>';st.appendChild(h)});
await p.evaluate(()=>{const w=pPas.w,s=w.previousSibling;for(const e of[w,s])e.style.transform='perspective(1800px) translate(248px,640px) scale(1.68) translate(175px,297px) rotateY(-14deg) rotateZ(5deg) translate(-175px,-297px)'});
await p.screenshot({path:'portada.png'});await b.close()})()
