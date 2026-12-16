import base64,re
F='/tmp/fonts/'
b=lambda p:base64.b64encode(open(p,'rb').read()).decode()
logo=open('/tmp/build/assets/logo.svg').read()
logo=logo.replace('class="logo"','class="logo" fill="currentColor"')
css=f'''
@font-face{{font-family:IT;src:url(data:font/woff2;base64,{b(F+"NGSwv5HMAFg6IuGlBNMjxLsH8ahuQ2e8.woff2")}) format("woff2");font-weight:100 900}}
@font-face{{font-family:IT;src:url(data:font/woff2;base64,{b(F+"NGSwv5HMAFg6IuGlBNMjxLsJ8ahuQ2e8Smg.woff2")}) format("woff2");font-weight:100 900;unicode-range:U+0100-024F,U+1E00-1EFF}}
@font-face{{font-family:JM;src:url(data:font/woff2;base64,{b(F+"tDbv2o-flEEny0FZhsfKu5WU4zr3E_BX0PnT8RD8yKwBNntkaToggR7BYRbKPxDcwgknk-4.woff2")}) format("woff2");font-weight:100 900}}
*{{margin:0;padding:0;box-sizing:border-box}}
html,body{{background:transparent;width:1080px;height:1920px;overflow:hidden}}
body{{color:#FFF5EE;font-family:"Standerd",IT,sans-serif;--logo-cafe:#FFF5EE;position:relative;
 filter:drop-shadow(0 2px 10px rgba(1,36,54,.35))}}
.mono{{font-family:"Lenia Mono",JM,monospace;text-transform:uppercase;letter-spacing:.18em;font-weight:600}}
.logo{{display:block;width:380px;height:auto;color:#FFF5EE}}
.logo *{{}}
.abs{{position:absolute}}
.frame{{position:absolute;inset:56px;border:3px solid #FFF5EE;border-radius:28px}}
.rule{{height:3px;background:#FFF5EE}}
.dot{{display:inline-block;width:18px;height:18px;border-radius:50%;background:#FFF5EE;margin-right:18px;vertical-align:2px}}
.t{{font-weight:750;letter-spacing:-.05em;line-height:.9}}
'''
logo_html=logo
pages={}
TOP='<div class="abs mono" style="left:96px;right:96px;top:270px;display:flex;justify-content:space-between;font-size:26px"><span>Recap 2026</span><span>16 · dic · 2026</span></div><div class="abs rule" style="left:96px;right:96px;top:320px;opacity:.6"></div>'
BOT=f'<div class="abs" style="left:96px;bottom:270px">{logo_html}</div><div class="abs mono" style="right:96px;bottom:280px;font-size:24px;text-align:right;line-height:1.5">Agradezco<br>aprendo y cambio</div>'
pages['01_marco']=f'<div class="frame"></div>{TOP}{BOT}'
pages['02_titulo']=f'''{TOP}
<div class="abs" style="left:96px;right:96px;bottom:420px">
<div class="t" style="font-size:210px">Recap<br>2026</div>
<div style="font-size:60px;font-weight:500;letter-spacing:-.025em;margin-top:34px">Agradezco, aprendo y cambio.</div>
<div class="abs rule" style="left:0;right:0;bottom:-60px;opacity:.6"></div></div>
<div class="abs" style="left:96px;bottom:270px">{logo_html}</div>'''
pages['03_en_vivo']=f'''<div class="abs mono" style="left:96px;top:270px;font-size:30px;border:3px solid #FFF5EE;border-radius:60px;padding:22px 36px"><span class="dot"></span>En vivo · Recap 2026</div>
<div class="abs mono" style="right:96px;top:296px;font-size:24px">NAVE Café</div>{BOT}'''
for i,(slug,name,role) in enumerate([('mirian','Mirian Alas','CEO y Co-Founder de NAVE'),('cecy','Cecy de Díaz','Recap 2026 · Testimonio'),('dorita','Dorita Ocampo','Recap 2026 · Testimonio')]):
    pages[f'0{4+i}_ponente_{slug}']=f'''{TOP}
<div class="abs" style="left:96px;right:96px;bottom:420px">
<div class="mono" style="font-size:24px;margin-bottom:26px"><span class="dot"></span>Ponente</div>
<div class="t" style="font-size:128px;letter-spacing:-.045em;line-height:.95">{name}</div>
<div class="mono" style="font-size:26px;margin-top:30px;opacity:.9">{role}</div>
<div class="rule" style="margin-top:46px;opacity:.6"></div></div>
<div class="abs" style="left:96px;bottom:270px">{logo_html}</div>'''
pages['07_tres_palabras']=f'''{TOP}
<div class="abs t" style="left:96px;bottom:440px;font-size:150px;letter-spacing:-.045em;line-height:1">Agradezco.<br>Aprendo.<br>Cambio.</div>{BOT}'''
pages['08_me_llevo']=f'''{TOP}
<div class="abs" style="left:96px;right:96px;top:420px">
<div class="t" style="font-size:96px;letter-spacing:-.04em;line-height:1">Lo que me llevo<br>de hoy:</div></div>
<div class="abs" style="left:96px;right:96px;top:760px;height:640px;border:3px dashed rgba(255,245,238,.85);border-radius:28px"></div>{BOT}'''
pages['09_frase']=f'''<div class="frame"></div>{TOP}
<div class="abs t" style="left:90px;top:400px;font-size:300px;line-height:1;letter-spacing:0">«</div>
<div class="abs t" style="right:90px;bottom:470px;font-size:300px;line-height:1;letter-spacing:0">»</div>{BOT}'''
pages['10_gracias']=f'''{TOP}
<div class="abs" style="left:96px;right:96px;bottom:430px">
<div class="t" style="font-size:190px">Gracias.</div>
<div style="font-size:56px;font-weight:500;letter-spacing:-.025em;margin-top:34px">Nos vemos en 2027.</div></div>{BOT}'''
pages['11_estamos_por_comenzar']=f'''<div class="abs" style="left:0;right:0;top:50%;transform:translateY(-50%);text-align:center">
<div class="mono" style="font-size:24px;letter-spacing:.3em;opacity:.85">Recap 2026</div>
<div style="font-size:104px;font-weight:500;letter-spacing:-.04em;line-height:1.02;margin-top:34px">Estamos por<br>comenzar</div>
<div style="width:64px;height:2px;background:#FFF5EE;margin:52px auto 0;opacity:.7"></div>
<div class="mono" style="font-size:22px;letter-spacing:.3em;margin-top:44px;opacity:.85">5:30 p.m. · NAVE Café</div></div>
<div class="abs" style="left:0;right:0;bottom:290px;display:flex;justify-content:center">{logo_html.replace('class="logo"','class="logo" style="width:260px"',1)}</div>'''
for k,v in pages.items():
    open(f'/tmp/ov/{k}.html','w').write(f'<!doctype html><meta charset=utf-8><style>{css}</style><body>{v}</body>')
print(len(pages))
