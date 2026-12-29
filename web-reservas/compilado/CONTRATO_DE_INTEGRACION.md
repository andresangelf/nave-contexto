# Contrato de integración: de la demostración al sistema real

22 de diciembre de 2026, noche. Para quien conecta el sitio de reservas con la base de datos y con el agente de mensajes (Osmaro, o una IA que trabaje para él).

La web nueva (carpeta `06_Codigo_demo/`, repositorio `andresangelf/nave-new-cafe`) ya muestra todo el recorrido, pero **no guarda nada**: las reservas viven en la memoria del navegador y se pierden al recargar. Este documento dice qué hace cada pieza de la demostración y qué hay que construir en el sistema real para reemplazarla. Todo lo que aparece como «propuesta» es una sugerencia; el sistema real manda.

## 1. Lo que la demostración no es

- No hay base de datos, servidor ni autenticación. Los paneles de admin y host abren sin contraseña.
- Las reservas «del día» que se ven en el calendario salen de un generador con semilla (`reservasDelDia` en `src/lib/demo.ts`). Los nombres, teléfonos y casos son inventados.
- La hora que usa es la del navegador de quien la abre (`new Date()` en `src/lib/fechas.ts`). El sistema real tiene que usar siempre la hora de El Salvador (America/El_Salvador), porque quien reserva desde otro país hoy aparta una hora distinta.
- El temporizador de 10 minutos del paso 3 solo vive en la pantalla. En el sistema real la hora se aparta en el servidor y vence sola.
- El enlace «Tu reserva» (`/reserva/:ref`) solo funciona en la misma sesión donde se hizo la reserva.
- Un aviso ámbar en todas las pantallas lo dice: «Demostración: no se aparta ninguna sala».

## 2. De la demostración a la operación real

| Dónde está en la demo | Qué hace hoy | Qué debe ser en el sistema real |
| --- | --- | --- |
| `src/data/salas.ts`, `SALAS` | Las siete salas con capacidad, precio por hora, duraciones y fotos | Leer del catálogo real. El sitio actual ya tiene un catálogo (`salas_datos_actuales.json` trae su forma). Una sola fuente para sitio, paneles y agente |
| `src/data/salas.ts`, `NEGOCIO` | Dirección, mapa, teléfono, horario y **lista fija de días cerrados** (24, 25 y 31 de diciembre de 2026 y 1 de enero de 2027) | Tabla de horario y cierres editable desde Admin > Café. Que el sitio y el agente la lean cada vez |
| `src/lib/demo.ts`, `ocupada()` | Decide si una sala está ocupada: fuera de horario, día cerrado, hora pasada, choque con otra reserva o con un bloqueo | Regla del servidor, una sola. Es la que usan el buscador, el tablero, el calendario, Mi reserva, el chat y la reserva manual |
| `src/lib/demo.ts`, `salasLibres()` | Filtra salas por personas, duración y disponibilidad. El Hangar solo aparece desde 12 personas | Operación Buscar disponibilidad (sección 5). Ordenar de la sala más justa a la más grande |
| `src/lib/demo.ts`, `libresHoy()` | Las filas del tablero «Libres hoy» | Misma consulta, con las reservas reales de hoy |
| `src/lib/demo.ts`, `refReserva()` | Referencia al azar `NV` más 4 dígitos | Referencia única de la reserva. Formato por decidir con Ángel (sección 8 del compilado). **La referencia corta es para mostrar, no para proteger**: cuatro dígitos se adivinan. El enlace de cada reserva necesita un token largo e imposible de adivinar |
| `src/lib/store.tsx`, `agregarReserva` | Guarda la reserva en memoria | Operación Confirmar |
| `src/lib/store.tsx`, `cambiarReserva` | Reemplaza la reserva en un solo paso. La hora vieja se suelta solo al guardar la nueva | Operación Cambiar, con ese mismo orden: primero guardar la nueva, después soltar la vieja. En una transacción |
| `src/lib/store.tsx`, `cancelarReserva` | Borra la reserva | Operación Cancelar. Pasa a estado Cancelada y no se borra (hace falta para los reportes) |
| `src/lib/store.tsx`, `marcar` y `estados` | Marca «Llegó y pagó», «No vino», «Terminó» | Estados guardados en la reserva. Ver 4.1: hoy hay dos listas de estados distintas |
| `src/lib/store.tsx`, `extender` y `extras` | Suma horas a una reserva en curso | Operación Extender (nueva, no está en la lista de operaciones del compilado) |
| `src/lib/store.tsx`, `agregarBloqueo` y `quitarBloqueo` | Cierres por sala, horas o rango de fechas, con motivo | Operación Bloquear y Quitar bloqueo. Ver choque con reservas existentes en 5 |
| `src/lib/precios.ts` | `DESCUENTO_ESI = 0.10` sobre el total; `final()` calcula el total | Calcular el precio **en el servidor**. El navegador solo lo muestra. Cada convenio con su porcentaje, salas y vigencia (función A5, sin diseñar) |
| `src/lib/ics.ts` | Genera el archivo de calendario. Usa `PRODID ...Demo` y `UID ...@nave-demo` y no lleva zona horaria | Cambiar `PRODID` y `UID`. Agregar `TZID=America/El_Salvador`. Mejor aún: que el correo de confirmación lo adjunte |
| `src/data/casos.ts` | Cinco casos de ejemplo del agente: cliente, canal, espera, resumen, reserva, teléfono, estado y responsable | Tabla de casos que llena el bot al pasar una conversación al equipo. «Tomar» y «Marcar resuelto» actualizan el estado |
| `src/data/cafe.ts` | Menú de Café con precios (única fuente de productos de la demo) | Catálogo de productos. Ver 8: el pedido del cliente está diseñado y se programa en la demostración, y la pantalla del equipo se está diseñando |
| `src/pages/Confirmar.tsx` | Valida: nombre de 2 o más letras, WhatsApp de 8 o más dígitos, correo con forma válida | Repetir las mismas validaciones en el servidor. Normalizar el WhatsApp con código de país (+503) |
| `src/pages/EnlaceChat.tsx` | Lee los parámetros del enlace que arma el chat (ver 6) | Que el agente sepa construirlos. Validar todo de nuevo en el servidor |

## 3. Rutas de la demostración

| Ruta | Qué es | Quién la ve |
| --- | --- | --- |
| `/` | Inicio: buscador de cuatro preguntas y tablero «Libres hoy» | Público |
| `/salas` | Paso 2: salas libres para esa búsqueda. `/salas?ocupada=<sala>` muestra el aviso «Esa hora se acaba de ocupar» | Público |
| `/sala/:id` | Ver la sala: fotos, datos, hora y botón de reservar | Público |
| `/confirmar` | Paso 3: datos, extras, descuento de ESI y resumen. Con parámetros es el enlace que arma el chat | Público |
| `/listo` | Paso 4: pase de reserva con código de barras | Público |
| `/reserva/:ref` | Mi reserva: ver, cambiar día u hora, cancelar, agregar al calendario | Público, con el enlace de la reserva |
| `/cafe` | Menú de Café con cantidades. El pedido completo (tamaño y extras, tu pedido, confirmar, pedido recibido) se está programando | Público |
| `/admin` | Calendario del día y de la semana | Admin |
| `/admin/reservas`, `/admin/casos`, `/admin/bloqueos`, `/admin/salas`, `/admin/cafe`, `/admin/equipo`, `/admin/mas` | Reservas, casos del agente, bloqueos, salas, datos del café, equipo y permisos | Admin |
| `/host` | Hoy: reservas por llegar, en curso, extender, liberar, nueva reserva y estado de cada sala | Host |
| `/host/calendario`, `/host/casos`, `/host/bloqueos` | Calendario, casos y bloqueos | Host |

`?tema=oscuro` fuerza el modo oscuro en cualquier ruta.

## 4. Lo que hay que resolver antes de conectar

### 4.1 Dos listas de estados que no coinciden

El tipo `Reserva` en `src/lib/demo.ts` dice `'pendiente' | 'en sala' | 'pagada' | 'terminó'`. Los paneles, en cambio, usan un mapa aparte (`estados` en `src/lib/store.tsx`) con los valores `'por cobrar'`, `'en la sala'`, `'terminó'` y `'no vino'`. Hay que quedarse con una sola. Propuesta, la misma de la sección 3.3 del compilado:

| Estado | Cuándo |
| --- | --- |
| Apartada | La persona eligió sala y hora. Dura 10 minutos |
| Confirmada | La persona dio sus datos y el sistema lo guardó (en el panel se ve como «por cobrar») |
| En la sala | El host marcó «Llegó y pagó» |
| Terminó | Pasó la hora de salida |
| No vino | El host lo marcó |
| Cancelada | El sistema confirmó la cancelación |

Cambiar no es un estado: es una operación que deja la reserva Confirmada con otros datos. «Bloqueada» tampoco es una reserva: es otro objeto (el bloqueo).

### 4.2 Datos que la demo inventa

El teléfono que muestran los paneles (`tel()` en `src/admin/Operacion.tsx`) se calcula a partir del identificador. Las marcas de ESI de las reservas de ejemplo salen de un cálculo (`esEsi()`: una de cada tres). Nada de eso existe en el sistema real. Lo real: WhatsApp y correo que dio la persona, y la marca de ESI que eligió en el paso 3 (más la verificación del carné que hace el host).

### 4.3 Supuestos de la demo y decisiones de Ángel

- Montajes de las salas pequeñas: `Reunión`, `Escuela`, `Auditorio`. Ángel solo definió los del Hangar (Auditorio, Escuela, Cóctel). Los de las otras salas son una suposición.
- Decidido por Ángel: el descuento de ESI se confirma con el carné al llegar; sin carné se paga completo. Los días cerrados (24, 25 y 31 de diciembre y 1 de enero) se repiten todos los años. El formato de la referencia es NV y cuatro dígitos.
- Decidido por Ángel: Hangar en 70 personas en auditorio, escuela y cóctel, por ahora.
- Decidido por Ángel (28 dic): el Hangar no se cotiza por hora, solo por evento. No se calcula total ni se aparta en línea: se pide una cotización. `pricePerHour` del Hangar en el sistema (hoy 60) queda sin efecto.
- Factura: se piden cuatro datos: NRC, nombre, correo y número telefónico.
- Textos de la demo: ya están en «tú». Los textos finales también.
- Cómo se atiende «Quiero pedir algo de la barra».

## 5. Operaciones que necesita el sistema

Las dos puertas (sitio y agente) y los dos paneles usan las mismas. Los nombres y campos son una propuesta.

| Operación | Recibe | Devuelve | Reglas |
| --- | --- | --- | --- |
| Buscar disponibilidad | personas, fecha, hora de inicio, horas | Salas libres, de la más justa a la más grande, con total | Horario y días cerrados. Nada en el pasado. Hangar desde 12 personas. Duraciones de cada sala |
| Apartar | sala, fecha, hora de inicio, horas | Reserva Apartada y su vencimiento (10 minutos) | Atómica. Si dos personas coinciden, la segunda recibe «Esa hora se acaba de ocupar» con otra sala a esa hora o la misma sala más tarde |
| Confirmar | reserva, nombre, WhatsApp, correo, montaje, barra, factura, ESI | Reserva Confirmada con sala, fecha, hora, personas, total y enlace propio | La confirmación al cliente se arma con lo que devolvió esta operación |
| Cambiar | reserva, nueva fecha, hora o sala | La reserva nueva ya guardada y la vieja liberada | Primero guardar, después soltar |
| Cancelar | reserva | Estado final | Sin costo. El mensaje «quedó cancelada» solo se envía después |
| Extender | reserva en curso, horas | Reserva con la nueva hora de salida y lo que falta cobrar | Solo si la hora siguiente está libre |
| Marcar | reserva, estado (En la sala, No vino) y si se vio el carné de ESI | Reserva actualizada | Solo host y admin |
| Bloquear | salas, fechas, horas, motivo, quién lo pide | El bloqueo, o la lista de reservas que chocan | Si ya hay una reserva, **no se cancela**: se avisa y se ofrece bloquear solo las horas libres |
| Quitar bloqueo | bloqueo | Confirmación | Pide confirmación en la pantalla |
| Crear caso | resumen de la conversación, canal, WhatsApp del cliente, reserva si hay | Caso sin atender | Lo llama el bot. El cliente no ve el número |
| Tomar caso y Resolver caso | caso, persona del equipo | Caso actualizado | Solo host y admin |

## 6. El enlace que arma el chat

Es una función ya hecha en la demo (`src/pages/EnlaceChat.tsx`, nota de Figma 1243:8509). El agente debe construir:

```
/confirmar?sala=artemis&dia=2026-12-29&hora=08:00&horas=2&personas=6&origen=whatsapp
```

- `sala`: `eagle`, `voyager`, `atlantis`, `artemis`, `founders`, `garage` o `hangar`.
- `dia`: `AAAA-MM-DD`. `hora`: `HH:MM`, en 24 horas, hora de El Salvador. `horas`: una de las duraciones de esa sala. `personas`: número.
- `origen`: de dónde vino (`whatsapp`, `messenger`, `instagram`). Se guarda como canal de la reserva.
- El nombre, el teléfono y el correo **nunca** viajan en la dirección.

Qué hace la pantalla: si todo está libre, abre el paso 3 con todo puesto («Seguimos donde quedaste en el chat»). Si falta un dato, abre el paso 2 (`/salas`). Si la fecha ya pasó o es un día cerrado, abre el inicio (`/`). Si esa hora se ocupó mientras tanto, abre el aviso de hora ocupada (`/salas?ocupada=<sala>`). La demo valida en el navegador; el sistema real vuelve a validar todo.

## 7. Datos que hay que guardar (propuesta)

| Tabla | Campos principales |
| --- | --- |
| Salas | código, nombre, capacidad mínima y máxima, precio por hora, duraciones permitidas, fotos y su orden, si se puede reservar, si está archivada |
| Horario | por día de la semana: hora de apertura y de cierre. Hoy: lunes a sábado 7:00 a 19:00, domingo 7:00 a 18:00 |
| Días cerrados | fecha, o día y mes si se repite cada año, y motivo |
| Convenios | nombre (ESI), porcentaje (10), salas donde vale, desde cuándo, qué se presenta al llegar |
| Reservas | referencia corta, token del enlace, sala, fecha, hora de inicio, horas, horas extra, personas, nombre, WhatsApp, correo, montaje, barra, factura, convenio, estado, canal (sitio, Messenger, Instagram, WhatsApp, equipo), total, quién la creó, fechas de creación y cambio |
| Bloqueos | salas, fecha de inicio y fin, horas, motivo, nota, quién lo puso |
| Casos | cliente, canal, WhatsApp, resumen, qué pasó, cita textual, reserva ligada, espera, estado, responsable |
| Usuarios | nombre, rol (Host o Admin), activo |
| Historial | quién cambió qué y cuándo (reservas, bloqueos, precios, usuarios) |

## 8. Lo que todavía no está en la demostración

- **Carrito de Café (diseñado y programado como demostración; conectar después de las reservas).** Cliente: elegir tamaño y extras, tu pedido, confirmar para llevar o a la sala, pedido recibido (`/cafe`, `/cafe/pedido`, `/cafe/pedido/listo`, estado en `src/lib/pedido.tsx`). Equipo: pantalla Pedidos (`/host/pedidos`, `/admin/pedidos`) con los estados recibido, preparando, listo, entregado y cancelado, detalle y productos agotados. Figma: pantallas del equipo en 1261:3774. Para conectarlo hace falta guardar el pedido (líneas, opciones, total, para llevar o sala, hora, datos de contacto), sus estados y la lista de agotados. Decidido por Ángel (23 dic): lo que es para llevar se paga al recoger y lo que va a la sala se paga junto con la reserva; el aviso de «listo» por WhatsApp lo hace el equipo a mano y no entra en el sistema; los extras son leche vegetal en bebidas con leche, jarabe en todas y shot extra en las que llevan café. Pagar en línea no está en el alcance. Productos que están solo en el sitio actual (Órbita, Houston, Pan con pollo, Pupusa revuelta, Semita de piña) no están en el menú de la demo, y falta saber si se venden.
- Funciones sin diseñar: C2 recordatorio, C5 avisarme si se libera, A3 reportes, A4 avisos al equipo, A5 convenios, H3 mover reserva, H4 preparar la sala, H5 pantalla del café. Los detalles están en la sección 11 del compilado.
- Correo de confirmación con el enlace y el archivo de calendario.
- Vista previa del enlace compartido (título, descripción e imagen). La demo solo tiene el título «NAVE Café · Reservas (demo)».
- Página para estudiantes de ESI.
- Inicio de sesión: los paneles de la demo no lo tienen. El sistema real necesita cuentas para host y admin (los clientes no necesitan cuenta).

## 9. Seguridad y privacidad

- Los repositorios `nave-new-cafe` y `nave-contexto` son públicos. No subir ahí claves, tokens, datos de clientes ni capturas de conversaciones.
- Las claves de Meta (token de la Página, token de WhatsApp, secreto de la app) no están en este paquete y no deben estarlo. Van en variables de entorno del servidor.
- El enlace de cada reserva lleva un token largo. La referencia corta se puede mostrar al cliente, pero no abre nada por sí sola.
- Permisos: el host ve el día, marca llegada y pago, extiende horas y bloquea salas. Precios, fotos y usuarios son solo de admin.
- Registrar quién hace cada cambio. El panel actual tiene registro de cambios: mantenerlo y que cubra reservas, bloqueos, precios y usuarios.
- Las fuentes tipográficas (Standerd y Lenia Mono) tienen licencia. Ángel decidió que el repositorio `nave-new-cafe` quede público y que las fuentes se suban ahí. No vienen en este paquete. Mientras tanto la demo cae a Inter Tight y JetBrains Mono.

## 10. Orden de trabajo sugerido

1. **Esta semana, en el sitio actual:** cerrar el 24, 25 y 31 de diciembre y el 1 de enero. El panel de admin no puede hacerlo. Y que «Guardar cambios» guarde solo lo que se tocó.
2. Un solo catálogo y una sola regla de disponibilidad (sección 2, `ocupada`). Es lo que más arreglos arrastra.
3. Operaciones Apartar, Confirmar, Cambiar y Cancelar, con el enlace de cada reserva.
4. Horario y cierres editables (Admin > Café) leídos por el sitio y por el agente.
5. Bloquear salas desde admin y host.
6. Reserva manual, llegada y pago, extender.
7. Casos del agente en el panel, con el bot.
8. Recordatorios y avisos por WhatsApp (necesitan plantilla aprobada por Meta).

Antes de abrir el agente al público: puntos 1 a 4 de arriba, más las pruebas de la sección 10 del compilado, repetidas tres veces seguidas y comparadas con el panel.

## 11. Cómo correr la demostración

```
cd 06_Codigo_demo
npm i
npm run dev      # servidor local
npm run build    # compila para producción
```

Es Vite, React y TypeScript. Los tokens de diseño están en `src/styles/tokens.css` (claro y oscuro con `data-tema`). Las pantallas de carga están en `src/components/Skeleton.tsx`. Hay una versión publicada con datos de demostración en https://nave-new-cafe.vercel.app.
