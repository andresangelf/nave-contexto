# Reservas de NAVE Café · versión alternativa de la UI

22 de diciembre de 2026. Diseño en Figma, página «Nave Café · Reservas (alternativa)»:
https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1199-1019

El sitio publicado no se tocó.

## Pantallas por paso

| Paso | Qué resuelve | Computadora | Celular |
| --- | --- | --- | --- |
| 1 | Cuántos, qué día y a qué hora | Paso1_cuantos_dia_hora_computadora.png | Paso1_cuantos_dia_hora_celular.png |
| 1 | Elegir día y hora | Paso1_elegir_dia_y_hora_computadora.png | Paso1_elegir_dia_y_hora_celular.png |
| 2 | Elegir entre las salas libres | Paso2_salas_libres_computadora.png | Paso2_salas_libres_celular.png |
| 2 | Ver la sala | Paso2_ver_la_sala_computadora.png | Paso2_ver_la_sala_celular.png |
| 2 | Hora recién ocupada | Paso2_hora_ocupada_computadora.png | Paso2_hora_ocupada_celular.png |
| 2 | Foto ampliada | Paso2_foto_ampliada_computadora.png | |
| 3 | Datos y confirmar | Paso3_datos_y_confirmar_computadora.png | Paso3_datos_y_confirmar_celular.png |
| 3 | Pedir factura | Paso3_con_factura_computadora.png | Paso3_con_factura_celular.png |
| 4 | Reserva lista | Paso4_reserva_lista_computadora.png | Paso4_reserva_lista_celular.png |

Cada pantalla tiene su versión en modo oscuro en `oscuro/`, con el mismo nombre terminado en `_oscuro.png`. La foto ampliada es igual en los dos modos. Las imágenes de computadora miden 1440 px de ancho y las de celular 780 px (el doble de los 390 px de la pantalla).

## Retícula

- Computadora: 1440 px, 12 columnas de 86, separación 24, margen 72 (Reticula_12_columnas.png).
- Celular: 390 px, 4 columnas, separación 16, margen 20.

## Dirección visual

Todo lo de esta sección sale de los comentarios de Ángel del 22 de diciembre.

- El tablero lleva texto suelto en filas amplias, con líneas finas. Ya no hay una casilla por letra.
- Fondo sólido en todas las pantallas, en los dos modos, también en los paneles (Ángel, 22 dic).
- Pie de página en azul #0067DE en los dos modos. La franja del buscador del paso 2 va sólida: #A7BCC2 en computadora y #798E91 en celular.
- El degradado del titular en modo oscuro es naranja (Ignición, #E55C41), no amarillo.
- Los cortes de esquina son mínimos: de 4 a 6 px.
- La trama de puntos es fina y nunca queda detrás de un texto. En la web lleva una animación discreta al pasar el cursor (Nota_animacion_trama.png); en celular va quieta.
- En la elección de hora, las horas libres van sin caja, la elegida se resalta y las ocupadas salen tachadas.

## Pase de reserva

- Tiene forma de boleto de avión: horas de entrada y salida unidas por un avión, línea de corte, talón y código de barras.
- El código de barras contiene la referencia de la reserva (NV4821 es un ejemplo).

## Tablero de horas libres

- Es el tablero de salidas de la web actual, puesto a vender: hora, sala, personas, precio y botón Reservar, que lleva al paso 3.
- Va debajo del buscador, a 12 columnas en computadora y a todo el ancho en celular.
- Necesita la disponibilidad real del sistema (punto 4 de la lista de cambios).

## Pantalla de Café

Se abre desde «Café» en la navegación. Archivos: Cafe_menu_computadora.png y Cafe_menu_celular.png, con su versión en `oscuro/`.

- Contenido: el menú de NAVE Café ya diseñado, con sus precios (`menu-figma/precios_referencia.md`). Bebidas en el tablero; snacks, panadería y postres debajo.
- Las categorías quedan fijas arriba al bajar. En celular se deslizan hacia el lado.
- «+» agrega un producto al pedido. Si tiene dos tamaños o acepta extras, se abre «Elegir tamaño y extras».
- La barra del pedido queda fija abajo y aparece con el primer producto. El pedido del ejemplo (1 latte de 12 oz con leche de avena y 2 cheesecakes, $13.75) es inventado.
- «Para llevar» o «A mi sala» se elige arriba, como en el sitio actual.

Diferencias entre el sitio publicado y el menú (la pantalla usa el menú):

| Producto | Sitio | Menú |
| --- | --- | --- |
| Espresso | $2.25 | $2.00 sencillo, $3.00 doble |
| Chemex | $7.50 (para dos, 600 ml) | $4.75 |
| Quesadilla | $2.50 | $2.75 |
| Leche vegetal | +$0.50 | +$0.75 |

Decidido por Ángel el 22 de diciembre: valen los precios del menú, el pie es de higo ($4.25) y ya no se venden Órbita, Houston, pan con pollo, pupusa revuelta ni semita de piña, que solo estaban en el sitio.

## Pedido de Café

Pedido por Ángel el 22 de diciembre: «Todo ese flujo de carrito café». Vista rápida en Vista_previa_pedido_cafe.jpg.

| Pantalla | Archivos |
| --- | --- |
| Menú, con sumar y quitar en cada fila | Cafe_menu_* |
| Elegir tamaño, leche, jarabe y shot extra | Cafe_elegir_tamano_y_extras_* |
| Ver y cambiar el pedido | Cafe_tu_pedido_*, Cafe_pedido_vacio_* |
| Confirmar | Cafe_confirmar_para_llevar_*, Cafe_confirmar_a_mi_sala_* |
| Pedido recibido | Cafe_pedido_recibido_* |

- Cada producto agregado muestra «−», la cantidad y «+». El «+» no cambia de lugar, así que se puede tocar varias veces seguidas.
- Las reglas de cada caso están en Nota_pedido_de_cafe.png (Figma, nodo 1256:14735).

Decidido por Ángel el 22 de diciembre:

- Para llevar se paga en la barra, al recoger. A la sala se paga junto con la reserva.
- El sistema no envía avisos. Cuando el pedido está listo, el equipo escribe por WhatsApp a mano. El cliente también ve el estado en su pedido.
- Leche vegetal en las bebidas con leche, jarabe en todas y shot extra en las que llevan café.

Por confirmar: que se pueda cancelar sin costo mientras la barra no lo prepare.

El equipo recibe los pedidos en Host 7, 8 y 9, en `paneles/`. Vista rápida en Vista_previa_pedidos_equipo.jpg.

## Mi reserva, descuento de ESI y enlace del chat

Pedidas por Ángel el 22 de diciembre («lo que faltaría a nivel de funcionalidad»). La lista completa está en `correcciones-flujos/compilado/funciones_que_faltan.md`.

| Pantalla | Archivos |
| --- | --- |
| Mi reserva | MiReserva_ver_*, MiReserva_cambiar_dia_u_hora_*, MiReserva_cancelar_*, MiReserva_cancelada_* |
| Paso 3 con descuento de ESI | Paso3_descuento_ESI_* |
| Llegar desde el chat | Chat_mensaje_con_enlace_celular.png, Paso3_desde_el_chat_* |

- Mi reserva se abre desde el pase, el correo o WhatsApp con un enlace propio, sin cuenta ni contraseña.
- Al cambiar de hora, la actual no se suelta hasta guardar. Si la hora nueva se ocupa mientras tanto, se usa la pantalla «Hora ocupada».
- Antes de cancelar se ofrece mover la reserva. Cancelar no tiene costo.
- El paso 3 ahora tiene la casilla «Soy estudiante de ESI, 10% de descuento». Al marcarla, el total pasa de $30 a $27.
- El carné de ESI se muestra al llegar. Sin carné se paga completo (Ángel, 22 dic).
- La dirección del enlace, qué abre en cada caso y el mensaje de WhatsApp están en Figma, en la nota «Enlace del chat» (nodo 1243:8509), y en Nota_enlace_del_chat.png.

## Paneles de admin y host

Están en `paneles/`, con su propio LEEME.md.

## Decisiones

- Hangar: ya no tiene precio por hora. Se cotiza únicamente por evento, según el uso, el tiempo, el convenio, etc. (Ángel, 28 dic; reemplaza los $60 por hora del 22 dic). No se calcula total ni se reserva en línea: quien lo elige pide una cotización.
- Todos los textos van de tú (Ángel, 22 dic).
- Hangar: 70 personas también en escuela y en cóctel, por ahora (Ángel, 22 dic).
- Factura: al marcar la casilla se piden nombre de la empresa, NRC, correo y teléfono (Ángel, 22 dic). Correo y teléfono llegan ya puestos.
- El código de reserva se queda con el formato NV4821 (Ángel, 22 dic).
- Cancelar no tiene costo y se paga en persona, antes de entrar (Ángel, 22 dic).
- NAVE cierra el 24, 25 y 31 de diciembre y el 1 de enero (Ángel, 22 dic).
- Duraciones: 1, 2 y 3 horas, medio día (4 h) y día completo (8 h) en las salas pequeñas (Ángel, 22 dic).
- El modo oscuro sigue el ajuste del dispositivo y se cambia con el ícono del encabezado.
- Texto oscuro sobre naranja: contraste 4.54. Ningún texto de la interfaz baja de 13 px. La ficha provisional de Eagle es una imagen y su letra sí es más pequeña.
- Ejemplo usado en todas las pantallas: 6 personas, martes 29 de diciembre, 8:00 a 10:00 a. m. Los datos de Andrea, las horas ocupadas y las filas del tablero son inventados.

## Por confirmar

- Código de barras del pase: si el equipo lo va a leer al llegar o queda solo como referencia visual.
- «Quiero pedir algo de la barra»: la propuesta es que abra el menú de Café al confirmar la reserva, con la sala puesta. El equipo lo recibe en «Pedidos».
