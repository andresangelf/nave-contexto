# Política de privacidad de NAVE Señal

Última actualización: 29 de diciembre de 2026 (se agregó el uso de inteligencia artificial)

NAVE Señal es una herramienta de uso interno de NAVE (NAVE Café y NAVE Systems, El Salvador). Es una app para Mac que usa el equipo de NAVE para publicar contenido, atender mensajes y revisar resultados de campañas en las páginas de Facebook, las cuentas de Instagram y el WhatsApp Business de NAVE. No es un servicio abierto al público ni se ofrece a otras empresas.

## Qué datos usa

**De las cuentas de NAVE.** Nombre e identificador de las páginas de Facebook, las cuentas de Instagram y el número de WhatsApp Business de NAVE, y el permiso (token) que Meta entrega para operarlas.

**Del contenido que se publica.** Textos, fotos y videos que el equipo programa, con su fecha y su estado.

**De los mensajes.** Cuando una persona escribe a NAVE por WhatsApp, Facebook Messenger o Instagram, la app lee ese mensaje para que el equipo lo vea y responda. Según el canal, guarda:

- *WhatsApp:* el identificador del mensaje y de la persona, su número de teléfono, el nombre de su perfil, el texto, la fecha, el estado de entrega, quién del equipo respondió y una referencia a cada archivo adjunto.
- *Facebook e Instagram:* el nombre o usuario, el identificador, el texto, la fecha y los enlaces temporales a los adjuntos.

Las fotos, audios y documentos que envías no se copian a nuestros servidores: la app los muestra desde Meta cuando alguien del equipo los abre. La app solo lee conversaciones que llegaron a los canales de NAVE.

**De las campañas.** Cifras agregadas de las campañas y publicaciones de NAVE en Meta (alcance, impresiones, clics, gasto y resultados, por período). No contienen datos de personas.

## Para qué se usa

Solo para operar los canales de NAVE: publicar a la hora programada, responder a quienes escriben y entender cómo van las campañas. No usamos estos datos para publicidad ni los vendemos.

## Uso de inteligencia artificial

NAVE usa un agente de atención con inteligencia artificial en los mensajes que llegan a NAVE Café por WhatsApp, solo para estos tres fines. El agente corre en el servicio en la nube de NAVE (Supabase, Estados Unidos) y llama a servicios de inteligencia artificial de terceros:

1. **Redactar borradores de respuesta.** Un servicio de OpenAI, usado con una cuenta de API propia de NAVE, propone una respuesta y una persona de NAVE la revisa antes de enviarla.
2. **Enviar algunas respuestas sin revisión previa.** Las preguntas con respuesta fija (por ejemplo ubicación, horario, qué incluyen las salas y sus precios) pueden contestarse solas. Las consultas sobre disponibilidad, pagos, reservas y el Hangar siempre las atiende una persona.
3. **Revisar conversaciones para mejorar el agente.** Anthropic (Claude) analiza conversaciones recibidas después de la fecha de esta política, con nombres, teléfonos y correos quitados, para que NAVE ajuste las respuestas y las reglas del agente. Las conversaciones anteriores no se usan.

**Qué se envía.** Solo el texto de la conversación reciente (para los borradores, los últimos 6 mensajes), con teléfonos, correos y enlaces reemplazados y sin tu nombre ni tu número. No se envían fotos, audios ni documentos.

**Qué dicen los proveedores.** Según su documentación a diciembre de 2026, OpenAI no usa los datos enviados por su API para entrenar sus modelos, y conserva registros de monitoreo de abuso hasta 30 días. Anthropic no usa para entrenar las conversaciones de una cuenta Claude cuando el ajuste de privacidad para mejorar el modelo está desactivado, como lo mantiene NAVE, y las conserva 30 días. En ambos casos pueden conservar datos más tiempo si la ley lo exige o si detectan un posible incumplimiento de sus normas de uso. Los servidores de estos proveedores de inteligencia artificial están en Estados Unidos.

**Cambios de agente o de proveedor.** NAVE puede cambiar el agente (por ejemplo, reemplazarlo por el asistente Houston) o los proveedores de inteligencia artificial. Lo que dice esta sección sobre qué datos se envían, cómo se limitan las respuestas automáticas y qué se borra a pedido seguirá aplicando, y si cambian los proveedores publicaremos aquí la lista actualizada.

**Decisiones.** Las respuestas automáticas están limitadas a la información fija descrita arriba. Ninguna decisión sobre reservas o pagos la toma la inteligencia artificial sola.

## Dónde se guardan y por cuánto tiempo

**En la Mac del equipo.** Los mensajes de WhatsApp, Facebook e Instagram que se ven en la bandeja, el calendario, la biblioteca y las cifras de campañas. Los mensajes de más de 180 días se eliminan de la Mac, aunque la conversación siga activa, y una conversación sin actividad durante 180 días se elimina completa. Las exportaciones (CSV) las crea el equipo y quedan donde las guarde.

**En un servicio en la nube (Supabase).**
- *Mensajes de WhatsApp:* los datos descritos arriba se guardan en la nube y se borran a los 180 días. Los mensajes de Facebook e Instagram no pasan por la nube.
- *Publicaciones programadas:* el texto y los archivos se guardan hasta que la publicación sale. El historial de publicaciones terminadas se borra a los 60 días.
- *Permiso de Meta:* se guarda en un almacén de secretos del servicio.

**Ubicación.** Los datos de la nube se guardan en servidores de Estados Unidos (región us-east-1). Esto significa que los datos de WhatsApp salen de El Salvador.

**Copias de seguridad.** El plan actual del servicio no hace copias automáticas. Si NAVE cambia de plan y se activan, lo borrado podría permanecer en esas copias unos días más.

## Con quién se comparte

Con nadie, salvo con Meta, que es de donde vienen y adonde van los mensajes y las publicaciones, con el proveedor del servicio en la nube y con los proveedores de inteligencia artificial descritos arriba (OpenAI y Anthropic), que actúan solo como proveedores técnicos de NAVE. No vendemos ni cedemos datos. Si la ley o una autoridad competente lo exigiera, lo cumpliremos.

## Quién accede

Solo las personas del equipo de NAVE autorizadas, mediante la app instalada en su Mac, y quien administra el servicio en la nube. La app no tiene cuentas de usuarios externos.

## Seguridad

Los datos viajan por conexiones seguras (HTTPS). Los permisos y claves se guardan en el Llavero de macOS y en el almacén de secretos (Vault) del servicio en la nube. Los mensajes no llevan un cifrado propio de la app.

## Tus derechos y cómo eliminar tus datos

Si escribiste a NAVE y quieres saber qué guardamos o que borremos tu conversación, escribe a marketing@nave.company con tu nombre y el canal por el que nos escribiste. La borramos de la Mac del equipo y, si fue de WhatsApp, también de la nube, en un plazo de 30 días.

Esto no borra lo que quede en Meta (Facebook, Instagram, WhatsApp), en el WhatsApp del celular de NAVE, en los proveedores de inteligencia artificial (que pueden conservarlo hasta 30 días) ni en otros sistemas de NAVE, como el asistente Houston, que tiene su propio registro. Para esos casos, también puedes pedirlo directamente a Meta o escribirnos y te indicamos cómo.

Si eres parte del equipo y quieres retirar el acceso de NAVE Señal, quítalo en Facebook, Configuración, Integraciones comerciales. Al quitarlo, la app deja de recibir datos de tus cuentas y borramos el permiso guardado.

## Cambios

Si esta política cambia, publicaremos aquí la versión nueva con su fecha.

## Contacto

NAVE · marketing@nave.company · nave.company
