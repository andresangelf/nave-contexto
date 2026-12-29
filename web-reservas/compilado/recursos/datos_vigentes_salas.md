# Salas de NAVE Café: datos vigentes

22 de diciembre de 2026. Con estos datos se trabaja cualquier diseño o pieza nueva. Los problemas del sitio y la lista de cambios están en [la revisión](revision_ux_reserva_de_salas.md).

## Salas y reglas

Los precios y las horas son los que están publicados hoy en la web, en el orden que pidió Ángel.

| Sala | Personas | Precio por hora | Se reserva por |
| --- | --- | --- | --- |
| Eagle | 10 | $25 | 1, 2, 3 o 4 horas, o día completo (8) |
| Voyager | 10 | $20 | 1, 2, 3 o 4 horas, o día completo (8) |
| Atlantis | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Artemis | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Founders Room | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Garage | 10 | $30 | 1, 2, 3 o 4 horas |
| Hangar | 70 | Se cotiza por evento | Según el evento |

- **Equipo, igual en todas:** televisión, aire acondicionado, pizarra, plumones, mesas y sillas modificables, y WiFi. Las fichas incluyen agua y café, menos la del Hangar.
- **Contacto:** llamadas y WhatsApp al +503 2501 5032.
- **Dirección:** #242, Pasaje Los Pinos, Colonia Escalón, con parqueo interno. [Ver en el mapa](https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6).
- **Horario:** lunes a sábado de 7:00 a. m. a 7:00 p. m.; domingo de 7:00 a. m. a 6:00 p. m.
- **Días cerrados:** 24, 25 y 31 de diciembre y 1 de enero.
- **Pago y cancelación:** se paga en persona, antes de entrar. Cancelar no tiene costo.
- **Montajes del Hangar:** auditorio (70), escuela y cóctel. El sitio dice «Tipo colegio» con 22 y todavía muestra «Mesa de trabajo» con 12, que ya no va. Ángel decidió dejar escuela y cóctel también en 70 por ahora (provisional).
- **Cerraduras:** NAVE no tiene cerraduras electrónicas. No se promete PIN ni apertura remota.
- **Permisos:** host ve el día, marca llegada y pago, y puede bloquear salas. Precios, fotos y usuarios quedan solo para admin.
- **No usar las calificaciones guardadas en el sitio** (4.9 con 14 a 45 reseñas por sala). La web no las muestra y no encontré de qué clientes salen.

## Textos propuestos para la web

Decidido por Ángel (22 dic): el sitio y Houston hablan de «tú».

| Hoy dice | Diría |
| --- | --- |
| Bloquear Franja y Continuar ($30.00) | Reservar por $30 |
| Duración del Vuelo | ¿Cuánto tiempo? |
| Aforo: 5 a 8 Pax | ¿Cuántos son? |
| ¡Casi! Franja en curso · Código HTTP 409 · Colisión de reserva | Esa hora se acaba de ocupar. Tienes libre a las 16:00, o a la misma hora en Atlantis |
| Reserva instantánea con candado atómico en memoria y validación GiST en base de datos | Reserva en un minuto y paga en el local |
| Garantía fianza: $0.00 | Quitarlo: hace pensar en un cobro que no existe |
| Se paga en el local al finalizar tu visita | Pagas en persona, antes de entrar. Cancelar no cuesta nada |
| Huésped | Solo el nombre de la persona |
| Reservar el Sala Hangar | Reservar el Hangar |
| MQTT\_TLS, HMAC-SHA256, RFC 5545 Sync OK, Sistemas Operativos 100% | Quitarlos |

## Fotos publicadas

Seis salas tienen portada y galería con las fotos editadas por Ángel, tres por sala, solo recortadas. Van en 5:4 horizontal, el formato que mejor aguanta los tres recortes del sitio: tarjeta, foto principal y miniatura cuadrada.

![Catálogo antes y ahora: siete salas, con fotos editadas, ficha de Eagle y datos estandarizados](capturas/catalogo_antes_ahora.jpg)

| Sala | Portada | Segunda foto | Tercera foto (acercamiento) |
| --- | --- | --- | --- |
| Artemis | Pared naranja, TV y rótulo de la sala | Mesas y ventana | TV y pizarra |
| Voyager | Mesa larga con TV y pizarra | Mesa y ventana | TV y pizarra |
| Atlantis | Mesa, TV y pizarra | Mesa y cortinas | TV y pizarra |
| Founders Room | Mesa, TV y pizarra | Mesa y ventana | TV y pizarra |
| Garage | Lounge con pared de ladrillo | Sillón, TV y pizarra | Mesa de centro |
| Hangar | Salón con «Houston, tenemos una idea» | Mesas, desde el otro lado del salón | Rótulo y mesas |

**Eagle lleva la ficha de WhatsApp mientras no haya fotos.** Tiene los mismos datos, con la capacidad actual de 10 personas, acomodados en 5:4 para que ningún recorte del sitio le quite texto.

**Discovery está fuera del catálogo desde el 22 de diciembre.** No tenía ninguna reserva. Quedó archivada en el panel, con su historial, y marcada como no reservable. Su enlace directo todavía abre la página de la sala; cerrarlo le toca al desarrollador.

Para la próxima sesión: pizarras limpias, pantallas encendidas con algo de NAVE, cámara en horizontal y al menos una foto con gente trabajando.

## Ideas que no están en la lista de cambios

- **Un tablero que diga la verdad.** Es lo más memorable del sitio y hoy es decoración. Con datos reales, el mismo tablero podría estar en la web y en la pantalla del café.
- **Reservar por lo que vas a hacer.** «Una entrevista», «un taller para 12», «un lanzamiento». Cada opción propone sala, montaje, duración y total.
- **Todo el día en una mirada.** Una cuadrícula de salas por horas donde se toca el espacio libre. Sirve al cliente con prisa y también a quien atiende el teléfono.
- **El día de la visita.** Un mensaje una hora antes con mapa, parqueo y foto de la puerta. Si la siguiente hora está libre, un botón para extender.
