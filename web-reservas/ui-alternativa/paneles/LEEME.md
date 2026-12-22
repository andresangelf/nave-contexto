# Paneles de admin y host · propuesta

22 de diciembre de 2026. Diseño en Figma, página «Nave Café · Paneles admin y host»:
https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1213-865

El sitio publicado no se tocó. Los nombres, teléfonos, reservas y montos son inventados.

## Pantallas

| Panel | Qué resuelve | Computadora | Celular |
| --- | --- | --- | --- |
| Admin 1 | Ver reservas y bloqueos del día por sala | Admin1_calendario_dia_computadora.png | Admin1_calendario_dia_celular.png |
| Admin 2 | Ver la semana | Admin2_calendario_semana_computadora.png | |
| Admin 3 | Bloquear una, varias o todas las salas por varios días | Admin3_bloquear_dias_cerrados_computadora.png | Admin3_bloquear_dias_cerrados_celular.png |
| Admin 4 | Bloquear por horas cuando ya hay una reserva | Admin4_bloquear_con_reserva_computadora.png | Admin4_bloquear_con_reserva_celular.png |
| Admin 5 | Ver y quitar bloqueos | Admin5_lista_de_bloqueos_computadora.png | Admin5_lista_de_bloqueos_celular.png |
| Admin 6 | Confirmar antes de quitar un bloqueo | Admin6_quitar_bloqueo_computadora.png | |
| Admin 7 | Reservas | Admin7_reservas_computadora.png | |
| Admin 8 | Salas | Admin8_salas_computadora.png | |
| Admin 9 | Equipo y permisos | Admin9_equipo_y_permisos_computadora.png | |
| Host 1 | Reservas de hoy y salas libres ahora | Host1_hoy_computadora.png | Host1_hoy_celular.png |
| Host 2 | Reserva en curso | Host2_reserva_en_curso_computadora.png | Host2_reserva_en_curso_celular.png |
| Host 3 | Confirmar antes de liberar una sala | Host3_liberar_sala_computadora.png | |

Todas tienen su versión en modo oscuro en `oscuro/`, con el mismo nombre terminado en `_oscuro.png`.

## Reglas del bloqueo

- Se bloquea una sala, varias o todas; por horas, un día o varios días; con motivo.
- Si ya hay una reserva a esa hora, el panel la muestra antes de guardar. Bloquear nunca cancela una reserva.
- Cada bloqueo dice quién lo puso y se puede quitar.

## Por confirmar

- Reparto de permisos. Confirmado el 22 de diciembre: host puede bloquear salas. El resto sigue como se propuso: host ve el calendario, marca llegada y pago, crea, mueve y cancela reservas, y bloquea salas. Solo admin cambia precios, fotos y datos de las salas, y agrega personas.
- Calendario y Bloqueos de host son las mismas pantallas de admin; no se dibujaron aparte.
- «Más» reúne el catálogo de café y el registro de cambios. No se rediseñaron.
