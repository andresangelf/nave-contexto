> **30 de diciembre de 2026:** el calendario único es cafe.nave.company. La hoja es solo para consultar: si se anota una reserva nueva aquí, no se guarda y avisa que hay que anotarla en el sitio.

# Hoja de reservas de salas · conexión con Supabase

Hoja: «NAVE Café · Reservas de salas» (Drive de angel@nave.company).
Sin datos de clientes en este archivo. Ninguna llave vive en la hoja.

## Cómo viaja la información
- Supabase (senal.reservas) es la fuente de verdad y evita choques.
- La hoja habla con la Edge Function `hoja-reservas` (no con la tabla ni con la llave service_role).
- Cada 5 min, Apps Script: (1) sube las filas nuevas anotadas a mano (origen «equipo») y las cancelaciones,
  (2) baja lo del agente y los cambios, (3) borra de la hoja lo que ya no existe en Supabase
  y lo que pasó 12 meses de su fecha (política de privacidad v3).
- Hangar: solo se anota en la hoja, no sincroniza.

## Contrato de `hoja-reservas` (POST JSON, header `x-hoja-token` = secreto HOJA_TOKEN)
- `{"accion":"listar","datos":{"desde":"YYYY-MM-DD"}}` -> `{ok, reservas:[{id,sala,inicio,fin,personas,nombre,telefono,estado,origen,total}]}` (inicio/fin ISO UTC; estado confirmada|cancelada; incluir canceladas).
- `{"accion":"reservar","datos":{fecha,hora_inicio,horas,sala,personas,nombre,telefono,origen:"equipo"}}` -> `{ok,id,total}` o `{ok:false,motivo}` (usa public.senal_reservas('reservar')).
- `{"accion":"cancelar","datos":{"id"}}` -> `{ok}`.
- Sin token válido: 401. verify_jwt apagado (la autenticación es el token).

## Pasos de Ángel (una vez)
1. Abrir la hoja > Extensiones > Apps Script > pegar `Sincronizar_Apps_Script.gs` > guardar.
2. Recargar la hoja. Menú NAVE > «1. Preparar conexión». Copia el código que aparece.
3. Pegar ese código en Supabase como secreto HOJA_TOKEN (Claude abre el cuadro; el valor no pasa por el chat).
4. Menú NAVE > «Sincronizar ahora», luego «2. Activar sincronización automática».
