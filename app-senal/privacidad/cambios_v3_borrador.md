# Política de NAVE Señal, v3: PUBLICADA el 29 dic 2026 (~21:40 UTC), aprobada por Ángel (plazo 12 meses). HTML publicado en sitio_v3/

Solo lo que cambia respecto a la v2. Falta el visto bueno de Ángel y decidir el plazo de conservación.

## 1. Fecha (primera línea)
Última actualización: [fecha de publicación] (el agente puede tomar y confirmar reservas de salas)

## 2. En «De los mensajes» (agregar al final de la lista)
- *Reservas de salas:* si pides una sala por WhatsApp, guardamos la sala, la fecha y la hora, el número de personas, el nombre que nos das, tu número de teléfono, el total a pagar y la fecha en que se hizo la reserva.

## 3. En «Uso de inteligencia artificial» (reemplaza el punto 2)
2. **Enviar algunas respuestas sin revisión previa.** Las preguntas con respuesta fija (ubicación, horario, qué incluyen las salas y sus precios) pueden contestarse solas.
4. **Tomar y confirmar reservas de salas.** Si pides una sala, el agente revisa en nuestra base si está libre y, si lo está, la reserva y te la confirma por WhatsApp, sin que una persona la revise antes. Esto aplica a las seis salas de reunión. El Hangar y los eventos no los toma el agente: los cotiza una persona. El agente no cobra: el pago es en persona, en NAVE Café, antes de entrar, y cancelar no tiene penalización.

## 4. En «Qué se envía» (agregar)
Para reservar, el servicio de OpenAI lee el texto que escribes, así que **el nombre y los datos de la reserva que nos escribas sí llegan a OpenAI** (el número de teléfono y los correos se reemplazan antes del envío). La reserva se guarda en nuestra base, no en OpenAI.

## 5. En «Decisiones» (reemplaza el párrafo)
Las respuestas automáticas se limitan a la información fija descrita arriba y a las reservas de salas con sus reglas: el agente solo puede reservar si el espacio está libre en el calendario de NAVE, dentro del horario y sin pasar de la capacidad. No cobra, no cancela ni cambia reservas hechas, y no cotiza el Hangar ni eventos. Los pagos, los cambios, las cancelaciones, las quejas y todo lo que el agente no pueda resolver los atiende una persona.

## 6. Cómo pedir a una persona (párrafo nuevo, tras «Decisiones»)
Puedes pedir hablar con una persona del equipo en cualquier momento escribiendo «quiero hablar con una persona». El agente deja de responder en esa conversación y avisa al equipo para que te escriba. Una persona del equipo también puede ver y corregir cualquier reserva.

## 7. En «Dónde se guardan y por cuánto tiempo», sección de la nube (agregar)
- *Reservas de salas:* los datos descritos arriba se guardan en la nube y se borran **12 meses después de la fecha de la reserva** (PROPUESTA: Ángel decide el plazo). Las reservas canceladas se guardan hasta esa misma fecha para que el calendario no se confunda.
- *Hoja de reservas en Google Drive:* las mismas reservas se copian a una hoja de cálculo en el Google Drive de NAVE, a la que solo accede el equipo autorizado, y se borran de ahí en el mismo plazo. Google actúa como proveedor técnico de NAVE (agregar a «Con quién se comparte»).

## 8. En «Tus derechos» (agregar)
Si quieres que borremos una reserva tuya antes de ese plazo, escríbenos a marketing@nave.company. Al borrarla, la sala queda libre otra vez.

## Para decidir (Ángel)
1. Plazo de las reservas: propuesta 12 meses después de la fecha reservada (sirve para facturas, quejas y repetir reservas). Alternativa más corta: 90 días.
2. ¿Aviso corto al confirmar? Por ejemplo, «Soy el asistente de IA de NAVE Café. Guardamos tu nombre y teléfono para gestionar tu reserva, y los borramos 12 meses después de la fecha». Lo recomiendo; no uses «solo para esta reserva», porque contradice el plazo.

## Estado
Publicada en https://nave-senal-privacidad-angel-b9fe.vercel.app/privacidad-senal/ y /eliminar-datos-senal/ (mismas direcciones). Borrado real: pg_cron «senal-reservas-borrado» diario borra reservas 12 meses después de su fecha. Falta: la hoja de Drive debe borrarse con el mismo plazo.
