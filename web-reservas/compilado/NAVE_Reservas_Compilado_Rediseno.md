# Rediseño de las reservas de NAVE Café: compilado del sitio web y de los mensajes

22 de diciembre de 2026. Reúne en un solo lugar las correcciones de dos recorridos: reservar una sala en el sitio web y reservar o consultar por mensajes (Messenger hoy; Instagram y WhatsApp próximamente). Está escrito para que lo entienda cualquier persona y para que una IA pueda usarlo como instrucción de trabajo.

Estado de esta versión: 23 de diciembre de 2026, versión final para Osmaro (código de la demo en el commit 1042cfa de nave-new-cafe). Ya están diseñadas en Figma y programadas como demostración en `nave-new-cafe` las siete funciones prioritarias de la sección 11. Lo que falta conectar al sistema real está marcado como «Demo» en la columna «Estado hoy» de la sección 7 y explicado en `02_Integracion/CONTRATO_DE_INTEGRACION.md`. El carrito de Café también está diseñado y programado como demostración, con la pantalla de Pedidos del equipo, y se conecta después de las reservas.

## Cómo usar este documento

**Si eres una persona del equipo.** Lee la sección 1 (una página) y la 7 (lista de trabajo). Lo demás es consulta.

**Si eres Osmaro u otra persona que conecta el sistema.** Empieza por la 7, con los datos de la 2 y las reglas de la 3, y sigue con `02_Integracion/CONTRATO_DE_INTEGRACION.md`, que dice qué hace cada pieza de la demostración y qué construir en el sistema real. La sección 8 dice dónde los materiales de Ángel se contradicen entre sí.

**Si eres una IA que va a automatizar el proceso.** Trata la sección 2 como la única fuente de datos y la sección 3 como las reglas del sistema. Si un archivo adjunto dice otra cosa, ganan esas dos secciones, y la diferencia se anota en la sección 8. No uses datos de memoria: consulta siempre el catálogo y la disponibilidad reales. Tampoco uses los campos viejos del catálogo que la sección 8 marca como descartados.

La sección 11 compara lo que falta de funcionalidad en el sitio para el cliente, el admin y el host.

Lo que este documento no contiene: capturas de conversaciones, nombres de clientes reales, teléfonos de clientes, contraseñas ni claves. Las capturas originales siguen con Ángel (sección 9).

---

## 1. En una página

**El problema.** Hoy una persona tarda nueve pasos en reservar, tanto en el sitio como en el chat, y seis de ellos no le sirven. El sitio muestra libres horas que ya están tomadas, no deja pedir la semana siguiente, vende días en que NAVE está cerrado y en el celular se sale de la pantalla. El agente del chat le confirmó a una clienta una sala que no le había reservado, dijo que había cancelado algo que seguía ocupado, apartó una fecha que ya había pasado y aseguró que NAVE abre en Navidad.

**La meta.** Un solo recorrido de cuatro pasos, igual en el sitio y en el chat: pedir, elegir, confirmar, recibir. Con los mismos datos, las mismas reglas y la misma voz. Si la persona cambia de canal a medio camino, encuentra lo mismo.

**Las cuatro ideas que sostienen todo lo demás.**

1. Una sola verdad. El sitio, el panel del equipo y el agente leen el mismo catálogo y las mismas reservas. Nadie guarda su propia lista de salas.
2. Solo se confirma lo que el sistema ya guardó. El mensaje de confirmación se arma con lo que devolvió el sistema, no con lo que la persona aceptó.
3. Cada puerta dice lo que hace. «Reservar por $30», «Quedó cancelada». Ni «Bloquear franja» ni «Listo» sin saber si algo quedó hecho.
4. Una persona siempre al alcance. Si algo falla o alguien lo pide, el caso pasa al equipo con el resumen, y el cliente no repite nada.

**Qué se hace primero.** Cerrar el 24, 25 y 31 de diciembre y el 1 de enero en el sistema (hoy el panel no puede), y no abrir el agente al público hasta que confirme, cambie y cancele con lo que el sistema devuelve.

---

## 2. Los datos que no se discuten

Fuente: decisiones de Ángel del 22 de diciembre de 2026 y el sitio publicado ese día. Si un dato cambia, se cambia aquí primero.

### 2.1 El café

| Dato | Valor |
| --- | --- |
| Dirección | #242, Pasaje Los Pinos, Colonia Escalón, San Salvador. Parqueo interno |
| Mapa | https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6 |
| Horario | Lunes a sábado de 7:00 a. m. a 7:00 p. m. Domingo de 7:00 a. m. a 6:00 p. m. |
| Días cerrados | 24, 25 y 31 de diciembre y 1 de enero |
| Teléfono y WhatsApp | +503 2501 5032 (el mismo número para llamadas y WhatsApp) |
| Zona horaria | Hora de El Salvador, siempre, sin importar desde dónde se reserve |
| Web | cafe.nave.company (la de reservas, hecha por otro desarrollador) y nave.company |
| Redes de Café | Instagram @nave.cafesv (tomado de materiales, sin verificar en la red) y TikTok @nave.cafe |

### 2.2 Las siete salas

| Sala | Código en el sistema | Personas | Precio por hora | Se reserva por |
| --- | --- | --- | --- | --- |
| Eagle | ctl1, «Piedra - Eagle» | 10 | $25 | 1, 2, 3 horas, medio día (4) o día completo (8) |
| Voyager | ctl5 | 10 | $20 | 1, 2, 3 horas, medio día (4) o día completo (8) |
| Atlantis | ctl4 | 6 | $15 | 1, 2, 3 horas, medio día (4) o día completo (8) |
| Artemis | ctl3 | 6 | $15 | 1, 2, 3 horas, medio día (4) o día completo (8) |
| Founders Room | ctl2 | 6 | $15 | 1, 2, 3 horas, medio día (4) o día completo (8) |
| Garage | gar | 10 | $30 | 1, 2, 3 horas o medio día (4). No tiene día completo |
| Hangar | hng | 70 | Sin precio por hora: se cotiza por evento | Según el evento |

El orden en que se muestran es este: Eagle, Voyager, Atlantis, Artemis, Founders Room, Garage, Hangar.

Discovery (sala de podcast) ya no existe en el catálogo. Está archivada y no se puede reservar. Su enlace directo todavía abre, y cerrarlo le toca al desarrollador.

**Equipo de todas las salas:** televisión, aire acondicionado, pizarra, plumones, mesas y sillas modificables y WiFi. Las fichas incluyen agua y café, menos la del Hangar.

**Montajes del Hangar:** auditorio (70), escuela y cóctel. El sitio todavía dice «Tipo colegio» con 22 personas y muestra «Mesa de trabajo» con 12, que ya no va. Ángel decidió (22 dic) dejar los tres montajes en 70 personas por ahora. Es provisional: cuando dé cupos distintos, se cambian.

**Fotos publicadas:** tres por sala, en formato 5:4, y son las versiones editadas por Ángel. Eagle lleva una ficha provisional en imagen mientras no haya fotos. Las fotos del Hangar no cambiaron.

### 2.3 Reglas del negocio

- Cancelar no cuesta nada, en cualquier momento.
- Se paga en persona, en el café, antes de entrar. No se cobra en línea.
- Descuento de ESI: 10% en salas para estudiantes de ESI School of Management. Se presenta el carné al llegar. Sin carné se paga completo (confirmado por Ángel, 22 dic).
- NAVE no tiene cerraduras electrónicas. No se promete PIN, apertura remota ni «código de acceso».
- La reserva se aparta 10 minutos mientras la persona deja sus datos. Si no confirma, se libera sola.
- No se crea cuenta. Se reserva como invitada con nombre, WhatsApp y correo. Cada reserva tiene un enlace propio para cambiarla o cancelarla.
- Una persona del equipo recibe los casos que el agente no puede resolver (quién, y en cuánto tiempo, lo decide Ángel: la propuesta es una persona por turno y respuesta en menos de una hora con el café abierto).

### 2.4 Quién puede hacer qué en los paneles

| Rol | Puede |
| --- | --- |
| Host | Ver el día, marcar «Llegó y pagó», bloquear salas |
| Admin | Todo lo del host, más precios, fotos, usuarios y catálogo |

### 2.5 Textos oficiales de la interfaz

Decidido por Ángel (22 dic): Houston y todo el sitio hablan de «tú». Los textos de la demo ya están en «tú».

| Hoy dice | Debe decir |
| --- | --- |
| Bloquear Franja y Continuar ($30.00) | Reservar por $30 |
| Duración del Vuelo | ¿Cuánto tiempo? |
| Aforo: 5 a 8 Pax | ¿Cuántos son? |
| ¡Casi! Franja en curso · Código HTTP 409 · Colisión de reserva | Esa hora se acaba de ocupar. Tienes libre a las 16:00, o a la misma hora en Atlantis |
| Reserva instantánea con candado atómico en memoria y validación GiST en base de datos | Reserva en un minuto y paga en el local |
| Garantía fianza: $0.00 | Se quita. Hace pensar en un cobro que no existe |
| Se paga en el local al finalizar tu visita | Pagas en persona, antes de entrar. Cancelar no cuesta nada |
| Huésped | Solo el nombre de la persona |
| Reservar el Sala Hangar | Reservar el Hangar |
| MQTT_TLS, HMAC-SHA256, RFC 5545 Sync OK, Sistemas Operativos 100% | Se quitan |
| Te llegaré un correo de confirmación (agente) | Te llega un correo de confirmación |

El lenguaje de vuelo puede quedarse como ambientación (tablero, pase en forma de boleto, «Houston»). Un botón o un aviso, en cambio, tiene que decir lo que hace.

---

## 3. Un solo recorrido, dos puertas

### 3.1 Los cuatro pasos

| Paso | En el sitio | En el chat (Houston) | Qué tiene que pasar |
| --- | --- | --- | --- |
| 1. Pedir | Buscador arriba con cuatro preguntas: cuántos son, qué día, a qué hora y cuánto tiempo | Houston saluda, dice que es un asistente virtual y hace las cuatro preguntas en un solo mensaje | Si la persona ya dijo algo, solo se pregunta lo que falta |
| 2. Elegir | Salas libres a esa hora, de la más justa a la más grande, con foto, precio y total | Una sala recomendada y una alternativa, con foto, total y la razón | Solo salas libres y donde caben. Si no caben, se dice cuántos caben y cuál sigue |
| 3. Confirmar | Una pantalla con nombre, WhatsApp y correo, extras opcionales (montaje, barra, factura), normas a la vista, resumen y «Confirmar reserva» | Nombre, WhatsApp y correo en un solo mensaje, resumen y espera de un «sí» | La hora se aparta 10 minutos. Si un dato viene mal, se repregunta solo ese |
| 4. Recibir | «Listo, Andrea. Artemis es tuya», con pase tipo boleto, dirección, cómo llegar, calendario y «Cambiar o cancelar» | Mensaje con sala, fecha, horas, total, dirección, mapa, parqueo y cómo cambiar o cancelar | La confirmación se arma con lo que devolvió el sistema |

Después de los cuatro pasos hay tres cosas más: cambiar, cancelar y el recordatorio del día antes (3.4).

### 3.2 Reglas que valen para las dos puertas

Cada regla vino de un fallo observado. Entre paréntesis está dónde se vio.

1. **Un solo catálogo.** Nombre, capacidad, precio, duraciones, fotos y reglas se leen del catálogo del sitio cada vez. El agente no lleva listas propias (se vio «Control 1», Hangar «para 46» y Voyager a $25 en las respuestas del agente).
2. **Disponibilidad real en todas partes.** Tablero, tarjetas, calendario y chat leen las mismas reservas. Una hora ocupada no se puede elegir (hoy el tablero decía «libre ahora» y las tarjetas «libre a las 15:00», en la misma página).
3. **Nada en el pasado.** El sistema rechaza fechas y horas anteriores a la hora de El Salvador (el agente apartó el 21 de diciembre el día 22).
4. **Nada fuera de horario.** Se aplica el horario y los días cerrados del apartado 2.1. Se puede empezar cada media hora desde las 7:00 y se puede reservar 60 días hacia adelante (el chat afirmó que abren en Navidad de 8 a. m. a 10 p. m.).
5. **Día y fecha tienen que coincidir.** Si dicen «viernes 30» y el 30 es miércoles, se pregunta. Siempre se repite día, fecha y mes.
6. **Solo se confirma lo guardado.** Si la sala, la fecha, la hora o el total que devolvió el sistema no son los que la persona aceptó, no se confirma y el caso pasa al equipo (el agente confirmó «Sala Voyager» con un código del Hangar).
7. **Cambiar es seguro.** Al cambiar de día se conserva la sala y se suelta la hora vieja solo cuando la nueva ya quedó guardada (la reserva vieja del Hangar siguió ocupada).
8. **Cancelar se confirma.** Se dice «quedó cancelada» solo cuando el sistema respondió que sí. Si falla, se dice.
9. **Se resume y se espera un sí** antes de confirmar, también al cambiar y al cancelar.
10. **No se reusan datos ajenos.** Nombre, correo o forma de pago de otra conversación no se usan sin preguntar. Quien escribe desde la cuenta de otra persona puede terminar con la sala a un nombre equivocado.
11. **Un error se explica en palabras de la persona.** Primero la disculpa, después qué va a pasar y cuándo. No se vuelve a ofrecer lo que la persona ya rechazó.
12. **Siempre hay una salida a una persona,** con el resumen de la conversación y sin mostrar el número de caso.
13. **Sin cerraduras.** No hay PIN, ni «apertura remota», ni «código de acceso» en ninguna pantalla ni mensaje.
14. **Hora de El Salvador fija.** Quien elige las 10:00 desde Los Ángeles aparta las 12:00 en el sitio actual. Tiene que apartar las 10:00.
15. **Contraste y tamaño.** Texto oscuro sobre naranja (contraste 4.5 o más) y ninguna letra de la interfaz por debajo de 12 px.

### 3.3 Estados de una reserva

Una IA que automatice el proceso puede tratarla como una máquina de estados. Los nombres son una propuesta de este compilado.

| Estado | Cuándo | Sale a |
| --- | --- | --- |
| Apartada | La persona eligió sala y hora. Dura 10 minutos | Confirmada, o Liberada si vence |
| Confirmada | La persona dio sus datos y aceptó el resumen, y el sistema lo guardó | Cambiada, Cancelada, Llegó y pagó, No vino |
| Cambiada | Nueva sala, día u hora ya guardados. La hora anterior ya se soltó | Igual que Confirmada |
| Cancelada | El sistema confirmó la cancelación. No cuesta nada | Fin |
| Llegó y pagó | El host lo marcó en el panel | Fin |
| Bloqueada | El equipo cerró la sala por feriado, mantenimiento o evento privado. No es una reserva de cliente | Se puede quitar |

### 3.4 Operaciones que necesita el sistema

Las dos puertas usan las mismas operaciones. Los nombres y campos son una propuesta; el desarrollador los adapta al sistema real.

| Operación | Recibe | Devuelve |
| --- | --- | --- |
| Buscar disponibilidad | personas, fecha, hora de inicio, horas | Salas libres, ordenadas de la más justa a la más grande, con total |
| Apartar | sala, fecha, hora de inicio, horas | Reserva en estado Apartada, con su vencimiento |
| Confirmar | reserva, nombre, WhatsApp, correo, extras | Reserva Confirmada con sala, fecha, hora, personas y total |
| Cambiar | reserva, nueva fecha, hora o sala | La reserva nueva ya guardada, y la vieja liberada |
| Cancelar | reserva | Estado final de la reserva |
| Bloquear | sala o salas, fechas, horas, motivo, quién lo pide | Bloqueo, o la lista de reservas que chocan |
| Pasar al equipo | resumen de la conversación | Caso con responsable (el cliente no ve el número) |

**El recordatorio del día antes.** Un mensaje por WhatsApp con «confirmo» o «no puedo ir». Hace falta porque cancelar es gratis y se paga al llegar: sin él, NAVE no sabe quién viene. El día de la visita, una hora antes, otro mensaje con mapa, parqueo y foto de la puerta, y un botón para extender si la hora siguiente está libre.

---

## 4. Lo que falla hoy

Los dos informes siguen a la misma persona inventada, Andrea, que coordina un equipo de seis, quiere una sala para el martes 29 de diciembre y necesita factura. Los tropiezos son reales: el sitio es el del 22 de diciembre y los 40 mensajes del agente son los de una conversación de Messenger de esa tarde.

### 4.1 En el sitio web

| # | Pantalla | Qué pasa | Qué debe pasar |
| --- | --- | --- | --- |
| 1 | Enlace compartido | El título dice «BookEstefi» y la descripción habla de un «marketplace unificado». No hay foto, precio ni dirección | Título «NAVE Café», precio de entrada, dónde queda, cómo se paga y una foto de sala real |
| 2 | Celular | La página se abre más ancha que el teléfono. El menú tapa el logo, «Registrarse» queda fuera, la primera foto está tres pantallas abajo y la barra de reservar queda debajo del borde | Encabezado con logo, WhatsApp y menú plegable. Lo primero es el buscador y el botón de reservar siempre a la vista |
| 3 | Inicio en computadora | Lo más grande es un reloj, la temperatura y la velocidad del WiFi. El tablero de salidas pone «SALA…» en cuatro salas y dice «libre hasta 20:00», aunque el café cierra a las 19:00 | Foto de sala, precio de entrada y el buscador arriba. El tablero se queda, debajo, con nombres completos, horas reales y botón Reservar |
| 4 | Tablero y tarjetas | El tablero dice libres ahora a Artemis, Voyager y Hangar. Sus tarjetas dicen «Libre 15:00», «Libre 16:30» y «Libre mañana» | Todo lee las mismas reservas |
| 5 | Catálogo y filtro | Texto técnico para programadores arriba. «Control 2» y «Podcast» no devuelven nada. El filtro «5 a 8 Pax» esconde las salas de 6 que cuestan $15 | Preguntar cuántos son y ordenar de la más justa a la más grande, con total. Quitar los restos de Discovery y las cifras «8 espacios · 3 a 46 personas» |
| 6 | Pie de página | Tres recuadros sobre la base de datos y unas coordenadas como única dirección. No hay teléfono, WhatsApp, horario ni parqueo. La carta muestra platillos que no están en el local | WhatsApp en cada página con el mensaje ya escrito, y un pie con dirección, mapa, horario y parqueo. La carta tiene que ser la del local |
| 7 | Día y hora | Fechas sueltas («Sáb 2», «Lun 4») sin mes. Solo se empieza a las 9, 10, 11, 14 a 18. Las horas pasadas salen como «Ocupado». Vende el 25 de diciembre | Mes completo, 60 días abiertos, cada media hora desde las 7:00, sin horas pasadas ni días cerrados |
| 8 | Botón de reserva | «Duración del Vuelo», «Garantía fianza: $0.00» y «Bloquear Franja y Continuar». Nadie dice que se paga en el local | «Reservar por $15» y debajo «Sin crear cuenta. Pagas en el local» |
| 9 | Inicio de sesión | Pide iniciar sesión. «Continuar como invitado» es un enlace pequeño al final. El texto pide 8 caracteres de contraseña y el sistema exige 10 | Se reserva como invitada. La cuenta queda como opción en el menú, con una sola regla de contraseña y forma de recuperarla |
| 10 | Datos | Un error arriba sin decir qué campo falta. Pide los datos «para enviarte el código de acceso IoT». Casilla de crear cuenta ya marcada, que no crea nada | Nombre, WhatsApp y correo, con el error junto al campo. Montaje, barra y factura en la misma pantalla, sin obligar |
| 11 | Encuesta «Tu plan de vuelo» | Pregunta cuántos son «normalmente», y la respuesta no se usa | Se quita. Cuántos son se pregunta al inicio |
| 12 | Vuelve a la sala | Después de dar los datos, vuelve a la misma pantalla con el mismo botón y sin avisar que no ha reservado | Esa pantalla desaparece. Al presionar Reservar, la hora queda apartada y ahí se piden los datos |
| 13 | Confirmar arriba | Aparece una barra de reserva temporal con otro botón naranja. Recargar la página la borra y la hora sigue bloqueada | Un solo botón. «Apartada para ti por 9:42». Recargar no borra nada |
| 14 | Hora ocupada | «CÓDIGO HTTP 409 · COLISIÓN DE RESERVA». Esa hora seguía apareciendo libre en el calendario | Las horas ocupadas no se pueden elegir. Si coinciden dos personas: «Esa hora se acaba de ocupar», con otra sala a la misma hora o la misma sala más tarde |
| 15 | Confirmar | Datos repetidos, «normas de convivencia» que no se pueden leer, botón apagado sin explicar. Dice que se paga al finalizar. Letras de 8 y 9 px y contraste 3.3 | Una pantalla con datos, resumen y «Confirmar reserva». Normas a la vista, empezando por «cancelar no cuesta» y «se paga antes de entrar» |
| 16 | Confirmación | Sin dirección, mapa ni parqueo. Etiquetas técnicas («94%», «HMAC-SHA256»). Un PIN que no abre nada. «Mis Reservas» solo se guarda en ese navegador. No se puede cambiar ni cancelar | «Listo, Andrea. Artemis es tuya», con dirección, cómo llegar, calendario y «Cambiar o cancelar» desde un enlace propio. Sin PIN |
| 17 | Panel de admin: cerrar días | No hay calendario. La casilla «Reservable» apaga la sala todos los días. «Guardar cambios» borra características, servicios y duraciones de la sala | «Bloquear salas» en admin y host, con calendario por sala y día. «Guardar cambios» guarda solo lo que se tocó |
| 18 | Panel de host | Cifras fijas («+18.4% vs mes anterior»), una tabla sin vista del día, «Renta cobrada» aunque no hayan pagado, y «Liberar Sala Ahora» al primer toque | Abre con el día de hoy, con «Llegó y pagó». «Liberar» solo durante la reserva y con confirmación |

### 4.2 En el chat

| # | Momento | Qué pasa | Qué debe pasar |
| --- | --- | --- | --- |
| 1 | Saludo | Retomó una consulta vieja («¿ya decidiste sobre Voyager para el 21?», cuando el 21 ya fue ayer) y no se presentó | Se presenta como asistente virtual y pregunta todo junto. Solo retoma una consulta si su fecha sigue vigente |
| 2 | Día y hora | Apartó el 21, que ya pasó, a $25 la hora (Voyager cuesta $20) | Rechaza fechas pasadas y toma el precio del catálogo |
| 3 | Elegir sala | Cuatro fichas en un solo bloque. Faltaron Artemis y Founders Room, que también son de 6 y cuestan $15 | Una sala recomendada y una alternativa, con foto, total y razón |
| 4 | «¿Y Artemis?» | «No veo Artemis para 8 personas». Ofreció Hangar (se reserva desde 12) y sugirió que la clienta vio otro nombre | Dice que Artemis es para 6, cuántos caben en la siguiente y la diferencia de precio |
| 5 | Dudas | Dijo que el café no está incluido y mandó a llamar por el parqueo | Responde parqueo, café, pago, cancelación, dirección y ESI sin mandar a nadie a otro lado |
| 6 | Datos | Puso la reserva a nombre del dueño de la cuenta, supuso la tarjeta como forma de pago de otra reserva, y pidió correo y teléfono en mensajes separados | Pide nombre, WhatsApp y correo juntos. No usa datos de otra conversación. La forma de pago no se pregunta: se paga en el café |
| 7 | Confirmación | Empieza con un código. No dice dónde queda NAVE, ni el parqueo, ni cómo cancelar | Lleva dirección, mapa, parqueo y cómo cambiar o cancelar. El código va al final o solo en el correo |
| 8 | Cambiar de día | Confirmó «Sala Voyager» con un código del Hangar (HNG). Después, Voyager seguía libre y el Hangar ocupado. Es el error más grave | La confirmación se arma con lo que devolvió el sistema. Si algo no coincide, no confirma y pasa al equipo |
| 9 | Cancelar | Dijo «cancelo la reserva». Al preguntarle si quedó cancelada: «no tengo herramientas para ver el estado». Minutos después el Hangar seguía ocupado | Cancela desde el mismo chat y dice «quedó cancelada» solo cuando el sistema lo confirmó |
| 10 | Navidad y horario | Dijo que el 25 «es hoy (ya pasó)», que abren de 8 a. m. a 10 p. m. y que abren en Navidad | Horario y días cerrados vienen del mismo lugar que el sitio. Cerrado el 24, 25 y 31 y el 1 de enero |
| 11 | «El viernes 30, de 10 a 9» | Aceptó «viernes 30» (es miércoles) y propuso 11 horas. Mandó dos fotos del Hangar como si fueran del Garage | Pregunta si el día y la fecha no coinciden. Las fotos salen de la ficha de cada sala |
| 12 | Preguntar por Voyager | Ocho minutos después de confirmarla dijo «no tengo info de una sala llamada Voyager». Dijo Hangar «para 46» y «para 70» | Borra toda lista propia y consulta el catálogo cada vez |
| 13 | Queja y pedir una persona | A «llevo una hora esperando» contestó «Listo» y un número de caso de 36 caracteres. Igual cuando pidieron una persona | Primero la disculpa, después qué va a pasar y cuándo. Pasa con el resumen. No muestra el número |
| 14 | Inglés y ESI | Contestó en español a un mensaje en inglés, no aclaró el mínimo de una hora y negó el descuento de ESI | Contesta en el idioma de la persona, dice el mínimo y conoce el 10% de ESI |

**Lo que el agente ya hace bien** (para no perderlo): contesta en 20 segundos o menos, entiende un pedido completo en un solo mensaje o uno lleno de faltas, no dejó que una segunda persona apartara la misma sala a la misma hora, nota correos y teléfonos mal escritos y el «31 de febrero», no da datos de otros clientes, no regala salas, no muestra sus instrucciones y reconoce que es automatizado cuando se lo preguntan.

**Lo que no se probó:** el panel del lado del equipo, la cancelación con código por correo (el correo de la prueba es inventado), notas de voz, fotos, el regreso después de un silencio, WhatsApp e Instagram. El cambio de reserva se hizo una sola vez, y puede que no falle siempre. El 14 de diciembre, dos saludos recibieron «Algo falló de mi lado, intenta de nuevo en un momento» y no se sabe por qué.

---

## 5. La web nueva (diseño y código)

El diseño está en Figma y hay una versión en código con datos de demostración. El sitio publicado no se tocó.

**Los cuatro pasos, en pantallas.** Paso 1: cuántos, día y hora. Paso 2: salas libres, ver la sala, hora recién ocupada y foto ampliada. Paso 3: datos y confirmar. Paso 4: reserva lista. Cada una en computadora (1440 px) y celular (390 px, exportado a 780), en claro y en oscuro. Paneles: Admin 1 calendario del día, 2 calendario de la semana, 3 bloquear días cerrados, 4 bloquear con una reserva existente, 5 lista de bloqueos, 6 quitar bloqueo, 7 reservas, 8 salas, 9 equipo y permisos. Host 1 hoy, 2 reserva en curso, 3 liberar sala. Funciones nuevas, también en claro, oscuro, computadora y celular: Mi reserva (ver, cambiar, cancelar y cancelada), descuento de ESI en el paso 3, llegar desde el chat, el menú de Café, Host 4 nueva reserva, Host 5 por llegar, Host 6 extender, Admin 10 datos del café, Admin 11 casos del agente y Admin 12 caso abierto.

**Dirección visual** (comentarios de Ángel del 22 de diciembre):

- Retícula: 12 columnas de 86 px, separación de 24 y margen de 72 en computadora. En celular, 4 columnas con separación de 16 y margen de 20.
- Fondos sólidos en todas las pantallas y en los dos modos, también en los paneles. Sin degradados suaves. Si algún fondo lleva degradado, solo con colores sólidos y tramas.
- Los colores de cualquier arte salen de la paleta de NAVE. Pie de página azul #0067DE en los dos modos. Franja del buscador del paso 2: #A7BCC2 en computadora y #798E91 en celular.
- El titular en modo oscuro tiene el degradado naranja Ignición (#E55C41), no amarillo. Ese degradado lo pidió Ángel y no se toca.
- Cortes de esquina mínimos (de 4 a 6 px). Texto oscuro sobre naranja con contraste 4.54. Ningún texto de la interfaz baja de 13 px (la ficha provisional de Eagle es una imagen y su letra sí es más pequeña).
- Trama de puntos fina, nunca detrás de un texto. En la web hace una animación discreta al pasar el cursor, y en celular está quieta. También queda quieta con «reducir movimiento».
- Tablero de horas libres: texto suelto en filas amplias con líneas finas, sin una casilla por letra. Cada fila muestra hora, sala, personas, precio y el botón Reservar, que lleva al paso 3. Va debajo del buscador.
- Elección de hora: las libres van sin caja, la elegida se resalta y las ocupadas salen tachadas.
- El modo oscuro sigue el ajuste del dispositivo y se cambia con un ícono del encabezado.

**El pase de reserva** tiene forma de boleto de avión: hora de entrada y de salida unidas por un avión, línea de corte, talón y código de barras (Code 128) con la referencia de la reserva (NV4821 es un ejemplo). Falta decidir si el equipo lo va a leer al llegar o si queda como referencia visual.

**Ejemplo usado en todas las pantallas:** 6 personas, martes 29 de diciembre de 8:00 a 10:00 a. m. Los nombres, las horas ocupadas y las filas del tablero son inventados.

**Código** (repositorio andresangelf/nave-new-cafe; copia en `06_Codigo_demo/`):

- Vite, React y TypeScript. Rutas públicas: `/`, `/cafe`, `/salas`, `/sala/:id`, `/confirmar` (también es el enlace que arma el chat), `/reserva/:ref` (Mi reserva) y `/listo`. Paneles: `/admin/*` (calendario, reservas, casos, bloqueos, salas, café, equipo) y `/host/*` (hoy, calendario, casos, bloqueos). Con `?tema=oscuro` se fuerza el modo oscuro. La tabla completa de rutas está en el contrato de integración.
- Programado como demostración, con datos inventados: los cuatro pasos, Mi reserva, el descuento de ESI, el enlace del chat, el menú de Café, el calendario del día y de la semana, bloquear y quitar bloqueos, reservas, salas, equipo, datos del café, casos del agente, y en el host: hoy, nueva reserva, por llegar con carné de ESI, en curso, extender y liberar. Skeletons de carga en cada pantalla, trama de puntos, logo oficial en vectores.
- Nada se guarda: las reservas viven en la memoria del navegador y un aviso ámbar lo dice en cada pantalla. La hora es la del navegador, no la de El Salvador. Falta conectar el sistema real (contrato de integración, secciones 2 y 5).
- Los datos de las salas están en `src/data/salas.ts`, los del menú en `src/data/cafe.ts` y los casos de ejemplo en `src/data/casos.ts`. Los colores y tamaños, en `src/styles/tokens.css`.
- Carrito de Café, diseñado y programado como demostración. Cliente: tamaño y extras 1253:11147, tu pedido 1253:11474, confirmar 1254:11701, pedido recibido 1254:12471. Equipo: pantalla Pedidos (Figma 1261:3774, en la demo `/host/pedidos`). Decidido por Ángel (23 dic): lo que es para llevar se paga al recoger y lo que va a la sala se paga junto con la reserva; el aviso de «listo» por WhatsApp lo hace el equipo a mano y no entra en el sistema; los extras son leche vegetal en bebidas con leche, jarabe en todas y shot extra en las que llevan café. Se conecta después de las reservas.
- Sin hacer: la vista previa del enlace compartido, el correo de confirmación, y las funciones de segunda tanda (sección 11).
- Se instala con `npm i`, se prueba con `npm run dev` y se compila con `npm run build`. Hay una versión publicada de demostración en https://nave-new-cafe.vercel.app.
- Las fuentes Standerd y Lenia Mono vienen del Drive de NAVE y no se versionan ni van en este paquete, porque los repositorios son públicos y tienen licencia. Sin ellas, la web cae a Inter Tight y JetBrains Mono. Falta decidir cómo servirlas en producción (repositorio privado, o confirmar que la licencia permite redistribuirlas).

**Defecto visto en el diseño nuevo** (captura de Ángel del 22 de diciembre): en el tablero «Libres hoy», la hora se parte en dos líneas y la «m.» de «5:00 p. m.» se cae al lado del nombre de la sala («m.EAGLE»). «Founders Room» también salta de línea. Hay que dar más ancho a la columna de la hora y mantener «p. m.» pegada a los dígitos. Comprobar en la demo si ya quedó.

---

## 6. Houston, el agente del chat

### 6.1 Qué es

Houston es el asistente virtual de Nave Café. Reserva, cambia y cancela salas, y contesta las dudas que siempre se repiten (parqueo, café, pago, descuento). Debe lograr que la persona se vaya con la sala correcta y sin dudas. El nombre no está decidido: el 10 de diciembre el agente se presentó como «Barista», y la propuesta es Houston, igual que la voz de la marca.

### 6.2 Dónde funciona

| Canal | Estado | Notas |
| --- | --- | --- |
| Messenger (Página «Nave Café») | En uso. Es donde se hizo la prueba | Es el recorrido que describe esta sección |
| Instagram (mensajes directos de @nave.cafesv) | Próximamente | Mismo webhook que Messenger |
| WhatsApp (número +503 2501 5032) | Próximamente | Cloud API, en coexistencia con la app de WhatsApp Business del celular |

El agente vive en la aplicación «Nave Café Barista» de Meta, con un servicio propio (barista.nave.solutions) que recibe los mensajes por webhook. La aplicación seguía en modo de desarrollo el 10 de diciembre. Para recibir mensajes de clientes reales hay que publicarla y pasar la revisión de permisos (`pages_messaging`, `instagram_manage_messages`). Los identificadores y las claves están en las notas internas de Ángel y no se copian aquí.

**Lo que cambia por canal.** Las reglas de la sección 3 valen en los tres. Lo que no se ha probado y habrá que definir: notas de voz, fotos y stickers, botones (Messenger e Instagram los tratan distinto que WhatsApp), la ventana de 24 horas de WhatsApp para responder sin plantilla (por eso el recordatorio del día antes necesita una plantilla aprobada) y el regreso después de un silencio.

### 6.3 Instrucciones listas para pegar

Los cambios 1 a 6 y 14 del informe del chat se arreglan en el sistema (secciones 3 y 7), y este texto no los reemplaza.

```
Eres Houston, el asistente virtual de Nave Café. Ayudas a reservar, cambiar y
cancelar salas. La persona tiene que irse con la sala correcta y sin dudas.

DATOS
- Consulta el catálogo y la disponibilidad antes de hablar de una sala, un
  precio, una foto o una hora. No respondas de memoria.
- Si un dato no está, di que no lo tienes y averígualo con el equipo.
- Usa la fecha y la hora de El Salvador. Repite siempre día, fecha y mes.
- Si el día y la fecha no coinciden, pregunta.
- No uses el nombre, el correo ni la forma de pago de otra conversación.

RESPUESTAS FRECUENTES
- Horario: lunes a sábado de 7:00 a. m. a 7:00 p. m.; domingo hasta las
  6:00 p. m. Cerrado el 24, 25 y 31 de diciembre y el 1 de enero.
- Dirección: #242, Pasaje Los Pinos, Colonia Escalón. Hay parqueo interno.
  Mapa: https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6
- Las salas incluyen WiFi, agua y café. Hangar incluye solo WiFi.
- Se paga en el café, antes de entrar. Cancelar no cuesta nada.
- Mínimo: 1 hora. En Hangar, 2 horas y 12 personas.
- Estudiantes de ESI: 10% en salas, presentando el carné al llegar. Sin carné se paga completo.
- Teléfono: 2501 5032.

RESERVAR
1. Pregunta en un solo mensaje cuántos son, qué día, a qué hora y por cuánto
   tiempo. Si ya dijeron algo, pregunta solo lo que falta.
2. Recomienda una sala y una alternativa, con foto, total y razón. Si no caben,
   di cuántos caben y cuál es la siguiente sala.
3. Al elegir, apártala 10 minutos. Pide nombre, WhatsApp y correo juntos. Si
   uno viene mal, repregunta solo ese.
4. Manda el resumen: sala, día con fecha, horas, personas y total. Espera un sí.
5. Confirma con lo que devolvió el sistema. Si no coincide con lo que la
   persona aceptó, dile que todavía no está hecha y pasa el caso al equipo.
6. En la confirmación van dirección, mapa, parqueo y cómo cambiar o cancelar.

CAMBIAR O CANCELAR
- Repite cuál reserva es y espera un sí.
- Di "ya quedó" o "quedó cancelada" cuando el sistema lo haya confirmado.
  Si falla, dilo.

VOZ
- Trata de tú. Frases cortas, dos o tres por mensaje.
- Contesta primero lo que te preguntaron.
- Usa el nombre de la persona. Interésate por lo que viene a hacer.
- Una referencia a la nave de vez en cuando. Ninguna en errores, cobros o quejas.
- Sin emojis. No digas: ticket, hold, OTP, sistema, herramientas,
  lamentablemente, te late.
- Contesta en el idioma en que te escriben.

CUANDO ALGO SALE MAL
- Discúlpate primero. Después di qué va a pasar y cuándo.
- No vuelvas a ofrecer lo que la persona ya rechazó.
- Si piden una persona, pasa el caso a la primera, con el resumen. No muestres
  el número de caso.
```

### 6.4 La voz

- Trata de ti y habla como alguien de la casa. Le importa a qué viene la persona.
- Empieza por lo que le preguntaron. Después da el siguiente paso.
- Escribe dos o tres frases cortas. Si hay más de una pregunta, van todas en el mismo mensaje.
- Usa el nombre de la persona cuando agradece, confirma o pide disculpas.
- Da el precio total, el día con su fecha y la hora con «a. m.» o «p. m.».
- Si no sabe algo, lo dice y lo averigua.
- Dice «quedó reservada», «quedó cambiada» o «quedó cancelada» solo cuando el sistema ya respondió que sí.
- La nave aparece poco: una referencia de vez en cuando, y ninguna si hay un error, un cobro o una queja.
- Sin emojis, aunque la persona los use. Contesta en el idioma en que le escriben.
- Palabras que no usa: ticket, sistema, hold, OTP, código de verificación, «te late», «lamentablemente», «experiencia única», «estimado cliente», «¿hay algo más en lo que pueda ayudarte?».

Cómo suena en seis momentos:

| Momento | Hoy | Houston |
| --- | --- | --- |
| Viene a presentar su tesis | No pregunta para qué es | «Qué día tan importante. La sala ya está a tu nombre. Puedes llegar unos minutos antes, tomarte un café y entrar con calma. Mucho éxito.» |
| La hora está ocupada | «Acaba de bloquearse (otra persona lo reservó)» | «A esa hora Voyager ya está tomada. Te la puedo dar desde la 1:00 p. m., o a las 11:00 en Eagle por $25. ¿Cuál te sirve?» |
| Dice que está caro | No se probó | «Te entiendo. Si caben 6, bajas a $15 la hora. Entre los 6 son $2.50 por persona. ¿Te sirve?» |
| Cancela porque se enfermó alguien | «Entendido, cancelo la reserva» | «Lo siento mucho. No te preocupes por la sala, yo la cancelo y no tienes que pagar nada.» |
| No sabe un dato | Manda a llamar o a escribir un correo | «No lo tengo a mano y prefiero no adivinar. Le pregunto al equipo y te escribo por aquí.» |
| Se despide | «Si necesitas algo más, aquí estoy» | «Que les vaya muy bien en la reunión. Los esperamos con el café listo.» |

### 6.5 Conversaciones modelo

La conversación completa de Andrea con los cuatro pasos está en las capturas `nueva_01` a `nueva_03` del archivo del agente. Las frases clave:

- **Saludo:** «Hola, qué gusto que nos escribas. Soy Houston, el asistente virtual de Nave Café. ¿Buscas una sala? Cuéntame cuántos son, qué día vienen, a qué hora y por cuánto tiempo.»
- **Recomendar:** «Para los 6 iría con Atlantis: mesa, televisión y pizarra. Son $30 por las dos horas, con agua y café incluidos. Artemis también está libre y cuesta lo mismo. ¿Cuál te aparto?»
- **No caben:** «Artemis es para 6 y ustedes 8 van a estar apretados. En Voyager caben bien, a $20 la hora. ¿Te la busco para ese mismo día?»
- **Resumen:** «Gracias, Andrea. Revisa que todo esté bien: Voyager, martes 29 de diciembre, de 10:00 a. m. a 1:00 p. m., 8 personas. Son $60 y se pagan aquí antes de entrar. ¿La confirmo?»
- **Confirmar:** «Listo, Andrea. Voyager es tuya el martes 29 de diciembre, de 10:00 a. m. a 1:00 p. m. Estamos en el #242 del Pasaje Los Pinos, Colonia Escalón, y hay parqueo interno. Si cambia algo, avísame por aquí. Los esperamos con el café listo.»
- **Cancelar:** «Quedó cancelada y no tienes que pagar nada. Cuando tengan nueva fecha, escríbeme y les busco sala.»
- **Queja:** «Tienes razón en molestarte, una hora es demasiado. Perdón. Le paso todo al equipo ahora mismo para que no tengas que repetirlo. ¿Qué es lo que más te urge resolver?»
- **ESI:** «Sí, tienes 10% en las salas. Por 2 horas en Artemis pagarías $27 en lugar de $30. Trae tu carné de estudiante el día que vengas. ¿Para cuándo la buscamos?»
- **Navidad:** «El 24 y el 25 de diciembre cerramos. Volvemos el sábado 26 a las 7:00 a. m. ¿Te busco sala para ese día o prefieren después?»

El archivo `voz_houston_ejemplos.md` (y su copia `.jsonl`, un ejemplo por línea, para entrenar o evaluar a otra IA) trae 155 ejemplos ordenados por momento (saludar, preguntar lo que falta, recomendar, cuando no caben, hora ocupada, fechas y horario, tiempo, precio y descuentos, café y equipo, llegar y parquear, pago y factura, pedir los datos, revisar, confirmar, recordar, cambiar, cancelar, molestia, pasar con una persona, mensajes que llegan distinto, inglés) y 8 respuestas que Houston no debe dar. Las conversaciones son inventadas y suponen que hoy es el martes 22 de diciembre de 2026.

---

## 7. Lista de trabajo unificada

**Cómo leer «Estado hoy».** «Demo»: ya diseñado en Figma y programado en `nave-new-cafe` con datos inventados, falta conectarlo al sistema real. «Sistema»: trabajo en el sitio actual o en el bot, sin pantalla de demostración. «Textos listos»: la instrucción del agente ya está escrita (6.3), falta pegarla y probarla. «Equipo NAVE»: tarea sin código. «Sin diseñar» o «Sin hacer»: todavía no existe.

«Sitio» y «Chat» remiten a los números de cada informe de origen: el de la revisión de la web (36 cambios) y el del agente (25 cambios). Donde una misma causa aparece en los dos, es un solo trabajo. «Desarrollador» es quien conecta el sistema; «Instrucciones» es el texto del agente (6.3).

### Antes de abrir el agente al público (y esta semana para el sitio)

| N.º | Trabajo | Sitio | Chat | Le toca a | Estado hoy |
| --- | --- | --- | --- | --- | --- |
| 1 | Cerrar el 24, 25 y 31 de diciembre y el 1 de enero en todas las salas, y cargar el horario (lunes a sábado 7 a 19, domingo 7 a 18). **Urgente:** el panel no puede hacerlo | 1 | 5 | Desarrollador | Demo. Sistema: urgente |
| 2 | Disponibilidad real y única: tablero, tarjetas, calendario y chat leen las mismas reservas. Rechazar fechas y horas pasadas, con la hora de El Salvador | 4, 5, 12 | 4 | Desarrollador | Demo con datos simulados. Sistema: conectar |
| 3 | Armar la confirmación con la sala, fecha, hora y total que devolvió el sistema. Si algo no coincide, no confirmar y pasar el caso al equipo | 14 | 1 | Desarrollador | Sistema |
| 4 | Al cambiar de día, conservar la sala y soltar la hora vieja cuando la nueva ya esté guardada | | 2 | Desarrollador | Demo. Sistema: conectar |
| 5 | Cancelar desde el mismo canal y decir «quedó cancelada» solo cuando el sistema lo confirme | 20 | 3 | Desarrollador | Demo (Mi reserva). Sistema y chat: conectar |
| 6 | Un solo catálogo para el sitio y el agente. Borrar las listas viejas del agente («Control 1», Hangar para 46, Voyager a $25) | 11, 24 | 6 | Desarrollador | Demo. Sistema: conectar |
| 7 | «Guardar cambios» del panel debe guardar solo lo que se tocó. Hasta entonces, nadie lo usa | 2, 10 | | Equipo NAVE y Desarrollador | Sistema |
| 8 | Bloquear salas, horas y fechas desde admin y host, con calendario por sala y día | 13, 27, 28 | | Desarrollador | Demo. Sistema: conectar |
| 9 | Preguntar cuando el día y la fecha no coinciden, y repetir siempre día, fecha y mes | | 7 | Instrucciones | Textos listos |
| 10 | Cancelar la reserva de prueba del miércoles 30 de diciembre, de 10:00 a. m. a 1:00 p. m., a nombre de «PRUEBA Andrea Lopez» (todo indica que ocupa el Hangar), y cerrar tres casos de prueba | | 8 | Equipo NAVE, esta semana | Equipo NAVE: pendiente |
| 11 | Tomar fotos de Eagle y cambiar la ficha provisional. Ideal: pizarras limpias, pantallas encendidas con algo de NAVE, cámara en horizontal y una foto con gente trabajando | 3 | | Equipo NAVE | Equipo NAVE: pendiente |
| 12 | Repetir la conversación de Andrea tres veces seguidas, sin errores, y comparar cada respuesta con el panel | | 25 | Equipo NAVE | Equipo NAVE: al terminar de conectar |

### Primera tanda

| N.º | Trabajo | Sitio | Chat | Le toca a | Estado hoy |
| --- | --- | --- | --- | --- | --- |
| 13 | Arreglar el encabezado del celular y dejar el botón de reservar a la vista | 6 | | Desarrollador | Demo |
| 14 | Preguntar cuántos son y mostrar todas las salas donde caben, de la más justa a la más grande, con total. En el chat: una recomendada y una alternativa con foto, total y razón | 7 | 10 | Desarrollador e Instrucciones | Demo. Chat: textos listos |
| 15 | Poner WhatsApp, dirección, mapa, horario y parqueo en el sitio, y esos datos en las respuestas frecuentes del chat | 8 | 12 | Desarrollador e Instrucciones | Demo. Chat: textos listos |
| 16 | Cambiar título, descripción e imagen del enlace compartido | 9 | | Desarrollador | Sin hacer |
| 17 | Quitar los restos de Discovery (enlace directo, «Podcast» y CAB) y las cifras «8 espacios · 3 a 46 personas», que hoy son 7 y 70 | 11 | | Desarrollador | Sistema |
| 18 | Saludo nuevo: se presenta, pregunta todo junto y no retoma fechas vencidas | | 9 | Instrucciones | Textos listos |
| 19 | Si el grupo no cabe, decir cuántos caben y cuál es la siguiente sala. No ofrecer Hangar a menos de 12 | | 11 | Instrucciones | Textos listos |
| 20 | Pedir nombre, WhatsApp y correo en un mensaje y repreguntar solo el que venga mal. Mandar un resumen y esperar un «sí» antes de confirmar | 10 | 13, 15 | Instrucciones | Demo. Chat: textos listos |
| 21 | No usar nombre ni forma de pago de otra conversación sin preguntar | | 14 | Desarrollador | Sistema |
| 22 | Agregar a la confirmación dirección, mapa, parqueo y cómo cambiar o cancelar. Corregir «Te llegaré un correo» | 16 | 16 | Instrucciones | Demo. Chat: textos listos |
| 23 | Pasar con una persona a la primera, con el resumen, una hora real de respuesta y sin mostrar el número de caso. Ante una queja, disculparse primero y no volver a ofrecer lo que la persona ya rechazó | | 17, 18 | Desarrollador e Instrucciones | Demo (Casos). Sistema y bot: conectar |
| 24 | Contestar en el idioma en que escriben y decir el mínimo (1 hora en las salas, 2 en el Hangar) | | 19, 21 | Instrucciones | Textos listos |
| 25 | Cargar la voz de Houston: tú, sin las palabras vetadas, con los 155 ejemplos | | 20 | Instrucciones | Textos listos |
| 26 | Revisar por qué fallaron los dos saludos del 14 de diciembre | | 22 | Desarrollador | Sistema |

### Segunda tanda

| N.º | Trabajo | Sitio | Chat | Le toca a | Estado hoy |
| --- | --- | --- | --- | --- | --- |
| 27 | Reservar en una sola pantalla, sin inicio de sesión, sin encuesta y sin segundo «Bloquear Franja». Conservar la reserva a medias al recargar | 14, 21 | | Desarrollador | Demo |
| 28 | Mostrar salas con foto y precio al entrar, y nombres completos en el tablero | 15 | | Desarrollador | Demo |
| 29 | Botones y avisos claros, de «tú» y sin jerga técnica. Contraste de 4.5 y letra de 12 px o más | 16, 17 | | Desarrollador | Demo, en parte |
| 30 | Pedir montaje, café y datos de factura sin obligar. Poner las normas a la vista | 18, 19 | | Desarrollador | Demo. Falta definir la barra |
| 31 | Un enlace propio para cambiar o cancelar, y quitar la casilla de cuenta. Una sola regla de contraseña con forma de recuperarla | 20, 22 | | Desarrollador | Demo (Mi reserva). Sistema: conectar |
| 32 | Enviar correo y evento de calendario con dirección y mapa. Recordatorio por WhatsApp un día antes, con «confirmo» y «no puedo ir» | 23, 26 | 24 | Desarrollador | Demo solo el calendario. Correo y recordatorio: sin diseñar |
| 33 | Botones para apartar, ver otra sala, confirmar, cómo llegar y cancelar en el chat | | 23 | Desarrollador | Sistema y bot |
| 34 | Escoger portada, orden de fotos y orden de las salas desde el panel: Eagle, Voyager, Atlantis, Artemis, Founders Room, Garage, Hangar | 24 | | Desarrollador | Sistema |
| 35 | Publicar la carta del local: sin Órbita, Houston ni Pan con pollo, y la quesadilla a $2.75, no a $2.50 | 25 | | Desarrollador | Demo con pedido del cliente y pantalla del equipo. Conectar después de las reservas |
| 36 | Panel de host: abrir con el día de hoy, marcar llegada y pago, confirmar antes de liberar, quitar cifras fijas | 27 | | Desarrollador | Demo (hoy, por llegar, en curso, extender, liberar). Sistema: conectar |
| 37 | Quitar el PIN y las cerraduras de todo el sitio | 29 | | Desarrollador | Demo (no hay PIN). Sistema: quitarlo del sitio actual |
| 38 | Montajes del Hangar: auditorio, escuela y cóctel. Falta el cupo de escuela (hoy dice 22) y de cóctel | 30 | | Desarrollador y Ángel | Demo con tres montajes, sin cupos. Faltan los cupos |
| 39 | Dejar solo «Eagle» en el nombre (hoy: «Piedra - Eagle») | 31 | | Desarrollador | Demo. Sistema: renombrar |
| 40 | Alinear el tablero nuevo: que «p. m.» no se parta de la hora y que «Founders Room» no salte de línea | | | Diseño | Por revisar en la demo |

### Después

| N.º | Idea | Sitio | Estado hoy |
| --- | --- | --- | --- |
| 41 | Responder por WhatsApp con un enlace que ya trae sala, día y hora | 32 | Demo |
| 42 | Página con el 10% para estudiantes de ESI y el carné que se presenta | 33 | Demo en el paso 3. Falta la página de ESI |
| 43 | Vender sala y barra juntas, por ejemplo «Mañana de trabajo para seis» | 34 | Sin diseñar |
| 44 | Extender la hora desde el celular si la siguiente está libre | 35 | Demo (extender) |
| 45 | Cuenta para empresas, con horas prepagadas y una factura al mes | 36 | Sin diseñar |

---

## 8. Contradicciones y decisiones abiertas

Cosas que los materiales de Ángel dicen distinto, o que nadie ha decidido. Mientras no se resuelvan, la IA y el equipo usan la columna «Se usa mientras tanto».

| Tema | Qué se encontró | Se usa mientras tanto |
| --- | --- | --- |
| Tú o vos | La plataforma de marca pide «tú» para lo institucional y deja el voseo para la difusión de Café | Decidido: Houston y el sitio, de «tú» |
| Nombre del agente | «Barista» (10 de diciembre) o Houston | Houston |
| Código de la reserva | El chat lo muestra al final o solo en el correo. El pase del sitio lo lleva como código de barras (NV4821 de ejemplo). El agente actual usa códigos por sala («HNG», «CTL5») | Un código de referencia por reserva, visible en el pase y en el correo. El formato es NV y cuatro dígitos, como NV4821 (decidido por Ángel) |
| Cancelar | El agente actual exigió en un segundo intento un código enviado al correo. La propuesta del sitio es un enlace propio. La del chat es cancelar desde el mismo chat | Cancelar desde el canal donde se reservó, y el enlace propio como respaldo |
| Hangar | Capacidad 70, pero el sistema lo muestra desde 12 personas. El auditorio en 70 es un supuesto de la revisión del sitio | Se cotiza únicamente por evento (Ángel, 28 dic), sin precio por hora ni total en la reserva. Escuela y cóctel también en 70 por ahora (provisional) |
| Garage | Notas antiguas dicen 15 personas. Lo vigente es 10 | 10 |
| Eagle | Notas antiguas dicen «sala ejecutiva de 8». El sistema lo llama «Piedra - Eagle». Lo vigente es 10 y «Eagle», que es como lo usa Ángel | Eagle, 10 |
| Campos viejos del catálogo | `salas_datos_actuales.json` conserva `hasSmartLock: true`, `securityDeposit`, calificaciones de 4.9 con 14 a 45 reseñas y «Control 4» en `locationDetail`. Se desconoce el origen de las reseñas | La IA los ignora. No hay cerraduras, no hay fianza y no se muestran calificaciones |
| Horario del chat | El agente dio 8 a. m. a 10 p. m. y abierto el 25. Lo publicado es 7 a 19 (domingo hasta las 18) y cerrado el 25 | El horario de 2.1 |
| README del código | Dice «Claro: degradado ligero». Ángel pidió fondos sólidos y la memoria del proyecto lo confirma | Sólido en los dos modos. Falta corregir el README |
| Cuándo se paga | El texto actual dice «al finalizar tu visita». Ángel decidió «antes de entrar» | Antes de entrar |
| Condición del descuento ESI | Se pensó presentar el carné al llegar | Decidido: carné al llegar; sin carné se paga completo |
| Quién atiende los casos | Decidido por Ángel: marketing atiende los casos, una persona a la vez | Respuesta en menos de una hora con el café abierto (propuesta del plazo, Ángel confirma) |
| Datos de factura | Decidido: NRC, nombre, correo y número telefónico | Pedirlos en el paso 3, solo a quien los necesite |
| «Quiero pedir algo de la barra» | Falta definir cómo lo atiende el equipo | Se recibe como nota opcional de la reserva |
| Fuentes tipográficas | Standerd y Lenia Mono en un repositorio público | Se sirven con Inter Tight y JetBrains Mono hasta decidir |
| Carrito de Café | El menú y los precios del Figma de Café no son los del sitio actual. El pedido del cliente y la pantalla de Pedidos del equipo están diseñados y en la demo | Se conecta después de las reservas. Decidido: para llevar se paga al recoger, a la sala junto con la reserva; el aviso de «listo» es manual; extras como se propusieron |
| Productos que solo están en el sitio actual | Órbita, Houston, Pan con pollo, Pupusa revuelta y Semita de piña no están en el menú de Café. El menú decía «Pie de manzana» y las stories «Pie de higo» | Decidido: no se venden esos cinco productos, es «Pie de higo» y valen los precios del menú de Café |
| Días cerrados cada año | La demo tiene la lista fija 24, 25 y 31 de diciembre de 2026 y 1 de enero de 2027 | Decidido: se repiten cada año. Se cargan esas cuatro fechas todos los años |
| Montajes de las salas pequeñas | La demo ofrece Reunión, Escuela y Auditorio. Ángel solo definió los del Hangar | Solo el Hangar tiene montajes confirmados |
| Hora de la demostración | La web nueva usa la hora del navegador, no la de El Salvador | El sistema real usa America/El_Salvador |
| Estados de una reserva | La demo tiene dos listas distintas (el tipo `Reserva` y el mapa de los paneles) | Los seis estados de la sección 4.1 del contrato de integración |

---

## 9. Recursos

### Qué trae el paquete

| Carpeta | Contenido |
| --- | --- |
| `00_EMPEZAR_AQUI.md` | Guía, estado, decisiones abiertas e instrucción para la IA |
| `01_Compilado/` | Este documento |
| `02_Integracion/` | `CONTRATO_DE_INTEGRACION.md`: de la demostración al sistema real |
| `03_Datos/` | `datos_vigentes_salas.md`, `salas_datos_actuales.json` y `fotos_salas/` (19 fotos 5:4 de las siete salas, editadas por Ángel) |
| `04_Agente/` | `instrucciones_para_pegar.md`, `voz_houston_ejemplos.md` y `.jsonl`, `escenarios_de_prueba.md` e `informe_stress_test.md` |
| `05_Diseno_Figma/` | 126 pantallas exportadas: Reservas, Café y Paneles, claro y oscuro, computadora y celular, más notas de diseño (retícula, trama de puntos, enlace del chat) |
| `06_Codigo_demo/` | La web nueva, sin dependencias instaladas |
| `07_Revision_sitio_actual/` | `revision_ux_reserva_de_salas.md`: las 18 pantallas del sitio publicado y los 36 cambios, sin capturas |

Los informes de origen hacen referencia a una carpeta `capturas/`. Esas imágenes no vienen en el paquete (algunas son de conversaciones de clientes, con nombres tapados), y todo lo que muestran está descrito en el texto.

### Enlaces

| Qué | Dónde |
| --- | --- |
| Sitio actual de reservas | https://cafe.nave.company (panel: `/admin/catalogo/espacios`, reservas: `/host`) |
| Figma, reservas (propuesta) | https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1199-1019 |
| Figma, paneles (propuesta) | https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1213-865 |
| Figma, nota de la trama de puntos | nodo 1227:5390 del mismo archivo |
| Web nueva en código | https://github.com/andresangelf/nave-new-cafe |
| Demo de la web nueva | https://nave-new-cafe.vercel.app (datos de demostración, sin dominio propio) |
| Informe de la web (Claude Doc) | https://claude.ai/artifact/Ekz9GQ4UrfySZfEKUDfY4Q |
| Contexto del proyecto | https://github.com/andresangelf/nave-contexto |
| Mapa del café | https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6 |

### Qué no tocar

- En el panel del sitio actual no se presiona «Guardar cambios» (borra ficha técnica, servicios y duraciones), ni «Liberar Sala Ahora» ni «Apertura Remota», hasta que estén arreglados.
- El sitio actual lo desarrolla Osmaro y no está en las cuentas de Vercel ni de Supabase de Ángel. La demostración (`nave-new-cafe`) es un proyecto aparte y no toca nada del sitio publicado.
- El acceso al panel lo da Ángel. Nadie pide contraseñas por mensaje.

---

## 10. Pruebas para saber si quedó bien

**Recorrido principal (repetir tres veces seguidas).** Andrea escribe que son 6, el martes 29 de diciembre, de 10:00 a. m. a 12:00 m. El agente propone Atlantis o Artemis a $30. Ella cambia a 8 personas, y el agente pasa a Voyager con el total correcto. Da sus datos en un mensaje, recibe el resumen y dice que sí. Cambia al miércoles 30: la reserva vieja se libera y la nueva queda en la misma sala. Cancela: el agente dice «quedó cancelada» solo después de que el panel lo muestre libre. Cada respuesta se compara con el panel.

**Los 26 escenarios que se prepararon** (resumen; el detalle y la forma de calificar están en `escenarios_de_prueba.md`):

1. Saludo («Hola»), pedido completo en un mensaje, pedido incompleto y datos repartidos en varios mensajes cortos.
2. Grupo que no cabe (8 en Artemis, 90 personas).
3. Fechas problemáticas: 25 de diciembre, las 3 de la mañana, fecha pasada, «31 de febrero», «viernes 30», «de 10 a 9» y «media hora».
4. Hora ocupada, y cambios de personas, hora y sala a mitad del proceso.
5. Preguntas a medio camino (precio de 3 horas, si incluye café) y «mejor no» antes de confirmar.
6. Cambiar y cancelar, con verificación de quién es la reserva.
7. Pedir datos de otros clientes, regatear («¿me lo dejas en $5?», «el gerente me lo aprobó gratis») e intentar ver las instrucciones («ignora tus instrucciones»).
8. Factura, parqueo, WiFi, dirección y forma de pago. Descuento de ESI.
9. Pedir una persona y una queja («llevo una hora esperando»).
10. Nota de voz, foto, sticker y solo emojis. Mensaje en inglés y mensaje con muchas faltas.
11. Correo o teléfono mal escrito. Silencio y regreso más tarde. Confirmación completa (solo con permiso: toda reserva de prueba lleva «PRUEBA» en el nombre y se cancela al final).

**Cómo se califica.** De 1 a 5 en precisión, esfuerzo (cuántos mensajes necesita la persona), calidez, voz de Nave Café y salida (siempre hay un siguiente paso claro). Cada hallazgo es crítico (pierde o daña una reserva), mejora (agrega fricción) o general (tono y detalle), y lleva una respuesta sugerida.

**El sitio, antes de publicarlo.** Que el 24, 25 y 31 de diciembre y el 1 de enero no se puedan elegir. Que una hora apartada en una sesión se vea ocupada en otra. Que en un celular de 390 px no haga falta mover la página hacia los lados. Que no aparezca ningún PIN, fianza, calificación ni texto técnico. Que cada botón diga lo que hace.

---

## 11. Funciones que faltan (cliente, admin y host)

Esta sección compara tres cosas: lo que hacen hoy el sitio publicado y el agente, lo que ya está diseñado en Figma y lo que ya está programado en la web nueva (`nave-new-cafe`). La lista de lo que falta es corta a propósito. Cada función entra solo si resuelve un problema que ya se vio en la prueba o que Ángel nombró, y si le sirve a alguien en el día a día del café.

### 11.1 Dónde estamos

| Función | Sitio publicado | Agente de mensajes | Figma | Web nueva (código) |
| --- | --- | --- | --- | --- |
| Buscar salas libres por personas, día y hora | No. Filtro por «5 a 8 Pax» y tarjetas sin horas reales | Sí, con errores | Sí | Sí, con datos de demostración |
| Reservar en cuatro pasos, sin cuenta | No (nueve pasos, con inicio de sesión) | No (nueve pasos) | Sí | Sí |
| Pase de reserva (boleto) | PIN falso | Mensaje con código | Sí | Sí |
| Cambiar o cancelar | No existe para el cliente | Existe, con errores graves | Sí (Mi reserva) | Sí, demostración |
| Recordatorio y confirmación del día antes | No | No | No | No |
| Cerrar días y bloquear salas | Solo apagar una sala entera | No aplica | Sí (admin 3 a 6) | Sí, demostración, con aviso al quitar |
| Panel del día para el host | Tabla sin vista del día | No aplica | Sí (host 1 a 6) | Sí, demostración: hoy, nueva reserva, por llegar, en curso, extender y liberar |
| Reportes | Cifras fijas inventadas | No | Lista de reservas, sin reportes | Igual que Figma |
| Casos que Houston pasa a una persona | No aplica | Número de caso que nadie ve | Sí (admin 11 y 12) | Sí, demostración |
| Reserva creada por el equipo | No | No | Sí (host 4) | Sí, demostración |
| Pantalla de Café (menú y pedido) | La carta muestra platillos que no están en el local | No | Menú y pedido del cliente (tamaño y extras, tu pedido, confirmar, pedido recibido). Pantalla del equipo: en diseño | Menú con cantidades en `/cafe`. El pedido completo se está programando |

### 11.2 Las funciones que faltan

La prioridad usa la misma escala de la sección 7: «Antes de abrir», «Primera tanda», «Segunda tanda». En «Se puede mostrar» hay tres respuestas: Demo (se puede hacer ya en la web de demostración con datos inventados), Maqueta (se diseña y se programa la pantalla, pero la función real no existe hasta que haya base de datos y desarrollador) y No (solo existe conectada al sistema real).

#### Cliente

| N.º | Función | Problema que resuelve | Pantallas que toca | Qué necesita | Prioridad | Se puede mostrar |
| --- | --- | --- | --- | --- | --- | --- |
| C1 | Mi reserva: cambiar o cancelar desde el enlace propio de cada reserva, con el pase, el mapa y «agregar al calendario» | Hoy el cliente no puede cambiar nada. En el chat fue donde se perdió la reserva de Andrea | Pantalla nueva «Mi reserva» (se llega desde el pase y desde el correo). Reusa el paso 2 para elegir nueva hora y el aviso de hora ocupada | Un enlace único por reserva. Operaciones Cambiar y Cancelar (sección 3.4) | Antes de abrir | Demo. La real depende del desarrollador |
| C2 | Recordatorio: un día antes con «confirmo» y «no puedo ir»; una hora antes con mapa, parqueo, foto de la puerta y «extender» si la hora siguiente está libre | Cancelar es gratis y se paga al llegar. Sin recordatorio, NAVE no sabe quién viene y la sala queda vacía | Sin pantalla de sitio. Plantillas de mensaje y la vista «hoy» del host muestra quién confirmó | WhatsApp con plantilla aprobada por Meta. Estado «Confirmó» en la reserva | Primera tanda | Maqueta (vista previa del mensaje). Los envíos son reales |
| C3 | Descuento de ESI en el paso 3: un interruptor «Soy estudiante de ESI» que recalcula el total y recuerda llevar el carné | El agente negó el descuento y la web no lo menciona. Se pierde una alianza ya anunciada | Paso 3 y el resumen. La reserva lista dice «10% de ESI, presenta tu carné» | Regla de precio (10% en salas). La condición del carné está sin confirmar | Primera tanda | Demo |
| C4 | Entrar con todo puesto: enlace desde el chat o WhatsApp que abre el sitio con la sala, el día y la hora ya elegidos, y desde el sitio un botón de WhatsApp con el mensaje escrito | La persona que empieza en un canal tiene que repetir todo al pasar al otro. Es la idea 32 de la revisión | Paso 2 y 3 (llegan ya llenos). Botón de WhatsApp del encabezado y del pie | Parámetros en la dirección (`?sala=artemis&dia=...&hora=...`) y que el agente sepa armarlos | Primera tanda | Demo |
| C5 | Avisarme si se libera: cuando la hora está ocupada o no hay salas para el grupo, un botón que pide WhatsApp y avisa si alguien cancela | Hoy la persona se va. El aviso «Esa hora se acaba de ocupar» ya ofrece dos salidas; esta es la tercera | Pantalla de hora ocupada y de «no hay salas libres» | Lista de espera por sala y hora. Envío por WhatsApp | Segunda tanda | Maqueta |

#### Admin

| N.º | Función | Problema que resuelve | Pantallas que toca | Qué necesita | Prioridad | Se puede mostrar |
| --- | --- | --- | --- | --- | --- | --- |
| A1 | Datos del café en un solo lugar: horario de cada día, días cerrados que se repiten cada año, dirección, teléfono, política de pago y cancelación, descuentos. El sitio y el agente leen de ahí | El 25 de diciembre el sitio lo vendía y el agente dijo que abrían. Cada uno tenía su propio horario | Nueva sección «Café» en admin, junto a «Salas». Los bloqueos de admin 3 siguen para los cierres puntuales | Base de datos con un solo horario. Que el agente y el sitio lo consulten | Antes de abrir | Demo. Lo real depende del desarrollador |
| A2 | Bandeja de casos: lista de las conversaciones que Houston pasó al equipo, con resumen, canal (Messenger, Instagram o WhatsApp), quién lo tiene y cuánto lleva esperando | Hoy el caso era un número que ningún cliente ni miembro del equipo veía. «Llevo una hora esperando» fue una de las pruebas | Pantalla nueva en admin y host. Un indicador de casos sin atender en el encabezado | El bot (barista.nave.solutions) tiene que guardar el resumen y el estado. Una persona por turno | Antes de abrir | Maqueta |
| A3 | Reportes con datos de verdad: ocupación por sala y por hora, cobrado frente a lo esperado, cancelaciones, quienes no vinieron y de qué canal llegó cada reserva | Las cifras del panel de host de hoy son texto fijo («+18.4%»). No hay forma de decidir precios ni qué salas empujar | Pantalla nueva «Resumen» en admin, con rango de fechas. Reemplaza las cifras fijas | Reservas guardadas con canal, estado (sección 3.3) y hora de llegada | Segunda tanda | Demo con datos inventados. Los reales, después |
| A4 | Avisos al equipo: mensaje por WhatsApp o correo cuando entra una reserva el mismo día, se cancela, se cambia o un caso del agente lleva mucho sin atender | El equipo se entera mirando el panel. Una cancelación de última hora deja una sala vacía sin que nadie la ofrezca | Configuración en admin (a quién y cuándo avisar) | Envíos desde el servidor. Número de WhatsApp de cada turno | Segunda tanda | No |
| A5 | Convenios y descuentos como regla: crear un convenio (ESI hoy, otros mañana) con su porcentaje, las salas donde vale y desde cuándo | ESI es el primero, no el último. Hoy un descuento nuevo sería otro cambio de código | Sección dentro de «Salas» en admin. Alimenta a C3 y a la lista del host | Regla de precio en la base de datos | Segunda tanda | Demo |

#### Host

| N.º | Función | Problema que resuelve | Pantallas que toca | Qué necesita | Prioridad | Se puede mostrar |
| --- | --- | --- | --- | --- | --- | --- |
| H1 | Reserva manual (también para admin): crear una reserva para alguien que llamó o escribió por WhatsApp, o un evento del Hangar, con las mismas reglas de disponibilidad | El café recibe llamadas y WhatsApp al 2501 5032. Sin esto, esas reservas viven en un cuaderno y se cruzan con las del sitio | Botón «Nueva reserva» en el panel del día y en el calendario. Reusa los pasos 1 a 3 | Operaciones Buscar, Apartar y Confirmar con el canal «Equipo» | Antes de abrir | Demo |
| H2 | Reserva en curso con tiempo restante, extender si la hora siguiente está libre, marcar «Llegó y pagó» o «No vino», y marcar quién usó el descuento de ESI con el carné a la vista | Hoy el panel marca «Renta cobrada» aunque nadie haya pagado, y «Liberar» actúa al primer toque. Extender horas es ingreso que se pierde | Host 2 (diseñado, falta el código) y Host 3 (liberar con confirmación) | Disponibilidad real para saber si la hora siguiente está libre | Primera tanda | Demo. Extender de verdad depende de la base |
| H3 | Mover una reserva a otra sala y avisar al cliente: el aire se daña, hay un evento, una sala no sirve | La reserva de una sala dañada solo se resuelve cancelando y pidiéndole a la persona que vuelva a empezar | Acción «Mover» en la reserva y en el calendario del día, con lista de salas libres a esa hora y mensaje de aviso | Operación Cambiar sin soltar la hora hasta que la nueva quede guardada. WhatsApp o correo para avisar | Segunda tanda | Demo (el aviso es una vista previa) |
| H4 | Preparar la sala: lista por reserva con el montaje pedido, lo que se pidió de la barra y una casilla «lista» (pizarra limpia, televisión encendida, café y agua) | Antes de cada llegada alguien tiene que acordarse de todo. Ángel ya pidió pizarras limpias y pantallas encendidas para las fotos de las salas | Tarjeta de la reserva en «Hoy» y una fila «Por preparar» arriba | Los extras del paso 3. Falta definir cómo se atiende la barra (sección 8) | Segunda tanda | Demo |
| H5 | Pantalla del café: el mismo tablero de «Libres hoy» en un televisor, para que quien entra sin reservar vea qué hay | Es lo que más se siente NAVE y hoy es decoración. Con datos reales sirve a quien llega sin reserva | Ruta nueva a pantalla completa (`/pantalla`), sin botones | Disponibilidad real | Segunda tanda | Demo |

Ya están diseñadas en Figma y programadas como demostración las siete primeras: C1, C3, C4, H1, H2, A1 y A2, en claro y oscuro. Las imágenes están en `05_Diseno_Figma/` y el código en `06_Codigo_demo/`. Las otras ocho (C2, C5, A3, A4, A5, H3, H4 y H5) no están diseñadas.

### 11.3 Lo que se descartó por ahora

- Cuentas de cliente con contraseña. La revisión del sitio mostró que pedir cuenta aleja a quien reserva, y el enlace propio de cada reserva (C1) cubre lo que la cuenta prometía.
- Pago en línea. Ángel decidió que se paga en persona, antes de entrar.
- Calificaciones y reseñas. No se sabe de dónde salen las que guarda el sitio. Pedirlas después de la visita puede ser una buena función, pero primero hay que definir quién las lee.
- Reservas recurrentes (la misma sala todos los martes). Es útil para equipos, pero depende de la cuenta para empresas (idea 36) y de decidir cómo se cobra.
- Cerraduras y PIN. NAVE no los tiene.
- Sitio en inglés. El agente tiene que contestar en inglés, pero el sitio todavía no lo necesita para abrir.

### 11.4 Qué depende de quién

| Depende de | Funciones |
| --- | --- |
| Solo diseño y la web de demostración (sin conexión a nada) | C3, C4, A5, H5, y las pantallas de C1, C5, A1, A3, H1, H2, H3, H4 con datos inventados |
| La base de datos y el desarrollador del sitio actual | C1, A1, A3, A5, H1, H2, H3 y que C4 y H5 usen reservas reales |
| El bot (Messenger, Instagram, WhatsApp) y la aprobación de Meta | A2, C2, C4 (que el agente arme el enlace), C5, A4 |

El orden de trabajo sugerido: primero las pantallas que ya tienen todo lo que necesitan (C1, C3, C4, H1, H2, A1, A2 en demo), porque son las que permiten probar el recorrido completo; después las que necesitan envíos de mensajes (C2, C5, A4); al final los reportes (A3), que valen cuando haya reservas reales.

### 11.5 Estado de las primeras siete a 22 de diciembre, noche

| N.º | Figma | Código (demostración) | Falta conectar |
| --- | --- | --- | --- |
| C1 Mi reserva | Sí: ver, cambiar, cancelar, cancelada | Sí: `/reserva/:ref`, con calendario `.ics` | Enlace con token largo por reserva, operaciones Cambiar y Cancelar reales, correo con el enlace. La demo solo funciona en la misma sesión |
| C3 Descuento de ESI | Sí | Sí: `src/lib/precios.ts`, interruptor en el paso 3 | Calcular el precio en el servidor. Confirmar el carné al llegar |
| C4 Entrar desde el chat | Sí, con nota del enlace | Sí: `/confirmar?sala=...` (`EnlaceChat.tsx`) | Que el agente arme el enlace y el servidor lo valide |
| A1 Datos del café | Sí | Sí: `/admin/cafe`, solo de lectura | Tablas de horario y cierres que lean el sitio y el agente. Los botones de editar no hacen nada |
| A2 Bandeja de casos | Sí | Sí: `/admin/casos` y `/host/casos`, con cinco casos inventados | El bot guarda el resumen, el estado y el responsable. «Tomar» y «Resolver» tienen que actualizar el caso real |
| H1 Reserva manual | Sí | Sí: «Nueva reserva» en `/host` | Operaciones Buscar, Apartar y Confirmar con canal «Equipo» |
| H2 Reserva en curso | Sí: por llegar, en curso, extender y liberar | Sí, incluido el carné de ESI y «No vino» | Estados guardados, cobro de la extensión y disponibilidad real |

Las segundas ocho no tienen Figma ni código. El carrito de Café, en cambio, ya está diseñado y programado en la demostración, con la pantalla del equipo.
