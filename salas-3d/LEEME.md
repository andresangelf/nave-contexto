# Salas de NAVE Café en 3D

Siete salas: Hangar, Voyager, Atlantis, Artemis, Founders, Eagle y Garage.

## Cómo abrirlo

1. Descomprime la carpeta completa. No saques archivos sueltos: el visor los necesita juntos.
2. Doble clic en `Abrir visor.html`. Funciona sin internet. Probado en Chrome; en Safari y Edge debería abrir igual, pero no se ha probado.
3. Arriba eliges la sala y abajo el formato. Los botones sobre la imagen cambian entre verla desde arriba, pararte en la entrada, pararte al fondo o ver los renders, si ese formato los tiene.
4. En **Personas** cambias la cantidad con − y +, con la barra o escribiendo el número. Las mesas y sillas se reacomodan solas. Si la pizarra o la planta ya no caben, se quitan.

Por dentro se camina con las flechas o con un clic en el piso, y se mira arrastrando. Los renders están también en la carpeta `renders/`, listos para usarse.

## Formatos y personas

| Sala | Escuela | Auditorio | Reunión | Cóctel | Herradura |
|---|---|---|---|---|---|
| Hangar | 2 a 36 | 2 a 70 | | 2 a 40 | 4 a 24 |
| Voyager | 2 a 16 | 2 a 23 | 2 a 18 | | 4 a 8 |
| Atlantis | 2 a 8 | 2 a 12 | 2 a 8 | | |
| Artemis | 2 a 8 | 2 a 12 | 2 a 6 | | |
| Founders | 2 a 5 | 2 a 10 | 2 a 10 | | |
| Eagle | 2 a 12 | 2 a 15 | 2 a 10 | | 4 a 8 |
| Garage | 2 a 10 | 2 a 23 | 2 a 12 | 2 a 20 | |

Son cálculos sobre los planos, **no un aforo oficial**. Con la cantidad máxima la gente queda justa. Tampoco consideran cuántas mesas y sillas hay hoy en cada sala. Herradura son las mesas en U, abiertas hacia la TV. 

**Garage:** sus muebles y objetos (sofá, mesa baja, colchoneta, silla café, televisor antiguo, refrigerador, mesitas, pizarra y planta) nunca se mueven ni se quitan. Cada formato solo suma sillas y mesas alrededor, con muebles del Hangar. El sofá cuenta como 3 lugares; la silla café como 1, menos en Auditorio, porque no mira a la TV. En Escuela todos van en las mesas que se suman. Los renders `Garage_auditorio` y `Garage_coctel` son de antes de esta regla: no muestran esos muebles y ya no salen en el visor.

Los renders son imágenes fijas: muestran una sola cantidad y no cambian con la barra.

## Qué es medido y qué es estimado

| Sala | Planta | De dónde sale |
|---|---|---|
| Atlantis (sala 05) | 4.48 x 3.05 m | Cotas del plano, completadas a escala |
| Artemis (sala 04) | 4.50 x 3.07 m | Cotas del plano, completadas a escala |
| Founders (sala 03) | 4.47 x 3.05 m | A escala: el plano solo acota los escritorios |
| Eagle (sala 01) | 3.80 a 4.75 x 4.80 m | Cotas del plano |
| Garage | 5.78 x 7.55 m con el nicho | A escala, con las cotas de Eagle, que sale al lado en el plano |

- **Alturas de techo:** los planos no las traen. En Atlantis, Founders y Eagle se calcularon con las fotos. Artemis usa las de Atlantis. Garage está a ojo.
- **TV de Founders:** el plano la dibuja en un muro y las fotos la muestran en el de enfrente. Está como en las fotos.
- **Voyager:** el ancho no coincide, 3.86 m en el plano y 4.23 m en las fotos. Se usó el de las fotos.
- **Muebles del Garage:** tamaño y posición a ojo.
- La pantalla con el logo es un ejemplo.

## Cómo cambiar algo (técnico)

El código está en `salas-3d/fuente/` del repo nave-contexto. Necesita Python con `bpy`, `numpy`, `opencv-python-headless` y `shapely`, y una fuente bold en `fuente/salas/st800.ttf`, que no va en el repo.

1. `REPO=.. PY=python zsh fuente/salas/preparar.sh`, una sola vez: junta las piezas y genera las texturas.
2. `fuente/salas/distribuciones.py`: medidas, muebles y revisión de choques. Escribe `salas.json`.
3. `python fuente/hacer.py renders eagle` y `python fuente/hacer.py visor eagle rehacer=1`: rehacen los renders y las salas horneadas de `fuente/horneado/`.
4. `fuente/personas/vaciar.mjs`: de las salas horneadas saca los cuartos vacíos y los muebles sueltos de `visor/datos/`.
5. `fuente/visor-src/distribuir.js`: cómo se acomoda cada formato, con lo que estorba en cada sala. `node fuente/personas/revisar.mjs visor/datos` revisa que nada choque en ninguna cantidad.
6. Una sala nueva se agrega también en `visor/salas.js`.
7. `fuente/empaquetar.sh carpeta_de_salida` arma la carpeta con todo y el .zip.

El programa del visor es `fuente/visor-src/visor.js`, y los nombres de los formatos están en `visor/salas.js`; se empaqueta con esbuild y three en `visor/visor.js`.
