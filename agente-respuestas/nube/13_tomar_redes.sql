-- BORRADOR, SIN APLICAR. Que 'tomar' del agente también tome mensajes directos de Facebook e Instagram (app-senal/nube/07_redes.sql debe estar aplicada).
-- Solo cambia dos cosas en senal_agente: de dónde salen las cuentas válidas y el campo «canal» que se entrega al ciclo. Se detiene si la función no es la esperada.
do $cambio$
declare
  d text := pg_get_functiondef('public.senal_agente(text, jsonb)'::regprocedure);
  v1 constant text := 'select m.id, m.contacto, m.telefono, m.adjuntos, m.numero_id, w.marca, m.fecha' || E'\n' || '      from senal.mensajes m join senal.whatsapp w using (numero_id)';
  n1 constant text := 'select m.id, m.contacto, m.telefono, m.adjuntos, m.numero_id, w.marca, m.fecha, m.canal' || E'\n' || '      from senal.mensajes m join (select numero_id, marca from senal.whatsapp' || E'\n' ||
    '        union all select pagina_id, marca from senal.cuentas where coalesce((select redes_activas from senal.agente_reglas where id = 1), false)' || E'\n' ||
    '        union all select instagram_id, marca from senal.cuentas where instagram_id is not null and coalesce((select redes_activas from senal.agente_reglas where id = 1), false)) w using (numero_id)';
  v2 constant text := '''mensaje_id'', c.id, ''marca'', c.marca,';
  n2 constant text := '''mensaje_id'', c.id, ''marca'', c.marca, ''canal'', c.canal,';
begin
  if position('c.canal' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, v1, ''))) / length(v1) <> 1 or (length(d) - length(replace(d, v2, ''))) / length(v2) <> 1 then raise exception 'La función senal_agente no es la esperada. No se cambió nada.'; end if;
  execute replace(replace(d, v1, n1), v2, n2);
end $cambio$;
