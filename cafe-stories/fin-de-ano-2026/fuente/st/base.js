// utilidades comunes: tiempo en segundos, entrada determinista por cuadro
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];
const cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),mix=(a,b,k)=>a+(b-a)*k;
const outE=x=>x>=1?1:x<=0?0:1-Math.pow(2,-10*x),outC=x=>1-Math.pow(1-cl(x),3),out5=x=>1-Math.pow(1-cl(x),5),io=x=>{x=cl(x);return x<.5?4*x*x*x:1-Math.pow(-2*x+2,3)/2},io5=x=>{x=cl(x);return x<.5?16*x**5:1-Math.pow(-2*x+2,5)/2},sm=x=>{x=cl(x);return x*x*(3-2*x)};
// revela lineas .ln>span dentro de un contenedor
const reveal=(sel,t,t0,stag=.09,d=.6)=>$$(sel+' .ln>span').forEach((e,i)=>{const k=outE((t-t0-i*stag)/d);e.style.transform=`translate3d(0,${((1-k)*118).toFixed(3)}%,0)`;e.style.visibility=t>=t0+i*stag?'visible':'hidden'});
const conceal=(sel,t,t0,stag=.05,d=.35)=>$$(sel+' .ln>span').forEach((e,i)=>{if(t<t0)return;const k=cl((t-t0-i*stag)/d);const q=k*k*k;e.style.transform=`translate3d(0,${(-q*118).toFixed(3)}%,0)`;if(k>=1)e.style.visibility='hidden'});
const fade=(sel,t,t0,d=.35,dy=0)=>$$(sel).forEach(e=>{const k=outC((t-t0)/d);e.style.opacity=k.toFixed(4);if(dy)e.style.transform=`translate3d(0,${((1-k)*dy).toFixed(2)}px,0)`});
const L=(...x)=>x.map(s=>`<span class="ln"><span>${s}</span></span>`).join('');
const WA=(W=52)=>`<svg width="${W}" height="${W}" viewBox="0 0 24 24" fill="none" stroke="#EFA441" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="vertical-align:top"><path d="M3 21l1.65-3.8a9 9 0 1 1 3.4 2.9L3 21"/><path fill="#EFA441" stroke-width="1" d="M9 10a.5.5 0 0 0 1 0V9a.5.5 0 0 0-1 0v1a5 5 0 0 0 5 5h1a.5.5 0 0 0 0-1h-1a.5.5 0 0 0 0 1"/></svg>`;
const PH=(W=52)=>`<svg width="${W}" height="${W}" viewBox="0 0 24 24" fill="none" stroke="#EFA441" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="vertical-align:top"><path d="M5 4h4l2 5l-2.500 1.500a11 11 0 0 0 5 5l1.500-2.500l5 2v4a2 2 0 0 1-2 2a16 16 0 0 1-15-15a2 2 0 0 1 2-2"/></svg>`;
