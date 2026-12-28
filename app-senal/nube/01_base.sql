-- NAVE Señal · base del servicio en la nube
-- Nadie entra a estas tablas con las llaves públicas: solo la función `senal`.

create extension if not exists pg_cron;
create extension if not exists pg_net;
create extension if not exists supabase_vault;

create schema if not exists senal;
revoke all on schema senal from public, anon, authenticated;
grant usage on schema senal to service_role;

create table if not exists senal.dispositivos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  huella text not null unique,              -- SHA-256 de la llave; la llave nunca se guarda
  creado timestamptz not null default now(),
  visto timestamptz
);

create table if not exists senal.cuentas (
  marca text primary key check (marca in ('cafe','systems')),
  pagina_id text not null,
  instagram_id text,
  secreto uuid not null,                    -- apunta al permiso cifrado en Vault
  actualizado timestamptz not null default now()
);

create table if not exists senal.trabajos (
  id uuid primary key,
  marca text not null check (marca in ('cafe','systems')),
  publicar_el timestamptz not null,
  paquete jsonb not null,
  estado text not null default 'programado' check (estado in ('programado','en_proceso','publicado','fallido','cancelado')),
  ensayo boolean not null default false,
  progreso jsonb not null default '{}'::jsonb,
  revision int not null default 0,          -- cambia al mover o reprogramar; frena a quien trabajaba con la versión anterior
  ids_remotos text[] not null default '{}',
  enlace text,
  error text,
  nota text,
  intentos int not null default 0,
  proximo timestamptz,
  tomado_hasta timestamptz,
  publicado_el timestamptz,
  creado timestamptz not null default now()
);
create index if not exists trabajos_por_salir on senal.trabajos (publicar_el) where estado in ('programado','en_proceso');

create table if not exists senal.latido (uno boolean primary key default true check (uno), el timestamptz);
insert into senal.latido (uno, el) values (true, null) on conflict do nothing;

alter table senal.dispositivos enable row level security;
alter table senal.cuentas enable row level security;
alter table senal.trabajos enable row level security;
alter table senal.latido enable row level security;
grant all on all tables in schema senal to service_role;

-- Una sola puerta para la función: todas las operaciones pasan por aquí y solo service_role puede llamarla.
create or replace function public.senal_operar(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  r jsonb; v_id uuid; v_viejo uuid; v_n int;
begin
  case accion
  when 'dispositivo_valido' then
    update senal.dispositivos set visto = now() where huella = datos->>'huella' returning id into v_id;
    return jsonb_build_object('valido', v_id is not null, 'hay', exists(select 1 from senal.dispositivos));

  when 'vincular' then
    -- La primera Mac se vincula sola. Para sumar otra, la función exige la llave de una ya vinculada.
    lock table senal.dispositivos in exclusive mode;
    if exists(select 1 from senal.dispositivos) and not coalesce((datos->>'autorizado')::boolean, false) then
      return jsonb_build_object('ok', false);
    end if;
    insert into senal.dispositivos (nombre, huella) values (left(datos->>'nombre', 80), datos->>'huella') on conflict (huella) do nothing;
    return jsonb_build_object('ok', true);

  when 'estado' then
    return jsonb_build_object('hora', now(),
      'en_cola', (select count(*) from senal.trabajos where estado in ('programado','en_proceso')),
      'cuentas', coalesce((select jsonb_agg(marca) from senal.cuentas), '[]'::jsonb),
      'ultimo_latido', (select el from senal.latido));

  when 'guardar_cuenta' then
    select secreto into v_viejo from senal.cuentas where marca = datos->>'marca';
    if v_viejo is null then
      v_id := vault.create_secret(datos->>'token', 'senal_meta_' || (datos->>'marca'), 'Permiso de publicación de Meta');
    else
      perform vault.update_secret(v_viejo, datos->>'token'); v_id := v_viejo;
    end if;
    insert into senal.cuentas (marca, pagina_id, instagram_id, secreto) values (datos->>'marca', datos->>'pagina_id', nullif(datos->>'instagram_id',''), v_id)
    on conflict (marca) do update set pagina_id = excluded.pagina_id, instagram_id = excluded.instagram_id, secreto = excluded.secreto, actualizado = now();
    return '{"ok":true}'::jsonb;

  when 'quitar_cuenta' then
    delete from senal.cuentas where marca = datos->>'marca' returning secreto into v_viejo;
    if v_viejo is not null then delete from vault.secrets where id = v_viejo; end if;
    return '{"ok":true}'::jsonb;

  when 'cuenta' then
    select jsonb_build_object('pagina_id', c.pagina_id, 'instagram_id', c.instagram_id, 'token', s.decrypted_secret) into r
    from senal.cuentas c join vault.decrypted_secrets s on s.id = c.secreto where c.marca = datos->>'marca';
    return coalesce(r, 'null'::jsonb);

  when 'programar' then
    insert into senal.trabajos (id, marca, publicar_el, paquete, ensayo)
    values ((datos->>'id')::uuid, datos->>'marca', (datos->>'publicar_el')::timestamptz, datos->'paquete', coalesce((datos->>'ensayo')::boolean, false))
    on conflict (id) do update set marca = excluded.marca, publicar_el = excluded.publicar_el, paquete = excluded.paquete, ensayo = excluded.ensayo,
      revision = senal.trabajos.revision + 1, estado = 'programado', progreso = '{}'::jsonb, error = null, nota = null, intentos = 0, proximo = null, tomado_hasta = null, ids_remotos = '{}'
      where senal.trabajos.estado in ('programado','fallido','cancelado');
    get diagnostics v_n = row_count;
    return jsonb_build_object('ok', v_n = 1);

  when 'mover' then
    update senal.trabajos set publicar_el = (datos->>'publicar_el')::timestamptz, progreso = '{}'::jsonb, estado = 'programado',
      revision = revision + 1, proximo = null, tomado_hasta = null, intentos = 0, error = null
    where id = (datos->>'id')::uuid and estado in ('programado','en_proceso')
      and not coalesce((progreso->>'publicando')::boolean, false) and coalesce(jsonb_array_length(progreso->'hechas'), 0) = 0;
    get diagnostics v_n = row_count;
    return jsonb_build_object('ok', v_n = 1);

  when 'cancelar' then
    -- Se puede cancelar hasta el último segundo, mientras no haya empezado a salir.
    update senal.trabajos set estado = 'cancelado', revision = revision + 1
    where id = (datos->>'id')::uuid and (estado in ('programado','fallido') or (estado = 'en_proceso'
      and not coalesce((progreso->>'publicando')::boolean, false) and coalesce(jsonb_array_length(progreso->'hechas'), 0) = 0))
    returning paquete into r;
    return jsonb_build_object('ok', r is not null, 'paquete', r);

  when 'reintentar' then
    update senal.trabajos set estado = 'en_proceso', error = null, intentos = 0, proximo = now(), tomado_hasta = null,
      -- En Facebook, reintentar a mano significa que ya se revisó que no había salido.
      progreso = case when paquete->>'red' = 'facebook' then progreso - 'publicando' else progreso end where id = (datos->>'id')::uuid and estado = 'fallido';
    get diagnostics v_n = row_count;
    return jsonb_build_object('ok', v_n = 1);

  when 'consultar' then
    select coalesce(jsonb_agg(jsonb_build_object('id', id, 'estado', estado, 'ids_remotos', to_jsonb(ids_remotos), 'enlace', enlace, 'error', error,
      'nota', nota, 'intentos', intentos, 'publicado_el', publicado_el)), '[]'::jsonb) into r
    from senal.trabajos where id in (select jsonb_array_elements_text(datos->'ids')::uuid);
    return jsonb_build_object('trabajos', r);

  when 'tomar' then
    -- Reserva los trabajos que tocan. Los de Instagram se preparan 8 minutos antes para salir en punto.
    with t as (
      select id from senal.trabajos
      where estado in ('programado','en_proceso') and publicar_el <= now() + interval '8 minutes'
        and (proximo is null or proximo <= now()) and (tomado_hasta is null or tomado_hasta < now())
      order by publicar_el limit 5 for update skip locked),
    u as (update senal.trabajos j set tomado_hasta = now() + interval '160 seconds' from t where j.id = t.id returning j.*)
    select coalesce(jsonb_agg(to_jsonb(u) order by u.publicar_el), '[]'::jsonb) into r from u;
    return r;

  when 'anotar' then
    update senal.trabajos set
      estado = coalesce(datos->>'estado', estado),
      progreso = coalesce(datos->'progreso', progreso),
      ids_remotos = case when datos ? 'ids_remotos' then array(select jsonb_array_elements_text(datos->'ids_remotos')) else ids_remotos end,
      enlace = coalesce(datos->>'enlace', enlace),
      error = case when datos ? 'error' then datos->>'error' else error end,
      nota = coalesce(datos->>'nota', nota),
      intentos = coalesce((datos->>'intentos')::int, intentos),
      proximo = case when datos ? 'proximo' then (datos->>'proximo')::timestamptz else proximo end,
      tomado_hasta = case when coalesce((datos->>'soltar')::boolean, false) then null else tomado_hasta end,
      publicado_el = coalesce((datos->>'publicado_el')::timestamptz, publicado_el)
    where id = (datos->>'id')::uuid and revision = (datos->>'revision')::int and estado <> 'cancelado';
    get diagnostics v_n = row_count;
    return jsonb_build_object('sigue', v_n = 1);

  when 'llave_reloj' then
    return jsonb_build_object('valida', exists(select 1 from vault.decrypted_secrets where name = 'senal_reloj' and decrypted_secret = datos->>'llave'));

  when 'viejos' then
    -- Borra el historial de más de 60 días y señala los archivos que ya no usa ningún trabajo pendiente.
    delete from senal.trabajos where estado in ('publicado','cancelado','fallido') and coalesce(publicado_el, publicar_el) < now() - interval '60 days';
    select coalesce(jsonb_agg(o.name), '[]'::jsonb) into r from (
      select name from storage.objects where bucket_id = 'senal' and created_at < now() - interval '1 day' and not exists (
        select 1 from senal.trabajos t, jsonb_array_elements(t.paquete->'archivos') a
        where (t.estado in ('programado','en_proceso') or (t.estado = 'fallido' and t.publicar_el > now() - interval '7 days'))
          and storage.objects.name in (a->>'ruta', a->>'portada')) limit 200) o;
    return jsonb_build_object('objetos', r);
  else
    raise exception 'acción desconocida: %', accion;
  end case;
end $$;
revoke all on function public.senal_operar(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_operar(text, jsonb) to service_role;

-- Espacio privado para las fotos y videos programados.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('senal', 'senal', false, 50000000, array['image/jpeg','video/mp4'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
