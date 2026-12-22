
---

## 11. Funciones que faltan (cliente, admin y host)

Esta sección compara tres cosas: lo que hacen hoy el sitio publicado y el agente, lo que ya está diseñado en Figma y lo que ya está programado en la web nueva (`nave-new-cafe`). La lista de lo que falta es corta a propósito. Cada función entra solo si resuelve un problema que ya se vio en la prueba o que Ángel nombró, y si le sirve a alguien en el día a día del café.

### 11.1 Dónde estamos

| Función | Sitio publicado | Agente de mensajes | Figma | Web nueva (código) |
| --- | --- | --- | --- | --- |
| Buscar salas libres por personas, día y hora | No. Filtro por «5 a 8 Pax» y tarjetas sin horas reales | Sí, con errores | Sí | Sí, con datos de demostración |
| Reservar en cuatro pasos, sin cuenta | No (nueve pasos, con inicio de sesión) | No (nueve pasos) | Sí | Sí |
| Pase de reserva (boleto) | PIN falso | Mensaje con código | Sí | Sí |
| Cambiar o cancelar | No existe para el cliente | Existe, con errores graves | Sí (Mi reserva) | No |
| Recordatorio y confirmación del día antes | No | No | No | No |
| Cerrar días y bloquear salas | Solo apagar una sala entera | No aplica | Sí (admin 3 a 6) | Sí, sin el aviso de quitar (admin 6) |
| Panel del día para el host | Tabla sin vista del día | No aplica | Sí (host 1 a 6) | Solo host 1 |
| Reportes | Cifras fijas inventadas | No | Lista de reservas, sin reportes | Igual que Figma |
| Casos que Houston pasa a una persona | No aplica | Número de caso que nadie ve | Sí (admin 11 y 12) | No |
| Reserva creada por el equipo | No | No | Sí (host 4) | No |

### 11.2 Las funciones que faltan

La prioridad usa la misma escala de la sección 7: «Antes de abrir», «Primera tanda», «Segunda tanda». En «Se puede mostrar» hay tres respuestas: Demo (se puede hacer ya en la web de demostración con datos inventados), Maqueta (se diseña y se programa la pantalla, pero la función real no existe hasta que haya base de datos y desarrollador) y No (solo existe conectada al sistema real).

#### Cliente

| N.º | Función | Problema que resuelve | Pantallas que toca | Qué necesita | Prioridad | Se puede mostrar |
| --- | --- | --- | --- | --- | --- | --- |
| C1 | Mi reserva: cambiar o cancelar desde el enlace propio de cada reserva, con el pase, el mapa y «agregar al calendario» | Hoy el cliente no puede cambiar nada. En el chat fue donde se perdió la reserva de Andrea | Pantalla nueva «Mi reserva» (se llega desde el pase y desde el correo). Reusa el paso 2 para elegir nueva hora y el aviso de hora ocupada | Un enlace único por reserva. Operaciones Cambiar y Cancelar (sección 3.4) | Antes de abrir | Demo. La real depende del desarrollador |
| C2 | Recordatorio: un día antes con «confirmo» y «no puedo ir»; una hora antes con mapa, parqueo, foto de la puerta y «extender» si la hora siguiente está libre | Cancelar es gratis y se paga al llegar. Sin recordatorio, NAVE no sabe quién viene y la sala queda vacía | Sin pantalla de sitio. Plantillas de mensaje y la vista «hoy» del host muestra quién confirmó | WhatsApp con plantilla aprobada por Meta. Estado «Confirmó» en la reserva | Primera tanda | Maqueta (vista previa del mensaje). Los envíos son reales |
| C3 | Descuento de ESI en el paso 3: un interruptor «Soy estudiante de ESI» que recalcula el total y recuerda llevar el carné | El agente negó el descuento y la web no lo menciona. Se pierde una alianza ya anunciada | Paso 3 y el resumen. La reserva lista dice «10% de ESI, presentá tu carné» | Regla de precio (10% en salas). La condición del carné está sin confirmar | Primera tanda | Demo |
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

Ya están diseñadas en Figma las siete primeras: C1, C3, C4, H1, H2, A1 y A2, en claro y oscuro. Las imágenes están en `web-reservas/ui-alternativa/`.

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
