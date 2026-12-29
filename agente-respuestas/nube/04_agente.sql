-- NAVE Señal · agente de respuestas (OpenAI, desde la nube de Señal). BORRADOR SIN APLICAR Y SIN PROBAR EN UNA BASE REAL.
-- No se aplica hasta que Ángel lo apruebe y la política nueva esté publicada. Todo nace APAGADO.
-- Mismo estilo que 03_mensajes.sql: una función con acciones, solo para service_role.

create table if not exists senal.agente_reglas (
  id int primary key default 1 check (id = 1),                   -- una sola fila
  encendido boolean not null default false,                       -- interruptor general
  politica_publicada boolean not null default false,              -- candado: sin «true» no se procesa ninguna conversación real
  houston_activo boolean not null default true,                   -- true = Houston atiende este número: el agente solo sugiere
  espera_segundos int not null default 120 check (espera_segundos between 0 and 600),
  umbral numeric not null default 0.9 check (umbral between 0.5 and 1),
  limite_por_hora int not null default 2 check (limite_por_hora between 0 and 5),
  por_plantilla jsonb not null default '{}'::jsonb,               -- {"/info":"sugerir","/ubicacion":"automatico"}; lo que falte es «apagado»
  corte timestamptz not null default '2026-12-29 17:55:00+00',    -- la política nueva se publicó a esta hora: solo se usan mensajes de después, también como contexto
  token_prueba text,                                              -- solo para pruebas con mensajes inventados; nulo = modo prueba cerrado
  auto_desde timestamptz,                                         -- lo automático solo vale para personas cuyo primer mensaje llegó después de esta hora (nulo = nadie)
  funcion_url text not null default '',                           -- https://<proyecto>.supabase.co/functions/v1/senal-agente
  actualizado timestamptz not null default now()
);
insert into senal.agente_reglas (id) values (1) on conflict do nothing;

create table if not exists senal.agente_plantillas (              -- las respuestas aprobadas; se cargan con 05_plantillas.sql
  comando text primary key check (comando ~ '^/[a-z]+$'), texto text not null
);
create table if not exists senal.agente_excluidos (               -- personas a las que el agente nunca toca
  numero_id text not null, contacto text not null, desde timestamptz not null default now(), primary key (numero_id, contacto)
);
create table if not exists senal.sugerencias (
  mensaje_id text primary key references senal.mensajes(id) on delete cascade,   -- el mensaje del cliente que se contesta
  accion text not null check (accion in ('pendiente','nada','sugerir','automatico','avisar')),
  razon text not null default '',
  plantilla text not null default '',
  intencion text not null default '',
  confianza numeric not null default 0,
  texto text not null default '',                                 -- lo propuesto; con [campos] sin llenar si faltan datos
  envio uuid unique,                                              -- el mismo que usa preparar_envio: un reintento no envía dos veces
  estado text not null default 'procesando' check (estado in ('procesando','nueva','usada','editada','descartada','enviada','fallida')),
  creada timestamptz not null default now(),
  resuelta timestamptz
);
create index if not exists sugerencias_creada on senal.sugerencias (creada);
alter table senal.agente_reglas enable row level security;
alter table senal.agente_plantillas enable row level security;
alter table senal.agente_excluidos enable row level security;
alter table senal.sugerencias enable row level security;
grant all on senal.agente_reglas, senal.agente_plantillas, senal.agente_excluidos, senal.sugerencias to service_role;

create or replace function public.senal_agente(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column   -- el parámetro «accion» choca con la columna senal.sugerencias.accion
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
revoke all on function public.senal_agente(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_agente(text, jsonb) to service_role;

-- Cada minuto avisa a la función, pero SOLO si el agente está encendido, la política está publicada y hay dirección. Requiere pg_net (verificar que exista).
select cron.schedule('senal-agente-ciclo', '* * * * *', $$
  select net.http_post(url := funcion_url, body := '{}'::jsonb) from senal.agente_reglas where id = 1 and encendido and politica_publicada and funcion_url <> ''
$$);
select cron.schedule('senal-agente-limpieza', '41 9 * * *', $$select public.senal_agente('limpiar')$$);
