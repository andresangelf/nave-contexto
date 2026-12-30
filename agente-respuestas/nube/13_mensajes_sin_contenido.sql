-- PENDIENTE DE APLICAR en Supabase al 29 dic 2026, 6:55 p. m.
-- 29 dic 2026: mensajes que WhatsApp avisa primero sin contenido y manda completos un momento después, con el mismo identificador.
-- Antes la segunda copia se descartaba por repetida y el chat se quedaba en «WhatsApp no le pasó este mensaje a la app».
-- 1) Si lo guardado no traía contenido y la copia sí, se completa el mensaje y el agente lo vuelve a mirar.
-- 2) senal.agente_retomar: mensajes de las últimas 23 horas que una persona le devuelve al agente aunque pasaran los 30 minutos.
-- Se puede correr dos veces. Si un trozo no aparece exactamente una vez, se detiene sin cambiar nada.
create table if not exists senal.agente_retomar (
  mensaje_id text primary key references senal.mensajes (id) on delete cascade on update cascade, creada timestamptz not null default now());
alter table senal.agente_retomar enable row level security;

do $do$
declare
  f text; n int; viejo text; nuevo text;
begin
  f := pg_get_functiondef('public.senal_mensajes(text,jsonb)'::regprocedure);
  if position('llegó completo después' in f) = 0 then
    viejo := $a$      on conflict (id) do nothing;
      if found then v_n := v_n + 1; end if;$a$;
    nuevo := $b$      on conflict (id) do nothing;
      if found then v_n := v_n + 1; continue; end if;
      -- El primer aviso no traía contenido y el mensaje llegó completo después: se completa el que ya estaba.
      continue when coalesce(m->>'texto','') = '' and not exists (select 1 from jsonb_array_elements(coalesce(m->'adjuntos','[]'::jsonb)) q where q->>'clase' <> 'otro');
      update senal.mensajes set texto = coalesce(m->>'texto',''), adjuntos = coalesce(m->'adjuntos','[]'::jsonb), nombre = coalesce(nombre, m->>'nombre'), cambio = clock_timestamp()
      where id = m->>'id' and texto = '' and jsonb_array_length(adjuntos) > 0 and not exists (select 1 from jsonb_array_elements(adjuntos) q where q->>'clase' <> 'otro');
      if found then v_n := v_n + 1; delete from senal.sugerencias sg where sg.mensaje_id = m->>'id' and sg.accion = 'avisar' and sg.estado = 'nueva'; end if;$b$;
    n := (length(f) - length(replace(f, viejo, ''))) / length(viejo);
    if n <> 1 then raise exception 'senal_mensajes: el trozo aparece % veces', n; end if;
    execute replace(f, viejo, nuevo);
  end if;

  f := pg_get_functiondef('public.senal_agente(text,jsonb)'::regprocedure);
  if position('agente_retomar' in f) = 0 then
    viejo := $a$and m.fecha > now() - interval '30 minutes'$a$;
    nuevo := $b$and (m.fecha > now() - interval '30 minutes' or (m.fecha > now() - interval '23 hours' and m.id in (select rt.mensaje_id from senal.agente_retomar rt)))$b$;
    n := (length(f) - length(replace(f, viejo, ''))) / length(viejo);
    if n <> 1 then raise exception 'senal_agente: el trozo aparece % veces', n; end if;
    execute replace(f, viejo, nuevo);
  end if;
end $do$;

select cron.schedule('senal-agente-ciclo', '15 seconds', $$
  select net.http_post(url := r.funcion_url, body := '{}'::jsonb)
  from senal.agente_reglas r
  where r.id = 1 and r.encendido and r.politica_publicada and r.funcion_url <> ''
    and exists (select 1 from senal.mensajes m
                where m.autor = 'cliente'
                  and (m.fecha > now() - interval '30 minutes' or (m.fecha > now() - interval '23 hours' and m.id in (select rt.mensaje_id from senal.agente_retomar rt)))
                  and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)
                  and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha
                    and not exists (select 1 from senal.agente_envios ae where ae.envio = o.envio::text and ae.foto)))
$$);
