# Reservar una sala en NAVE: revisión de la experiencia

22 de diciembre de 2026 · Documento vivo: https://claude.ai/artifact/Ekz9GQ4UrfySZfEKUDfY4Q

Hoy se puede reservar en cafe.nave.company, y el bloqueo de 10 minutos evita de verdad la doble reserva. Aun así, no le mandaría tráfico todavía: el sitio muestra libres horas que ya están tomadas, no deja reservar para la próxima semana y en el celular se sale de la pantalla. Esos tres arreglos van primero. Las fotos y los datos de las siete salas ya están al día.

## Lista de cambios

Al 22 de diciembre, de 31 cambios hay 5 resueltos y 26 abiertos. Nueve son del rediseño en Figma y después pasan a programación, doce le tocan al desarrollador, dos al equipo de NAVE y tres a Ángel. La primera tanda es lo que debería estar listo antes de promocionar la web.

| N.º | Cambio | Estado | Le toca a | Cuándo |
| --- | --- | --- | --- | --- |
| 1 | No usar «Guardar cambios» en el panel de salas hasta que esté arreglado | Abierto | Equipo NAVE | Esta semana |
| 2 | Tomar fotos de Eagle, para cambiar la ficha provisional | Abierto | Equipo NAVE | Esta semana |
| 3 | Responder las [decisiones pendientes](#decisiones-de-ángel) | Espera a Ángel | Ángel | Esta semana |
| 4 | [Disponibilidad real](#1-la-disponibilidad-que-se-ve-no-es-la-real) en calendario, tablero y tarjetas | Abierto | Desarrollador | Primera tanda |
| 5 | [Calendario completo](#2-no-se-puede-reservar-para-la-próxima-semana), desde las 7:00 y cada media hora, que abra en el siguiente día con espacio | En diseño | Diseño | Primera tanda |
| 6 | [Encabezado que quepa en el celular](#3-en-el-celular-la-página-se-sale-de-la-pantalla) y botón de reservar siempre a la vista | En diseño | Diseño | Primera tanda |
| 7 | Filtro de personas que muestre todas las salas donde cabe el grupo | En diseño | Diseño | Primera tanda |
| 8 | [WhatsApp, dirección, mapa, horario y parqueo](#7-no-hay-cómo-hablar-con-nave) en todas las páginas | En diseño | Diseño | Primera tanda |
| 9 | Título, descripción e imagen al compartir el enlace | Abierto | Desarrollador | Primera tanda |
| 10 | [«Guardar cambios» sin borrar](#5-el-panel-borra-datos-al-guardar) ficha, servicios ni duraciones | Abierto | Desarrollador | Primera tanda |
| 11 | Quitar los restos de Discovery y las cifras viejas: el enlace directo, el filtro «Podcast», los ejemplos del buscador, el código CAB del plano y «8 espacios · 3 a 46 personas», que hoy son 7 y 70 | Abierto | Desarrollador | Primera tanda |
| 12 | Hora de El Salvador fija, desde cualquier país | Abierto | Desarrollador | Primera tanda |
| 13 | [Flujo de cuatro pasos](#de-nueve-pasos-a-cuatro), con personas, día y hora al inicio | En diseño | Diseño | Segunda tanda |
| 14 | Salas con foto y precio en la primera pantalla; reloj, clima y tablero después | En diseño | Diseño | Segunda tanda |
| 15 | [Textos claros](#las-palabras), de «vos» y sin jerga técnica | En diseño | Diseño | Segunda tanda |
| 16 | Contraste de 4.5 o más, letra desde 12 píxeles y fotos que se amplían | En diseño | Diseño | Segunda tanda |
| 17 | Montaje, café y datos de factura, opcionales en el último paso | En diseño | Diseño | Segunda tanda |
| 18 | Regla de cancelación y normas a la vista, antes de confirmar | Espera a Ángel | Ángel | Segunda tanda |
| 19 | [Enlace propio de la reserva](#6-la-reserva-del-cliente-se-pierde-fácil) para cambiar o cancelar, en lugar de la casilla de cuenta que no funciona | Abierto | Desarrollador | Segunda tanda |
| 20 | Que recargar la página no haga perder la reserva a medias | Abierto | Desarrollador | Segunda tanda |
| 21 | Una sola regla de contraseña y un enlace para recuperarla | Abierto | Desarrollador | Segunda tanda |
| 22 | Correo de confirmación y evento de calendario con dirección y mapa | Abierto | Desarrollador | Segunda tanda |
| 23 | Portada, orden de fotos y orden de salas desde el panel. Orden pedido: Eagle, Voyager, Atlantis, Artemis, Founders Room, Garage, Hangar | Abierto | Desarrollador | Segunda tanda |
| 24 | La misma carta del local en la sección de la barra | Abierto | Desarrollador | Segunda tanda |
| 25 | Recordatorio por WhatsApp un día antes | Abierto | Desarrollador | Segunda tanda |
| 26 | Escoger dos o tres ideas de [«Dónde podría ser distinta»](#dónde-podría-ser-distinta) | Abierto | Ángel | Después |
| 27 | Fotos con portada en seis salas, con las versiones editadas | Resuelto | Hecho | 22 de diciembre |
| 28 | Ficha de Eagle con los datos de WhatsApp, mientras no haya fotos | Resuelto | Hecho | 22 de diciembre |
| 29 | Discovery fuera del catálogo y del tablero, archivada en el panel | Resuelto | Hecho | 22 de diciembre |
| 30 | Capacidad, equipo y descripción con el mismo formato en las siete salas | Resuelto | Hecho | 22 de diciembre |
| 31 | «Sala Fundadores» ahora se llama «Founders Room» | Resuelto | Hecho | 22 de diciembre |

Para saber si funciona, bastan dos números por semana: de cada 100 personas que abren una sala, cuántas confirman; y de cada 10 reservas, cuántas llegan.

## El recorrido de una persona real

Andrea coordina un equipo de seis. Quiere una sala el martes de la próxima semana, de 8 a 10 de la mañana, con café y factura a nombre de su empresa. Andrea es inventada; cada obstáculo es real y lo encontré el 22 de diciembre.

1. **Abre el enlace desde WhatsApp.** Llega sin foto ni descripción, y la pestaña dice «BookEstefi — Reserva de Espacios y Eventos Masivos». Duda de estar en el lugar correcto.
2. **La página no cabe en su celular.** El menú se monta sobre el logo, «Registrarse» queda fuera de la pantalla y todo se mueve hacia los lados.
3. **Busca una sala y encuentra un tablero.** Ve la hora, la temperatura y códigos (CTL 4, HNG). La primera sala con foto aparece unas tres pantallas más abajo.
4. **Filtra «5 a 8 Pax».** Desaparecen Atlantis, Founders Room y Artemis, que son para seis personas y cuestan $15. Le quedan las de $20 a $60.
5. **Entra a una sala y elige el día.** El martes 29 no existe. Hay hoy, los cuatro días siguientes, el sábado 2 y el lunes 4.
6. **Elige la hora.** Las 8:00 tampoco existe: se empieza a las 9, aunque el café abre a las 7.
7. **Busca a quién preguntarle.** No hay teléfono, WhatsApp, dirección ni horario en ninguna página.

Andrea quería pagar $30 y se fue. Nada de lo que la frenó tiene que ver con la sala ni con el precio.

## De nueve pasos a cuatro

El orden actual pide escoger la sala antes de saber si está libre. La propuesta lo invierte: primero la necesidad, después solo las salas que la resuelven.

![Reservar pasa de nueve pasos a cuatro](capturas/flujo_hoy_y_propuesta.png)

En rojo, los pasos que hoy no le sirven de nada al cliente\
Hoy\
Propuesta\
1\. Elegir día, hora y duración\
2\. Presionar «Bloquear Franja»\
3\. Esquivar el inicio de sesión\
4\. Escribir nombre, correo y teléfono\
5\. Llenar o saltar «Tu plan de vuelo»\
6\. Presionar «Bloquear Franja» otra vez\
7\. Hallar «Confirmar» en la barra de arriba\
8\. Revisar los mismos datos de nuevo\
9\. Aceptar las normas y confirmar\
1\. Cuántos son, qué día y a qué hora · Calendario completo, desde las 7:00 · y cada media hora\
2\. Elegir entre las salas libres · Foto real, precio total y cómo se arma · Al elegir, queda apartada 10 minutos\
3\. Dejar datos y confirmar · Nombre, WhatsApp y correo, sin cuenta · Montaje, café y datos de factura, opcionales\
4\. Recibir todo por WhatsApp y correo · Mapa, parqueo y clave de la puerta · Enlace para cambiar o cancelar

El paso 6 es el que más gente pierde, a mi juicio: la persona ya dejó sus datos y vuelve a la misma pantalla con el mismo botón, sin un aviso claro de que todavía no reservó nada.

## Lo crítico: arreglar antes de mandar tráfico

Son siete problemas; el cuarto ya está resuelto. Los tres primeros hacen perder reservas hoy; los demás crean promesas que después hay que explicar en recepción.

### 1. La disponibilidad que se ve no es la real

El calendario de cada sala no consulta las reservas. Aparté Artemis el viernes 25 a las 18:00 y, desde otra sesión, esa hora seguía apareciendo libre. Al presionar el botón salió «¡Casi! Franja en curso · CÓDIGO HTTP 409», que además dice que alguien se adelantó «segundos antes», aunque hubieran pasado minutos.

El sitio también se contradice solo. El tablero del inicio decía que todas las salas estaban «Libre ahora hasta 20:00», mientras las tarjetas decían Artemis 15:00, Voyager 16:30 y Hangar «mañana». El de las tarjetas sale de una hora fija por sala, no de las reservas.

![El tablero dice que Artemis y Voyager están libres ahora; sus tarjetas dicen otra hora](capturas/disponibilidad.jpg)

**Propuesta:** una sola fuente de disponibilidad para tablero, tarjetas y calendario. Las horas pasadas se ocultan en vez de mostrarse como «Ocupado», porque hacen ver llena una sala vacía.

### 2. No se puede reservar para la próxima semana

El 22 de diciembre solo se podían elegir siete fechas: del 22 al 26, el 2 de enero y el 4 de enero, estas dos sin decir el mes. El 25 de diciembre aparece como un día normal.

Las horas de inicio son 9, 10, 11, 14, 15, 16, 17 y 18. Faltan las 7, las 8 y el mediodía, y no hay medias horas. Al revés, deja terminar a las 20:00 cuando el café cierra a las 19:00 de lunes a sábado y a las 18:00 el domingo.

**Propuesta:** calendario mensual con 60 días abiertos, inicio cada 30 minutos dentro del horario real y una lista de días cerrados que ustedes puedan editar.

### 3. En el celular, la página se sale de la pantalla

El encabezado obliga a la página a medir entre 511 y 531 píxeles de ancho en pantallas de 360, 390 y 430. Por eso el menú tapa el logo, «Registrarse» desaparece, la ventana de inicio de sesión sale cortada y la barra fija con el botón de reservar queda fuera de la vista.

![Inicio, ficha de sala e inicio de sesión en celular](capturas/celular.jpg)

**Propuesta:** en celular, dejar solo el logo y un menú plegable. Es un arreglo pequeño y destraba todo lo demás. Lo vi en un celular simulado, así que conviene confirmarlo en un iPhone y un Android reales.

### 4. Las fichas decían cosas distintas (resuelto el 22 de diciembre)

La capacidad cambiaba dentro de la misma página y el equipo prometido no coincidía con las fotos. Ángel definió los datos y las siete fichas ya usan la misma estructura, con los [datos vigentes de más abajo](#datos-vigentes-de-las-salas).

Salieron del texto las pulgadas, el muro LED, la doble pantalla de Atlantis, la pizarra de tiza y los micrófonos del Hangar. El texto anterior está guardado en el respaldo.

### 5. El panel borra datos al guardar

En «Editar espacio», el botón «Guardar cambios» manda vacías las características, los servicios y las duraciones de la sala. Todo indica que así quedó Atlantis, que solo se puede reservar por 2 horas.

**Mientras no se arregle, no usen «Guardar cambios» en ninguna sala.** Agregar fotos no causa el problema, pero la foto nueva entra al final, no cambia la portada y no aparece en la galería de la sala.

**Propuesta:** que el formulario guarde solo lo que se tocó, y agregar «Usar como portada», ordenar fotos y ordenar salas. Hoy el orden del catálogo cambia solo cada vez que se guarda algo.

### 6. La reserva del cliente se pierde fácil

La casilla «Crear una cuenta con estos datos (recomendado)» viene marcada, pero no crea ninguna cuenta. «Mis Reservas» se guarda únicamente en ese navegador: si la persona reservó en la computadora, en el celular no ve nada. Tampoco puede cambiar ni cancelar.

Si recarga la página durante los 10 minutos de espera, pierde el botón para confirmar, y la hora sigue bloqueada hasta que vence el tiempo.

**Propuesta:** quitar la casilla y mandar un enlace propio de la reserva por correo y WhatsApp, con «cambiar», «cancelar» y «cómo llegar».

### 7. No hay cómo hablar con NAVE

En todo el sitio no aparece el 2501 5032, ni la dirección, ni el horario, ni el mapa, ni el parqueo. Lo único cercano es «Nave Café San Benito», y el café está en la Colonia Escalón.

**Propuesta:** WhatsApp visible en cada página con el mensaje ya escrito («Hola, quiero la sala Artemis el martes 29 a las 8»), y un pie con dirección, mapa, horario y parqueo.

## Lo importante, por momento del recorrido

Estos puntos no impiden reservar, pero le restan confianza o le agregan trabajo a la persona.

| Momento | Qué encontré | Qué haría |
| --- | --- | --- |
| Descubrir | El título dice «BookEstefi», la descripción habla de un marketplace y no hay imagen al compartir el enlace | «Salas de reuniones en la Escalón · NAVE Café», con foto del Hangar y «desde $15 la hora» |
| Descubrir | Reloj, clima y tablero ocupan las primeras pantallas; en el tablero los nombres salen cortados («SALA…», «PIED…») | Arriba, «¿Cuántos son? ¿Cuándo?»; enseguida, las salas con foto |
| Descubrir | «Piedra – Eagle» en la web y «Eagle» en las piezas | Un solo nombre por sala, igual en la web, en redes y en la puerta |
| Elegir | «5 a 8 Pax» esconde las tres salas de 6; el último filtro dice «12 a 46» y el Hangar es para 70; «Hasta 4» muestra hasta el Hangar | Preguntar el número exacto y ordenar de la sala más justa a la más grande |
| Elegir | El buscador encuentra por nombre, código y equipo, pero los dos ejemplos que sugiere, «Control 2» y «Podcast», no dan nada | Quitarlo: son siete salas y caben a la vista |
| Elegir | Las fotos no se pueden ampliar y los puntos para pasarlas miden 8 píxeles | Tocar la foto para verla completa |
| Reservar | Nunca pregunta cuántas personas van; siempre registra una | Pedirlo al inicio y avisar si la sala queda chica |
| Reservar | No se elige el montaje (Escuela, Auditorio o Reunión), ni café, ni datos de factura | Tres opciones en el último paso, sin obligar |
| Reservar | «Tu plan de vuelo» promete sugerir espacios, pero la respuesta no se usa | Moverlo al inicio para que sugiera de verdad, o quitarlo |
| Reservar | La contraseña pide 8 caracteres en el texto y exige 10 con mayúscula, número y símbolo; no hay «Olvidé mi contraseña» | La misma regla en los dos lados y un enlace para recuperarla |
| Reservar | Hay que aceptar «normas de convivencia» que no se pueden leer; nada dice qué pasa si cancelo o llego tarde | Cinco líneas a la vista, antes del botón |
| Reservar | La hora depende del reloj de quien reserva: desde Los Ángeles, elegir las 10:00 aparta las 12:00 de El Salvador | Usar siempre la hora de El Salvador y decirlo |
| Reservar | Después de cerrar, «Hoy» muestra todo ocupado y el botón queda apagado sin explicación | Abrir directamente en el siguiente día disponible |
| Después | Se paga al final y en el local, así que faltar no cuesta nada | Recordatorio por WhatsApp un día antes, con «confirmo» y «no puedo ir» |
| Después | El correo de confirmación aparece como «Encolado» y ahí se queda; el archivo de calendario se llama «bookestefi» | «Te lo mandamos a tu correo», y un evento de calendario con dirección y mapa |
| Todo el sitio | Blanco sobre naranja tiene contraste 3.3 y las horas ocupadas 1.9, cuando el mínimo es 4.5; hay textos de 8 y 9 píxeles | Oscurecer el naranja de los botones o ponerles texto oscuro, y no bajar de 12 píxeles |
| La barra | El inicio ofrece Órbita, Houston y Pan con pollo, que no están en la carta del 7 de diciembre; la quesadilla sale a $2.50 y en la carta a $2.75 | Publicar la misma carta del local |

## Las palabras

La idea de la nave es un acierto cuando ambienta, como «Houston, tenemos una idea». Estorba cuando reemplaza una instrucción, un precio o un error. Además, el sitio habla de «tú» y las redes de NAVE hablan de «vos».

| Hoy dice | Diría |
| --- | --- |
| Bloquear Franja y Continuar ($30.00) | Reservar por $30 |
| Duración del Vuelo | ¿Cuánto tiempo? |
| Aforo: 5 a 8 Pax | ¿Cuántos son? |
| ¡Casi! Franja en curso · Código HTTP 409 · Colisión de reserva | Esa hora se acaba de ocupar. Tenés libre a las 16:00, o a la misma hora en Atlantis |
| Reserva instantánea con candado atómico en memoria y validación GiST en base de datos | Reservá en un minuto y pagá en el local |
| Garantía fianza: $0.00 | Quitarlo: hace pensar en un cobro que no existe |
| Huésped | Solo el nombre de la persona |
| Reservar el Sala Hangar | Reservar el Hangar |
| MQTT\_TLS, HMAC-SHA256, RFC 5545 Sync OK, Sistemas Operativos 100% | Quitarlos |

## Dónde podría ser distinta

Corregir lo anterior la deja al nivel de cualquier buen sitio de reservas. Estas ideas son las que la harían propia de NAVE, de la más barata a la más ambiciosa.

1. **Un enlace que ya viene lleno.** Las piezas de NAVE mandan a reservar por WhatsApp, y la web debería continuar ese chat. El equipo responde con un enlace que ya trae sala, día y hora; el cliente solo confirma.
2. **Precio ESI a la vista.** La alianza da 10% a estudiantes y el sitio no tiene dónde aplicarlo. Bastaría una página propia que muestre los precios con descuento y qué carné presentar.
3. **Un tablero que diga la verdad.** Es lo más memorable del sitio y hoy es decoración. Con datos reales, el mismo tablero podría estar en la web y en la pantalla del café.
4. **Reservar por lo que vas a hacer.** «Una entrevista», «un taller para 12», «un lanzamiento». Cada opción propone sala, montaje, duración y total.
5. **Paquetes con la barra.** «Mañana de trabajo para seis: Atlantis cuatro horas, jarra de café, agua y quesadillas». Vende dos negocios de NAVE en una sola decisión.
6. **Todo el día en una mirada.** Una cuadrícula de salas por horas donde se toca el espacio libre. Sirve al cliente con prisa y también a quien atiende el teléfono.
7. **El día de la visita.** Un mensaje una hora antes con mapa, parqueo y foto de la puerta. Si la siguiente hora está libre, un botón para extender.
8. **Cuenta para empresas.** Horas prepagadas y una sola factura al mes. También es una puerta de entrada natural para clientes de NAVE Systems.

## Lo que ya funciona y hay que cuidar

- El precio por hora y el total están siempre a la vista, sin cargos sorpresa.
- Se puede reservar sin crear cuenta, aunque hoy esa opción sea la más escondida.
- Mientras alguien confirma, nadie más puede tomar esa hora. Lo probé desde dos sesiones y aguantó.
- El sitio carga rápido: unos 2 segundos y 1.5 MB en celular.
- El resumen de sala, hora y precio acompaña a la persona durante todo el proceso.
- La identidad gráfica es reconocible y no parece plantilla.

## Datos vigentes de las salas

Con estos datos se trabaja cualquier diseño o pieza nueva. Los precios y las horas son los que están publicados hoy en la web, en el orden que pidió Ángel.

| Sala | Personas | Precio por hora | Se reserva por |
| --- | --- | --- | --- |
| Eagle | 10 | $25 | 1, 2, 3 o 4 horas |
| Voyager | 10 | $20 | 1, 2, 3 o 4 horas |
| Atlantis | 6 | $15 | 2 horas |
| Artemis | 6 | $15 | 1, 2, 3 o 4 horas |
| Founders Room | 6 | $15 | 1, 2, 3 o 4 horas |
| Garage | 10 | $30 | 1, 2, 3 o 4 horas |
| Hangar | 70 | $60 | 2, 4 u 8 horas |

- **Equipo, igual en todas:** televisión, aire acondicionado, pizarra, plumones, mesas y sillas modificables, y WiFi. Las fichas incluyen agua y café, menos la del Hangar.
- **Contacto:** llamadas y WhatsApp al +503 2501 5032.
- **Dirección:** #242, Pasaje Los Pinos, Colonia Escalón, con parqueo interno. [Ver en el mapa](https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6).
- **Horario:** lunes a sábado de 7:00 a. m. a 7:00 p. m.; domingo de 7:00 a. m. a 6:00 p. m.
- **No usar las calificaciones guardadas en el sitio** (4.9 con 14 a 45 reseñas por sala). La web no las muestra y no encontré de qué clientes salen.

## Decisiones de Ángel

En cada una va lo que yo haría si no hay otra indicación.

| Tema | Por qué hay que decidir | Propuesta |
| --- | --- | --- |
| Horas de Atlantis | Solo se puede reservar por 2 horas; las demás salas van de 1 hora a medio día | Darle las mismas opciones que a las demás |
| Hangar | La lista dice «por evento» y la web lo alquila directo a $60 la hora | Cambiar «Reservar» por «Pedir cotización» |
| Montajes del Hangar | Auditorio quedó en 70; tipo colegio dice 22 y mesa de trabajo, 12 | Confirmar esas dos cifras |
| Días cerrados | El 25 de diciembre se puede reservar | Bloquear los días que NAVE no abre |
| Cancelación | No existe una regla | Gratis hasta 24 horas antes; Hangar con anticipo |
| Cerraduras | La web promete un PIN digital de 6 dígitos en las salas | Si no están instaladas, quitar la promesa |
| Nombre de Eagle | La web dice «Piedra – Eagle» y las piezas, «Eagle» | Dejar solo «Eagle» |

## Fotos publicadas

Seis salas tienen portada y galería con las fotos editadas por Ángel, tres por sala, solo recortadas. Van en 5:4 horizontal, el formato que mejor aguanta los tres recortes del sitio: tarjeta, foto principal y miniatura cuadrada.

![Catálogo antes y después de subir las fotos](capturas/catalogo_antes_ahora.jpg)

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

## Cómo se hizo

Recorrí el sitio como invitado el 22 de diciembre, en computadora y en celular simulado, hasta el último botón antes de confirmar. No confirmé ninguna reserva ni pagué nada. La única huella fue una hora apartada en Artemis el viernes 25 a las 18:00, que venció sola a los 10 minutos.

Ese mismo día, a las 3:10 de la tarde, volví a revisarlo con las fotos y los datos nuevos. El código público es el mismo, así que los hallazgos de programación siguen en pie.

Lo que pasa después de confirmar (correo, código de acceso, «Mis Reservas») lo leí en el código público, no lo vi funcionando. Tampoco lo probé con clientes. Antes de la segunda tanda, pediría a cinco personas ajenas a NAVE que reserven una sala con su propio celular, y las miraría sin ayudarles.
