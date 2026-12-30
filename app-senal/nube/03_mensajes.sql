-- NAVE Señal · mensajes de WhatsApp. Meta solo los entrega como avisos, por eso se guardan aquí hasta que la app los recoge.
-- Las conversaciones se borran a los 180 días.
create table if not exists senal.whatsapp (
  marca text primary key check (marca in ('cafe','systems')),
  numero_id text not null unique,
  cuenta_id text not null,
  numero text not null default '',
  nombre text not null default '',
  secreto uuid not null,
  actualizado timestamptz not null default now()
);

create table if not exists senal.mensajes (
  id text primary key,                         -- identificador de WhatsApp; «local:…» mientras se envía
  numero_id text not null,
  contacto text not null,                      -- identificador de la persona
  telefono text,
  nombre text,
  autor text not null check (autor in ('cliente','app','telefono','otro')),
  texto text not null default '',
  adjuntos jsonb not null default '[]'::jsonb,
  fecha timestamptz not null,
  estado text check (estado in ('enviando','enviado','entregado','leido','fallido')),
  error text,
  envio uuid unique,                           -- evita que un reintento de la app envíe dos veces
  cambio timestamptz not null default clock_timestamp()
);
create index if not exists mensajes_cambio on senal.mensajes (cambio);
create index if not exists mensajes_contacto on senal.mensajes (numero_id, contacto, fecha desc);
create index if not exists mensajes_telefono on senal.mensajes (numero_id, telefono) where telefono is not null;

alter table senal.whatsapp enable row level security;
alter table senal.mensajes enable row level security;
grant all on senal.whatsapp, senal.mensajes to service_role;

-- Guarda o actualiza un secreto por nombre.
create or replace function senal.guardar_secreto(nombre text, valor text, detalle text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v uuid;
begin
  select id into v from vault.secrets s where s.name = nombre;
  if v is null then return vault.create_secret(valor, nombre, detalle); end if;
  perform vault.update_secret(v, valor);
  return v;
end $$;
revoke all on function senal.guardar_secreto(text, text, text) from public, anon, authenticated;

create or replace function public.senal_mensajes(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  r jsonb; m jsonb; v_id uuid; v_n int := 0; v_contacto text; v_desde timestamptz; v_hasta timestamptz;
  orden constant text[] := array['enviando','enviado','entregado','leido'];
begin
  case accion
  when 'guardar_numero' then
    v_id := senal.guardar_secreto('senal_whatsapp_' || (datos->>'marca'), datos->>'token', 'Permiso de WhatsApp');
    if nullif(datos->>'secreto', '') is not null then perform senal.guardar_secreto('senal_app_secreto', datos->>'secreto', 'Clave secreta de la app de Meta'); end if;
    if not exists (select 1 from vault.secrets where name = 'senal_verificacion') then
      perform vault.create_secret(encode(extensions.gen_random_bytes(18), 'hex'), 'senal_verificacion', 'Palabra que Meta repite al verificar el aviso');
    end if;
    with q as (delete from senal.whatsapp where numero_id = datos->>'numero_id' and marca <> datos->>'marca' returning secreto)
    delete from vault.secrets where id in (select secreto from q);
    insert into senal.whatsapp (marca, numero_id, cuenta_id, numero, nombre, secreto)
    values (datos->>'marca', datos->>'numero_id', datos->>'cuenta_id', coalesce(datos->>'numero',''), coalesce(datos->>'nombre',''), v_id)
    on conflict (marca) do update set numero_id = excluded.numero_id, cuenta_id = excluded.cuenta_id, numero = excluded.numero, nombre = excluded.nombre, secreto = excluded.secreto, actualizado = now();
    return jsonb_build_object('ok', true,
      'verificacion', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_verificacion'),
      'con_clave', exists (select 1 from vault.secrets where name = 'senal_app_secreto'));

  when 'quitar_numero' then
    delete from senal.whatsapp where marca = datos->>'marca' returning secreto into v_id;
    if v_id is not null then delete from vault.secrets where id = v_id; end if;
    -- Sin ningún número, la clave de la app deja de hacer falta en la nube.
    if not exists (select 1 from senal.whatsapp) then delete from vault.secrets where name = 'senal_app_secreto'; end if;
    return '{"ok":true}'::jsonb;

  when 'numero' then
    select jsonb_build_object('numero_id', w.numero_id, 'cuenta_id', w.cuenta_id, 'token', s.decrypted_secret) into r
    from senal.whatsapp w join vault.decrypted_secrets s on s.id = w.secreto where w.marca = datos->>'marca';
    return coalesce(r, 'null'::jsonb);

  when 'situacion' then
    return jsonb_build_object(
      'numeros', coalesce((select jsonb_agg(jsonb_build_object('marca', marca, 'numero', numero)) from senal.whatsapp), '[]'::jsonb),
      'verificacion', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_verificacion'),
      'con_clave', exists (select 1 from vault.secrets where name = 'senal_app_secreto'),
      'ultimo', (select max(cambio) from senal.mensajes where autor <> 'app'));

  when 'claves' then
    return jsonb_build_object(
      'secreto', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_app_secreto'),
      'verificacion', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_verificacion'));

  when 'recibir' then
    for m in select * from jsonb_array_elements(coalesce(datos->'mensajes', '[]'::jsonb)) loop
      -- Solo números de NAVE.
      continue when not exists (select 1 from senal.whatsapp where numero_id = m->>'numero_id');
      -- La misma persona puede llegar con teléfono, con identificador o con ambos.
      v_contacto := null;
      select contacto into v_contacto from senal.mensajes
      where numero_id = m->>'numero_id' and (contacto = m->>'contacto' or (m->>'telefono' is not null and telefono = m->>'telefono')) order by fecha desc limit 1;
      insert into senal.mensajes (id, numero_id, contacto, telefono, nombre, autor, texto, adjuntos, fecha, estado)
      values (m->>'id', m->>'numero_id', coalesce(v_contacto, m->>'contacto'), m->>'telefono', m->>'nombre', m->>'autor', coalesce(m->>'texto',''),
              coalesce(m->'adjuntos','[]'::jsonb), (m->>'fecha')::timestamptz, m->>'estado')
      -- A veces Meta avisa primero que el mensaje no está disponible y enseguida lo manda completo, con el mismo identificador: el completo reemplaza al vacío.
      on conflict (id) do update set texto = excluded.texto, adjuntos = excluded.adjuntos, nombre = coalesce(excluded.nombre, mensajes.nombre), cambio = clock_timestamp()
        where mensajes.texto = '' and mensajes.adjuntos->0->>'clase' = 'otro' and (excluded.texto <> '' or coalesce(excluded.adjuntos->0->>'clase', 'otro') <> 'otro');
      if found then v_n := v_n + 1; end if;
    end loop;
    for m in select * from jsonb_array_elements(coalesce(datos->'cambios', '[]'::jsonb)) loop
      update senal.mensajes set texto = coalesce(m->>'texto', texto), adjuntos = case when (m->>'retirado')::boolean then '[]'::jsonb else adjuntos end, cambio = clock_timestamp()
      where id = m->>'id';
    end loop;
    return jsonb_build_object('nuevos', v_n);

  when 'estados' then
    -- Un estado nunca retrocede. Los que no se encuentran se devuelven para intentarlo una vez más.
    for m in select * from jsonb_array_elements(coalesce(datos->'estados', '[]'::jsonb)) loop
      update senal.mensajes set estado = m->>'estado', error = coalesce(m->>'error', error), cambio = clock_timestamp()
      where id = m->>'id' and (m->>'estado' = 'fallido' or coalesce(array_position(orden, m->>'estado'), 0) > coalesce(array_position(orden, estado), 0));
      if not found and not exists (select 1 from senal.mensajes where id = m->>'id') then r := coalesce(r, '[]'::jsonb) || jsonb_build_array(m); end if;
    end loop;
    return jsonb_build_object('faltan', coalesce(r, '[]'::jsonb));

  when 'leer' then
    -- Se entrega con dos minutos de traslape para que nada se pierda entre dos lecturas.
    v_desde := coalesce((datos->>'desde')::timestamptz, now() - interval '180 days');
    select jsonb_agg(jsonb_build_object('id', x.id, 'marca', x.marca, 'contacto', x.contacto, 'telefono', x.telefono, 'nombre', x.nombre, 'autor', x.autor, 'texto', x.texto,
             'adjuntos', x.adjuntos, 'fecha', x.fecha, 'estado', x.estado, 'error', x.error, 'envio', x.envio) order by x.cambio), max(x.cambio), count(*)
      into r, v_hasta, v_n
    from (select t.*, w.marca from senal.mensajes t join senal.whatsapp w using (numero_id) where t.cambio > v_desde order by t.cambio limit 500) x;
    return jsonb_build_object('mensajes', coalesce(r, '[]'::jsonb), 'mas', v_n = 500,
      'hasta', case when v_n = 500 then v_hasta else greatest(v_desde, now() - interval '2 minutes') end);

  when 'preparar_envio' then
    insert into senal.mensajes (id, numero_id, contacto, telefono, autor, texto, adjuntos, fecha, estado, envio)
    select 'local:' || (datos->>'envio'), w.numero_id, datos->>'contacto', (select telefono from senal.mensajes t where t.numero_id = w.numero_id and t.contacto = datos->>'contacto' and t.telefono is not null order by fecha desc limit 1),
           'app', datos->>'texto', coalesce(datos->'adjuntos', '[]'::jsonb), now(), 'enviando', (datos->>'envio')::uuid
    from senal.whatsapp w where w.marca = datos->>'marca'
    on conflict (envio) do nothing;
    get diagnostics v_n = row_count;
    select jsonb_build_object('nuevo', v_n = 1, 'id', id, 'telefono', telefono, 'contacto', contacto, 'estado', estado, 'error', error, 'adjuntos', adjuntos) into r from senal.mensajes where envio = (datos->>'envio')::uuid;
    return coalesce(r, 'null'::jsonb);

  when 'cerrar_envio' then
    -- Si el eco del mensaje llegó antes que esta confirmación, queda solo la versión de la app.
    delete from senal.mensajes where id = datos->>'id' and envio is null;
    update senal.mensajes set id = coalesce(datos->>'id', id), estado = datos->>'estado', error = datos->>'error', adjuntos = coalesce(datos->'adjuntos', adjuntos), cambio = clock_timestamp()
    where envio = (datos->>'envio')::uuid and estado = 'enviando';
    return '{"ok":true}'::jsonb;

  when 'borrar' then
    -- Borra a una persona por completo, con el mismo criterio con que se reconoce al recibir.
    delete from senal.mensajes b using senal.whatsapp w where w.marca = datos->>'marca' and b.numero_id = w.numero_id
      and (b.contacto = datos->>'contacto' or b.telefono in (select telefono from senal.mensajes where numero_id = w.numero_id and contacto = datos->>'contacto' and telefono is not null));
    get diagnostics v_n = row_count;
    return jsonb_build_object('borrados', v_n);

  when 'limpiar' then
    delete from senal.mensajes where fecha < now() - interval '180 days';
    get diagnostics v_n = row_count;
    return jsonb_build_object('borrados', v_n);
  else
    raise exception 'acción desconocida: %', accion;
  end case;
end $$;
revoke all on function public.senal_mensajes(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_mensajes(text, jsonb) to service_role;

-- Limpieza diaria de lo que ya cumplió el plazo.
select cron.schedule('senal-mensajes-limpieza', '37 9 * * *', $$select public.senal_mensajes('limpiar')$$);
