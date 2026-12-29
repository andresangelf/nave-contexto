-- 29 dic 2026: lo automático solo en conversaciones NUEVAS (decisión de Ángel). Nueva = el primer mensaje de la persona llegó después de auto_desde
-- y ningún humano (celular o app) ha escrito en ese chat. No lee el contenido, solo fechas y autores.
alter table senal.agente_reglas add column if not exists auto_desde timestamptz;
create or replace function public.senal_agente(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare r jsonb; v_n int;
begin
  case accion
  when 'reglas' then
    select to_jsonb(g) - 'id' - 'actualizado' - 'funcion_url' - 'token_prueba' - 'corte' into r from senal.agente_reglas g where id = 1;
    return r;

  when 'cambiar_reglas' then                                      -- lo usa la app (Ajustes, Agente)
    update senal.agente_reglas set
      encendido = coalesce((datos->>'encendido')::boolean, encendido),
      politica_publicada = coalesce((datos->>'politica_publicada')::boolean, politica_publicada),
      houston_activo = coalesce((datos->>'houston_activo')::boolean, houston_activo),
      espera_segundos = coalesce((datos->>'espera_segundos')::int, espera_segundos),
      umbral = coalesce((datos->>'umbral')::numeric, umbral),
      limite_por_hora = coalesce((datos->>'limite_por_hora')::int, limite_por_hora),
      por_plantilla = coalesce(datos->'por_plantilla', por_plantilla),
      funcion_url = coalesce(datos->>'funcion_url', funcion_url),
      actualizado = now() where id = 1;
    return '{"ok":true}'::jsonb;

  when 'probar' then                                              -- ¿el token de prueba es válido? (modo prueba con mensajes inventados)
    return jsonb_build_object('ok', exists (select 1 from senal.agente_reglas where id = 1 and token_prueba is not null and token_prueba = datos->>'token'));

  when 'plantillas' then
    return coalesce((select jsonb_object_agg(comando, texto) from senal.agente_plantillas), '{}'::jsonb);

  when 'tomar' then
    -- Reserva los mensajes antes de llamar al modelo: dos ejecuciones seguidas nunca toman el mismo.
    update senal.sugerencias set accion = 'avisar', razon = 'No se alcanzó a procesar.', estado = 'nueva' where accion = 'pendiente' and creada < now() - interval '10 minutes';
    with c as (
      select m.id, m.contacto, m.telefono, m.adjuntos, m.numero_id, w.marca, m.fecha
      from senal.mensajes m join senal.whatsapp w using (numero_id)
      where m.autor = 'cliente'
        and m.fecha >= (select corte from senal.agente_reglas where id = 1)   -- nada anterior a la política nueva
        and m.fecha > now() - interval '30 minutes'                -- al encenderlo no contesta conversaciones viejas
        and m.fecha < now() - make_interval(secs => (select espera_segundos from senal.agente_reglas where id = 1))
        and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)
        -- solo el último mensaje de la conversación: si alguien (cliente, app, celular) escribió después, no hace falta
        and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha)
      order by m.fecha limit least(coalesce((datos->>'limite')::int, 10), 20)
    ), tomados as (
      insert into senal.sugerencias (mensaje_id, accion, estado) select id, 'pendiente', 'procesando' from c on conflict do nothing returning mensaje_id
    )
    select coalesce(jsonb_agg(jsonb_build_object(
        'mensaje_id', c.id, 'marca', c.marca, 'contacto', c.contacto, 'telefono', c.telefono,
        'adjuntos', jsonb_array_length(c.adjuntos) > 0,
        'ventana_abierta', c.fecha > now() - interval '24 hours',
        'nueva', (select auto_desde is not null from senal.agente_reglas where id = 1)
                 and not exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.fecha < (select auto_desde from senal.agente_reglas where id = 1)),
        'humano', exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.autor <> 'cliente'
                           and not exists (select 1 from senal.sugerencias s2 where s2.envio is not null and s2.envio = x.envio)),
        'hubo_nave', exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.autor <> 'cliente'),
        'bloqueado', exists (select 1 from senal.agente_excluidos e where e.numero_id = c.numero_id and e.contacto = c.contacto),
        'autos_recientes', (select count(*) from senal.sugerencias s join senal.mensajes sm on sm.id = s.mensaje_id
                             where sm.numero_id = c.numero_id and sm.contacto = c.contacto and s.accion = 'automatico' and s.creada > now() - interval '1 hour'),
        'mensajes', (select jsonb_agg(jsonb_build_object('autor', h.autor, 'texto', h.texto) order by h.fecha)
                       from (select * from senal.mensajes h where h.numero_id = c.numero_id and h.contacto = c.contacto and h.fecha >= (select corte from senal.agente_reglas where id = 1) order by h.fecha desc limit 6) h)
      )), '[]'::jsonb) into r
    from c join tomados t on t.mensaje_id = c.id;
    return jsonb_build_object('pendientes', r);

  when 'resultado' then
    update senal.sugerencias set
      accion = datos->>'accion', razon = left(coalesce(datos->>'razon',''), 200), plantilla = left(coalesce(datos->>'plantilla',''), 30),
      intencion = left(coalesce(datos->>'intencion',''), 30), confianza = least(1, greatest(0, coalesce((datos->>'confianza')::numeric, 0))),
      texto = left(coalesce(datos->>'texto',''), 4096), envio = nullif(datos->>'envio','')::uuid,
      estado = case datos->>'accion' when 'nada' then 'descartada' when 'automatico' then coalesce(datos->>'estado','enviada') else 'nueva' end,
      resuelta = case when datos->>'accion' in ('nada','automatico') then now() end
    where mensaje_id = datos->>'mensaje_id' and accion = 'pendiente';
    get diagnostics v_n = row_count;
    return jsonb_build_object('actualizado', v_n = 1);

  when 'excluir' then
    insert into senal.agente_excluidos (numero_id, contacto) select w.numero_id, datos->>'contacto' from senal.whatsapp w where w.marca = datos->>'marca' on conflict do nothing;
    return '{"ok":true}'::jsonb;

  when 'leer_sugerencias' then                                    -- la app muestra «Sugerida» en la caja de respuesta
    select coalesce(jsonb_agg(to_jsonb(s) order by s.creada), '[]'::jsonb) into r
    from senal.sugerencias s where s.accion in ('sugerir','avisar') and s.estado = 'nueva' and s.creada > now() - interval '24 hours';
    return jsonb_build_object('sugerencias', r);

  when 'cerrar_sugerencia' then
    update senal.sugerencias set estado = datos->>'estado', resuelta = now() where mensaje_id = datos->>'mensaje_id' and estado = 'nueva';
    return '{"ok":true}'::jsonb;

  when 'limpiar' then                                             -- se borran con su mensaje (180 días) y, como máximo, a los 30 días
    delete from senal.sugerencias where creada < now() - interval '30 days';
    get diagnostics v_n = row_count;
    return jsonb_build_object('borrados', v_n);
  else raise exception 'acción desconocida: %', accion;
  end case;
end $$;
