# Sala Voyager de NAVE Café: medidas y capacidad en formato escuela

Hecho el 29 de diciembre de 2026 con las dos fotos y el plano acotado que mandó Ángel. En ese plano la sala figura como Sala 06. En el Documento Maestro, Voyager es la S05.

## Cuántas personas caben

| Distribución | Mobiliario | Personas | Pasillo central | De una mesa a la siguiente |
|---|---|---|---|---|
| Escuela para 16, la que pidió Ángel | 8 mesas de 1.20 × 0.60 m con dos sillas cada una, en 4 filas de 2 | 16, justas | 0.72 m en la primera fila, 1.19 m en la última | 0.67 m |
| Escuela para 12 | 6 mesas iguales, en 3 filas de 2 | 12, cómodas | 0.86 m en la primera fila, 1.25 m en la última | 0.86 m |

Con 16 personas:

- La puerta abre completa y nada tapa la TV. La primera fila queda a 0.90 m del muro de la TV, que es también el paso para entrar.
- La silla ocupa 0.53 m de los 0.67 m que hay entre filas. Con la gente sentada nadie pasa por detrás: quien está junto al muro necesita que se levante la persona de al lado.
- La pizarra con ruedas no está en las imágenes. El único lugar donde cabe es frente al muro de la TV: tapa parte de la pantalla y deja el paso en 50 cm. La planta queda en su rincón.

Las 17 personas que marca el plano son solo con sillas, sin mesas. Hoy la sala se publica para 10. Son cálculos sobre las medidas de abajo, no un aforo oficial.

## Mobiliario

Es como el que ya tiene la sala: mesas blancas abatibles con ruedas, sillas naranjas de oficina, TV y planta.

| | Se ven en las fotos | Para 16 | Para 12 |
|---|---|---|---|
| Mesas | 6 | 8, faltan 2 | 6 |
| Sillas | 7 | 16, faltan 9 | 12, faltan 5 |

## Medidas usadas

- Área interior: 23.6 m², con el pasillo de la puerta.
- Largo, de la TV a la ventana: 6.10 m.
- Ancho: 3.00 m en el muro de la TV y 4.23 m en el muro de la ventana.

**El ancho no coincide con el plano, y para 16 personas eso decide.** El plano no lo trae acotado; medido a escala da 2.71 m junto a la TV y 3.86 m junto a la ventana, entre 30 y 37 cm menos. Usé las fotos, porque ahí la alfombra, las mesas, la pizarra y los ladrillos dan todos la misma escala.

- Con el ancho de las fotos caben 16.
- Con el ancho del plano no: el pasillo central quedaría en 0.42 m en la primera fila y 0.56 m en la segunda. Las 12 sí caben, con 0.55 m en la primera.

Se sale de la duda midiendo el muro de la ventana de punta a punta: 4.23 m según las fotos, 3.86 m según el plano.

## Qué es estimado

- **Con las fotos:** el ancho, con un margen de unos 5 cm; las alturas (techo de 2.77 m junto a la TV que sube hasta unos 3.24 m junto a la ventana), las mesas, las sillas, la pizarra de 1.20 × 0.90 m y la TV de unas 70 pulgadas. La escala sale de las losetas de la alfombra, tomadas como de 24 pulgadas.
- **Con el plano, porque no sale en las fotos:** la puerta y el pasillo de la entrada.
- La pantalla con el logo de NAVE Café es un ejemplo.

## Imágenes

| Vista | `Escuela_16_personas/` | `Escuela_12_personas/` |
|---|---|---|
| Desde arriba | `Voyager_escuela_16_desde_arriba.jpg` | `Voyager_escuela_12_desde_arriba.jpg` |
| Desde la entrada | `Voyager_escuela_16_desde_la_entrada.jpg` | `Voyager_escuela_12_desde_la_entrada.jpg` |
| Desde el fondo | `Voyager_escuela_16_desde_el_fondo.jpg` | `Voyager_escuela_12_desde_el_fondo.jpg` |

- **Desde arriba:** quita el techo y baja los muros de la puerta, de la sala vecina y de la ventana para que se vea toda la sala.
- **Desde la entrada:** a la altura de los ojos, del lado de la puerta hacia la ventana.
- **Desde el fondo:** a la altura de los ojos, de la ventana hacia la TV.
- Para que quepan todas las filas, en las vistas de 16 y en la del fondo de 12 la cámara está un paso atrás del muro, que no se dibuja.

`Voyager_3D_escuela_16.zip` trae la carpeta de 16 personas y `Voyager_3D_escuela_12.zip` la de 12.

## Cómo cambiarlas

El código está en `fuente/`. Necesita Blender 5 y un Python con numpy, scipy, scikit-image, shapely y opencv.

1. `python fuente/distribucion.py 16` acomoda las mesas, revisa pasillos y choques y escribe `distribucion_16.json`. Con `12` hace la otra, y con `plano` al final muestra cómo quedaría con el ancho del plano.
2. `python fuente/texturas.py fuente` rehace el ladrillo y la alfombra. `python fuente/silla_oficina.py fuente` rehace la silla.
3. `PERS=16 PY=python zsh fuente/final.sh carpeta_de_salida "alto entrada fondo"` genera las tres imágenes, una por una.

En este repo no están el plano ni las texturas de ladrillo y alfombra, que pesan 34 MB. Se rehacen con el paso 2 antes de generar las imágenes.
