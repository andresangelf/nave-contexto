# Salas de NAVE Café en 3D

Siete salas: Hangar, Voyager, Atlantis, Artemis, Founders, Eagle y Garage.

## Cómo abrirlo

1. Descomprime la carpeta completa. No saques archivos sueltos: el visor los necesita juntos.
2. Doble clic en `Abrir visor.html`. Funciona sin internet. Probado en Chrome; en Safari y Edge debería abrir igual, pero no se ha probado.
3. Arriba eliges la sala, abajo la distribución. Los cuatro botones cambian entre verla desde arriba, pararte en la entrada, pararte al fondo o ver los renders.

Por dentro se camina con las flechas o con un clic en el piso, y se mira arrastrando. Los renders están también en la carpeta `renders/`, listos para usarse.

## Distribuciones y personas

| Sala | Distribuciones |
|---|---|
| Hangar | Cóctel 40 sentadas, escuela 32, auditorio 70 |
| Voyager | Reunión (como en las fotos), escuela 12, escuela 16 |
| Atlantis | Reunión 6, escuela 8, auditorio 12 |
| Artemis | Escuela 8 (como en las fotos), reunión 6, auditorio 12 |
| Founders | Reunión 6, escuela 5, auditorio 10 |
| Eagle | Reunión 8, en U 8, escuela 12 |
| Garage | Sala (como en las fotos), cóctel 20 sentadas, auditorio 24 |

Son cálculos sobre los planos, no un aforo oficial. Las distribuciones que no salen en las fotos son propuestas: algunas piden más sillas o mesas de las que hoy tiene la sala. En Garage, el cóctel y el auditorio usan los muebles del Hangar.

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
3. `python fuente/hacer.py renders eagle` y `python fuente/hacer.py visor eagle rehacer=1`: rehacen los renders y los datos del visor de una sala.
4. Una sala nueva se agrega también en `visor/salas.js`.
5. `fuente/empaquetar.sh carpeta_de_salida` arma la carpeta con todo y el .zip.

El programa del visor es `fuente/visor-src/visor.js`; se empaqueta con esbuild y three en `visor/visor.js`.
