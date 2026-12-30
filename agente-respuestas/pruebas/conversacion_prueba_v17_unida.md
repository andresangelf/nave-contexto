# Recorrido con el modelo real sobre la versión unida (datos inventados, sin WhatsApp, sin filas en senal.reservas)

## Escenario 1
```
CLIENTE: Hola, quiero reservar una sala mañana a las 3 de la tarde, somos 5
NAVE: ¡Hola! Qué gusto saludarte. Soy el asistente de IA de NAVE Café y puedo ayudarte a elegir tu sala, darte precios y preparar tu cotización. Si en algún momento prefieres hablar con una persona del equipo, solo pídemelo.
¡Gracias! Ya anoté el miércoles 30 de diciembre a las 3:00 p. m. para 5 personas. Para ver qué salas te sirven solo me falta cuántas horas la necesitas. Con eso te muestro las salas que están libres.
CLIENTE: por 2 horas
NAVE: Para el miércoles 30 de diciembre, de 3:00 p. m. a 5:00 p. m., estas salas están libres y les caben 5 personas:
1. Artemis: hasta 6 personas, $15 la hora ($30 en total)
2. Voyager: hasta 10 personas, $20 la hora ($40 en total)
3. Eagle: hasta 10 personas, $25 la hora ($50 en total)
4. Garage: hasta 10 personas, $30 la hora ($60 en total)
¿Cuál te gustaría? Puedes responder con el número o con el nombre.
---
NAVE: Artemis · hasta 6 personas · $15 la hora
---
NAVE: Voyager · hasta 10 personas · $20 la hora
---
NAVE: Eagle · hasta 10 personas · $25 la hora
[fotos enviadas hasta ahora: 3]
CLIENTE: la de $20
NAVE: ¿Qué tipo de distribución te gustaría para la sala Voyager?
Tenemos:
1. Formato auditorio, perfecto para charlas, presentaciones y conferencias.
2. Formato escuela, ideal para clases, talleres prácticos y sesiones de trabajo.
3. Formato reunión, pensado para juntas de equipo, entrevistas y conversaciones alrededor de una mesa.
Responde con el número o con el nombre.
[fotos enviadas hasta ahora: 3]
CLIENTE: escuela
NAVE: ¡Perfecto! Sala Voyager en formato escuela. Para dejar tu reserva lista necesito:
1. Nombre y apellido
2. Número de DUI (lo pedimos para la factura y por seguridad ante un uso indebido de las salas)
3. Correo electrónico
4. Empresa u organización (o «a título personal»)
5. Cómo pagarás: tarjeta o efectivo (siempre en el local)
Tu teléfono ya lo tenemos por este WhatsApp. Puedes mandármelos todos juntos.
[fotos enviadas hasta ahora: 3]
CLIENTE: Marta Pérez, mi DUI es 12345678-4, empresa Café Pruebas S.A., correo marta@correo.test
NAVE: ¡Gracias! Para dejar tu reserva lista solo me falta cómo pagarás: tarjeta o efectivo.
[fotos enviadas hasta ahora: 3]
CLIENTE: pago en efectivo
NAVE: ¡Listo, Marta! Tu reserva quedó confirmada: sala Voyager en formato escuela, el miércoles 30 de diciembre, de 3:00 p. m. a 5:00 p. m., para 5 personas. Total: $40 ($20 por hora).
El pago es en persona, aquí en NAVE Café, antes de entrar, con tarjeta o en efectivo, y cancelar no tiene ningún costo. Si necesitas cambiarla, o prefieres hablar con una persona del equipo, solo dímelo.
Te esperamos en #242, Pasaje Los Pinos, Colonia Escalón. Ubicación: https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6
[fotos enviadas hasta ahora: 3]
CLIENTE: gracias
(no responde) [avisar: Agradecimiento sin plantilla específica]
[fotos enviadas hasta ahora: 3]
CLIENTE: una duda, ¿tienen parqueo?
NAVE: Nos encuentras en #242, Pasaje Los Pinos, Colonia Escalón, San Salvador. Tenemos parqueo interno, así que llegas con tranquilidad.
https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6
Abrimos de lunes a sábado de 7:00 a. m. a 7:00 p. m., y domingos de 7:00 a. m. a 6:00 p. m.
Te esperamos con un buen café. ¿Quieres que te ayude a reservar una sala?
[fotos enviadas hasta ahora: 3]
RESERVAS (simuladas): [{"sala":"Voyager","fecha":"2026-12-30","hora_inicio":15,"horas":2,"personas":5,"nombre":"Marta Pérez","telefono":"50370000000","contacto":"c1","numero_id":"n","distribucion":"escuela","dui":"(ok)","correo":"(ok)","empresa":"Café Pruebas S.A.","metodo_pago":"efectivo"}]
¿El modelo vio DUI/correo?: no
```

## Escenario 2
```
CLIENTE: buenas, necesito una sala para mañana a las 9 am, somos 4, por 3 horas
NAVE: ¡Hola! Qué gusto saludarte. Soy el asistente de IA de NAVE Café y puedo ayudarte a elegir tu sala, darte precios y preparar tu cotización. Si en algún momento prefieres hablar con una persona del equipo, solo pídemelo.
Para el miércoles 30 de diciembre, de 9:00 a. m. a 12:00 p. m., estas salas están libres y les caben 4 personas:
1. Artemis: hasta 6 personas, $15 la hora ($45 en total)
2. Voyager: hasta 10 personas, $20 la hora ($60 en total)
3. Eagle: hasta 10 personas, $25 la hora ($75 en total)
4. Garage: hasta 10 personas, $30 la hora ($90 en total)
¿Cuál te gustaría? Puedes responder con el número o con el nombre.
---
NAVE: Artemis · hasta 6 personas · $15 la hora
---
NAVE: Voyager · hasta 10 personas · $20 la hora
---
NAVE: Eagle · hasta 10 personas · $25 la hora
[fotos enviadas hasta ahora: 3]
CLIENTE: la 1
NAVE: ¿Qué tipo de distribución te gustaría para la sala Artemis?
Tenemos:
1. Formato auditorio, perfecto para charlas, presentaciones y conferencias.
2. Formato escuela, ideal para clases, talleres prácticos y sesiones de trabajo.
3. Formato reunión, pensado para juntas de equipo, entrevistas y conversaciones alrededor de una mesa.
Responde con el número o con el nombre.
[fotos enviadas hasta ahora: 3]
CLIENTE: reunión
NAVE: ¡Perfecto! Sala Artemis en formato reunión. Para dejar tu reserva lista necesito:
1. Nombre y apellido
2. Número de DUI (lo pedimos para la factura y por seguridad ante un uso indebido de las salas)
3. Correo electrónico
4. Número de teléfono
5. Empresa u organización (o «a título personal»)
6. Cómo pagarás: tarjeta o efectivo (siempre en el local)
Puedes mandármelos todos juntos.
[fotos enviadas hasta ahora: 3]
CLIENTE: ¿para qué necesitan el DUI?
NAVE: El DUI lo pedimos para emitir tu factura y por seguridad, ante cualquier uso indebido de las salas. Cuando lo tengas a la mano, mándamelo junto con los demás datos y seguimos con tu reserva.
[fotos enviadas hasta ahora: 3]
CLIENTE: Luis Gómez, DUI 12345678-9, a título personal, luis@correo.test, tarjeta
NAVE: Ese número de DUI no parece completo. ¿Puedes revisarlo y mandármelo otra vez? Además me falta tu número de teléfono.
[fotos enviadas hasta ahora: 3]
CLIENTE: perdón, es 12345678-4
NAVE: ¡Gracias! Para dejar tu reserva lista solo me falta tu número de teléfono.
[fotos enviadas hasta ahora: 3]
CLIENTE: gracias
(no responde) [sugerir: Confianza baja.]
[fotos enviadas hasta ahora: 3]
CLIENTE: mi teléfono es 7123 4567
NAVE: ¡Listo, Luis! Tu reserva quedó confirmada: sala Artemis en formato reunión, el miércoles 30 de diciembre, de 9:00 a. m. a 12:00 p. m., para 4 personas. Total: $45 ($15 por hora).
El pago es en persona, aquí en NAVE Café, antes de entrar, con tarjeta o en efectivo, y cancelar no tiene ningún costo. Si necesitas cambiarla, o prefieres hablar con una persona del equipo, solo dímelo.
Te esperamos en #242, Pasaje Los Pinos, Colonia Escalón. Ubicación: https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6
[fotos enviadas hasta ahora: 3]
RESERVAS (simuladas): [{"sala":"Artemis","fecha":"2026-12-30","hora_inicio":9,"horas":3,"personas":4,"nombre":"Luis Gómez","telefono":"71234567","contacto":"c1","numero_id":"n","distribucion":"reunion","dui":"(ok)","correo":"(ok)","empresa":"A título personal","metodo_pago":"tarjeta"}]
¿El modelo vio DUI/correo?: no
```

## Escenario 3
```
CLIENTE: quiero reservar mañana a las 10, somos 3, 2 horas
NAVE: ¡Hola! Qué gusto saludarte. Soy el asistente de IA de NAVE Café y puedo ayudarte a elegir tu sala, darte precios y preparar tu cotización. Si en algún momento prefieres hablar con una persona del equipo, solo pídemelo.
Para el miércoles 30 de diciembre, de 10:00 a. m. a 12:00 p. m., estas salas están libres y les caben 3 personas:
1. Artemis: hasta 6 personas, $15 la hora ($30 en total)
2. Voyager: hasta 10 personas, $20 la hora ($40 en total)
3. Eagle: hasta 10 personas, $25 la hora ($50 en total)
4. Garage: hasta 10 personas, $30 la hora ($60 en total)
¿Cuál te gustaría? Puedes responder con el número o con el nombre.
---
NAVE: Artemis · hasta 6 personas · $15 la hora
---
NAVE: Voyager · hasta 10 personas · $20 la hora
---
NAVE: Eagle · hasta 10 personas · $25 la hora
[fotos enviadas hasta ahora: 3]
CLIENTE: la 2
NAVE: ¿Qué tipo de distribución te gustaría para la sala Voyager?
Tenemos:
1. Formato auditorio, perfecto para charlas, presentaciones y conferencias.
2. Formato escuela, ideal para clases, talleres prácticos y sesiones de trabajo.
3. Formato reunión, pensado para juntas de equipo, entrevistas y conversaciones alrededor de una mesa.
Responde con el número o con el nombre.
[fotos enviadas hasta ahora: 3]
CLIENTE: auditorio
NAVE: ¡Perfecto! Sala Voyager en formato auditorio. Para dejar tu reserva lista necesito:
1. Nombre y apellido
2. Número de DUI (lo pedimos para la factura y por seguridad ante un uso indebido de las salas)
3. Correo electrónico
4. Empresa u organización (o «a título personal»)
5. Cómo pagarás: tarjeta o efectivo (siempre en el local)
Tu teléfono ya lo tenemos por este WhatsApp. Puedes mandármelos todos juntos.
[fotos enviadas hasta ahora: 3]
CLIENTE: Ana Ruiz, a título personal, ana@correo.test, efectivo, no tengo DUI
(no responde) [avisar: No tiene DUI]
[fotos enviadas hasta ahora: 3]
RESERVAS (simuladas): []
¿El modelo vio DUI/correo?: no
```

Nota: en el escenario 1, tras el cambio final, «gracias» y «perfecto, gracias» después de confirmar quedan en «nada» y «¿y se puede cambiar la hora?» pasa a una persona.
