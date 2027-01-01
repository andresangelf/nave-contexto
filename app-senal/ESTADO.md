# NAVE Señal: estado al 1 de enero de 2027, 2:55 p. m.

Versión 1.3.6, puesta en la Mac de Ángel el 1 de enero a la 1:52 p. m. Entra al cerrar y abrir la app. Cuando alguien anula un mensaje en Facebook o Instagram, lo que decía se borra de la nube y de la app, y queda «Mensaje eliminado», igual que en WhatsApp. Meta pide verlo para aprobar los mensajes de Instagram. La 1.3.5, del 30 de diciembre, lleva a Facebook e Instagram lo que ya hacía WhatsApp: quién lleva cada chat, «Reserva hecha», los mensajes de la IA marcados y el botón **Devolver a la IA**. También agrega el botón **Sincronizar** en Mensajes. La 1.3.4, del mismo día, muestra en el calendario lo que se programa directo en la nube. Cada conversación muestra quién la lleva y qué falta, y la app avisa si Meta desconecta WhatsApp. Desde las 2:51 p. m. la IA contesta sola la información fija en conversaciones nuevas. La app de Meta se llama «Nave Señal» y ya está publicada.

## Resumen

La app ya publica en las cuentas reales de NAVE Café. La primera publicación salió el 28 de diciembre a las 12:30 p. m.: una historia en Instagram y Facebook, enviada desde la nube. Los mensajes de Facebook ya se leen, y desde el 30 de diciembre la página de Café también avisa a la nube y la IA contesta ahí. WhatsApp de Café ya recibe y responde mensajes reales, y muestra lo que se contesta desde el celular. Instagram entrega solo los mensajes de personas con un rol en la app. Meta verificó el negocio el 31 de diciembre. Falta la revisión de Meta: Ángel aprobó los textos el 1 de enero, la app está lista para grabar el video y la solicitud no se ha enviado. También falta elegir la cuenta publicitaria.

## Cortes de WhatsApp de Café, 29 de diciembre

Meta desconectó el número de la nube dos veces.

| Corte | Reconectado | Qué coincidió |
|---|---|---|
| Entre las 11:26 y las 11:40 a. m. | 12:23 p. m. | Ángel apagó Meta Agent en el celular |
| Entre las 3:00 y las 3:12 p. m. | A las 3:19 p. m. ya entraban mensajes | La app «Nave Café Barista» ya no aparece suscrita a la cuenta |

Meta no dice la causa. Según su documentación, el número sale de la nube al cambiar de celular, reinstalar WhatsApp Business o volver a registrar el número, entre otras. Que esas coincidencias sean la causa es una deducción. Después de reconectar, la única app suscrita es «Nave Señal»: Houston no recibiría mensajes por «Nave Café Barista».

- Si vuelve a pasar, la app lo avisa y trae los pasos en Ajustes, Mensajes y resultados. Se reconecta desde Meta, en «Nave Café Barista», WhatsApp, Paso 2, Agregar número de teléfono, con el celular a mano y la cuenta NAVE Café que ya existe. Meta Agent debe estar apagado.
- No registrar ni dar de baja el número por la API.
- Para comprobarlo: conectado, el número responde `platform_type: CLOUD_API` e `is_on_biz_app: true`. Desconectado responde `ON_PREMISE`.
- Lo que llegó durante los cortes quedó solo en el celular.
- La tabla `senal.avisos` anota cada aviso de Meta que no se guarda como mensaje: tipo, motivo, hora y cuántas veces. Nunca contenido, nombres, teléfonos ni identificadores. Se borra a los 30 días.

## Mensajes de Facebook por la nube, 30 de diciembre

Ángel pidió que la IA también atienda los mensajes de Facebook. La política de privacidad versión 6, publicada ese día a las 5:04 p. m., ya lo permite.

- **Conectado a las 5:12 p. m.** La página Nave Café avisa a la app «Nave Señal» cuando entra un mensaje, y el aviso llega a `senal-mensajes`. La página de Systems no se conectó.
- **La IA está encendida en Facebook desde las 5:19 p. m.** (`redes_activas`), y hace reservas completas desde las 5:45 p. m. (`redes_reservas`), después de publicar la política versión 7.
- **Instagram quedó conectado a la IA el 1 de enero, 2:43 p. m.** La app «Nave Señal» recibe los avisos de Instagram (campo `messages`), con el mismo destino. El agente responde por la dirección de la página, como documenta Meta (`senal-agente` versión 33). Confirmado a las 2:51 p. m. con un mensaje real de Ángel: entró en un segundo, la IA contestó a los 37 segundos, le llegó a su Instagram y la app lo mostró. Meta empezó a entregar su conversación cuando su cuenta aceptó el rol de evaluadora de la app.
- **Notas de voz de Instagram.** Al leer la conversación, Meta responde que no están admitidas, pero en el aviso sí manda el archivo. La 1.3.7 lo pide a la nube (`nube/10_medios_redes.sql` y la acción `whatsapp_medios_redes`). Está probada con datos simulados y falta publicarla y ponerla en la Mac.
- **Mensajes anulados.** Confirmado el 1 de enero, 3:21 p. m., con un mensaje real de Instagram. `nube/09_anulados.sql` y `senal-mensajes` (versión 13) están publicados desde el 1 de enero, 2:41 p. m. Se comprobó en la nube real con un aviso inventado y firmado, que después se borró. Meta documenta ese aviso para Instagram. Para Messenger no lo documenta, así que ahí podría no llegar.
- **Quién lleva cada chat.** La app 1.3.5 lo muestra en Facebook e Instagram igual que en WhatsApp, y permite devolverlo a la IA. La parte de la nube está publicada desde el 30 de diciembre, 6:24 p. m.: `nube/08_mensajes_ia.sql` y `senal-mensajes` (versión 12).
- **Mensajes de la IA.** La app lee Facebook directo de Meta, donde todo aparece como enviado por la página. Por eso la 1.3.4 marcaba las respuestas de la IA como «Fuera de esta app». Ahora la nube dice qué identificadores escribió la IA.
- **WhatsApp quedó igual.** Mismo destino, los mismos 11 campos y el número conectado. Después del 30 de diciembre siguieron entrando mensajes reales. Con la versión 13 de `senal-mensajes`, del 1 de enero, el número sigue conectado y la app lee sin errores. Falta ver entrar un mensaje nuevo.
- **Permiso para clientes.** `pages_messaging` está en nivel de prueba («Listo para la prueba»). La app tiene dos administradores y ningún otro rol. Al 1 de enero han escrito cuatro perfiles distintos por Messenger, y salieron respuestas a tres de ellos. Todo indica que ya funciona con cualquier cliente. El negocio está verificado desde el 31 de diciembre.
- **Solicitud de revisión.** Está en `revision_meta.md`: textos, aprobados por Ángel el 1 de enero, pasos de prueba y guion del video paso a paso. No se ha enviado.
- **Houston sigue conectado a la página.** El panel de «Nave Café Barista» muestra la página suscrita a `messages`, `messaging_postbacks`, `message_reads`, `message_deliveries` y `messaging_referrals`. Esa app está sin publicar, así que solo atendería a quien tenga un rol en ella. Si alguien del equipo prueba por Facebook con la IA encendida, pueden contestar los dos. Las últimas respuestas que parecen automáticas son del 22 de diciembre.
- **Lo que contesta una persona desde Meta Business Suite** también se avisa: el campo `message_echoes` quedó activo a las 5:15 p. m., junto a `messages`. Sirve para que la IA no conteste encima del equipo. Falta verlo con una respuesta real.
- La consulta `/{página}/subscribed_apps` con la clave de «Nave Señal» solo mostró «Nave Señal», aunque Houston también está suscrito. Para ver a Houston hay que mirar el panel de su app.

## Funciona con las cuentas reales (comprobado el 28 de diciembre)

| Qué | Cómo se comprobó |
|---|---|
| Entrar con Facebook | Los 17 permisos quedaron aceptados |
| NAVE Café vinculada | Página de Facebook e Instagram @nave.cafesv, también en la nube |
| NAVE Systems vinculada | Página de Facebook, también en la nube. No tiene Instagram vinculado |
| Publicar a la hora desde la nube | Historia programada para las 12:30. Instagram la publicó a las 12:30:08 y Facebook a las 12:30:13 |
| Leer mensajes de Facebook de Café | Llegaron 29 conversaciones |
| Recibir WhatsApp de Café | Un mensaje real llegó a la nube a las 3:34 p. m. y Ángel lo vio en la app |
| Responder WhatsApp desde la app | Dos respuestas enviadas a las 3:36 y 3:38 p. m., las dos leídas |
| Ver lo que se responde desde el celular | Seis respuestas del celular llegaron a la nube desde las 5:13 p. m., con `smb_message_echoes` ya activo en Meta |
| Respuestas de la IA | El 29 de diciembre, desde las 3:19 p. m., un cliente recibió dos respuestas automáticas y una sugerida que alguien usó. Las tres quedaron entregadas |
| Respuestas guardadas de salas | Las 14 de `whatsapp/respuestas_rapidas_salas.md` están cargadas en Café, idénticas al archivo. Se eligen en Mensajes y se editan en Biblioteca, Textos |

## Construido y probado solo con datos simulados

La 1.3.6 pasa 226 comprobaciones del motor, 114 de la ventana, 48 de los avisos de WhatsApp y 17 de los mensajes anulados. Ninguna usa cuentas reales.

- **Lo programado directo en la nube aparece en el calendario, nuevo en la 1.3.4.** Puesta en la Mac de Ángel el 30 de diciembre, con 204 comprobaciones del motor. Con la nube real entró el reel recap, ya publicado, en Instagram y Facebook, como una sola publicación. Los 16 envíos en espera ya estaban en el calendario y no se duplicaron ni cambiaron. Falta ver con datos reales uno en espera, con la descarga de su archivo.
  - Cada 5 minutos, al abrir la app y con **Actualizar** en Ajustes, Nube, la app pide la lista a `senal-lista`. Trae lo que espera y lo de los últimos 7 días. Lo recién programado tarda al menos dos minutos en aparecer.
  - Lo mismo, a la misma hora y en dos redes, entra como una sola publicación. Conserva el identificador de cada envío: se puede mover y retirar desde la app, y no se crea otro.
  - El video o la foto se baja a la Biblioteca mientras el envío espera. Lo que ya salió entra con su enlace, sin archivo.
  - Si en la nube cambia la hora, el calendario la sigue. Si allá se retira, queda como borrador.
  - Lo publicado en los últimos 7 días que se haya quitado del calendario antes de la 1.3.4 puede volver a aparecer una vez.
  - `senal-lista` y `senal_listar()` están publicadas desde el 30 de diciembre, 4:14 p. m. Solo leen y piden la llave de la Mac. La función `senal`, que publica, no se tocó.
- **Devolver una conversación a la IA, nuevo en la 1.3.3.** El botón está en la franja de la conversación, junto a quién la lleva.
  - La IA contesta desde el próximo mensaje de esa persona. Lo que ya estaba sin responder sigue en «Falta responder».
  - Sale un aviso con **Deshacer**. Si alguien de NAVE vuelve a escribir, la conversación pasa otra vez a la persona.
  - Si había una reserva a medias, la IA la retoma y vuelve a comprobar que la sala siga libre (decisión de Ángel, 30 de diciembre).
  - Solo aparece con la IA encendida y cuando la nube dice que sabe hacerlo (`reactivable`). La app llama `whatsapp_reactivar_ia` y el servicio llama `senal_agente('reactivar')`. Las dos partes están publicadas desde el 30 de diciembre (`senal-mensajes` versión 9).
- **Sin contraseñas del Llavero, nuevo en la 1.3.2.** Una pieza que no cambia entre versiones guarda las claves, y macOS deja de preguntar en cada actualización. Se probó en esta Mac con dos versiones seguidas y datos inventados: la segunda leyó y cambió lo de la primera sin preguntar. Una copia de la app con otra firma no pudo leer nada. La primera vez que se abre, macOS pregunta una última vez por cada clave guardada, hasta cinco. El detalle está en el README.
- **Mensajes que WhatsApp no entrega.** A veces Meta avisa que llegó un mensaje sin mandar lo que dice.
  - Desde el servicio versión 8 (29 de diciembre, 4:32 p. m.) la app dice «WhatsApp no le pasó este mensaje a la app. Léelo en el celular», y `senal.avisos` anota el motivo que dé Meta. La 1.3.2 lo dice también en los que ya habían entrado.
  - Hasta esa hora pasó en 2 de 59 mensajes de clientes. En los dos era el primer mensaje de esa persona desde la última reconexión. Meta documenta el código 131060 para quien escribe por primera vez a un número que también está en el celular. La relación con la reconexión es una deducción.
  - El 29 de diciembre a las 5:04 p. m. entró el tercero, ya con su motivo: 131060, no disponible. Menos de medio segundo después Meta mandó un segundo aviso más largo, con el mismo identificador, y la base lo descartó por repetido. Lo más probable es que ahí viniera el mensaje completo. En los dos primeros casos no llegó un segundo aviso.
  - `nube/06_mensaje_completo.sql` hace que ese segundo aviso complete el mensaje vacío. Está aplicado en la base desde el 30 de diciembre. Un mensaje que ya tiene contenido no se toca, y un aviso vacío que llegue tarde no borra nada. Lo que se descartó antes no se puede recuperar.
  - Si un cliente borra o corrige un mensaje, cambia el original. Antes entraba uno vacío.
- **/distribucion, nuevo en la 1.3.2.** Se agrega sola a las respuestas guardadas de Café la primera vez que se abre. Si se quita, no vuelve.
- **Quién lleva cada conversación, nuevo en la 1.3.1.** Se ve en la lista y en una franja dentro de la conversación.
  - «La IA está respondiendo», «La lleva la IA», «Necesita una persona» con la hora y el porqué, «Falta responder» y si hay sugerencia. Dentro de la conversación también dice cuándo la lleva una persona.
  - Los mensajes que la IA envió sola dicen «La envió la IA». Solo se marcan los que bajen con esta versión o después.
  - «Reserva hecha» aparece con la sala, el día y la hora cuando la nube la entregue. Hoy no hay reservas ahí.
  - Si la IA no contesta en tres minutos, el mensaje pasa a «Falta responder». El filtro «Sin responder» incluye las que la IA pasó a una persona.
  - Los datos vienen de `senal_agente('conversaciones')`, por la acción `whatsapp_conversaciones`. No llevan nombres, teléfonos ni textos de mensajes.
- **Aviso de WhatsApp desconectado, nuevo en la 1.3.1.** La app le pregunta a Meta cada 5 minutos, por la acción `whatsapp_conexion`. Si el número salió de la nube, manda una notificación, lo dice en Mensajes y trae los pasos para reconectarlo. No promete una causa.
- **Respuestas con IA.** El agente de la nube (`agente-respuestas/`) propone una respuesta para el último mensaje de WhatsApp sin contestar o, en conversaciones nuevas, la envía.
  - En la conversación aparece el texto con **Usar** y **Descartar**. Usar lo pasa a la caja para editarlo, con el nombre del contacto ya puesto, y no envía nada. Si el agente escribió un borrador que no sale de las respuestas guardadas, lo advierte. Si prefirió dejarla para una persona, dice por qué.
  - La sugerencia se quita sola cuando alguien ya respondió. A la nube solo se le avisa si se usó, se editó o se descartó.
  - En Ajustes, Respuestas con IA, hay un interruptor general y un modo por tipo de respuesta: Apagado, Sugerir o Automático. Encender y pasar a Automático piden confirmar. Con apagar el interruptor se detiene todo.
  - Automático solo existe en `/salas`, `/precios`, `/incluye`, `/ubicacion`, `/info`, `/espacio`, `/todo`, `/robot` y `/persona`. En `/disponible`, `/ocupada`, `/confirmada`, `/pago`, `/recordatorio`, `/cancelada`, `/evento` y `/cotizacion` no aparece, y la nube lo rechaza.
  - Contesta sola únicamente si la conversación empezó después de activarla y nadie de NAVE ha escrito ahí, con un límite de dos por hora y persona.
  - La app no toca `politica_publicada` ni `funcion_url`.
  - La app habla con `senal-mensajes` usando la llave de la Mac. La llave de servicio se queda en la nube. Lo permitido está en `nube/mensajes/agente.ts`.
  - Los textos salen de las plantillas de la nube. Editar una respuesta en Biblioteca no cambia la de la IA.
- **Caja de respuesta, nueva en la 1.2.0.**
  - `/` muestra las respuestas guardadas y escribe la elegida en la caja, para editarla antes de enviar. El comando completo con un espacio también funciona. `[nombre]` se llena con el nombre de quien escribió, y Tab pasa al siguiente dato por llenar.
  - `@` ofrece nombre, nombre completo, teléfono o usuario, y las fechas de hoy y mañana.
  - En WhatsApp hay negrita, cursiva, tachado, código, listas y cita, con ⌘B, ⌘I y ⇧⌘X. En Facebook e Instagram los signos se quitan, porque ahí no se interpretan.
  - Hasta 10 imágenes por respuesta: con el botón, pegadas o arrastradas. Salen en JPEG, sin la ubicación ni los datos de la cámara. En Facebook e Instagram van de la Mac a Meta. En WhatsApp pasan por la nube sin guardarse: solo queda la referencia de Meta.
- **Publicar post, carrusel, reel y texto.** Con la cuenta real solo se ha probado una historia.
- **Volver a vincular una página.** En Ajustes, Cuentas, cada marca tiene su botón. **Renovar** pide otra vez el permiso y conserva lo programado. **Cambiar a esta** pasa la marca a otra página y mueve lo que Facebook tenía programado. La otra marca no se toca.
- **Responder mensajes** de Facebook e Instagram, y las respuestas guardadas, el archivo, la búsqueda y los avisos.
- **WhatsApp en segundos.** El primer mensaje real tardó casi un minuto en verse, porque la app revisaba la nube una vez por minuto. La versión 1.1.1 revisa cada 5 segundos con Mensajes a la vista y cada 15 con la app abierta en otra pantalla. Falta medirlo con un mensaje real.
- **Cierre inesperado, corregido en la 1.1.2.** La app se cerraba al usar «Guardar lo escrito» en Respuestas guardadas, «Agregar» en Biblioteca, Textos, y «Listo» al agregar una hora en Horarios. Las tres leían los datos mientras los estaban cambiando. La prueba de la ventana ahora usa el menú real y esos tres botones.
- **Aviso de Instagram vacío.** Si Meta entrega la lista vacía, la app lo dice en Mensajes y en Ajustes, con lo que probablemente falta. El aviso se quita solo cuando llega la primera conversación.
- **Campañas.** Inversión, alcance, clics, costo por clic y conversaciones, por período y contra el anterior, con detalle por campaña.
- **Redes.** Visualizaciones, alcance, interacciones, visitas y seguidores, y las publicaciones con más interacción.
- **Exportar** el resumen o el día por día en CSV.

## Depende de Ángel

1. **Elegir la cuenta publicitaria** de cada marca. Resultados la pide la primera vez.
2. **Destrabar los mensajes de Instagram.** Meta verificó el negocio el 31 de diciembre, a nombre de «Nave Systems». Sigue la revisión de `instagram_manage_messages`, preparada en `revision_meta.md`. Ángel aprobó los textos y graba el video. Enviarla, y pulsar antes «Conviértete en proveedor de tecnología», espera su visto bueno.
3. **No registrar el 2501 5032 en la API.** Saldría del celular.
4. **Vincular un Instagram a la página de Systems**, si se va a usar. Después, **Volver a vincular** en Systems.

## Mensajes de Instagram: qué pasa y qué falta

La app hace bien la consulta. El 28 de diciembre, con «Permitir acceso a los mensajes» ya activo, Meta respondió sin error y con cero conversaciones de @nave.cafesv en la bandeja, en pendientes y en otras carpetas. La misma consulta, con el mismo permiso, devuelve 29 conversaciones de Facebook. El permiso `instagram_manage_messages` está aceptado y el Instagram está bien vinculado a la página.

La documentación de Meta pide dos cosas para leer en Instagram a personas que no tienen un rol en la app, y falta la segunda:

1. **Negocio verificado: listo.** La app pertenece al portafolio «Nave Company». Meta lo verificó el 31 de diciembre, a nombre de «Nave Systems». La verificación sola no bastó: Instagram siguió en cero conversaciones hasta que la cuenta de Ángel tuvo un rol en la app, y las de los clientes siguen sin aparecer.
2. **Acceso avanzado** de `instagram_manage_messages`, que se obtiene con la revisión de la app.

Meta no explica el motivo en su respuesta. La prueba del 1 de enero lo apoya: entregó la conversación de quien tiene un rol, y ninguna otra.

Para la revisión, Meta pide:

- Decir que es una bandeja propia atendida por personas («Live Agent») y que solo usa el Instagram de NAVE.
- El usuario @nave.cafesv y cómo iniciar una conversación.
- Un video de la app en uso: la entrada con Facebook y la elección de página, un mensaje que llega, la respuesta, una foto o un audio, y un mensaje que la persona anuló.
- Explicar que `business_management` es una dependencia de los permisos de mensajes.
- Agente humano, opcional, para responder hasta 7 días después.

Desde la 1.3.6 la app borra lo que la persona anuló. El video se graba con el Instagram de Ángel, que ya funciona.

Mientras tanto, los mensajes de Instagram se responden desde Instagram o Meta Business Suite.

## Puntos por confirmar

- **Respuestas por Facebook escritas en la app.** Confirmado el 31 de diciembre: dos respuestas escritas por una persona desde la app salieron por Messenger.
- **Igualdad entre redes.** El formato de texto (negrita, cursiva) y las marcas de entregado y leído solo existen en WhatsApp. En Facebook e Instagram la app lee de Meta cada 30 segundos, o al momento con Sincronizar o cuando la nube avisa de un cambio.
- **Tarjetas de salas.** Se muestran como foto con su descripción, según la referencia de Meta. Falta verlo con una tarjeta real.
- **Responder después de 24 horas.** En Facebook e Instagram, Meta permite hasta 7 días con la función de agente humano, que también pide aprobación. Sin ella se responde dentro de las 24 horas.

## Pendiente

- **Primera foto real.** El servicio de la nube que envía fotos por WhatsApp está publicado desde el 29 de diciembre, 11:13 a. m. (`senal-mensajes`, desde la versión 2). Todavía no se ha enviado una foto a un cliente, por ningún canal.
- **LinkedIn y TikTok.** El editor ya los incluye y la app avisa a la hora. Publicar solo depende de que cada red apruebe su acceso.
- **Llavero con claves reales.** La 1.3.3 ya se abrió en la Mac de Ángel y lee sus claves. Falta que confirme si macOS le preguntó algo.
- **Primera conversación real devuelta a la IA.** El botón se probó solo con datos inventados.
- **Mensajes anulados.** La app los conserva. Hay que quitarlos antes de grabar el video para Meta.

## Límites conocidos

- Las historias salen como imagen o video. Meta no permite agregar música, encuestas, stickers ni enlaces por esta vía.
- WhatsApp no entrega conversaciones anteriores. Aparece lo que llegue desde que se active.
- El permiso de la persona vence el 26 de febrero de 2027. Afecta a campañas y WhatsApp, y se renueva entrando otra vez. Publicar y leer Facebook e Instagram no vence.
- La nube acepta archivos de hasta 50 MB.
- La app está en una sola Mac. Los mensajes de Facebook e Instagram se guardan solo ahí.

## Datos y privacidad

Los mensajes se borran a los 180 días, en la Mac y en la nube. Las claves están en el Llavero y en el almacén cifrado de la nube. La política de privacidad y la página para eliminar datos están publicadas. Houston y el WhatsApp del celular no cambiaron.

## Dónde está cada cosa

- App: `NAVE Señal.app`, en la carpeta APP MANAGEMENT del escritorio.
- Código: `app-senal/` en este repo. Para armarla, `app-senal/README.md`.
- Conexión con Meta, paso a paso: `app-senal/recursos/Guia de conexion.md`, y dentro de la app en Ajustes, Cuentas.
- Privacidad: `app-senal/privacidad/`.
