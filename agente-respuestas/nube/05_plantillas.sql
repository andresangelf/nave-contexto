-- Generado por generar_plantillas.ts desde whatsapp/respuestas_rapidas_salas.md. No editar a mano.
insert into senal.agente_plantillas (comando, texto) values
  ('/salas', $nave$¡Hola! Gracias por escribir a NAVE Café. Con gusto te ayudamos a reservar una sala. ¿Nos compartes estos datos?

• Fecha
• Hora de inicio y duración
• Número de personas
• Nombre de quien reserva

Con eso te confirmamos qué salas están disponibles.$nave$),
  ('/precios', $nave$Estas son nuestras salas y su precio por hora:

• *Eagle*: hasta 10 personas, $25
• *Voyager*: hasta 10 personas, $20
• *Atlantis*: hasta 6 personas, $15
• *Artemis*: hasta 6 personas, $15
• *Founders Room*: hasta 6 personas, $15
• *Garage*: hasta 10 personas, $30

Para eventos tenemos el *Hangar*, con espacio para hasta 70 personas. Se cotiza según cada evento.

¿Para cuántas personas y qué día la necesitas?$nave$),
  ('/incluye', $nave$Todas las salas incluyen:

• Jarra de café y agua
• Televisión
• Aire acondicionado
• Pizarra y plumones
• Mesas y sillas que se acomodan según tu actividad$nave$),
  ('/disponible', $nave$¡Sí tenemos espacio! La sala *[sala]* está disponible el [fecha], de [hora] a [hora]. El total es de $[total].

¿Te la reservamos? Solo confírmanos el nombre de quien reserva.$nave$),
  ('/ocupada', $nave$Para el [fecha] a las [hora], la sala [sala] ya está reservada. Te podemos ofrecer:

• *[otra sala]* a la misma hora
• *[sala]* a las [otra hora]

¿Cuál te funciona mejor?$nave$),
  ('/confirmada', $nave$¡Tu reserva está lista!

• Sala: *[sala]*
• Fecha: [fecha]
• Hora: [hora] a [hora]
• Personas: [número]
• Total: $[total]
• A nombre de: [nombre]

El pago se hace en NAVE Café, antes de entrar a la sala. Si necesitas cambiar o cancelar, escríbenos por aquí. Cancelar no tiene costo.$nave$),
  ('/pago', $nave$El pago se hace en persona, en NAVE Café, antes de entrar a la sala.

Si necesitas factura, envíanos estos datos:

• Nombre
• NRC
• Correo
• Teléfono$nave$),
  ('/ubicacion', $nave$Estamos en #242, Pasaje Los Pinos, Colonia Escalón. Tenemos parqueo interno.

https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6

Abrimos de lunes a sábado de 7:00 a. m. a 7:00 p. m., y domingos de 7:00 a. m. a 6:00 p. m.$nave$),
  ('/recordatorio', $nave$¡Hola, [nombre]! Te recordamos tu reserva de la sala *[sala]* para el [fecha], de [hora] a [hora].

¿Nos confirmas que vienes? Si necesitas cambiarla o cancelarla, avísanos por aquí.$nave$),
  ('/cancelada', $nave$Listo, [nombre]. Cancelamos tu reserva de la sala [sala] del [fecha], sin ningún costo.

Cuando quieras reservar otra vez, escríbenos por aquí. ¡Te esperamos pronto!$nave$),
  ('/info', $nave$¡Hola! Gracias por tu interés en NAVE Café. Somos una cafetería en la Colonia Escalón, con salas privadas para reuniones, estudio, talleres y eventos.

¿Qué te gustaría conocer? Respóndenos con el número:

1. Salas y precios
2. Espacio para eventos
3. El café y el espacio
4. Dirección y horario

Si ya tienes una fecha en mente, cuéntanos el día y cuántas personas son, y te recomendamos una sala.$nave$),
  ('/evento', $nave$Para eventos tenemos el *Hangar*, con espacio para hasta 70 personas. Lo preparamos como auditorio, escuela o cóctel.

La cotización depende del tipo de evento, el tiempo de uso y lo que necesites. Para preparártela, cuéntanos:

• Tipo de evento
• Fecha y horario
• Número de personas
• Si necesitas algo en especial$nave$),
  ('/espacio', $nave$En NAVE Café puedes venir por un café, trabajar un rato o reunirte con tu equipo. Si necesitas privacidad, tenemos salas que se reservan por hora, para grupos pequeños y hasta 70 personas.

Para tomarte un café no necesitas reservar. ¿Te compartimos la ubicación o prefieres conocer las salas?$nave$),
  ('/todo', $nave$¡Con gusto te contamos todo!

*Salas por hora*
• Hasta 6 personas: Atlantis, Artemis y Founders Room, $15
• Hasta 10 personas: Voyager $20, Eagle $25 y Garage $30

Incluyen televisión, aire acondicionado, pizarra, plumones, café y agua.

*Eventos*
• Hangar: hasta 70 personas. Se cotiza según el evento.

*El café*
Puedes venir sin reservar, a tomarte un café o a trabajar un rato.

*Dónde y cuándo*
#242, Pasaje Los Pinos, Colonia Escalón
https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6
Lunes a sábado de 7:00 a. m. a 7:00 p. m., domingos de 7:00 a. m. a 6:00 p. m.

¿Para qué la necesitarías y cuántas personas serían? Así te recomendamos la mejor opción.$nave$)
on conflict (comando) do update set texto = excluded.texto;
