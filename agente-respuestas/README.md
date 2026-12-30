# agente-respuestas

Agente de NAVE Señal que contesta WhatsApp de NAVE Café y toma reservas de salas. Corre en Supabase (proyecto `nave-senal`) y llama a OpenAI. **Publicado y encendido** desde el 29 de diciembre de 2026.

## Qué hace
- Contesta solo en conversaciones nuevas y con respuestas aprobadas (`../whatsapp/respuestas_agente.md`). En las demás, sugiere.
- Reserva: pide día, hora, duración y personas; muestra las salas libres con precio, total y hasta 3 fotos; pregunta la distribución; pide nombre y apellido, DUI, correo, empresa y forma de pago; guarda la reserva y la confirma.
- Pasa a una persona: Hangar, más de 10 personas, cambios o cancelaciones, quejas, bebidas, quien no tiene DUI o escribió dos veces uno que no se pudo leer, y quien lo pida.
- Al modelo van los últimos 6 mensajes, sin DUI, correo, teléfono ni tarjeta. El resto de la reserva a medias se recuerda 6 horas en `senal.reserva_avance`, sin DUI ni correo.

## Apagarlo
- Solo las reservas: `update senal.agente_reglas set reservas_activas = false where id = 1;`
- Que nada salga solo: `update senal.agente_reglas set houston_activo = true where id = 1;`
- Todo: el interruptor de la app, en Ajustes, Respuestas con IA.

## Archivos
- `funcion/`: la función `senal-agente` (versión 17). Se publica sin verificación de JWT.
- `funcion/probar.ts`: `node --test funcion/probar.ts` (48 pruebas con mensajes inventados).
- `nube/04` a `nube/11`: historia de los cambios en la base, todos aplicados.
- `nube/12_funciones_publicadas.sql`: copia de las funciones y la tabla de reservas que están en Supabase, comparadas por huella el 29 de diciembre.
- `nube/05_plantillas.sql`: se genera con `node generar_plantillas.ts`.
- `PLAN.md`: el plan original. Donde no coincida con este archivo, vale este.

Secretos de la función: `OPENAI_API_KEY` y `OPENAI_MODEL` (opcional). Nunca en el repositorio.

## Conexión con cafe.nave.company (`funcion/sitio.ts`)

Se enciende sola cuando existe el secreto `NAVE_CAFE_API_KEY` en Supabase (Edge Functions > Secrets) y se apaga al borrarlo. La clave nunca va en el repo.

- **Salas libres:** se ofrece una sala solo si está libre en el sitio y en la hoja del equipo. Precio y capacidad salen del catálogo del sitio.
- **Reserva:** la persona ve un resumen y tiene que decir que sí. Luego se comprueba la clave, se aparta en el sitio, se guarda en `senal.reservas` (la hoja) y se confirma. La persona recibe la referencia y el enlace para cambiarla o cancelarla.
- **Pasa a una persona:** si el sitio no responde, rechaza la clave, cobra distinto de lo que se le dijo, o la reserva lleva descuento por 8 horas o más (el sitio no lo aplica).
- **Se contesta solo:** día cerrado, hora fuera del horario, hora que ya pasó, más de 60 días y menos de una hora.
- **Publicación:** `index.ts` se publica con los módulos tomados del commit exacto que pasó las pruebas (raw.githubusercontent.com/…/<commit>/…).
- **Pendiente:** lo que se cancela desde el enlace del sitio no se borra de la hoja, lo que se anota a mano en la hoja no bloquea el sitio, y el sitio no aparta los 30 minutos extra de enero (van en la nota de la reserva).
