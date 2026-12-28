// Convierte la guía en una página con la línea gráfica de NAVE. Uso: node guia.mjs entrada.md salida.html
import { readFileSync, writeFileSync } from 'node:fs'
const [,, de, a] = process.argv
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const txt = s => esc(s).replace(/`([^`]+)`/g, '<code>$1</code>').replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>').replace(/\[([^\]]+)\]\((https:[^)]+)\)/g, '<a href="$2">$1</a>')
let h = '', abre = null
const cerrar = () => { if (abre) h += `</${abre}>\n`; abre = null }
const poner = t => { if (abre !== t) { cerrar(); h += `<${t}>\n`; abre = t } }
for (const l of readFileSync(de, 'utf8').split('\n')) {
  let m
  if (!l.trim()) { if (abre !== 'blockquote') cerrar() }
  else if (m = l.match(/^(#{1,2}) (.*)/)) { cerrar(); h += `<h${m[1].length}>${txt(m[2])}</h${m[1].length}>\n` }
  else if (m = l.match(/^\d+\. (.*)/)) { poner('ol'); h += `<li>${txt(m[1])}</li>\n` }
  else if (m = l.match(/^- (.*)/)) { poner('ul'); h += `<li>${txt(m[1])}</li>\n` }
  else if (m = l.match(/^> ?(.*)/)) { poner('blockquote'); if (m[1]) h += `<p>${txt(m[1])}</p>\n` }
  else { cerrar(); h += `<p>${txt(l)}</p>\n` }
}
cerrar()
writeFileSync(a, `<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Conectar NAVE Señal</title><style>
@font-face{font-family:Standerd;src:url("Letras/StanderdVF.ttf");font-weight:100 900}
@font-face{font-family:"Lenia Mono";src:url("Letras/LeniaMono-Regular.ttf")}
:root{--f:#FFF5EE;--p:#FFFAF6;--t:#012436;--s:#4C636D;--l:rgba(1,36,54,.16);--e:#005A88;color-scheme:light dark}
@media(prefers-color-scheme:dark){:root{--f:#00131D;--p:#012436;--t:#FFF5EE;--s:#A9B8BC;--l:rgba(255,245,238,.18);--e:#EFA441}}
body{margin:0;background:var(--f);color:var(--t);font:400 17px/1.6 Standerd,system-ui,sans-serif}
main{max-width:720px;margin:0 auto;padding:72px 32px 120px}
h1{font-size:44px;line-height:1.08;letter-spacing:-.02em;font-weight:700;margin:0 0 24px;text-wrap:balance}
h2{font-size:25px;line-height:1.2;letter-spacing:-.01em;font-weight:680;margin:56px 0 16px;padding-top:32px;border-top:1px solid var(--l)}
p{margin:0 0 16px}ul,ol{padding-left:24px;margin:0 0 20px}li{margin:0 0 12px;padding-left:6px}li::marker{color:var(--s)}
strong{font-weight:650}a{color:var(--e)}code{font:15px/1.5 "Lenia Mono",ui-monospace,monospace;overflow-wrap:anywhere}
blockquote{margin:0;padding:28px 32px;background:var(--p);border:1px solid var(--l);border-radius:6px}blockquote p:last-child{margin:0}
</style></head><body><main>
${h}</main></body></html>`)
