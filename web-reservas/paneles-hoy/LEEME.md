# Los paneles de admin y host, como están hoy

22 de diciembre de 2026. Sirve de punto de partida para el rediseño. Las capturas llevan datos de ejemplo: ningún nombre, correo, teléfono, monto ni reserva es real.

## Quién entra a qué

| Rol | Entra a | Qué puede hacer hoy |
| --- | --- | --- |
| Host | Panel del anfitrión (`/host`) | Ver las reservas de todas las salas y liberar una sala |
| Admin y superadmin | `/host` y panel de administración (`/admin`) | Todo lo del host, más usuarios, catálogo de café, catálogo de espacios y registro de cambios |

Solo un superadmin edita a otro admin. Los permisos se leyeron en el sitio; no se probó entrando con una cuenta de host.

## Panel del anfitrión (`host_1_reservas.jpg`)

- Cuatro cifras: ingresos brutos, tasa de ocupación, reservas totales y cerraduras.
- Tabla de reservas: referencia, espacio, horario, huésped (nombre y correo), teléfono, renta cobrada, estado de la fianza y acción. Se busca y se ordena por columna, con 5, 10, 25 o 50 filas.
- Estados de la reserva que se ven: confirmada con horario pendiente (botón «Liberar Sala Ahora»), finalizada («Finalizada») y el resto («—»).
- Estados de la fianza: retenida, liberada y en disputa. Hoy todas las fianzas son de $0.
- No tiene calendario, ni vista por sala o por día, ni forma de crear, mover o cancelar una reserva, ni de bloquear una hora o una fecha.

## Panel de administración

- General y Usuarios (`admin_1_general_usuarios.jpg`): cuatro cifras, personal (nuevo usuario, editar, revocar acceso, restablecer contraseña) y clientes.
- Cerraduras IoT (`admin_2_cerraduras.jpg`): una tarjeta por sala. Son datos de ejemplo fijos, no lecturas de una cerradura.
- Estado SRE: textos fijos para el desarrollador. No ayuda a operar el café.
- Catálogo de Espacios (`admin_3_catalogo_espacios.jpg`, `admin_4_editar_espacio.jpg`): código, nombre, tipo, capacidad, precio por hora y estado (Reservable o Archivado). Se edita, se archiva y se agregan fotos (hasta 8).
- Catálogo de Café y Log de Auditoría (fecha, quién, acción, recurso, detalle).

## Lo que falta para bloquear

El único control es la casilla «Reservable (apaga para mantenimiento)» de cada sala. Apaga la sala entera, todos los días, sin fecha de inicio ni de fin. Además se guarda con «Guardar cambios», que hoy borra la ficha técnica, los servicios y las duraciones de la sala.
