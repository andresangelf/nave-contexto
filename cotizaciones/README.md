# Cotizaciones del Hangar

`cotizar_hangar.py` genera una cotización en PDF de dos páginas (portada y propuesta) con la línea gráfica de NAVE Café. Calcula el IVA (13 %) y el total a partir del subtotal.

1. Copia `ejemplo.json` **fuera del repo** y pon los datos del evento. El repo es público: no subas nombres, teléfonos ni cotizaciones de clientes.
2. `python cotizar_hangar.py datos.json salida.pdf --fuentes CARPETA --logo LOGO.svg` (agrega `--chrome RUTA` si Playwright no encuentra Chromium).

- Fuentes: `public/fonts` del repo `nave-new-cafe` (Standerd y Lenia Mono).
- Logo: `NAVE_Cafe_logo_horizontal_espacio_ignicion.svg`, en la Biblioteca del proyecto.
- El Hangar no tiene precio publicado: el subtotal lo decide Ángel en cada evento.
- La ficha del Hangar no incluye café ni agua. Si el cliente los pide, se cotizan aparte.
