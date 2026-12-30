-- BORRADOR, SIN APLICAR (rama claude/senal-facebook-instagram). Mensajes directos de Facebook e Instagram para el agente.
-- No toca senal_mensajes ni senal_agente: la app de la Mac solo ve filas de senal.whatsapp, así que estas filas no se duplican allá.
-- Todo queda detrás de senal.agente_reglas.redes_activas (apagado). Aplicar solo con la política v6 publicada.
alter table senal.mensajes add column if not exists canal text not null default 'whatsapp' check (canal in ('whatsapp','facebook','instagram'));
alter table senal.agente_reglas add column if not exists redes_activas boolean not null default false;

create or replace function public.senal_redes(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare m jsonb; v_n int := 0; v_marca text; v_cuenta text; r jsonb;
begin
  if not coalesce((select redes_activas from senal.agente_reglas where id = 1), false) then return jsonb_build_object('ok', false, 'motivo', 'apagado'); end if;
  case accion
  when 'recibir' then
    for m in select * from jsonb_array_elements(coalesce(datos->'mensajes', '[]'::jsonb)) loop
      -- Solo cuentas que NAVE vinculó: Facebook por la Página, Instagram por su cuenta.
      continue when not exists (select 1 from senal.cuentas c where (m->>'canal' = 'facebook' and c.pagina_id = m->>'cuenta_id') or (m->>'canal' = 'instagram' and c.instagram_id = m->>'cuenta_id'));
      insert into senal.mensajes (id, numero_id, canal, contacto, telefono, nombre, autor, texto, adjuntos, fecha, estado)
      values (m->>'id', m->>'cuenta_id', m->>'canal', m->>'contacto', null, null, m->>'autor', coalesce(m->>'texto',''), coalesce(m->'adjuntos','[]'::jsonb), (m->>'fecha')::timestamptz, m->>'estado')
      on conflict (id) do nothing;
      if found then v_n := v_n + 1; end if;
    end loop;
    return jsonb_build_object('ok', true, 'nuevos', v_n);

  when 'numero' then   -- cuenta y permiso para responder por un canal
    select jsonb_build_object('cuenta_id', case when datos->>'canal' = 'instagram' then c.instagram_id else c.pagina_id end, 'pagina_id', c.pagina_id, 'token', s.decrypted_secret) into r
    from senal.cuentas c join vault.decrypted_secrets s on s.id = c.secreto where c.marca = datos->>'marca' and (datos->>'canal' <> 'instagram' or c.instagram_id is not null);
    return coalesce(r, 'null'::jsonb);

  when 'preparar_envio' then
    select case when datos->>'canal' = 'instagram' then c.instagram_id else c.pagina_id end into v_cuenta from senal.cuentas c where c.marca = datos->>'marca';
    if v_cuenta is null then return 'null'::jsonb; end if;
    insert into senal.mensajes (id, numero_id, canal, contacto, autor, texto, adjuntos, fecha, estado, envio)
    values ('local:' || (datos->>'envio'), v_cuenta, datos->>'canal', datos->>'contacto', 'app', datos->>'texto', '[]'::jsonb, now(), 'enviando', (datos->>'envio')::uuid)
    on conflict (envio) do nothing;
    get diagnostics v_n = row_count;
    select jsonb_build_object('nuevo', v_n = 1, 'id', id, 'contacto', contacto, 'estado', estado, 'error', error) into r from senal.mensajes where envio = (datos->>'envio')::uuid;
    return coalesce(r, 'null'::jsonb);

  when 'cerrar_envio' then
    delete from senal.mensajes where id = datos->>'id' and envio is null;
    update senal.mensajes set id = coalesce(datos->>'id', id), estado = datos->>'estado', error = datos->>'error', cambio = clock_timestamp()
    where envio = (datos->>'envio')::uuid and estado = 'enviando';
    return '{"ok":true}'::jsonb;
  else raise exception 'acción desconocida: %', accion;
  end case;
end $f$;
revoke all on function public.senal_redes(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_redes(text, jsonb) to service_role;
