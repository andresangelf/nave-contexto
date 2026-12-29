# Política de NAVE Señal, v4: PUBLICADA el 29 dic 2026, aprobada por Ángel. HTML en sitio_v4/. El DUI es para la factura y por seguridad ante uso indebido de las salas, y va también a la hoja de Google.

Solo lo que cambia respecto a la v3 publicada. Los avisos de privacidad van en el perfil de WhatsApp, no en el mensaje de confirmación; la v3 no promete ningún aviso dentro del mensaje, así que no hay contradicción.

## 1. Fecha
Última actualización: [fecha de publicación] (el agente pide más datos al reservar una sala)

## 2. «De los mensajes», renglón «Reservas de salas» (reemplaza)
- *Reservas de salas:* si pides una sala por WhatsApp, guardamos la sala, la fecha y la hora, el número de personas, la distribución que eliges (auditorio, escuela o cóctel), tu nombre y apellido, tu número de DUI, tu teléfono, tu correo, tu empresa u organización, la forma de pago que usarás (solo la forma, por ejemplo efectivo o tarjeta), el total a pagar y la fecha en que se hizo la reserva. No guardamos números de tarjeta ni de cuentas bancarias y te pedimos que no los escribas en el chat.

## 3. «Para qué se usa» (agregar al final)
Los datos de la reserva se usan solo para gestionarla: identificar a quien reserva y emitir la factura (nombre, apellido, DUI, empresa u organización), confirmar y contactar (teléfono y correo), preparar el cobro en NAVE Café (forma de pago) y preparar la sala (distribución). [PENDIENTE Ángel: confirmar para qué se necesita el DUI. Si es solo para identificar, conviene decirlo así, y valorar si hace falta pedirlo en todas las reservas.]

## 4. «Qué se envía» (reemplaza la frase de la v3 sobre reservas)
Para reservar, el servicio de OpenAI lee el texto que escribes, así que el nombre, la empresa y los datos de la reserva que nos escribas llegan a OpenAI. Antes del envío se reemplazan tu número de DUI, tu teléfono, tu correo y cualquier número de tarjeta. Tu mensaje original sí queda guardado en nuestra base durante el plazo de las conversaciones de WhatsApp (180 días). Los números de tarjeta no se guardan como dato de la reserva. La reserva se guarda en nuestra base, no en OpenAI.

(Comprobado con el hilo de reservas el 29 dic. La frase no dice que el DUI, el correo o la tarjeta «no se guarden»: el mensaje original los puede contener y queda 180 días. Por eso se pide no escribir tarjetas en el chat, ver punto 2.)

## 5. «Dónde se guardan» (ajustes)
- Reservas en Supabase: se agregan los datos nuevos a lo que ya está; mismo plazo (12 meses después de la fecha de la reserva).
- Hoja de reservas en Google Drive: «las mismas reservas, con estos datos, se copian…»; mismo plazo y mismo acceso restringido. [PENDIENTE confirmar que el DUI también va a la hoja; si no, quitarlo de esta frase.]

## 6. «El agente no cobra» (v3, punto 4 de IA): se mantiene
Guardar la forma de pago no contradice «el agente no cobra: el pago es en persona». Se agrega: «El agente solo anota cómo pensarás pagar.»

## Lo que recomiendo
1. Ocultar DUI y correo antes de mandar texto a OpenAI (hoy la v3 dice que teléfonos y correos se reemplazan; el DUI no tiene regla propia: hay que crearla). Con eso se publica la opción A.
2. No pedir el DUI si no hay un motivo claro: es un dato sensible y la política tendría que justificarlo.
3. Que el agente no acepte números de tarjeta: si alguien los escribe, que no los repita ni los guarde.
