# Hangar de NAVE Café: medidas y capacidades por distribución

Hecho el 29 de diciembre de 2026 sobre el plano acotado que mandó Ángel. El Hangar son las salas 7, 8 y 9 unidas, con el pasillo que queda entre ellas.

## Cuántas personas caben

| Distribución | Mobiliario | Personas | Pasillos |
|---|---|---|---|
| Cóctel | 10 mesas altas redondas de 0.60 m y 40 sillas altas | 40 sentadas. Unas 70 si 30 se quedan de pie | Paso de 0.82 m desde la entrada hasta el frente y las puertas del fondo |
| Escuela | 16 mesas de 1.20 × 0.50 m con dos sillas cada una | 32 | Pasillo central de 1.30 m y uno de 0.97 m que cruza desde la entrada |
| Auditorio | 70 sillas en 8 filas, a 0.80 m una de otra, como en el plano | 70 | Pasillo central de 1.30 m y uno de 1.02 m que cruza desde la entrada |

En las tres quedan libres la entrada desde recepción y las dos puertas del fondo que marca el plano. El punto más angosto es junto a la columna, con 0.75 m.

Otros casos calculados:

- **Escuela al máximo:** 20 mesas y 40 personas, pero tapa las puertas del fondo. Las 70 personas que se usan como dato provisional no caben en escuela.
- **Auditorio con tarima al frente** (3.00 × 1.18 m, como la del evento de las fotos): 60 sillas.

Son cálculos sobre el plano, no un aforo oficial.

## Medidas usadas

- Área interior: 59.6 m².
- Muro de la TV: 6.76 m. Muro del letrero: 8.22 m. Muro del fondo: 6.97 m. Entrada desde recepción: 1.70 m.
- Columna: 0.31 × 0.46 m, dentro del pasillo central.
- El plano dibuja la TV en el muro largo. Las fotos muestran la TV en el muro de 6.76 m y el letrero en el de 8.22 m, y así está en las imágenes.

## Qué es estimado y qué es propuesta

- **Estimado con las fotos, porque el plano no trae alturas:** techo de 2.73 m junto a la TV que sube hasta unos 3.20 m en la viga, viga a 2.12 m, techo plano del fondo a 2.55 m, TV de unas 98 pulgadas y letrero de 1.30 m de ancho. Lo que se ve de la recepción por la puerta es solo una referencia de las fotos.
- **Propuesta:** las mesas altas, las sillas altas y las mesas rectangulares. No salen en las fotos. Las sillas altas siguen la forma y el color de las sillas que ya tiene el café.

## Imágenes

Hay una carpeta por distribución, con tres vistas cada una. La cámara es la misma en las tres distribuciones, para poder comparar:

| Carpeta | Desde arriba | Desde la entrada | Desde el fondo |
|---|---|---|---|
| `1_Coctel/` | `Hangar_1_coctel_desde_arriba.jpg` | `Hangar_1_coctel_desde_la_entrada.jpg` | `Hangar_1_coctel_desde_el_fondo.jpg` |
| `2_Escuela/` | `Hangar_2_escuela_desde_arriba.jpg` | `Hangar_2_escuela_desde_la_entrada.jpg` | `Hangar_2_escuela_desde_el_fondo.jpg` |
| `3_Auditorio/` | `Hangar_3_auditorio_desde_arriba.jpg` | `Hangar_3_auditorio_desde_la_entrada.jpg` | `Hangar_3_auditorio_desde_el_fondo.jpg` |

- **Desde arriba:** quita el techo y baja dos muros para que se vea todo el salón.
- **Desde la entrada:** a la altura de los ojos, parado junto a la puerta de recepción, hacia el letrero y la TV.
- **Desde el fondo:** a la altura de los ojos, en la esquina entre el muro del letrero y las puertas del fondo, hacia la TV y la entrada.

`Hangar_3D_imagenes.zip` trae las tres carpetas juntas.

## Cómo cambiarlas

El código está en `fuente/`. Necesita Blender 5 y un Python con numpy, scipy, scikit-image, shapely y opencv.

1. `python fuente/distribucion.py fuente/distribuciones.json` acomoda los muebles y revisa que nada tape la columna, la entrada ni las puertas.
2. `python fuente/silla.py fuente .0028` rehace las dos sillas en 3D (`silla.npz` y `silla_alta.npz`).
3. `PY=python zsh fuente/final.sh carpeta_de_salida "alto ojo fondo" "coctel escuela auditorio"` genera las nueve imágenes, una por una.

En este repo no están el plano ni las fuentes tipográficas. `st800.ttf` se saca de `StanderdVF.ttf` con fontTools (`instancer`, `wght=800`).
