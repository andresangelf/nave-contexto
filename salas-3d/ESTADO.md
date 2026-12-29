# Salas 3D de NAVE Café: estado y relevo

Corte del 29 de diciembre de 2026, 15:35 (hora de la Mac, CST). En la Mac no corre nada y ya no se renderiza ahí: el trabajo sigue en la nube.

## Qué hay
- `Abrir visor.html` + `visor/`: visor local, abre con doble clic y sin internet. `visor/salas.js` es el catálogo; cada distribución es `visor/datos/<id>.js`.
- `fuente/visor-src/visor.js`: fuente del visor. Se empaqueta con esbuild (`--bundle --format=iife --minify`, depende de `three`) en `visor/visor.js`.
- `fuente/exportar.py` + `empacar.py` + `hornear.sh` + `todo.sh`: hornean la luz de una escena de Blender y la dejan en `visor/datos/`.
- `fuente/salas/`: las cinco salas nuevas. `distribuciones.py` (medidas, formatos y revisión de choques) escribe `salas.json`; `sala.py` lo lee y arma la escena; `piezas.py` son materiales y muebles de Voyager. Antes: `preparar.sh`.
- Los renders que muestra el visor están en `hangar-3d/` y `voyager-3d/` del repo; en la carpeta final van en `renders/Hangar` y `renders/Voyager`.

## Completo
- Visor con Hangar y Voyager. Datos en calidad final (3072 px, 64 muestras): `voyager_reunion`, `voyager_escuela12`, `voyager_escuela16`, `hangar_escuela`.
- Medidas y 15 distribuciones, última revisión sin choques.

## A medias
- `hangar_coctel` y `hangar_auditorio`: abren, pero en borrador (1024 px, 24 muestras). Rehacer con `todo.sh 3072 64 hangar_coctel hangar_auditorio`.
- `sala.py`: escrito, **ningún render revisado**. La primera corrida falló por `cCRE`, ya agregado en `piezas.py`; la siguiente se cortó con el reinicio. Esperar más errores.
- `garage.py`: vacío. `sala.py` lo ejecuta si la sala es Garage; debe usar `D['lounge']`, `D['altas']`, `D['bancos']` y `D['plasticas']`.
- Visor: después de los últimos ajustes no se revisaron en pantalla el brillo, la TV del Hangar (salía negra), caminar, la pestaña Renders, pantalla chica ni Safari.

## Falta
1. En `exportar.py`: `cielo` ahora recibe `(x, y)`; las cortinas traen la propiedad `adentro` (vector hacia el cuarto) y hoy se orientan solo por x, y su ancho UV se mide solo en y. `corte` debe usar la altura mínima.
2. En `todo.sh` y `visor/salas.js`: agregar las salas nuevas (`giro`, `ojo.entrada`, `ojo.fondo`, capacidad).
3. Tres renders por distribución: arriba, entrada y fondo. Los de Voyager salieron a 2700x2160 (arriba) y 2400x1600, 128 muestras, y pasan por `fondo.py` o `brillo.py` (ver `final.sh`).
4. `LEEME.md` para Ángel: cómo abrir, cómo sumar una sala, qué es estimado.

`hornear.sh` y `prueba.sh` traen la ruta de Blender de la Mac, y los guiones piden Metal: en Linux hay que cambiar la ruta y usar CPU.

## Medidas y de dónde salen
| Sala | Plano | Techo, m | TV |
|---|---|---|---|
| Atlantis (05) | 4.48 x 3.05 | 2.885 + .072x | muro oeste |
| Artemis (04) | 4.50 x 3.07 | igual a Atlantis, supuesto | muro oeste |
| Founders (03) | 4.47 x 3.05 | 2.86 + .095x | muro sur: el plano dice norte, las fotos sur; mandan las fotos |
| Eagle (01) | 3.80 a 4.75 x 4.80 | 3.44 - .15x | muro oeste |
| Garage | 5.78 x 7.55 con el nicho | 2.72 + .13x, a ojo | muro oeste, altura y posición a ojo |

- x va del muro oeste a la ventana, y del sur al norte. El plano de Garage no trae cotas propias: se escaló con las de Sala 01. Founders también tiene medidas escaladas.
- Techos y TV de Atlantis, Founders y Eagle: ajuste de cámara sobre las fotos, con errores típicos de 2 a 10 px en 1620 px de ancho (dos puntos sueltos llegaron a 29 y 36). En Eagle el ajuste daba 4.02 m en el muro sur y el plano 3.80: se usó el plano.
- Sin resolver: ancho de Voyager, 3.86 m en el plano y 4.23 m en las fotos.
- Capacidad: Atlantis y Artemis 6 reunión, 8 escuela, 12 auditorio. Founders 6, 5 y 10. Eagle 8 reunión, 8 en U, 12 escuela. Garage 20 cóctel y 24 auditorio, con muebles prestados del Hangar.

## Cómo es cada sala en las fotos
- **Atlantis, Artemis y Founders:** ladrillo crema, techo de tablilla de madera con moldura oscura, cortinas grises en todo el muro de la ventana, aire acondicionado encima, una lámpara lineal, alfombra y muebles de Voyager. Atlantis y Artemis tienen naranja el muro de la TV. Atlantis: 4 mesas juntas, 6 sillas. Artemis: 4 mesas separadas, 8 sillas, letrero oscuro sobre la puerta. Founders: muro oeste de ladrillo rojizo con pizarra, viga oscura cerca de la entrada, 4 mesas juntas, 6 sillas.
- **Eagle:** oeste crema con TV y aire, norte naranja con puerta de vidrios y letrero, este crema con cortinas cafés hasta el piso, sur de piedra irregular con cortina angosta y pizarra. Ladrillo más fino. Cinco lámparas. Sillas naranjas con cabecera y base cromada, 4 mesas juntas.
- **Garage:** portón azul marino al sur con bloques de vidrio verde arriba y dos letreros de estacionamiento; bloque crema al oeste con TV; ladrillo granate al norte; concreto pulido; techo blanco texturizado; tres lámparas largas en sentido norte-sur. Muebles, posición aproximada: futón negro (3.6, 3.3) mirando a la TV, mesa baja de madera (2.3, 3.3) de 1.9 x 1.05 y .42 de alto, tapete a rayas (2.5, 3.3) de 2.0 x 2.9, colchoneta negra junto al muro oeste (y 2.2 a 4.0), silla café (.7, 4.6), televisor antiguo sobre mueble (.55, 6.1), refrigerador rojo (3.7, 6.1), dos mesitas de madera y metal (2.2, 1.2), pizarra al suroeste, planta junto al portón, máquina de escribir, libros y teléfono amarillo sobre la mesa.
