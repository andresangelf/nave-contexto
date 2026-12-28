# NAVE Café · Stories y video integrado, versión house (17 dic 2026)

Rehechas a pedido de Ángel: menos épicas, música house, más dinámicas y con el naranja exacto de la línea gráfica, Ignición #E55C41. La versión anterior, más épica, queda en `../` como referencia descartada.

| Archivo | Duración | Música (Epidemic Sound) | Texto |
|---|---|---|---|
| NAVE_Cafe_nave.mp4 (integrado) | 18.4 s | By Your Side, West & Zander, 124 BPM | Houston, tenemos una idea: que el café sea el punto de partida. / Salas para tu tripulación. / Espacio para trabajar y conversar. / Aquí las ideas se arman y despegan. |
| NAVE_Cafe_llegada.mp4 | 12.9 s | Shockwave, Mizlo, 121 BPM | Café de especialidad. / La barra te recibe al entrar. |
| NAVE_Cafe_barra.mp4 | 11.6 s | I Feel Good, Uh (Instrumental Version), Gloria Tells, 124 BPM | Espresso o filtrado. / Pide el que gustes. Etiquetas: Origami, Chemex, Prensa francesa, AeroPress |
| NAVE_Cafe_salas.mp4 | 11.6 s | By Your Side | Salas para tu tripulación. / Para reunirte, pensar y cerrar la cubierta. Etiquetas: Eagle, Artemis, Atlantis, Voyager |
| NAVE_Cafe_espacio.mp4 | 11.9 s | Shockwave | Un lugar para trabajar y conversar. / Ideas que todavía no tienen nombre. |

Ajuste 2 (feedback de Ángel): transiciones del integrado corregidas (el barrido Ignición entraba tarde y la intro tapaba la primera toma) y pantalla final minimal: logo más chico y textos en IBM Plex Mono, mayúsculas, 24 px, sin píldora ni punto, y estática: el logo no se anima ni sigue el ritmo.

Sistema: cortes al pulso, barrido Ignición en los cambios de sección y palabra clave sobre bloque Ignición. Etiquetas en Lenia Mono y cierre en Crema con el logo en Espacio y la dirección (#242, Pasaje Los Pinos, Colonia Escalón). Copy con voz Houston, sin exclamaciones. Audio a −14 LUFS.
Pendiente: confirmar los nombres de salas y métodos, y que la licencia de Epidemic Sound cubra la cuenta de Instagram.

Ajuste 3: se corrigió el tirón en la reproducción. El render leía mal las tomas cuando una misma toma se usaba dos veces o arrancaba a mitad del archivo, y repetía o saltaba cuadros. Ahora cada plano es un archivo propio, exacto al cuadro (30 fps, todo intra), que empieza en cero. En Espacio se reemplazó la toma de la ventana, que temblaba de origen. El cierre del integrado ahora dice «Aquí las ideas se arman y despegan.».

Ajuste 4 (21 dic 2026): saltos durante el paneo. El Ajuste 3 no señaló la causa principal. Las stories cortaban dentro de una misma toma en movimiento: la imagen daba un golpe de zoom y, en la barra, además se corría de lugar. En Barra pasaba en los segundos 2, 6 y 7. Ahora cada toma corre continua y solo se corta al pasar a otra distinta. Mismo arreglo en Llegada, Salas y Espacio; en Espacio, el último plano pasó a ser el de los métodos de filtrado. El integrado no tenía cortes internos y no cambió.

Ajuste 5 (21 dic 2026): Barra cambia de canción a «I Feel Good, Uh (Instrumental Version)» de Gloria Tells, para no repetir «Rust and Stone», que usa el Reel de usos de sala.

Ajuste 6 (28 dic 2026): Llegada con croquis. `NAVE_Cafe_llegada_croquis.mp4` (20.8 s) suma, entre la barra y el cierre, un croquis animado de cómo llegar. `NAVE_Cafe_croquis_llegada.png` es el mismo croquis fijo.
- Texto: «A una cuadra del Paseo Escalón.»
- Ruta: desde Galerías, Paseo Escalón hacia el poniente, pasar Fuentes Beethoven, derecha en 77 Av. Norte, izquierda en Pasaje Los Pinos. Coincide con la ruta en carro de Google Maps (700 m desde Galerías).
- Referencias: Fuentes Beethoven, C.C. El Paseo, Galaxy Bowling y Típicos Margoth, cotejadas en OpenStreetMap y Google Maps. Calles a escala, con datos © colaboradores de OpenStreetMap (ODbL); el crédito va en el croquis.
- Música: el mismo tema, extendido cuatro compases.
- `croquis-fuente/` tiene el código. No incluye tipografías ni música.
