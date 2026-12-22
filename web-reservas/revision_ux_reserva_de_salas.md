# Reservar una sala en NAVE: revisión de la experiencia

22 de diciembre de 2026

El sitio muestra libres horas que ya están tomadas, no deja reservar para la próxima semana y en el celular se sale de la pantalla. Esos tres arreglos van primero. Las fotos y los datos de las siete salas ya están al día.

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

El orden actual pide escoger la sala antes de saber si está libre. La propuesta lo invierte: primero la necesidad, después solo las salas que la resuelven. El diseño completo está en [Figma](https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1199-1019).

![Reservar hoy toma nueve pasos; la propuesta, cuatro](capturas/flujo_hoy_y_propuesta.png)

![Los cuatro pasos de la propuesta en modo oscuro: inicio con tablero, salas libres, confirmar y reserva lista](capturas/nueva_10_modo_oscuro.jpg)

Propuesta: los cuatro pasos en modo oscuro. En el resto del informe van en modo claro.

Abajo va cada paso con su captura. El 6 es el que más reservas pierde, a mi juicio.

## Antes de reservar

Las capturas son del 22 de diciembre y los números señalan cada problema sobre la imagen. Donde la propuesta cambia la pantalla, la nueva va al final del punto, para comparar.

### El enlace que llega por WhatsApp

![Vista del enlace en un chat: hoy llega con el título BookEstefi y sin foto; al lado, la propuesta con foto del Hangar, título de NAVE Café y precio](capturas/hoy_01_enlace.jpg)

Hoy y propuesta: cómo se ve el enlace en un chat. Es una recreación con los textos reales del sitio.

**Qué ve la persona**

- Un título de otra marca: «BookEstefi — Reserva de Espacios y Eventos Masivos».
- Una descripción que habla de un «marketplace unificado» con «garantía contra sobreventa».
- Ninguna foto, ningún precio y ninguna dirección.

**Por qué frena la reserva.** Las piezas de NAVE mandan a reservar por WhatsApp, así que este enlace es la puerta de entrada. Quien lo recibe no reconoce la marca ni entiende que son salas en la Escalón. Un enlace que parece ajeno da desconfianza antes de abrirlo.

**Qué debe cambiar.** El título dice NAVE Café y el precio de entrada; la descripción, dónde queda y cómo se paga; la imagen es una sala real. Es de los arreglos más baratos de la lista (cambio 9).

### La primera pantalla

![Primera pantalla de hoy: un reloj grande, una tarjeta de Atlantis sin foto y el tablero de salidas con los nombres cortados](capturas/hoy_02_primera_pantalla.jpg)

Hoy: la primera pantalla en computadora.

**Qué ve la persona**

1. La hora, la fecha, la temperatura y la velocidad del WiFi ocupan el lugar más visible.
2. El tablero corta los nombres. Atlantis, Hangar, Artemis y Voyager dicen lo mismo: «SALA…».
3. Las siete salas salen libres «hasta 20:00», aunque el café cierra a las 19:00.

**Por qué frena la reserva.** En esta pantalla no hay una sola foto de sala ni un solo precio, que son las dos cosas con las que alguien decide. Para elegir en el tablero hay que saber de antemano qué es «CTL 4» o «HNG», y nadie se lo explicó a la persona. [Reconocer es más fácil que recordar](https://www.nngroup.com/articles/ten-usability-heuristics/), y aquí toca adivinar.

**Qué debe cambiar.** El tablero se queda: es lo más memorable del sitio y lo que más se siente NAVE. Lo que cambia es su trabajo. Primero van la pregunta («¿Cuántos son? ¿Qué día?») y las salas con foto y precio. El tablero acompaña, con nombres completos, horas reales y un toque que lleva directo a la sala (cambios 4 y 14).

![Inicio propuesto: Reservá tu sala desde 15 dólares la hora, cuatro preguntas, tablero Libres hoy y salas con foto y precio](capturas/nueva_01_inicio.jpg)

Propuesta: preguntas, tablero que vende y salas con foto y precio, sin bajar.

### El celular

![Cuatro pantallas de celular de hoy: inicio, tres pantallas más abajo, una sala e inicio de sesión, con el encabezado cortado](capturas/hoy_03_celular.jpg)

Hoy: el sitio en un celular de 390 píxeles de ancho.

**Qué ve la persona**

1. El menú tapa el logo, «Iniciar Sesión» sale cortado y «Registrarse» queda fuera.
2. El reloj y el tablero llenan las primeras pantallas.
3. La primera foto de una sala aparece casi tres pantallas más abajo.
4. Dentro de la sala no se ve ningún botón para reservar, porque la barra fija quedó debajo del borde.
5. La ventana de inicio de sesión sale cortada a la derecha.

**Por qué frena la reserva.** Un enlace que llega por WhatsApp casi siempre se abre en el celular, así que esta es la versión que más gente verá. El encabezado obliga a la página a medir entre 511 y 531 píxeles en pantallas de 360 a 430, y todo lo demás se desacomoda por eso. La [norma de accesibilidad](https://www.w3.org/WAI/WCAG22/quickref/) pide que una página quepa en 320 píxeles sin moverse hacia los lados.

**Qué debe cambiar.** Logo y menú plegable en el encabezado, botón de reservar siempre a la vista y fotos desde la primera pantalla (cambios 6 y 14). El arreglo del encabezado es pequeño y destraba lo demás. Lo vi en un celular simulado; conviene confirmarlo en un iPhone y un Android reales.

![Propuesta en celular: inicio, salas libres, una sala con el botón Reservar fijo abajo y el calendario](capturas/nueva_02_celular.jpg)

Propuesta: las mismas pantallas en celular, con el botón siempre a la vista.

### El tablero y las tarjetas se contradicen

![A la izquierda, el tablero marca libres ahora Artemis, Voyager y Hangar; a la derecha, sus tarjetas dicen Libre 15:00, Libre 16:30 y Libre mañana](capturas/hoy_04_tablero_y_tarjetas.jpg)

Hoy: la misma página, a la misma hora, con dos respuestas distintas.

**Qué ve la persona**

- El tablero dice que Artemis, Voyager y Hangar están libres ahora mismo.
- Las tarjetas de esas tres salas, en la misma página, dicen «Libre 15:00», «Libre 16:30» y «Libre mañana».
- A las 15:24, la tarjeta de Artemis todavía ofrecía las 15:00.

**Por qué frena la reserva.** La persona no sabe a cuál creerle. Y ninguna le dice la verdad: las tarjetas usan una hora fija por sala, no las reservas, y el calendario tampoco revisa lo que ya está apartado. Un sitio de reservas que falla en lo único que tiene que saber pierde la confianza en todo lo demás.

**Qué debe cambiar.** Una sola fuente de disponibilidad para tablero, tarjetas y calendario (cambio 4). Con datos reales, el tablero deja de ser adorno y ayuda a vender: enseña de un vistazo qué hay libre hoy.

### El filtro de personas

![Catálogo de hoy con el filtro 5 a 8 Pax encendido: quedan Hangar, Eagle, Garage y Voyager](capturas/hoy_05_filtro.jpg)

Hoy: lo que queda después de filtrar «5 a 8 Pax».

**Qué ve la persona**

1. Una explicación técnica en lugar de una bienvenida: «candado atómico en memoria y validación GiST en base de datos».
2. Un buscador que sugiere «Control 2» y «Podcast». Ninguno de los dos encuentra nada.
3. Un filtro «5 a 8 Pax» que deja Hangar, Eagle, Garage y Voyager, y esconde las tres salas de seis personas.

**Por qué frena la reserva.** Andrea busca sala para seis y el filtro le quita Atlantis, Artemis y Founders Room, que le quedan justas y cuestan $15. Le deja las de $20 a $60. El sitio la empuja a pagar más por una sala medio vacía, o a irse.

**Qué debe cambiar.** Preguntar el número exacto y ordenar de la sala más justa a la más grande, sin esconder ninguna donde quepan (cambio 7). Como el equipo es el mismo en todas, la tarjeta debe resaltar lo que sí cambia: tamaño, precio y para qué sirve. Se quitan el buscador y las cifras viejas, «8 espacios · 3 a 46 personas» (cambio 11).

![Propuesta: cinco salas libres para seis personas, de la más justa a la más grande, con el total de cada una](capturas/nueva_03_salas_libres.jpg)

Propuesta: las salas libres para seis personas, con el total de cada una.

### Una duda antes de decidir

![Pie de página de hoy: tres recuadros sobre la base de datos y unas coordenadas como única dirección](capturas/hoy_06_pie_de_pagina.jpg)

Hoy: el final de la página de inicio.

**Qué ve la persona**

1. Al final de la página, tres recuadros que explican la base de datos: «Cero Sobreventa Atómica», «restricción GiST EXCLUDE en PostgreSQL».
2. Como única dirección, unas coordenadas: «13.7046° N · 89.2453° O».

**Por qué frena la reserva.** No hay teléfono, WhatsApp, dirección, horario ni parqueo en ninguna página. Quien quiere saber si hay parqueo o si dan factura no tiene a quién preguntarle, y buscar el número en otro lado es salirse de la reserva. Tampoco hay prueba de que detrás exista un lugar real.

**Qué debe cambiar.** WhatsApp visible en cada página, con el mensaje ya escrito («Hola, quiero la sala Artemis el martes 29 a las 8»), y un pie con dirección, mapa, horario y parqueo (cambio 8). En los tres recuadros va lo que la persona quiere saber: se reserva sin cuenta, se paga en el local, y el agua y el café van incluidos.

![Propuesta: encabezado con botón de WhatsApp y pie con dirección, parqueo, mapa, horario y teléfono](capturas/nueva_04_contacto.jpg)

Propuesta: el encabezado y el pie que van en todas las páginas.

## Los nueve pasos, uno por uno

Las capturas siguen una reserva de prueba: Artemis, viernes 25, de 18:00 a 19:00. No se confirmó.

### Paso 1. Elegir día, hora y duración

![Selector de día y hora de Artemis: siete fechas sueltas, horas pasadas tachadas y las 15:00 ya marcadas](capturas/hoy_07_paso1_dia_y_hora.jpg)

Hoy: elegir día y hora en la página de Artemis.

**Qué ve la persona**

1. Después del sábado 26 siguen «Sáb 2» y «Lun 4», sin decir el mes. El martes 29 no existe.
2. Las horas que ya pasaron salen tachadas como «Ocupado».
3. A las 15:36, la página trae marcadas las 15:00, una hora que ya pasó.

**Por qué frena la reserva.** Solo hay siete fechas y ocho horas de inicio: 9, 10, 11, 14, 15, 16, 17 y 18. Andrea quiere el martes 29 a las 8:00 y no puede pedir ni el día ni la hora, aunque la sala esté vacía. Faltan las 7, las 8, el mediodía y las medias horas; en cambio, se puede terminar a las 20:00, con el café cerrado. Y marcar como «Ocupado» lo que ya pasó hace ver llena una sala vacía. Después del cierre, «Hoy» aparece todo ocupado y el botón se apaga sin explicación.

**Qué debe cambiar.** Calendario mensual con 60 días abiertos, inicio cada media hora dentro del horario real y los días cerrados fuera de la venta (cambio 5). Lo urgente es cerrar el 24, el 25 y el 31 de diciembre y el 1 de enero: el 24 y el 25 se venden hoy como días normales (cambio 1). Las horas pasadas se ocultan. La hora se fija en la de El Salvador: hoy depende del reloj de quien reserva, y desde Los Ángeles elegir las 10:00 aparta las 12:00 (cambio 12).

![Propuesta: calendario de diciembre con los días cerrados apagados y horas de inicio cada media hora desde las 7:00](capturas/nueva_05_calendario.jpg)

Propuesta: el mes completo, con los días cerrados apagados y horas desde las 7:00.

### Paso 2. Presionar «Bloquear Franja y Continuar»

![Parte baja del formulario: Duración del Vuelo, garantía fianza de cero dólares y el botón Bloquear Franja y Continuar](capturas/hoy_08_paso2_bloquear_franja.jpg)

Hoy: la duración, el total y el botón.

**Qué ve la persona**

1. La duración se llama «Duración del Vuelo».
2. Debajo del total aparece «Garantía fianza: $0.00».
3. El botón principal dice «Bloquear Franja y Continuar ($15.00)».

**Por qué frena la reserva.** Este es el momento de decidir y las tres frases hacen dudar. «Fianza» anuncia un cobro que no existe. «Bloquear» suena a que algo se traba, no a que la sala ya es tuya. Y en toda la página falta la mejor noticia: que se paga en el local. [Usar las palabras de la persona](https://www.nngroup.com/articles/ten-usability-heuristics/), y no las del sistema, es una regla básica de usabilidad.

**Qué debe cambiar.** «Reservar por $15» y, debajo, «Sin crear cuenta. Pagás en el local». La línea de la fianza se quita (cambio 15). El lenguaje de vuelo queda para ambientar, no para dar instrucciones.

![Propuesta: página de Artemis con fotos, día, hora, duración, personas, total y el botón Reservar por 30 dólares](capturas/nueva_06_sala.jpg)

Propuesta: la sala, con el total y un botón que dice lo que hace.

### Paso 3. Esquivar el inicio de sesión

![Ventana de inicio de sesión: correo y contraseña arriba, y al final un enlace pequeño para continuar como invitado](capturas/hoy_09_paso3_inicio_de_sesion.jpg)

Hoy: la ventana que aparece al querer reservar.

**Qué ve la persona**

1. Lo primero que lee es «Entra con tu correo y contraseña».
2. El botón naranja, el más grande, es «Iniciar Sesión».
3. «Continuar sin cuenta, como invitado» es un enlace pequeño, al final de todo.

**Por qué frena la reserva.** Quien reserva por primera vez no tiene cuenta. En los estudios de Baymard sobre compras en línea, [18% de quienes abandonaron](https://baymard.com/lists/cart-abandonment-rate) dio como razón que el sitio les pedía crear una. Aquí ni siquiera hace falta, pero la ventana lo esconde. Y quien intenta registrarse encuentra otra traba: el texto pide 8 caracteres y el sistema exige 10, con mayúscula, número y símbolo. Tampoco hay cómo recuperar la contraseña.

**Qué debe cambiar.** Esta ventana sale del camino: se reserva como invitado y la cuenta queda como opción en el menú (cambio 13). Para quien la use, una sola regla de contraseña y un enlace para recuperarla (cambio 21).

### Paso 4. Escribir los datos

![Formulario Tus datos con un solo error arriba y la casilla de crear cuenta ya marcada](capturas/hoy_10_paso4_datos.jpg)

Hoy: el formulario de invitado, después de enviarlo incompleto.

**Qué ve la persona**

1. Si falta algo, un solo mensaje arriba de todo, sin señalar cuál campo.
2. Los datos se piden «para enviarte el código de acceso IoT y el recibo formal».
3. «Crear una cuenta con estos datos (recomendado)» ya viene marcada.

**Por qué frena la reserva.** Un [buen mensaje de error](https://www.nngroup.com/articles/error-message-guidelines/) va junto al campo y dice cómo corregirlo; este obliga a buscar. La casilla es más seria: viene marcada sin que la persona lo pida y no crea ninguna cuenta. Quien confía en ella después no tiene cómo entrar a ver su reserva.

**Qué debe cambiar.** Tres datos: nombre, WhatsApp y correo, con el error junto a cada campo. La casilla se quita y la persona recibe un enlace propio de su reserva (cambio 19). En la misma pantalla, y sin obligar, escoge cómo se arma la sala, si quiere algo de la barra y si necesita factura (cambio 17). Andrea venía por café y factura, y hoy no tiene dónde decirlo.

### Paso 5. Llenar o saltar «Tu plan de vuelo»

![Ventana Tu plan de vuelo con preguntas sobre motivo, cantidad habitual de personas y días](capturas/hoy_11_paso5_plan_de_vuelo.jpg)

Hoy: la encuesta en medio de la reserva.

**Qué ve la persona**

1. Una promesa: «Con esto te sugerimos primero los espacios idóneos para tu objetivo».
2. Cuántas personas son «normalmente», no cuántas van a esta reunión.
3. La salida, «Saltar», en letra pequeña junto al botón grande.

**Por qué frena la reserva.** La persona ya escogió sala, día y hora, y ya dejó sus datos: sugerirle espacios llega tarde. Además, la promesa no se cumple, porque la respuesta no se usa. Es un paso completo que no le da nada a nadie. Mientras tanto, el dato que sí importa, cuántos van, no se pregunta: el sitio registra siempre el mínimo de la sala, que es una persona, o 12 en el Hangar.

**Qué debe cambiar.** La pregunta pasa al inicio, antes de mostrar salas, donde sí sirve para recomendar (cambios 7 y 13).

### Paso 6. Presionar «Bloquear Franja» otra vez

![La página de Artemis después de dar los datos: igual que antes, con el mismo botón Bloquear Franja y Continuar](capturas/hoy_12_paso6_bloquear_otra_vez.jpg)

Hoy: la pantalla a la que se vuelve después de dar los datos.

**Qué ve la persona**

1. El único cambio está en la esquina: su nombre, con la palabra «Huésped».
2. El mismo botón de antes: «Bloquear Franja y Continuar ($15.00)».

**Por qué frena la reserva.** La ventana se cierra y la persona vuelve a la misma pantalla, con el mismo botón. Nada le dice que todavía no reservó. Algunos van a creer que falló; otros, que ya quedó, y se van tranquilos sin tener sala. [Mostrar siempre en qué estado está todo](https://www.nngroup.com/articles/ten-usability-heuristics/) es la primera de las diez reglas de usabilidad de Nielsen, y este paso la rompe en el peor momento.

**Qué debe cambiar.** El paso desaparece. Al presionar «Reservar», la hora queda apartada de una vez y la misma pantalla pide los datos (cambio 13).

### Paso 7. Hallar «Confirmar» en la barra de arriba

![Página de Artemis con una barra de reserva temporal arriba, el botón Confirmar en la esquina y otro botón naranja abajo](capturas/hoy_13_paso7_confirmar_arriba.jpg)

Hoy: la hora ya apartada. La respuesta del servidor es simulada.

**Qué ve la persona**

1. El botón para confirmar está en una barra nueva, encima de las fotos.
2. Un reloj empieza a correr: quedan menos de 10 minutos.
3. El botón de siempre ahora dice «Franja Protegida (Continuar al Pago)».

**Por qué frena la reserva.** Hay dos botones naranjas para lo mismo, en lugares distintos y con palabras distintas. Uno habla de pagar, que es justo lo que no va a pasar. Y si la persona recarga la página, la barra desaparece y la hora sigue bloqueada hasta que vence el tiempo.

**Qué debe cambiar.** Una sola pantalla y un solo botón. El tiempo se dice en palabras, «Apartada para vos por 9:42», y recargar no borra nada (cambios 13 y 20).

### Paso 7, si la hora ya estaba tomada

![Aviso de hora ocupada con el texto código HTTP 409 y una explicación sobre candados atómicos](capturas/hoy_14_paso7_conflicto.jpg)

Hoy: el aviso de hora ocupada. La respuesta del servidor es simulada.

**Qué ve la persona**

1. Un código de programador: «CÓDIGO HTTP 409 · COLISIÓN DE RESERVA».
2. Una explicación sobre «sobreventas» y «candados atómicos».
3. «Elegir Otra Franja», que la devuelve al mismo calendario, donde esa hora sigue apareciendo libre.

**Por qué frena la reserva.** El sitio la dejó elegir una hora ocupada y se lo dice hasta el final. Lo probé desde dos sesiones: aparté Artemis el viernes a las 18:00 y la segunda persona la siguió viendo libre hasta que presionó el botón. El aviso dice que alguien se adelantó «segundos antes», aunque hayan pasado minutos. Un [mensaje de error](https://www.nngroup.com/articles/error-message-guidelines/) debe esconder los códigos y ofrecer una salida; este hace lo contrario.

**Qué debe cambiar.** Que una hora ocupada no se pueda elegir (cambio 4). Si dos personas coinciden de verdad, el aviso ofrece dos salidas a un toque: otra sala a la misma hora, o la misma sala más tarde (cambio 15).

![Propuesta: aviso Esa hora se acaba de ocupar, con dos botones, otra sala a la misma hora o la misma sala más tarde](capturas/nueva_07_hora_ocupada.jpg)

Propuesta: el aviso, con dos salidas a un toque.

### Pasos 8 y 9. Revisar todo de nuevo, aceptar las normas y confirmar

![Ventana Confirmar Reserva: datos repetidos, casilla de normas de convivencia y botón final apagado](capturas/hoy_15_pasos8y9_confirmar.jpg)

Hoy: la última ventana antes de reservar.

**Qué ve la persona**

1. Nombre, correo y teléfono, otra vez en forma de formulario.
2. Unas «normas de convivencia» que hay que aceptar y no se pueden leer.
3. El botón final apagado, sin decir por qué.
4. La frase «Se paga en el local al finalizar tu visita». NAVE cobra antes de entrar.

**Por qué frena la reserva.** La persona ya dio esos datos en el paso 4 y repetirlos no le aclara nada. Aceptar algo que no se puede leer da mala espina en cualquier sitio, y nadie le dice qué pasa si cancela o llega tarde. Además, el blanco sobre naranja de los botones tiene un contraste de 3.3, cuando el [mínimo recomendado](https://www.w3.org/WAI/WCAG22/quickref/) para texto es 4.5, y en la página hay letras de 8 y 9 píxeles.

**Qué debe cambiar.** Una sola pantalla con los datos, el resumen y «Confirmar reserva». Las normas van a la vista y empiezan por las dos que dan confianza: cancelar no cuesta nada, y se paga en persona antes de entrar (cambio 18). El naranja lleva texto oscuro, que sube el contraste a 4.5, y ninguna letra baja de 12 píxeles (cambio 16).

![Propuesta: una sola pantalla con datos, montaje, barra, factura, normas, resumen y el botón Confirmar reserva](capturas/nueva_08_confirmar.jpg)

Propuesta: una sola pantalla en lugar de los pasos 3 al 9.

## Después de reservar

### La confirmación

![Pantalla de reserva confirmada con un PIN de ejemplo, etiquetas técnicas y el correo encolado](capturas/hoy_16_reserva_confirmada.jpg)

Hoy: la confirmación. Los datos y el PIN son de ejemplo; no se confirmó ninguna reserva.

**Qué ve la persona**

1. «Nave Café Corporativo · Planta baja, pasillo de salas». Sin dirección, mapa ni parqueo.
2. Etiquetas de sistema: «MQTT\_TLS», «94%», «HMAC-SHA256», «RFC 5545 Sync OK».
3. Su correo de confirmación, «Encolado».
4. Una sola salida: volver al catálogo. No puede cambiar ni cancelar.

**Por qué importa.** Aquí ya no se pierde la reserva, se pierde la visita. Se paga al llegar y cancelar es gratis, así que faltar no cuesta nada: lo que sostiene la cita es saber adónde ir y poder avisar. La pantalla promete además un PIN para la puerta; si las cerraduras no están instaladas, esa promesa se rompe en recepción. Y «Mis Reservas» se guarda solo en ese navegador: quien reservó en la computadora no ve nada en el celular.

**Qué debe cambiar.** «Listo, Andrea. Artemis es tuya», con dirección, «Cómo llegar», «Agregar al calendario» y «Cambiar o cancelar» desde un enlace propio (cambios 19 y 22). Un día antes, un recordatorio por WhatsApp con «confirmo» y «no puedo ir» (cambio 25).

![Propuesta: Listo, Andrea. Artemis es tuya, con pase, dirección, cómo llegar, calendario y cambiar o cancelar](capturas/nueva_09_reserva_lista.jpg)

Propuesta: la reserva lista, en forma de pase.

## Por dentro

Lo que el cliente no ve, pero cambia lo que encuentra. Las capturas de los paneles llevan datos de ejemplo en lugar de los de clientes.

### No se puede cerrar una sala ni una fecha

![Formulario Editar espacio del panel de admin, con la casilla Reservable y el botón Guardar cambios marcados](capturas/hoy_17_panel_sala.jpg)

Hoy: el único control para cerrar una sala, en el panel de admin.

**Qué ve el equipo**

1. Una casilla por sala, «Reservable (apaga para mantenimiento)». La apaga todos los días, sin fecha de inicio ni de fin.
2. La casilla se guarda con «Guardar cambios», el botón que borra datos de la sala.
3. Host ni siquiera tiene esa casilla: solo ve las reservas. Y ningún panel tiene calendario.

**Por qué frena la operación.** NAVE cierra el 24, el 25 y el 31 de diciembre y el 1 de enero, y nadie del equipo puede sacar esos días de la venta. Hay que pedírselo al desarrollador, o apagar las siete salas y acordarse de encenderlas. Lo mismo pasa con un aire dañado, un evento privado o una limpieza: la sala no está disponible y la web la sigue ofreciendo. El cliente se entera al llegar.

**Qué debe cambiar.** Un botón «Bloquear» en los dos paneles, admin y host. Se escoge una sala, varias o todas; unas horas, un día o varios; y un motivo. Al guardar, la web deja de ofrecer ese tiempo. Si ya había una reserva ahí, el panel la muestra antes de guardar y no la cancela sola. Un calendario por sala y día enseña reservas y bloqueos juntos, con el nombre de quien bloqueó, y desbloquear toma un toque (cambio 33).

*Aquí va la pantalla nueva: bloquear salas y fechas, en admin y en host.*

### El panel no ayuda a operar el día

![Panel del anfitrión con cuatro cifras arriba y una tabla de reservas con datos de ejemplo](capturas/hoy_18_panel_host.jpg)

Hoy: el panel de host. Nombres, montos y reservas son de ejemplo.

**Qué ve el equipo**

1. «+18.4% vs mes anterior» está escrito en la página y nunca cambia. Igual la fianza en custodia, el «100% OK» y las cerraduras del panel de admin.
2. «Renta cobrada» muestra el monto aunque la persona todavía no haya llegado a pagar.
3. «Liberar Sala Ahora» sale también en reservas que no han empezado, y actúa al primer toque.

**Por qué importa.** Quien atiende decide con esta pantalla. Una cifra de adorno que parece real es peor que no tenerla. Y un botón que libera una reserva futura sin preguntar puede dejar a un cliente sin sala; no lo presioné, lo leí en el código de la página. Como NAVE cobra antes de entrar, lo que el equipo necesita marcar es otra cosa: quién llegó y quién ya pagó.

**Qué debe cambiar.** El panel abre con el día de hoy: quién viene, a qué sala, a qué hora y si ya pagó. «Liberar» sale solo durante la reserva y pide confirmación. Se quitan las cifras fijas, la fianza y las cerraduras mientras no haya unas conectadas (cambio 34).

*Aquí va la pantalla nueva: el día en el panel de host.*

### El panel borra datos al guardar

En «Editar espacio», el botón «Guardar cambios» manda vacías las características, los servicios y las duraciones de la sala. Todo indica que así quedó Atlantis, que solo se podía reservar por 2 horas. El 22 de diciembre quedó corregida, pero el mismo botón la puede volver a dañar.

**Mientras no se arregle, no usen «Guardar cambios» en ninguna sala.** Agregar fotos no causa el problema, pero la foto nueva entra al final, no cambia la portada y no aparece en la galería de la sala.

**Propuesta:** que el formulario guarde solo lo que se tocó, y agregar «Usar como portada», ordenar fotos y ordenar salas. Hoy el orden del catálogo cambia solo cada vez que se guarda algo.

### La carta y los nombres

El inicio ofrece Órbita, Houston y Pan con pollo, que no están en la carta del 7 de diciembre, y la quesadilla sale a $2.50 cuando en la carta cuesta $2.75. La web debe publicar la misma carta del local (cambio 24). También hay una sala con dos nombres: «Piedra – Eagle» en la web y «Eagle» en las piezas. Conviene uno solo, igual en la web, en redes y en la puerta.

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
| Se paga en el local al finalizar tu visita | Pagás en persona, antes de entrar. Cancelar no cuesta nada |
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
| Eagle | 10 | $25 | 1, 2, 3 o 4 horas, o día completo (8) |
| Voyager | 10 | $20 | 1, 2, 3 o 4 horas, o día completo (8) |
| Atlantis | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Artemis | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Founders Room | 6 | $15 | 1, 2, 3 o 4 horas, o día completo (8) |
| Garage | 10 | $30 | 1, 2, 3 o 4 horas |
| Hangar | 70 | $60 | 2, 4 u 8 horas |

- **Equipo, igual en todas:** televisión, aire acondicionado, pizarra, plumones, mesas y sillas modificables, y WiFi. Las fichas incluyen agua y café, menos la del Hangar.
- **Contacto:** llamadas y WhatsApp al +503 2501 5032.
- **Dirección:** #242, Pasaje Los Pinos, Colonia Escalón, con parqueo interno. [Ver en el mapa](https://maps.app.goo.gl/JiZHCxaq1mMkyEXA6).
- **Horario:** lunes a sábado de 7:00 a. m. a 7:00 p. m.; domingo de 7:00 a. m. a 6:00 p. m.
- **Días cerrados:** 24, 25 y 31 de diciembre y 1 de enero.
- **Pago y cancelación:** se paga en persona, antes de entrar. Cancelar no tiene costo.
- **No usar las calificaciones guardadas en el sitio** (4.9 con 14 a 45 reseñas por sala). La web no las muestra y no encontré de qué clientes salen.

## Decisiones de Ángel

Faltan tres, y en cada una va lo que yo haría si no hay otra indicación. Ya quedaron decididos las horas de las salas, el Hangar a $60 la hora, el pago antes de entrar, la cancelación sin costo y los días cerrados.

| Tema | Por qué hay que decidir | Propuesta |
| --- | --- | --- |
| Montajes del Hangar | Auditorio quedó en 70; tipo colegio dice 22 y mesa de trabajo, 12 | Confirmar esas dos cifras |
| Cerraduras | La web promete un PIN de 6 dígitos, y las cerraduras que muestra el panel son datos de ejemplo | Si no están instaladas, quitar la promesa |
| Nombre de Eagle | La web dice «Piedra – Eagle» y las piezas, «Eagle» | Dejar solo «Eagle» |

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

## Cómo se hizo

Recorrí el sitio como invitado el 22 de diciembre, en computadora y en celular simulado, hasta el último botón antes de confirmar. No confirmé ninguna reserva ni pagué nada. Las únicas huellas fueron dos apartados de Artemis el viernes 25 a las 18:00, que vencieron solos a los 10 minutos.

Ese mismo día, a las 3:10 de la tarde, volví a revisarlo con las fotos y los datos nuevos. El código público es el mismo, así que los hallazgos de programación siguen en pie.

Tres grupos de capturas necesitan una aclaración. La vista del enlace es una recreación con el título y la descripción reales. El paso 7, el aviso de hora tomada y la confirmación se tomaron con respuestas simuladas, sin enviar nada al servidor. Y en los paneles cambié los datos de clientes por ejemplos.

Lo que pasa después de confirmar (correo, código de acceso, «Mis Reservas») lo leí en el código público, no lo vi funcionando. Tampoco lo probé con clientes. Antes de la segunda tanda, pediría a cinco personas ajenas a NAVE que reserven una sala con su propio celular, y las miraría sin ayudarles.

## Lista de cambios

| N.º | Cambio | Estado | Le toca a | Cuándo |
| --- | --- | --- | --- | --- |
| 1 | [Cerrar el 24, 25 y 31 de diciembre y el 1 de enero](#no-se-puede-cerrar-una-sala-ni-una-fecha) en todas las salas. Urgente: el panel no puede hacerlo | Abierto | Desarrollador | Esta semana |
| 2 | No usar [«Guardar cambios»](#el-panel-borra-datos-al-guardar) en el panel de salas hasta que esté arreglado | Abierto | Equipo NAVE | Esta semana |
| 3 | Tomar fotos de Eagle, para cambiar la ficha provisional | Abierto | Equipo NAVE | Esta semana |
| 4 | [Disponibilidad real](#el-tablero-y-las-tarjetas-se-contradicen) en calendario, tablero y tarjetas | Abierto | Desarrollador | Primera tanda |
| 5 | [Calendario completo](#paso-1-elegir-día-hora-y-duración), desde las 7:00 y cada media hora, que abra en el siguiente día con espacio y no venda los días cerrados | En diseño | Diseño | Primera tanda |
| 6 | [Encabezado que quepa en el celular](#el-celular) y botón de reservar siempre a la vista | En diseño | Diseño | Primera tanda |
| 7 | [Filtro de personas](#el-filtro-de-personas) que muestre todas las salas donde cabe el grupo | En diseño | Diseño | Primera tanda |
| 8 | [WhatsApp, dirección, mapa, horario y parqueo](#una-duda-antes-de-decidir) en todas las páginas | En diseño | Diseño | Primera tanda |
| 9 | [Título, descripción e imagen](#el-enlace-que-llega-por-whatsapp) al compartir el enlace | Abierto | Desarrollador | Primera tanda |
| 10 | [«Guardar cambios» sin borrar](#el-panel-borra-datos-al-guardar) ficha, servicios ni duraciones | Abierto | Desarrollador | Primera tanda |
| 11 | Quitar los restos de Discovery y las cifras viejas: el enlace directo, el filtro «Podcast», los ejemplos del buscador, el código CAB del plano y «8 espacios · 3 a 46 personas», que hoy son 7 y 70 | Abierto | Desarrollador | Primera tanda |
| 12 | [Hora de El Salvador fija](#paso-1-elegir-día-hora-y-duración), desde cualquier país | Abierto | Desarrollador | Primera tanda |
| 33 | [Bloquear salas y fechas desde el panel](#no-se-puede-cerrar-una-sala-ni-una-fecha), en admin y en host: por horas, por día o por varios días | En diseño | Diseño | Primera tanda |
| 13 | [Flujo de cuatro pasos](#de-nueve-pasos-a-cuatro), con personas, día y hora al inicio | En diseño | Diseño | Segunda tanda |
| 14 | [Salas con foto y precio en la primera pantalla](#la-primera-pantalla). El tablero de vuelos se queda, con nombres completos y sin interrumpir la venta | En diseño | Diseño | Segunda tanda |
| 15 | [Textos claros](#las-palabras), de «vos» y sin jerga técnica | En diseño | Diseño | Segunda tanda |
| 16 | [Contraste de 4.5 o más](#pasos-8-y-9-revisar-todo-de-nuevo-aceptar-las-normas-y-confirmar), letra desde 12 píxeles y fotos que se amplían | En diseño | Diseño | Segunda tanda |
| 17 | [Montaje, café y datos de factura](#paso-4-escribir-los-datos), opcionales en el último paso | En diseño | Diseño | Segunda tanda |
| 18 | [Normas a la vista antes de confirmar](#pasos-8-y-9-revisar-todo-de-nuevo-aceptar-las-normas-y-confirmar): cancelar no cuesta nada y se paga en persona antes de entrar | En diseño | Diseño | Segunda tanda |
| 19 | [Enlace propio de la reserva](#la-confirmación) para cambiar o cancelar, en lugar de la casilla de cuenta que no funciona | Abierto | Desarrollador | Segunda tanda |
| 20 | Que [recargar la página](#paso-7-hallar-confirmar-en-la-barra-de-arriba) no haga perder la reserva a medias | Abierto | Desarrollador | Segunda tanda |
| 21 | [Una sola regla de contraseña](#paso-3-esquivar-el-inicio-de-sesión) y un enlace para recuperarla | Abierto | Desarrollador | Segunda tanda |
| 22 | [Correo de confirmación](#la-confirmación) y evento de calendario con dirección y mapa | Abierto | Desarrollador | Segunda tanda |
| 23 | Portada, orden de fotos y orden de salas desde el panel. Orden pedido: Eagle, Voyager, Atlantis, Artemis, Founders Room, Garage, Hangar | Abierto | Desarrollador | Segunda tanda |
| 24 | [La misma carta del local](#la-carta-y-los-nombres) en la sección de la barra | Abierto | Desarrollador | Segunda tanda |
| 25 | [Recordatorio por WhatsApp](#la-confirmación) un día antes | Abierto | Desarrollador | Segunda tanda |
| 34 | [Panel que abra con el día de hoy](#el-panel-no-ayuda-a-operar-el-día), marque quién llegó y quién pagó, pida confirmar antes de liberar y no muestre cifras fijas | En diseño | Diseño | Segunda tanda |
| 26 | Responder las tres [decisiones pendientes](#decisiones-de-ángel) y escoger dos o tres ideas de [«Dónde podría ser distinta»](#dónde-podría-ser-distinta) | Espera a Ángel | Ángel | Después |
| 27 | Fotos con portada en seis salas, con las versiones editadas | Resuelto | Hecho | 22 de diciembre |
| 28 | Ficha de Eagle con los datos de WhatsApp, mientras no haya fotos | Resuelto | Hecho | 22 de diciembre |
| 29 | Discovery fuera del catálogo y del tablero, archivada en el panel | Resuelto | Hecho | 22 de diciembre |
| 30 | Capacidad, equipo y descripción con el mismo formato en las siete salas | Resuelto | Hecho | 22 de diciembre |
| 31 | «Sala Fundadores» ahora se llama «Founders Room» | Resuelto | Hecho | 22 de diciembre |
| 32 | Atlantis se reserva desde 1 hora, y las cinco salas pequeñas tienen día completo | Resuelto | Hecho | 22 de diciembre |

Para saber si funciona, bastan dos números por semana: de cada 100 personas que abren una sala, cuántas confirman; y de cada 10 reservas, cuántas llegan.
