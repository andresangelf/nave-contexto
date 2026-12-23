# Paneles de admin y host · propuesta

22 de diciembre de 2026. Diseño en Figma, página «Nave Café · Paneles admin y host»:
https://www.figma.com/design/Ol6gNUSuwNLbNZyemQISgG/?node-id=1213-865

El sitio publicado no se tocó. Los nombres, teléfonos, reservas y montos son inventados.

## Pantallas

| Panel | Qué resuelve | Computadora | Celular |
| --- | --- | --- | --- |
| Admin 1 | Ver reservas y bloqueos del día por sala | Admin1_calendario_dia_computadora.png | Admin1_calendario_dia_celular.png |
| Admin 2 | Ver la semana | Admin2_calendario_semana_computadora.png | |
| Admin 3 | Bloquear una, varias o todas las salas por varios días | Admin3_bloquear_dias_cerrados_computadora.png | Admin3_bloquear_dias_cerrados_celular.png |
| Admin 4 | Bloquear por horas cuando ya hay una reserva | Admin4_bloquear_con_reserva_computadora.png | Admin4_bloquear_con_reserva_celular.png |
| Admin 5 | Ver y quitar bloqueos | Admin5_lista_de_bloqueos_computadora.png | Admin5_lista_de_bloqueos_celular.png |
| Admin 6 | Confirmar antes de quitar un bloqueo | Admin6_quitar_bloqueo_computadora.png | |
| Admin 7 | Reservas | Admin7_reservas_computadora.png | |
| Admin 8 | Salas | Admin8_salas_computadora.png | |
| Admin 9 | Equipo y permisos | Admin9_equipo_y_permisos_computadora.png | |
| Host 1 | Reservas de hoy y salas libres ahora | Host1_hoy_computadora.png | Host1_hoy_celular.png |
| Host 2 | Reserva en curso | Host2_reserva_en_curso_computadora.png | Host2_reserva_en_curso_celular.png |
| Host 3 | Confirmar antes de liberar una sala | Host3_liberar_sala_computadora.png | |
| Host 4 | Crear una reserva de alguien que llamó, escribió o llegó en persona | Host4_nueva_reserva_computadora.png | Host4_nueva_reserva_celular.png |
| Host 5 | Recibir a quien llega: cobrar, ver el carné de ESI, mover o marcar que no vino | Host5_por_llegar_computadora.png | Host5_por_llegar_celular.png |
| Host 6 | Extender una reserva en curso y cobrar la diferencia | Host6_extender_computadora.png | Host6_extender_celular.png |
| Host 7 | Pedidos de Café: recibidos, en preparación y listos | Host7_pedidos_computadora.png | Host7_pedidos_celular.png |
| Host 8 | Un pedido abierto: productos, nota, total y cancelar | Host8_pedido_abierto_computadora.png | Host8_pedido_abierto_celular.png |
| Host 9 | Marcar un producto como agotado | Host9_marcar_agotado_computadora.png | Host9_marcar_agotado_celular.png |
| Admin 10 | Datos del café en un solo lugar: horario, días cerrados, contacto y reglas | Admin10_cafe_computadora.png | Admin10_cafe_celular.png |
| Admin 11 | Casos que el agente le pasó al equipo | Admin11_casos_computadora.png | Admin11_casos_celular.png |
| Admin 12 | Un caso abierto, con lo que pasó y la reserva | Admin12_caso_abierto_computadora.png | Admin12_caso_abierto_celular.png |

Todas tienen su versión en modo oscuro en `oscuro/`, con el mismo nombre terminado en `_oscuro.png`.

## Reglas del bloqueo

- Se bloquea una sala, varias o todas; por horas, un día o varios días; con motivo.
- Si ya hay una reserva a esa hora, el panel la muestra antes de guardar. Bloquear nunca cancela una reserva.
- Cada bloqueo dice quién lo puso y se puede quitar.

## Funciones agregadas el 22 de diciembre

Son la primera tanda de `correcciones-flujos/compilado/funciones_que_faltan.md`: H1, H2, A1 y A2.

- Nueva reserva: solo muestra salas libres a esa hora y guarda por dónde llegó la persona. También la usa admin.
- Extender: solo se ofrece si la hora siguiente está libre. Si no lo está, el panel dice quién entra. En el ejemplo, Voyager no se puede extender y Garage sí.
- ESI: el host marca que vio el carné antes de cobrar con descuento. Sin carné se cobra el precio completo.
- Café: el sitio y el agente leen de ahí el horario, los días cerrados, el contacto y las reglas.
- Casos: el que más lleva esperando va primero. Los ve admin y también host.
- El encabezado de admin suma «Casos» y «Café»; el de host suma «Casos». En celular, un punto en el menú avisa que hay casos sin atender.
- Los tableros oscuros de los paneles quedaron en color sólido, igual que en la web de reservas.

Casos depende de que el agente guarde el resumen y el estado de cada conversación. Café depende de que el sitio y el agente consulten los mismos datos.

## Pedidos de Café

Pedida por Ángel el 22 de diciembre («Todo ese flujo de carrito café»). Se abre desde «Pedidos», en el encabezado de host y de admin.

- El pedido pasa por tres estados: Recibido, En preparación y Listo. Cada uno tiene un solo botón para avanzar: «Empezar», «Está listo» y «Entregado y pagó».
- Se ordenan por la hora de entrega. Solo el más urgente lleva el botón naranja.
- «Está listo» cambia el estado que ve el cliente. No envía ningún mensaje: el equipo escribe por WhatsApp a mano, desde el pedido abierto (Ángel, 22 dic).
- Los pedidos a una sala se cobran con la reserva; los de para llevar, al recoger. Confirmado por Ángel el 22 de diciembre.
- «Cancelar el pedido» sirve si el cliente lo pide o si no pasa a recogerlo.
- Lo que se marca como agotado sale en gris en el menú, sin «+», hasta que se desmarca.
- El número junto a «Pedidos» cuenta los que nadie empezó. En celular, el punto del menú avisa de pedidos o casos.

## Decidido por Ángel el 22 de diciembre

- El carné de ESI se muestra al llegar. Sin carné se cobra completo.
- El 24, 25 y 31 de diciembre y el 1 de enero se cierra todos los años.
- Marketing atiende los casos que el agente no resuelve.

## Por confirmar

- Reparto de permisos. Confirmado el 22 de diciembre: host puede bloquear salas. El resto sigue como se propuso: host ve el calendario, marca llegada y pago, crea, mueve y cancela reservas, y bloquea salas. Solo admin cambia precios, fotos y datos de las salas, y agrega personas.
- Calendario y Bloqueos de host son las mismas pantallas de admin; no se dibujaron aparte.
- «Más» reúne el catálogo de productos y el registro de cambios. No se rediseñaron.
