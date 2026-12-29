-- NAVE Señal · agente de respuestas (OpenClaw). BORRADOR SIN APLICAR Y SIN PROBAR.
-- No se aplica hasta que Ángel apruebe el plan y el hilo de la app confirme que no choca con la caja de respuesta.
-- Todo nace APAGADO. Sigue el estilo de 03_mensajes.sql: una sola función con acciones, solo para service_role.

create table if not exists senal.agente_reglas (
  id int primary key default 1 check (id = 1),                  -- una sola fila
  encendido boolean not null default false,                      -- interruptor general
  umbral numeric not null default 0.9 check (umbral between 0.5 and 1),
  limite_por_hora int not null default 2 check (limite_por_hora between 0 and 5),
  houston_activo boolean not null default true,                   -- true = Houston atiende este número: el agente solo sugiere. Se apaga solo a mano, tras la prueba de la fase 3
  espera_segundos int not null default 120 check (espera_segundos between 0 and 600), -- espera antes de proponer, por si Houston o una persona contestan primero
  por_plantilla jsonb not null default '{}'::jsonb,              -- {"/info":"sugerir","/ubicacion":"automatico",...}; lo que falte es «apagado»
  actualizado timestamptz not null default now()
);
insert into senal.agente_reglas (id) values (1) on conflict do nothing;

create table if not exists senal.agente_excluidos (              -- personas a las que el agente nunca toca
  numero_id text not null, contacto text not null, desde timestamptz not null default now(),
  primary key (numero_id, contacto)
);

create table if not exists senal.sugerencias (
  mensaje_id text primary key references senal.mensajes(id) on delete cascade,  -- el mensaje del cliente que se contesta
  accion text not null check (accion in ('nada','sugerir','automatico','avisar')),
  razon text not null default '',
  plantilla text not null default '',
  intencion text not null default '',
  confianza numeric not null default 0,
  texto text not null default '',                                -- lo propuesto; con [campos] sin llenar si faltan datos
  envio uuid unique,                                             -- el mismo que usa preparar_envio: un reintento no envía dos veces
  estado text not null default 'nueva' check (estado in ('nueva','usada','editada','descartada','enviada','fallida')),
  creada timestamptz not null default now(),
  resuelta timestamptz
);
create index if not exists sugerencias_creada on senal.sugerencias (creada);
alter table senal.agente_reglas enable row level security;
alter table senal.agente_excluidos enable row level security;
alter table senal.sugerencias enable row level security;
grant all on senal.agente_reglas, senal.agente_excluidos, senal.sugerencias to service_role;

create or replace function public.senal_agente(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare r jsonb; v_n int;
begin
  case accion
  when 'reglas' then
    select to_jsonb(g) - 'id' - 'actualizado' into r from senal.agente_reglas g where id = 1;
    return r;

  when 'cambiar_reglas' then                                     -- lo usa la app (Ajustes, Agente); la nube valida los valores
    update senal.agente_reglas set
      encendido = coalesce((datos->>'encendido')::boolean, encendido),
      umbral = coalesce((datos->>'umbral')::numeric, umbral),
      limite_por_hora = coalesce((datos->>'limite_por_hora')::int, limite_por_hora),
      houston_activo = coalesce((datos->>'houston_activo')::boolean, houston_activo),
      espera_segundos = coalesce((datos->>'espera_segundos')::int, espera_segundos),
      por_plantilla = coalesce(datos->'por_plantilla', por_plantilla),
      actualizado = now() where id = 1;
    return '{"ok":true}'::jsonb;

  when 'pendientes' then
    -- Solo mensajes de los últimos 30 minutos, para que al encenderlo no conteste conversaciones viejas.
    select coalesce(jsonb_agg(x), '[]'::jsonb) into r from (
      select m.id as mensaje_id,
             -- Alias que no se puede revertir sin la sal (secreto «senal_agente_sal» del Vault). El puente nunca recibe el teléfono ni el identificador.
             left(encode(extensions.hmac(m.contacto, (select decrypted_secret from vault.decrypted_secrets where name = 'senal_agente_sal'), 'sha256'), 'hex'), 12) as alias,
             (jsonb_array_length(m.adjuntos) > 0) as adjuntos,
             (m.fecha > now() - interval '24 hours') as ventana_abierta,
             exists (select 1 from senal.agente_excluidos e where e.numero_id = m.numero_id and e.contacto = m.contacto) as bloqueado,
             (select count(*) from senal.sugerencias s join senal.mensajes sm on sm.id = s.mensaje_id
               where sm.numero_id = m.numero_id and sm.contacto = m.contacto and s.accion = 'automatico' and s.creada > now() - interval '1 hour') as autos_recientes,
             (select jsonb_agg(jsonb_build_object('autor', h.autor, 'texto', h.texto) order by h.fecha)
                from (select * from senal.mensajes h where h.numero_id = m.numero_id and h.contacto = m.contacto order by fecha desc limit 6) h) as mensajes
      from senal.mensajes m
      where m.autor = 'cliente' and m.fecha > now() - interval '30 minutes'
        and m.fecha < now() - make_interval(secs => (select espera_segundos from senal.agente_reglas where id = 1))
        and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)
        -- si alguien de NAVE ya contestó después (app o celular), no hace falta
        and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.autor in ('app','telefono') and o.fecha > m.fecha)
      order by m.fecha limit least(coalesce((datos->>'limite')::int, 10), 20)
    ) x;
    return jsonb_build_object('pendientes', r);

  when 'resultado' then
    insert into senal.sugerencias (mensaje_id, accion, razon, plantilla, intencion, confianza, texto, envio)
    values (datos->>'mensaje_id', datos->>'accion', left(coalesce(datos->>'razon',''), 200), left(coalesce(datos->>'plantilla',''), 30), left(coalesce(datos->>'intencion',''), 30),
            least(1, greatest(0, coalesce((datos->>'confianza')::numeric, 0))), left(coalesce(datos->>'texto',''), 4096), nullif(datos->>'envio','')::uuid)
    on conflict (mensaje_id) do nothing;
    get diagnostics v_n = row_count;
    -- Si es automático, aquí la función senal-mensajes llama al mismo camino de «whatsapp_responder» (ver CONTRATO.md).
    return jsonb_build_object('nuevo', v_n = 1);

  when 'excluir' then
    insert into senal.agente_excluidos (numero_id, contacto) select w.numero_id, datos->>'contacto' from senal.whatsapp w where w.marca = datos->>'marca' on conflict do nothing;
    return '{"ok":true}'::jsonb;

  when 'leer_sugerencias' then                                   -- la app muestra «Sugerida» en la caja de respuesta
    select coalesce(jsonb_agg(to_jsonb(s) order by s.creada), '[]'::jsonb) into r
    from senal.sugerencias s where s.accion in ('sugerir','avisar') and s.estado = 'nueva' and s.creada > now() - interval '24 hours';
    return jsonb_build_object('sugerencias', r);

  when 'cerrar_sugerencia' then
    update senal.sugerencias set estado = datos->>'estado', resuelta = now() where mensaje_id = datos->>'mensaje_id' and estado = 'nueva';
    return '{"ok":true}'::jsonb;

  when 'limpiar' then
    -- Las sugerencias se borran con su mensaje (on delete cascade, 180 días) y, como máximo, a los 30 días.
    delete from senal.sugerencias where creada < now() - interval '30 days';
    get diagnostics v_n = row_count;
    return jsonb_build_object('borrados', v_n);
  else raise exception 'acción desconocida: %', accion;
  end case;
end $$;
revoke all on function public.senal_agente(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_agente(text, jsonb) to service_role;
select cron.schedule('senal-agente-limpieza', '41 9 * * *', $$select public.senal_agente('limpiar')$$);
