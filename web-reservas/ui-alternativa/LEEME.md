# Reservas de NAVE Café · versión alternativa de la UI

22 de diciembre de 2026. Diseño en Figma, página «Nave Café · Reservas (alternativa)»:
https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1199-1019

El sitio publicado no se tocó.

## Pantallas por paso

| Paso | Qué resuelve | Computadora | Celular |
| --- | --- | --- | --- |
| 1 | Cuántos, qué día y a qué hora | Paso1_cuantos_dia_hora_computadora.png | Paso1_cuantos_dia_hora_celular.png |
| 1 | Elegir día y hora | Paso1_elegir_dia_y_hora_computadora.png | Paso1_elegir_dia_y_hora_celular.png |
| 2 | Elegir entre las salas libres | Paso2_salas_libres_computadora.png | Paso2_salas_libres_celular.png |
| 2 | Ver la sala | Paso2_ver_la_sala_computadora.png | Paso2_ver_la_sala_celular.png |
| 2 | Hora recién ocupada | Paso2_hora_ocupada_computadora.png | Paso2_hora_ocupada_celular.png |
| 2 | Foto ampliada | Paso2_foto_ampliada_computadora.png | |
| 3 | Datos y confirmar | Paso3_datos_y_confirmar_computadora.png | Paso3_datos_y_confirmar_celular.png |
| 4 | Reserva lista | Paso4_reserva_lista_computadora.png | Paso4_reserva_lista_celular.png |

Cada pantalla tiene su versión en modo oscuro en `oscuro/`, con el mismo nombre terminado en `_oscuro.png`. La foto ampliada es igual en los dos modos.

## Retícula

- Computadora: 1440 px, 12 columnas de 86, separación 24, margen 72 (Reticula_12_columnas.png).
- Celular: 390 px, 4 columnas, separación 16, margen 20.

## Dirección visual

- El tablero lleva texto suelto en filas amplias, con líneas finas. Ya no hay una casilla por letra (Ángel, 22 dic).
- Degradados ligeros y trama de puntos tomados de la línea gráfica de LIFTOFF (Ángel, 22 dic). La trama nunca queda detrás de un texto.
- Esquinas cortadas en el tablero, el pase de la reserva lista y las fotos grandes de los pasos 1 y 4 en computadora, como en LIFTOFF.
- En la elección de hora, las horas libres van sin caja, la elegida se resalta y las ocupadas salen tachadas.

## Tablero de horas libres

- Es el tablero de salidas de la web actual, puesto a vender: hora, sala, personas, precio y botón Reservar, que lleva al paso 3.
- Va debajo del buscador, a 12 columnas en computadora y a todo el ancho en celular.
- Necesita la disponibilidad real del sistema (punto 4 de la lista de cambios).

## Paneles de admin y host

Están en `paneles/`, con su propio LEEME.md.

## Decisiones

- Hangar: se reserva a $60 la hora (Ángel, 22 dic). Aparece en resultados desde 12 personas, que es el mínimo publicado en el sitio.
- Cancelar no tiene costo y se paga en persona, antes de entrar (Ángel, 22 dic).
- NAVE cierra el 24, 25 y 31 de diciembre y el 1 de enero (Ángel, 22 dic).
- Duraciones: 1, 2 y 3 horas, medio día (4 h) y día completo (8 h) en las salas pequeñas (Ángel, 22 dic).
- El modo oscuro sigue el ajuste del dispositivo y se cambia con el ícono del encabezado.
- Texto oscuro sobre naranja: contraste 4.54. Ningún texto de la interfaz baja de 13 px. La ficha provisional de Eagle es una imagen y su letra sí es más pequeña.
- Ejemplo usado en todas las pantallas: 6 personas, martes 29 de diciembre, 8:00 a 10:00 a. m. Los datos de Andrea, las horas ocupadas y las filas del tablero son inventados.

## Por confirmar

- «Quiero pedir algo de la barra»: falta definir cómo lo atiende el equipo.
