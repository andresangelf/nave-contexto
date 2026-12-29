-- 29 dic 2026: lo que faltaba en la base para el recorrido completo de reserva.
-- Las tablas senal.agente_envios y senal.reserva_avance y la función public.senal_avance ya estaban aplicadas; aquí quedan por primera vez en el repo.
-- 1) Las fotos del agente no ocupan los 6 mensajes que ve el modelo ni tapan una respuesta rápida del cliente.
-- 2) El registro de envíos se borra a los 181 días (los mensajes, a los 180).
-- APLICADO el 29 dic 2026 (migración agente_memoria_y_fotos).
-- No borra ni cambia mensajes, reservas ni reglas. Se puede correr dos veces.
create table if not exists senal.agente_envios (envio text primary key, creada timestamptz not null default now());
alter table senal.agente_envios add column if not exists foto boolean not null default false;
create table if not exists senal.reserva_avance (
  numero_id text not null, contacto text not null, campos jsonb not null default '{}'::jsonb, ultima jsonb,
  dui_intentos int not null default 0, hecha boolean not null default false, actualizado timestamptz not null default now(),
  primary key (numero_id, contacto)
);
alter table senal.agente_envios enable row level security;
alter table senal.reserva_avance enable row level security;

create or replace function public.senal_avance(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  if accion = 'leer' then
    select * into r from senal.reserva_avance where numero_id = datos->>'numero_id' and contacto = datos->>'contacto' and actualizado > now() - interval '6 hours';
    if not found then return jsonb_build_object('existe', false); end if;
    return jsonb_build_object('existe', true, 'campos', r.campos, 'ultima', r.ultima, 'dui_intentos', r.dui_intentos, 'hecha', r.hecha);
  elsif accion = 'guardar' then
    insert into senal.reserva_avance (numero_id, contacto, campos, ultima, dui_intentos, hecha, actualizado)
    values (datos->>'numero_id', datos->>'contacto', coalesce(datos->'campos','{}'::jsonb), datos->'ultima', coalesce((datos->>'dui_intentos')::int,0), coalesce((datos->>'hecha')::boolean,false), now())
    on conflict (numero_id, contacto) do update set campos = excluded.campos, ultima = excluded.ultima, dui_intentos = excluded.dui_intentos, hecha = excluded.hecha, actualizado = now();
    return jsonb_build_object('ok', true);
  elsif accion = 'envio_agente' then
    insert into senal.agente_envios (envio, foto) values (datos->>'envio', coalesce((datos->>'foto')::boolean, false)) on conflict do nothing;
    return jsonb_build_object('ok', true);
  elsif accion = 'borrar' then
    delete from senal.reserva_avance where numero_id = datos->>'numero_id' and contacto = datos->>'contacto';
    return jsonb_build_object('ok', true);
  end if;
  return jsonb_build_object('ok', false, 'motivo', 'accion desconocida');
end $$;
revoke all on function public.senal_avance(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_avance(text, jsonb) to service_role;

-- Cambia solo unos trozos de la función que está en la base. Si alguno no aparece exactamente una vez, se detiene sin cambiar nada.
do $do$
declare
  f text := pg_get_functiondef('public.senal_agente(text,jsonb)'::regprocedure);
  cambios text[][] := array[
    [$a$o.contacto = m.contacto and o.fecha > m.fecha)$a$,
     $b$o.contacto = m.contacto and o.fecha > m.fecha
                           and not exists (select 1 from senal.agente_envios ae where ae.envio = o.envio::text and ae.foto))$b$],
    [$a$h.fecha >= (select corte from senal.agente_reglas where id = 1) order by h.fecha desc limit 12)$a$,
     $b$h.fecha >= (select corte from senal.agente_reglas where id = 1)
                               and not exists (select 1 from senal.agente_envios ae where ae.envio = h.envio::text and ae.foto) order by h.fecha desc limit 12)$b$],
    [$a$delete from senal.sugerencias where creada < now() - interval '30 days';$a$,
     $b$delete from senal.agente_envios where creada < now() - interval '181 days';
    delete from senal.sugerencias where creada < now() - interval '30 days';$b$]
  ];
  i int; n int;
begin
  if position('ae.foto' in f) > 0 then raise notice 'senal_agente ya estaba al día'; return; end if;
  for i in 1 .. array_length(cambios, 1) loop
    n := (length(f) - length(replace(f, cambios[i][1], ''))) / length(cambios[i][1]);
    if n <> 1 then raise exception 'El trozo % aparece % veces: revisar la función antes de aplicar', i, n; end if;
    f := replace(f, cambios[i][1], cambios[i][2]);
  end loop;
  -- Lo que envió el agente no lo escribió una persona. La función del repo (07) no lo tenía; la de producción sí.
  f := replace(f, 's2.envio is not null and s2.envio = x.envio)', 's2.envio is not null and (s2.envio = x.envio or x.envio::text in (select ae.envio from senal.agente_envios ae)))');
  execute f;
end $do$;

create or replace function public.senal_agente_vigente(mid text) returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from senal.mensajes m where m.id = mid
    and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha
      and not exists (select 1 from senal.agente_envios ae where ae.envio = o.envio::text and ae.foto)));
$$;
revoke all on function public.senal_agente_vigente(text) from public, anon, authenticated;
grant execute on function public.senal_agente_vigente(text) to service_role;

-- El reloj de 15 segundos usa el mismo criterio.
select cron.schedule('senal-agente-ciclo', '15 seconds', $$
  select net.http_post(url := r.funcion_url, body := '{}'::jsonb)
  from senal.agente_reglas r
  where r.id = 1 and r.encendido and r.politica_publicada and r.funcion_url <> ''
    and exists (select 1 from senal.mensajes m
                where m.autor = 'cliente' and m.fecha > now() - interval '30 minutes'
                  and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)
                  and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha
                    and not exists (select 1 from senal.agente_envios ae where ae.envio = o.envio::text and ae.foto)))
$$);
