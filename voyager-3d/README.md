# Sala Voyager de NAVE Café: medidas y capacidad en formato escuela

Hecho el 29 de diciembre de 2026 con las dos fotos y el plano acotado que mandó Ángel. En ese plano la sala figura como Sala 06. En el Documento Maestro, Voyager es la S05.

## Cuántas personas caben

| Distribución | Mobiliario | Personas | Pasillos |
|---|---|---|---|
| Escuela | 6 mesas de 1.20 × 0.60 m con dos sillas cada una, en 3 filas de 2 | 12 | Pasillo central de 0.86 m en la primera fila, 1.06 m en la segunda y 1.25 m en la tercera |

- La primera fila queda a 1.60 m de la TV, como en el plano. Detrás de cada mesa hay 0.86 m para la silla y la persona.
- La puerta abre completa. La pizarra y la planta no tapan la TV ni tocan las mesas.
- No cabe una cuarta fila: quedarían 0.49 m detrás de cada mesa y la silla sola ocupa 0.53 m.
- Las 17 personas que marca el plano son solo con sillas, sin mesas. Hoy la sala se publica para 10.

Son cálculos sobre las medidas de abajo, no un aforo oficial.

## Mobiliario

Es el que ya tiene la sala: mesas blancas abatibles con ruedas, sillas naranjas de oficina, pizarra con ruedas, TV y planta.

- **Mesas:** se usan las 6 que salen en las fotos.
- **Sillas:** en las fotos se ven 7. Para 12 personas faltan 5 iguales.
- La pizarra pasa al muro crema y la planta al otro lado de la TV. En las fotos las dos están delante o al lado de la pantalla.

## Medidas usadas

- Área interior: 23.6 m², con el pasillo de la puerta.
- Largo, de la TV a la ventana: 6.10 m.
- Ancho: 3.00 m en el muro de la TV y 4.23 m en el muro de la ventana.

**El ancho no coincide con el plano.** El plano no lo trae acotado; medido a escala da 2.71 m junto a la TV y 3.86 m junto a la ventana, entre 30 y 37 cm menos. Usé las fotos, porque ahí la alfombra, las mesas, la pizarra y los ladrillos dan todos la misma escala. Si el ancho real fuera el del plano, las 6 mesas siguen cabiendo, pero el pasillo de la primera fila baja de 0.86 a 0.55 m. Se sale de la duda midiendo el muro de la ventana de punta a punta: 4.23 m según las fotos, 3.86 m según el plano.

## Qué es estimado

- **Con las fotos:** el ancho, con un margen de unos 5 cm; las alturas (techo de 2.77 m junto a la TV que sube hasta unos 3.24 m junto a la ventana), las mesas, las sillas, la pizarra de 1.20 × 0.90 m y la TV de unas 70 pulgadas. La escala sale de las losetas de la alfombra, tomadas como de 24 pulgadas.
- **Con el plano, porque no sale en las fotos:** la puerta y el pasillo de la entrada.
- La pantalla con el logo de NAVE Café es un ejemplo.

## Imágenes

Están en la carpeta `Escuela/`:

| Vista | Archivo |
|---|---|
| Desde arriba | `Voyager_escuela_desde_arriba.jpg` |
| Desde la entrada | `Voyager_escuela_desde_la_entrada.jpg` |
| Desde el fondo | `Voyager_escuela_desde_el_fondo.jpg` |

- **Desde arriba:** quita el techo y baja los muros de la puerta, de la sala vecina y de la ventana para que se vea toda la sala.
- **Desde la entrada:** a la altura de los ojos, donde termina el pasillo de la puerta, hacia la ventana.
- **Desde el fondo:** a la altura de los ojos, hacia la TV. La cámara está un paso atrás de la ventana, que no se dibuja, para que quepan las tres filas.

`Voyager_3D_imagenes.zip` trae la carpeta completa.

## Cómo cambiarlas

El código está en `fuente/`. Necesita Blender 5 y un Python con numpy, scipy, scikit-image, shapely y opencv.

1. `python fuente/distribucion.py` acomoda las mesas, revisa pasillos y choques y escribe `distribucion.json`. Con `plano` al final muestra cómo quedaría con el ancho del plano.
2. `python fuente/texturas.py fuente` rehace el ladrillo y la alfombra. `python fuente/silla_oficina.py fuente` rehace la silla.
3. `PY=python zsh fuente/final.sh carpeta_de_salida "alto entrada fondo"` genera las tres imágenes, una por una.

En este repo no están el plano ni las texturas de ladrillo y alfombra, que pesan 34 MB. Se rehacen con el paso 2 antes de generar las imágenes.
