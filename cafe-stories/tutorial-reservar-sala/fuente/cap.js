const {open}=require('./lib');const fs=require('fs'),cr=require('crypto');
(async()=>{const {b,c,p}=await open(3);p.setDefaultTimeout(9000);p.on('request',r=>{if(r.url().includes('request-challenge')){console.log('VERIFICACION: me detengo');process.exit(3)}});const seen={};
const save=async n=>{ // guarda el DOM ya pintado, sin scripts, con imágenes locales
 const imgs=await p.evaluate(()=>[...document.images].map(i=>i.currentSrc||i.src));
 for(const u of new Set(imgs)){if(!u||u.startsWith('data:')||seen[u])continue;let g=u;const m=u.match(/[?&]url=([^&]+)/);if(m)g='https://cafe.nave.company/_next/image?w=1920&q=90&url='+m[1];else if(/inaxml/.test(u))g='https://cafe.nave.company/_next/image?w=1920&q=90&url='+encodeURIComponent(u);
  let r=await c.request.get(g);if(!r.ok())r=await c.request.get(g.replace('q=90','q=75'));if(!r.ok()){console.log('mal',r.status(),g);continue}const e=(r.headers()['content-type']||'').includes('svg')?'svg':'jpg';const f=cr.createHash('md5').update(m?m[1]:encodeURIComponent(u)).digest('hex').slice(0,8)+'.'+e;fs.writeFileSync('/tmp/comp/img/'+f,await r.body());seen[u]=f}
 const h=await p.evaluate(s=>{const d=document.documentElement.cloneNode(true);const a=[...document.images],k=[...d.querySelectorAll('img')];k.forEach((i,j)=>{const u=a[j].currentSrc||a[j].src;i.removeAttribute('srcset');i.removeAttribute('sizes');i.removeAttribute('loading');if(s[u])i.setAttribute('src','/img/'+s[u])});
  d.querySelectorAll('script,link,noscript,next-route-announcer').forEach(x=>x.remove());
  const si=[...document.querySelectorAll('select')],so=[...d.querySelectorAll('select')];so.forEach((x,j)=>[...x.options].forEach((o,q)=>o.toggleAttribute('selected',q===si[j].selectedIndex)));
  const ii=[...document.querySelectorAll('input')],io=[...d.querySelectorAll('input')];io.forEach((x,j)=>x.setAttribute('value',ii[j].value));
  d.querySelector('head').insertAdjacentHTML('beforeend','<link rel="stylesheet" href="/s.css"><style>*{animation:none!important;transition:none!important;caret-color:transparent}html{scrollbar-width:none;overflow:hidden}</style>');return '<!DOCTYPE html>'+d.outerHTML},seen);
 fs.writeFileSync('/tmp/comp/pg/'+n+'.html',h);console.log(n,h.length,await p.evaluate(()=>document.documentElement.scrollHeight))};
await p.goto('https://cafe.nave.company/',{waitUntil:'networkidle'});await p.waitForTimeout(1200);await save('home');
const s=p.locator('select');await s.nth(0).selectOption({label:'8 personas'});await s.nth(1).selectOption({label:'mar 5 ene'});await s.nth(2).selectOption({label:'10:00 a. m.'});await s.nth(3).selectOption({label:'2 horas'});
await p.getByRole('button',{name:'Ver salas libres'}).click();await p.waitForTimeout(2000);await save('libres');
await p.getByRole('link',{name:'Reservar'}).first().click();await p.waitForURL('**/salas/**');await p.waitForLoadState('networkidle');await p.waitForTimeout(1200);await save('sala');
await p.locator('.rm-barra .nh-btn').click();await p.waitForURL('**/confirmar**');await p.waitForTimeout(1500);await save('conf');
const i=p.locator('input');await i.nth(0).fill('Valeria Campos');await i.nth(1).fill('7000 0000');await i.nth(2).fill('valeria@correo.com');
await p.getByRole('button',{name:'Confirmar reserva'}).click();await p.waitForTimeout(2000);await save('pase');
await p.goto('https://cafe.nave.company/reserva/demo',{waitUntil:'networkidle'});await p.waitForTimeout(1200);await save('mia');
await b.close()})()
