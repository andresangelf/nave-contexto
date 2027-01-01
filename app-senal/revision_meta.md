# Solicitud de revisión de Meta para Nave Señal

1 de enero de 2027. No se ha enviado a Meta. Versión para editar: https://claude.ai/artifact/YCLyrbmPscGVunN9qyxMdn

## Qué se pide

La solicitud está lista y no se ha enviado. Ángel aprobó los textos el 1 de enero de 2027. Pide tres cosas para que NAVE Café atienda a cualquier cliente por Messenger e Instagram: `instagram_manage_messages`, `pages_messaging` y la función Human Agent.

Hoy los permisos de mensajes de la app «Nave Señal» están en nivel estándar («Listo para la prueba»). Instagram solo entrega la conversación de Ángel, que tiene un rol en la app. Messenger sí funciona: al 1 de enero le han escrito a la página cuatro perfiles distintos, y la IA contestó a dos.

| Permiso | Para qué lo usa NAVE | Estado hoy |
| --- | --- | --- |
| `instagram_manage_messages` | Leer y responder los mensajes de @nave.cafesv | Estándar, solo personas con un rol |
| `pages_messaging` | Leer y responder los mensajes de la página Nave Café | Estándar, responde |
| Human Agent | Que una persona responda entre 24 horas y 7 días después | Sin agregar a la app |
| `instagram_basic`, `pages_show_list`, `pages_read_engagement`, `pages_manage_metadata`, `business_management` | Los exigen los dos permisos de mensajes | Estándar |

Todo va en un solo envío. Meta permite tres solicitudes en curso y recomienda juntar los permisos de un mismo uso.

## Orden para enviarla

Meta verificó el negocio el 31 de diciembre de 2026, a nombre de «Nave Systems». Era el requisito para completar la revisión de la app. La app y los textos están listos. Faltan el video y el visto bueno de Ángel para enviarla.

1. **Meta aprueba el negocio.** Listo desde el 31 de diciembre de 2026.
2. **Preparar Instagram en la app.** Listo desde el 1 de enero de 2027. La IA está conectada a Instagram y la app borra los mensajes que la persona anula.
3. **Grabar el video.** Son unos cuatro minutos, sin audio y con subtítulos en inglés. El guion está más abajo.
4. **Pegar los textos** en Meta for Developers, app «Nave Señal», Revisión de la app. Cada permiso lleva su texto y su video. Esa sección todavía no aparece: el panel pide pulsar antes «Conviértete en proveedor de tecnología», que cambia la clasificación de la app.
5. **Responder las preguntas sobre manejo de datos.** Aparecen cuando el negocio ya está verificado. Las respondes tú, porque son declaraciones de la empresa.
6. **Enviar.** Meta suele contestar en una semana.

### Datos de la app que hay que revisar antes

| Dato | Hoy | Qué poner |
| --- | --- | --- |
| Finalidad de la app | Sin confirmar | Yourself or your own business |
| Plataforma | Sin sitio web | Website, `https://cafe.nave.company` |
| Política de privacidad | Dirección anterior, que sigue abriendo | `https://nave-privacidad.vercel.app/privacidad` |
| Credenciales de prueba | No aplica | En blanco, como indica Meta para apps de un solo negocio |

Cambiar los datos básicos después de enviar puede obligar a repetir la revisión.

## Textos por permiso, listos para pegar

Van en inglés porque los lee el equipo de Meta. Cada permiso tiene su propio texto: Meta pide no copiar el mismo en todos.

### instagram_manage_messages

Nave Señal is the private inbox of NAVE Café, a café with meeting rooms in San Salvador, El Salvador. Only our own team uses it, and it only handles our own Instagram account, @nave.cafesv. It is both an automated experience and a custom inbox.

Customers write to @nave.cafesv to ask about rooms, prices, opening hours and location, or to book a room. An automated assistant answers those questions and guides the booking. When the customer asks for a person, or the request needs one, the assistant stops and the conversation is marked for our team, who reply from the same inbox.

We use this permission to read the messages customers send to our account and to send our replies. Without it, our team has to move between several apps and customers wait longer for an answer.

Instagram account: @nave.cafesv. Primary experience: Automated.

### pages_messaging

NAVE Café receives questions and room bookings on Messenger through its Facebook Page, Nave Café. Nave Señal shows those conversations to our team in one inbox and sends the replies.

The customer always starts the conversation. An assistant answers questions about our meeting rooms, checks which rooms are free, shows them as cards with a photo, and confirms the booking after the customer accepts a summary. A team member can take over at any time, and the assistant then stops answering in that conversation.

We do not send promotional messages, and we do not message people who have not written to us first.

### Human Agent

Some requests cannot be answered within 24 hours. Quotes for our event space are prepared by a person, who has to confirm the date, the setup and the cost of each event. Messages that arrive late at night or on a weekend may also wait for the person in charge.

We use the human_agent tag only when a member of our team writes the reply from the Nave Señal inbox, in a conversation the customer started within the last 7 days. The automated assistant never uses it.

### instagram_basic

This is a dependency of instagram_manage_messages. When our administrator connects the Page, Nave Señal reads the ID and username of the linked Instagram professional account, so that the inbox shows which account is receiving and answering messages (@nave.cafesv).

### pages_show_list

This is a dependency of pages_messaging and instagram_manage_messages. After Facebook Login, Nave Señal lists the Pages our administrator manages, so they can choose which one to connect to the inbox. We manage two Pages, Nave Café and Nave Systems.

### pages_manage_metadata

This is a dependency of pages_messaging. We use it to subscribe our own Page to the messages and message_echoes webhooks. The first one tells us a customer wrote. The second one tells us a team member replied from Meta Business Suite, so the assistant does not answer over them.

### pages_read_engagement

This is a dependency of instagram_manage_messages. Nave Señal also uses it to show our own published posts, with their text and image, next to their results, so our team can review what we published on our Page.

### business_management

This is a dependency of pages_messaging, pages_show_list and instagram_manage_messages. Our Pages belong to a business portfolio, and this permission lets our administrator connect them during Facebook Login. We only access the assets of our own business.

## Pasos de prueba para el revisor

Este texto va en los detalles de verificación de la app. El revisor prueba escribiendo a las cuentas de NAVE, sin entrar a la app.

Nave Señal is a private macOS app used only by the NAVE Café team, so there is no public sign-up and no login to share. You can test it from outside, as a customer would. The assistant introduces itself as an AI assistant and answers in Spanish.

1. On Messenger, open the Facebook Page Nave Café and tap Message. On Instagram, open @nave.cafesv and tap Message.
2. Send: “Hola, ¿qué salas tienen y cuánto cuestan?” (Hi, which rooms do you have and how much are they?). You receive the rooms and their prices.
3. Send: “¿Dónde están y cuál es el horario?” (Where are you and what are your hours?). You receive the address and the opening hours.
4. Send: “Quiero reservar una sala mañana a las 2 pm, 2 horas, 4 personas” (I want to book a room tomorrow at 2 pm, 2 hours, 4 people). You receive the free rooms as cards with a photo.
5. Please stop there. Accepting the final summary creates a real booking.
6. Send: “Quiero hablar con una persona” (I want to talk to a person). The assistant stops, and our team sees the conversation marked as needing a person.

We do not use quick replies or ice breakers. The screen recording shows what our team sees in the inbox.

## Guion del video

Se graba la pantalla de la Mac y la del celular, sin audio. Claude une las dos grabaciones, pone los subtítulos en inglés y tapa el correo de la entrada, tus datos personales y los de otros clientes. Un solo video sirve para todos los permisos.

### Antes de grabar

1. Cierra NAVE Señal con ⌘Q y ábrela otra vez. En el menú NAVE Señal, Acerca de NAVE Señal, debe decir 1.3.6.
2. Activa No molestar en la Mac y en el celular.
3. La prueba con Instagram ya funcionó. El 1 de enero a las 2:51 p. m. entró un mensaje del Instagram personal de Ángel, y la IA le contestó 37 segundos después. Graba con esa misma cuenta.
4. Deja elegido Instagram en Mensajes, para que la grabación no muestre a otros clientes.
5. Pon la app a pantalla completa con ⌃⌘F.

Antes de la aprobación, Meta solo entrega los mensajes de personas con un rol en la app «Nave Señal». La cuenta de Ángel está agregada como evaluadora. Si escribe otra persona, hay que agregarla primero.

### Qué grabar, paso a paso

En la Mac, pulsa ⇧⌘5 y elige Grabar toda la pantalla, que es el ícono del rectángulo completo con un círculo. El de la ventana graba una sola app. El celular se puede mostrar con la app Duplicación del iPhone, al lado de NAVE Señal: así todo queda en una grabación. Si no, desde el paso 3 graba también la pantalla del celular. Puedes parar entre un paso y otro y hacer varias grabaciones. Cuando un mensaje tarde en aparecer en la app, pulsa **Sincronizar**.

1. **Entrar con Facebook.** En Ajustes, Cuentas, pulsa **Volver a vincular** en NAVE Café y después **Entrar con Facebook**. Entra con la cuenta que administra las páginas. Si Facebook dice que ya habías dado acceso, elige la opción de editarlo. Deja marcadas Nave Café y Nave Systems, el Instagram @nave.cafesv y todos los permisos. Si quitas Systems, esa marca se desconecta.
2. **Mostrar la cuenta vinculada.** De vuelta en la app, pulsa **Renovar** en NAVE Café. Quédate tres segundos donde se lee NAVE Café, Instagram @nave.cafesv.
3. **Recibir un mensaje de Instagram.** En la app abre Mensajes, Instagram. En el celular escribe a @nave.cafesv: «Hola, ¿qué salas tienen y cuánto cuestan?». En la app, abre la conversación cuando aparezca.
4. **Ver la respuesta de la IA.** Espera la respuesta, que tarda menos de un minuto, y muéstrala en los dos lados. Después escribe: «Quiero reservar una sala mañana a las 2 pm, 2 horas, 4 personas». Muestra las tarjetas de las salas y pasa al paso 5. No sigas con la reserva: la IA te pediría tu DUI, tu correo y tu teléfono, y al aceptar el resumen crea una reserva real.
5. **Pedir una persona.** En el celular escribe: «Quiero hablar con una persona». En la app, muestra el aviso «Necesita una persona».
6. **Responder como persona.** En la app escribe: «Hola, te atiende una persona del equipo de NAVE Café. ¿En qué te ayudo?» y pulsa **Enviar**. Muestra cómo llega al celular.
7. **Recibir una foto.** Envíala desde el celular y muéstrala en la app. La nota de voz queda fuera: la app todavía no muestra las de Instagram.
8. **Anular un mensaje.** En el celular escribe: «Este mensaje lo voy a anular». Cuando se vea en la app, mantenlo presionado en el celular y elige Anular envío. En la app pulsa **Sincronizar**: debe quedar «Mensaje eliminado».
9. **Repetir en Messenger.** En la app elige Facebook y escribe tu nombre en Buscar. En el celular, escribe a la página Nave Café por Messenger y repite los pasos 3 a 6. Si la app dice que la lleva una persona, pulsa antes **Devolver a la IA**.
10. **Mostrar las publicaciones.** En la app abre Calendario y toca una publicación que ya salió. Después abre Resultados, Redes, y baja hasta «Lo que más movió a la gente».

Al terminar, pon las grabaciones en la carpeta APP MANAGEMENT del escritorio y avísale a Claude.

### Subtítulos en inglés

Los pone Claude al editar. Cada número es el paso de arriba.

| Paso | Qué se ve | Subtítulo en inglés |
| --- | --- | --- |
| 1 | Ajustes, Cuentas, Volver a vincular. Entrada con Facebook, elección de la página Nave Café y del Instagram, permisos aceptados | The Page admin logs in with Facebook, selects the Page and the Instagram account, and grants the permissions |
| 2 | La cuenta vinculada, con el nombre de la página y @nave.cafesv | The connected Page and Instagram account |
| 3 | Celular: un mensaje a @nave.cafesv. App: el mensaje entra en Mensajes | A customer starts a conversation on Instagram. It appears in our inbox |
| 4 | La IA contesta y muestra las salas en tarjetas. Se ve en la app y en el celular | The automated assistant replies and shows the free rooms as cards. The customer receives them on Instagram |
| 5 | «Quiero hablar con una persona». La app muestra «Necesita una persona» | The customer asks for a person. The assistant stops and the chat is marked for our team |
| 6 | Alguien escribe la respuesta en la app y pulsa Enviar. Llega al celular | A team member replies from the app. The customer receives it |
| 7 | El celular envía una foto. La app la muestra | The customer sends a photo. The inbox displays it |
| 8 | El celular anula un mensaje. La app borra lo que decía y deja «Mensaje eliminado» | The customer unsends a message. Its content is deleted from our inbox |
| 9 | Los pasos 3 a 6 en Messenger, con las tarjetas de las salas | The same flow on Messenger, including room cards |
| 10 | Calendario y Resultados: una publicación de la página con su texto y su imagen | The app displays our own Page posts |

Meta pide además una solicitud cURL de envío, creada con el asistente de integración de la API en el panel de la app. Esa parte se graba sin mostrar la clave de acceso.

## Lo que falta confirmar

- **Si Messenger ya responde a cualquier cliente.** Todo indica que sí. Han escrito cuatro perfiles distintos y la app solo tiene dos administradores. Lo confirma del todo saber que alguno no tiene relación con NAVE.
- **Si `pages_messaging` necesita revisión.** Una página de Meta dice que no hace falta cuando la app solo atiende su propia página. El panel dice que sí. Pedirla junto con Instagram cubre los dos casos.
- **Si Instagram necesita esta revisión.** Todo indica que sí. [Una tabla de Meta](https://developers.facebook.com/documentation/instagram-platform/app-review) dice que una app para tu propio negocio no la necesita, y [otra página](https://developers.facebook.com/documentation/business-messaging/instagram-messaging/overview) dice lo contrario. En la prueba, Meta devolvía cero conversaciones, y empezó a entregar la de Ángel cuando su cuenta aceptó el rol de evaluadora. Las demás siguen sin aparecer.
- **Qué falta ver con Instagram real.** El paso a una persona y la respuesta del equipo. Las respuestas de la IA, las tarjetas de las salas, la reserva, la foto y el mensaje anulado ya funcionaron el 1 de enero. La nota de voz entró, pero la app no la mostró.

## Fuentes de Meta

Consultadas el 30 de diciembre de 2026 y el 1 de enero de 2027.

- [Revisión de apps para tu propio negocio](https://developers.facebook.com/documentation/business-messaging/instagram-messaging/app-review/apps-for-your-own-business)
- [Permisos y qué incluir en cada solicitud](https://developers.facebook.com/docs/permissions)
- [Pasos para enviar la solicitud](https://developers.facebook.com/documentation/resp-plat-initiatives/individual-processes/app-review/submission-guide)
- [Requisitos para completar la revisión](https://developers.facebook.com/documentation/resp-plat-initiatives/individual-processes/app-review/content)
- [Validación del negocio](https://developers.facebook.com/documentation/development/release/business-verification)
- [Plataforma de Messenger](https://developers.facebook.com/documentation/business-messaging/messenger-platform/overview)
