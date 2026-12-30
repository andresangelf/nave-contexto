"""Cotización del Hangar en PDF (carta, 2 páginas), con la línea gráfica de NAVE Café.
Uso: python cotizar_hangar.py datos.json salida.pdf --fuentes CARPETA --logo LOGO.svg
La cuenta (IVA 13 %) la hace este código. Los datos de clientes no se suben al repo, que es público."""
import argparse, asyncio, base64, json, mimetypes, pathlib
from decimal import Decimal, ROUND_HALF_UP

RAIZ = pathlib.Path(__file__).resolve().parent.parent
p = argparse.ArgumentParser()
p.add_argument("datos"); p.add_argument("salida")
p.add_argument("--chrome", help="ruta de Chromium, si Playwright no encuentra el suyo"); p.add_argument("--fuentes", required=True); p.add_argument("--logo", required=True)
a = p.parse_args()
d = json.loads(pathlib.Path(a.datos).read_text("utf8"))

def uri(ruta):
    ruta = pathlib.Path(ruta)
    m = "font/woff2" if ruta.suffix == ".woff2" else mimetypes.guess_type(ruta.name)[0]
    return f"data:{m};base64," + base64.b64encode(ruta.read_bytes()).decode()

cent = Decimal("0.01")
sub = Decimal(str(d["subtotal"])).quantize(cent)
iva = (sub * Decimal("0.13")).quantize(cent, ROUND_HALF_UP)
usd = lambda n: f"${n:,.2f}"
logo = pathlib.Path(a.logo).read_text("utf8")
logo = logo[logo.index("<svg"):]
F = pathlib.Path(a.fuentes)
li = lambda xs: "".join(f"<li>{x}</li>" for x in xs)
filas = "".join(f"<tr><td>{k}</td><td class=v>{v}</td></tr>" for k, v in d["datos"])
html = f"""<!doctype html><html lang=es><meta charset=utf-8><title>Cotización Hangar · NAVE Café</title><style>
@font-face{{font-family:S;src:url({uri(F/'StanderdVF.woff2')});font-weight:100 900}}
@font-face{{font-family:L;src:url({uri(F/'LeniaMono-Medium.woff2')});font-weight:500}}
@font-face{{font-family:L;src:url({uri(F/'LeniaMono-Bold.woff2')});font-weight:700}}
@page{{size:816px 1056px;margin:0}}*{{box-sizing:border-box}}body{{margin:0;font:400 13.5px/1.5 S;color:#012436;-webkit-print-color-adjust:exact}}
section{{position:relative;width:816px;height:1056px;padding:57px 77px;background:#FFF5EE;overflow:hidden;break-after:page}}section:last-child{{break-after:auto}}
.logo svg{{display:block;width:259px;height:auto}}.m{{font:500 9.5px/1.4 L;letter-spacing:.13em;text-transform:uppercase}}
.k{{font-weight:700;color:#E55C41;margin:26px 0 0}}h1,h2{{font-weight:200;letter-spacing:-.03em;margin:0}}b{{font-weight:700}}
.t{{background:#012436;color:#FFF5EE}}.t .logo [fill="#012436"]{{fill:#FFF5EE}}.tag{{display:inline-block;background:#E55C41;color:#012436;font-weight:700;padding:7px 12px;margin-top:90px}}
.t h1{{font-size:62px;line-height:1.05;margin-top:30px}}.t h1 b{{color:#EFA441}}
.foto{{position:absolute;left:77px;top:478px;width:662px;height:440px;object-fit:cover;object-position:50% 25%}}
.pie{{position:absolute;left:77px;right:77px;bottom:57px;display:flex;justify-content:space-between}}
h2{{font-size:34px;margin-top:32px}}.in{{max-width:540px;margin:8px 0 0}}table{{width:100%;border-collapse:collapse;margin-top:9px;border-top:2px solid #012436}}
td{{padding:9px 0;border-bottom:1px solid #01243633;vertical-align:middle}}.v{{text-align:right}}small{{display:block;font-size:11.5px}}
.tot td{{font-weight:700;font-size:23px;border-top:2px solid #012436;border-bottom:2px solid #012436;letter-spacing:-.02em}}
.dos{{display:grid;grid-template-columns:1fr 1fr;gap:32px}}ul{{list-style:none;padding:0;margin:9px 0 0}}li{{padding-left:18px;position:relative;margin-bottom:6px;line-height:1.4}}
li:before{{content:"";position:absolute;left:0;top:6px;width:7px;height:7px;border-radius:50%;background:#EFA441}}
.mon{{width:100%;height:290px;object-fit:cover;object-position:50% 78%;display:block;margin-top:26px}}.pm{{font-size:11.5px;margin:6px 0 0}}
</style><section class=t><div class=logo>{logo}</div><div class="m tag">{d['cliente']} · {d['evento']}</div><h1>{d['titular']}</h1>
<img class=foto src="{uri(RAIZ/'ig-systems/salas-5x4/06_Hangar/5x4_horizontal/Hangar_1_5x4.jpg')}"><div class="m pie"><span>Cotización · {d['fecha_cotizacion']}</span><span>NAVE Café</span></div></section>
<section><div class=logo>{logo}</div><h2>Hola, {d['cliente']}: <b>esta es la propuesta</b></h2><p class=in>{d['intro']}</p>
<div class=dos><div><div class="m k">El evento</div><table>{filas}</table></div>
<div><div class="m k">Precio</div><table><tr><td>{d['concepto']}<small>{d['detalle']}</small></td><td class=v>{usd(sub)}</td></tr><tr><td>IVA 13 %</td><td class=v>{usd(iva)}</td></tr><tr class=tot><td>Total</td><td class=v>{usd(sub+iva)}</td></tr></table></div></div>
<img class=mon src="{uri(RAIZ/d['foto_montaje'])}"><p class=pm>{d['pie_montaje']}</p>
<div class=dos><div><div class="m k">Incluye</div><ul>{li(d['incluye'])}</ul></div><div><div class="m k">Condiciones</div><ul>{li(d['condiciones'])}</ul></div></div>
<div class="m pie"><span>Reservas · WhatsApp o llamada al 2501 5032</span><span>NAVE Café</span></div></section></html>"""

async def main():
    from playwright.async_api import async_playwright
    async with async_playwright() as pw:
        b = await pw.chromium.launch(executable_path=a.chrome); g = await b.new_page()
        await g.set_content(html); await g.evaluate("document.fonts.ready")
        await g.pdf(path=a.salida, width="816px", height="1056px", print_background=True); await b.close()
asyncio.run(main())
