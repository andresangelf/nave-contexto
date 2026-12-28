import fs from 'fs';
const D=JSON.parse(fs.readFileSync('data.json'));const svg=fs.readFileSync('../in/logo.svg','utf8');
const sym=svg.match(/<g id="Group">([\s\S]*?)<\/g>/)[1];
const F=f=>'file://'+process.env.HOME+'/Library/Fonts/'+f;
fs.writeFileSync('index.html',`<!doctype html><meta charset=utf8><style>
@font-face{font-family:St;src:url(${F('StanderdVF.ttf')});font-weight:100 900}
@font-face{font-family:Le;src:url(${F('LeniaMono-Bold.ttf')})}
@font-face{font-family:Px;src:url(${F('IBMPlexMono-Medium.ttf')});font-weight:500}
@font-face{font-family:Px;src:url(${F('IBMPlexMono-Bold.ttf')});font-weight:700}
*{margin:0}body{width:1080px;height:1920px;overflow:hidden;background:rgb(252,243,235)}
svg{position:absolute;inset:0}.t{font:500 23px Px;letter-spacing:2px;fill:#002235}
.s{fill:#5b6f78}
#pill{position:absolute;left:72px;top:262px;height:67px;border-radius:34px;background:#002235;color:#FFF5EE;font:28px/67px Le;letter-spacing:3.4px;padding:0 22px 0 52px;white-space:pre}
#pill:before{content:'';position:absolute;left:22px;top:27px;width:14px;height:14px;border-radius:9px;background:#E55C41}
#h{position:absolute;left:72px;top:372px;font:700 104px/120px St;letter-spacing:-3.6px;color:#002235;white-space:pre}
#h b{font-weight:700;background:#E55C41;color:#FFF5EE;padding:0 18px 0 16px;display:inline-block;height:112px;line-height:110px}
</style><div id=pill>CÓMO LLEGAR</div><div id=h>A una cuadra
del <b>Paseo Escalón.</b></div>
<svg width=1080 height=1920 viewBox="0 0 1080 1920"><defs><linearGradient id=g x1=0 y1=0 x2=0 y2=1><stop offset=0 stop-color=#000 /><stop offset=.09 stop-color=#fff /><stop offset=.9 stop-color=#fff /><stop offset=1 stop-color=#000 /></linearGradient>
<mask id=m><rect y=660 width=1080 height=900 fill="url(#g)"/></mask></defs>
<g mask="url(#m)"><g id=roads fill=none stroke-linecap=round stroke-linejoin=round></g></g><g id=land></g>
<path id=route fill=none stroke=#E55C41 stroke-width=13 stroke-linecap=round stroke-linejoin=round /><circle id=dot r=15 fill=#E55C41 stroke="rgb(252,243,235)" stroke-width=5 /><g id=lab></g><text class="t s" x=72 y=1606 style="font-size:17px;letter-spacing:1.4px;opacity:.8">DATOS DEL MAPA © COLABORADORES DE OPENSTREETMAP</text>
<circle id=ring fill=none stroke=#E55C41 /><g id=mk><path d="M-12 40L0 62L12 40Z" fill=#E55C41 /><circle r=49 fill="rgb(252,243,235)"/><g transform="scale(.82) translate(-58,-50.5)">${sym}</g></g></svg>
<script>const D=${JSON.stringify(D)};const K=2.1,X=x=>(x+115)*K,Y=y=>1095-y*K;
const pt=p=>X(p[0]).toFixed(1)+' '+Y(p[1]).toFixed(1),line=p=>'M'+p.map(pt).join('L');
const $=i=>document.getElementById(i);
$('roads').innerHTML=[1,2,3].map(w=>D.roads.filter(r=>r.w==w).map(r=>'<path d="'+line(r.p)+'" stroke="'+(w==1?'#EFE2D6':w==2?'#E9D9CB':'#E3D0C0')+'" stroke-width='+[0,15,21,22][w]+' />').join('')).join('');
const L=[];const T=(at,x,y,lines,o={})=>{const g=document.createElementNS('http://www.w3.org/2000/svg','g');
 g.innerHTML=(o.pre||'')+lines.map((s,i)=>'<text class="t '+(o.c||'')+'" x='+X(x)+' y='+(Y(y)+i*30)+' text-anchor='+(o.a||'start')+(o.r?' transform="rotate('+o.r+' '+X(x)+' '+Y(y)+')"':'')+(o.st?' style="'+o.st+'"':'')+'>'+s+'</text>').join('');
 $(o.r||o.c?'lab':'land').append(g);L.push([at,g])};
const poly=p=>'<path d="'+line(p)+'Z" fill=#002235 fill-opacity=.13 />';
const C=(x,y,r,o=1)=>'<circle cx='+X(x)+' cy='+Y(y)+' r='+r+' fill=#002235 fill-opacity='+o+' />';
T(14,306,-168,['DESDE','GALERÍAS'],{c:'s'});
T(44,255,-55,['FUENTES','BEETHOVEN'],{a:'middle',st:'font-size:20px;letter-spacing:1px',pre:C(251,-91,14)+C(248,-150,17)});
T(58,188,18,['GALAXY','BOWLING'],{a:'end',pre:poly(D.b.galaxy)});
T(76,-16,-158,['C.C.','EL PASEO'],{a:'middle',pre:poly(D.b.paseo)});
T(66,-62,-74,['PASEO ESCALÓN'],{c:'s',r:4.6});
T(84,84,-50,['77 AV.','NORTE'],{c:'s'});
T(98,-66,-24,['PASAJE LOS PINOS'],{c:'s',r:4.6});
T(132,128,174,['TÍPICOS','MARGOTH'],{pre:C(113,171,10)});
T(124,0,57,['NAVE CAFÉ'],{a:'middle',c:'n',st:'font-weight:700;font-size:28px'});
// ruta por el carril norte del Paseo, 77 Av. Norte y Pasaje Los Pinos, con esquinas suaves
const R=[[430,-133],[380,-127],[299,-120],[210,-110],[62,-95],[69,-12],[0,-6.3]];
let d='M'+pt(R[0]);for(let i=1;i<R.length-1;i++){const[a,b,c]=[R[i-1],R[i],R[i+1]],q=(u,v)=>{const l=Math.hypot(v[0]-u[0],v[1]-u[1]),k=Math.min(9,l/2)/l;return[u[0]+(v[0]-u[0])*k,u[1]+(v[1]-u[1])*k]};d+='L'+pt(q(b,a))+'Q'+pt(b)+' '+pt(q(b,c))}d+='L'+pt(R.at(-1));
const r=$('route');r.setAttribute('d',d);const len=r.getTotalLength();r.style.strokeDasharray=len+' '+(len+50);
const cl=x=>Math.max(0,Math.min(1,x)),out=x=>1-(1-cl(x))**3,io=x=>{x=cl(x);return x*x*(3-2*x)};
window.seek=l=>{const p=io((l-22)/100);r.style.strokeDashoffset=len*(1-p);r.style.opacity=p>0?1:0;
 const q=r.getPointAtLength(len*p);$('dot').setAttribute('cx',q.x);$('dot').setAttribute('cy',q.y);$('dot').style.opacity=p>0?1:0;
 for(const[a,g]of L){const k=out((l-a)/14);g.style.opacity=k;g.setAttribute('transform','translate(0,'+(1-k)*14+')')}
 const k=out((l-114)/14);$('mk').style.opacity=cl((l-114)/6);$('mk').setAttribute('transform','translate('+X(0)+','+(Y(-6.3)-76)+') translate(0,62) scale('+(.55+.45*k)+') translate(0,-62)');
 const w=cl((l-120)/30);$('ring').setAttribute('cx',X(0));$('ring').setAttribute('cy',Y(-6.3));$('ring').setAttribute('r',15+55*out(w));$('ring').setAttribute('stroke-width',5*(1-w));$('ring').style.opacity=w>0&&w<1?1-w:0};
seek(0)</script>`);
