-- Las funciones del agente y la tabla de reservas tal como están en Supabase el 29 dic 2026 (copia para poder recrearlas).
-- Ya están aplicadas: no hace falta correr este archivo. Se corre después de 04 a 11 si algún día hay que montar otra base.
create extension if not exists btree_gist with schema extensions;
alter table senal.agente_reglas add column if not exists reservas_activas boolean not null default false;
alter table senal.agente_reglas add column if not exists distribuciones jsonb;   -- {"Voyager":["escuela","coctel"]}; nulo = auditorio, escuela y reunión
create table if not exists senal.reservas (
  id uuid primary key default gen_random_uuid(),
  sala text not null check (sala in ('Artemis','Atlantis','Founders Room','Voyager','Eagle','Garage')),
  durante tstzrange not null check (not isempty(durante)),
  personas int not null check (personas between 1 and 10),
  nombre text not null, telefono text, contacto text, numero_id text, total numeric,
  estado text not null default 'confirmada' check (estado in ('confirmada','cancelada')),
  origen text not null default 'agente', creada timestamptz not null default now(),
  distribucion text check (distribucion in ('auditorio','escuela','reunion','coctel')),
  dui text, correo text, empresa text, metodo_pago text check (metodo_pago is null or metodo_pago in ('tarjeta','efectivo')),
  constraint reservas_sin_encimes exclude using gist (sala with =, durante with &&) where (estado <> 'cancelada')
);
alter table senal.reservas enable row level security;
select cron.schedule('senal-reservas-borrado', '30 6 * * *', $$ delete from senal.reservas where upper(durante) < now() - interval '12 months' $$);
select cron.schedule('senal-avance-limpieza', '7 * * * *', $$delete from senal.reserva_avance where actualizado < now() - interval '6 hours'$$);

create or replace function public.senal_reservas(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare
  salas constant jsonb := '{"Artemis":[15,6],"Atlantis":[15,6],"Founders Room":[15,6],"Voyager":[20,10],"Eagle":[25,10],"Garage":[30,10]}';
  f date; h numeric; hs numeric; ini timestamptz; fin timestamptz; cierre numeric; extra interval;
  s text; n int; r record; lista jsonb := '[]'; tot numeric; d numeric;
begin
  if accion = 'listar' then
    return jsonb_build_object('ok', true, 'reservas', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'sala', v.sala, 'inicio', lower(v.durante), 'fin', upper(v.durante), 'personas', v.personas, 'nombre', v.nombre, 'telefono', v.telefono, 'estado', v.estado, 'origen', v.origen, 'total', v.total, 'distribucion', v.distribucion, 'dui', v.dui, 'correo', v.correo, 'empresa', v.empresa, 'metodo_pago', v.metodo_pago) order by lower(v.durante))
      from senal.reservas v where upper(v.durante) >= coalesce(nullif(datos->>'desde','')::date, date '2000-01-01')::timestamp at time zone 'America/El_Salvador'), '[]'::jsonb));
  end if;
  if accion = 'cancelar' then
    update senal.reservas set estado = 'cancelada' where id = nullif(datos->>'id','')::uuid and estado <> 'cancelada';
    get diagnostics n = row_count;
    return jsonb_build_object('ok', n = 1, 'motivo', case when n = 1 then null else 'no existe o ya estaba cancelada' end);
  end if;
  if accion not in ('libres','reservar') then return jsonb_build_object('ok', false, 'motivo', 'accion desconocida'); end if;
  begin
    f := (datos->>'fecha')::date;
    h := replace(datos->>'hora_inicio', ',', '.')::numeric;   -- 14.5 = 2:30 p. m.
    hs := replace(coalesce(datos->>'horas','1'), ',', '.')::numeric;
  exception when others then return jsonb_build_object('ok', false, 'motivo', 'datos inválidos'); end;
  if h < 0 or h >= 24 or hs < 0.5 or hs > 30 or (hs*2) % 1 <> 0 or (h*2) % 1 <> 0 then return jsonb_build_object('ok', false, 'motivo', 'horario inválido'); end if;
  if (to_char(f,'MM-DD') in ('12-24','12-25','12-31','01-01')) then return jsonb_build_object('ok', false, 'motivo', 'cerrado ese día'); end if;
  cierre := case when extract(dow from f) = 0 then 18 else 19 end;
  if h < 7 or h + hs > cierre then return jsonb_build_object('ok', false, 'motivo', 'fuera de horario', 'cierre', cierre); end if;
  ini := (f + make_interval(secs => (h*3600)::int)) at time zone 'America/El_Salvador';
  if ini < now() then return jsonb_build_object('ok', false, 'motivo', 'fecha pasada'); end if;
  extra := case when to_char(f,'YYYY-MM') = '2027-01' then interval '30 minutes' else interval '0' end;  -- promoción de enero: 30 min extra
  fin := ini + make_interval(secs => (hs*3600)::int) + extra;

  if accion = 'libres' then
    for s in select jsonb_object_keys(salas) loop
      if not exists (select 1 from senal.reservas where sala = s and estado <> 'cancelada' and durante && tstzrange(ini, fin)) then
        lista := lista || jsonb_build_array(jsonb_build_object('sala', s, 'tarifa', (salas->s->>0)::int, 'capacidad', (salas->s->>1)::int));
      end if;
    end loop;
    return jsonb_build_object('ok', true, 'libres', lista);
  end if;

  if accion = 'reservar' then
    s := datos->>'sala'; n := nullif(datos->>'personas','')::int;
    if not salas ? s then return jsonb_build_object('ok', false, 'motivo', 'sala desconocida'); end if;
    if n is null or n < 1 or n > (salas->s->>1)::int then return jsonb_build_object('ok', false, 'motivo', 'más personas que la capacidad'); end if;
    if coalesce(trim(datos->>'nombre'), '') = '' then return jsonb_build_object('ok', false, 'motivo', 'falta el nombre'); end if;
    d := case hs when 8 then 10 when 16 then 15 when 30 then 20 else 0 end;
    tot := round((salas->s->>0)::numeric * hs * (1 - d/100), 2);
    begin
      insert into senal.reservas (sala, durante, personas, nombre, telefono, contacto, numero_id, total, origen, distribucion, dui, correo, empresa, metodo_pago)
      values (s, tstzrange(ini, fin), n, trim(datos->>'nombre'), datos->>'telefono', datos->>'contacto', datos->>'numero_id', tot, case when datos->>'origen' = 'equipo' then 'equipo' else 'agente' end, nullif(datos->>'distribucion',''), nullif(trim(datos->>'dui'),''), nullif(trim(datos->>'correo'),''), nullif(trim(datos->>'empresa'),''), nullif(datos->>'metodo_pago',''))
      returning * into r;
    exception when exclusion_violation then return jsonb_build_object('ok', false, 'motivo', 'ocupada'); end;
    return jsonb_build_object('ok', true, 'id', r.id, 'sala', s, 'total', tot, 'fin_extra_min', extract(epoch from extra)/60);
  end if;
  return jsonb_build_object('ok', false, 'motivo', 'sin implementar');
end $$;
revoke all on function public.senal_reservas(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_reservas(text, jsonb) to service_role;

create or replace function public.senal_agente(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare r jsonb; v_n int;
begin
  case accion
  when 'reglas' then
    select to_jsonb(g) - 'id' - 'actualizado' - 'funcion_url' - 'token_prueba' - 'corte' into r from senal.agente_reglas g where id = 1;
    return r;

  when 'cambiar_reglas' then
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

  when 'probar' then
    return jsonb_build_object('ok', exists (select 1 from senal.agente_reglas where id = 1 and token_prueba is not null and token_prueba = datos->>'token'));

  when 'plantillas' then
    return coalesce((select jsonb_object_agg(comando, texto) from senal.agente_plantillas), '{}'::jsonb);

  when 'tomar' then

    update senal.sugerencias set accion = 'avisar', razon = 'No se alcanzó a procesar.', estado = 'nueva' where accion = 'pendiente' and creada < now() - interval '10 minutes';
    with c as (
      select m.id, m.contacto, m.telefono, m.adjuntos, m.numero_id, w.marca, m.fecha
      from senal.mensajes m join senal.whatsapp w using (numero_id)
      where m.autor = 'cliente'
        and m.fecha >= (select corte from senal.agente_reglas where id = 1)
        and m.fecha > now() - interval '30 minutes'
        and m.fecha < now() - make_interval(secs => (select espera_segundos from senal.agente_reglas where id = 1))
        and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)

        and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha
                           and not exists (select 1 from senal.agente_envios ae where ae.envio = o.envio::text and ae.foto))
      order by m.fecha limit least(coalesce((datos->>'limite')::int, 10), 20)
    ), tomados as (
      insert into senal.sugerencias (mensaje_id, accion, estado) select id, 'pendiente', 'procesando' from c on conflict do nothing returning mensaje_id
    )
    select coalesce(jsonb_agg(jsonb_build_object(
        'mensaje_id', c.id, 'marca', c.marca, 'contacto', c.contacto, 'telefono', c.telefono,
        'adjuntos', jsonb_array_length(c.adjuntos) > 0, 'adjunto_vacio', jsonb_array_length(c.adjuntos) > 0 and not exists (select 1 from jsonb_array_elements(c.adjuntos) q where q->>'clase' <> 'otro'),
        'ventana_abierta', c.fecha > now() - interval '24 hours',
        'nueva', (select auto_desde is not null from senal.agente_reglas where id = 1)
                 and not exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.fecha < (select auto_desde from senal.agente_reglas where id = 1)),
        'humano', exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.autor <> 'cliente'
                           and not exists (select 1 from senal.sugerencias s2 where s2.envio is not null and (s2.envio = x.envio or x.envio::text in (select ae.envio from senal.agente_envios ae)))),
        'hubo_nave', exists (select 1 from senal.mensajes x where x.numero_id = c.numero_id and x.contacto = c.contacto and x.autor <> 'cliente'),
        'bloqueado', exists (select 1 from senal.agente_excluidos e where e.numero_id = c.numero_id and e.contacto = c.contacto),
        'autos_recientes', (select count(*) from senal.sugerencias s join senal.mensajes sm on sm.id = s.mensaje_id
                             where sm.numero_id = c.numero_id and sm.contacto = c.contacto and s.accion = 'automatico' and s.creada > now() - interval '1 hour'),
        'mensajes', (select jsonb_agg(jsonb_build_object('autor', h.autor, 'texto', h.texto) order by h.fecha)
                       from (select * from senal.mensajes h where h.numero_id = c.numero_id and h.contacto = c.contacto and h.fecha >= (select corte from senal.agente_reglas where id = 1)
                               and not exists (select 1 from senal.agente_envios ae where ae.envio = h.envio::text and ae.foto) order by h.fecha desc limit 12) h)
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

  when 'leer_sugerencias' then
    select coalesce(jsonb_agg(to_jsonb(s) order by s.creada), '[]'::jsonb) into r
    from senal.sugerencias s where s.accion in ('sugerir','avisar') and s.estado = 'nueva' and s.creada > now() - interval '24 hours';
    return jsonb_build_object('sugerencias', r);

  when 'cerrar_sugerencia' then
    update senal.sugerencias set estado = datos->>'estado', resuelta = now() where mensaje_id = datos->>'mensaje_id' and estado = 'nueva';
    return '{"ok":true}'::jsonb;

  when 'limpiar' then
    delete from senal.agente_envios where creada < now() - interval '181 days';
    delete from senal.sugerencias where creada < now() - interval '30 days';
    get diagnostics v_n = row_count;
    return jsonb_build_object('borrados', v_n);

  when 'conversaciones' then
    select jsonb_build_object(
      'activo', coalesce((select encendido and politica_publicada and houston_activo = false from senal.agente_reglas where id = 1), false),
      'conversaciones', coalesce(jsonb_agg(x.o order by x.ult desc), '[]'::jsonb)) into r
    from (
      select max(c.fecha) as ult, jsonb_build_object(
        'marca', w.marca, 'contacto', c.contacto,
        'lleva', case when ex.e or hu.h or not nu.n or es.f is not null then 'persona' else 'ia' end,
        'motivo', case when ex.e then 'excluida' when es.f is not null then 'escalo' when hu.h then 'respondio_persona' when not nu.n then 'anterior' end,
        'procesando', exists (select 1 from senal.sugerencias s join senal.mensajes sm on sm.id = s.mensaje_id where sm.numero_id = c.numero_id and sm.contacto = c.contacto and s.accion = 'pendiente'),
        'escalo', es.f,
        'razon', case when es.f is null then null when es.r ~ '^(Pidió|Trae foto|El modelo no|La respuesta del modelo|Sin plantilla|WhatsApp no|No salió|El envío ya|Alguien escribió|Quiso reservar|La reserva SÍ)' then left(es.r, 120) else 'El agente pidió que lo atienda una persona.' end,
        'envios', coalesce((select jsonb_agg(s.envio order by s.creada) from senal.sugerencias s join senal.mensajes sm on sm.id = s.mensaje_id where sm.numero_id = c.numero_id and sm.contacto = c.contacto and s.envio is not null), '[]'::jsonb),
        'reserva', (select jsonb_build_object('estado', rv.estado, 'sala', rv.sala, 'inicio', lower(rv.durante), 'fin', upper(rv.durante)) from senal.reservas rv where rv.numero_id = c.numero_id and rv.contacto = c.contacto order by rv.creada desc limit 1)
      ) as o
      from senal.mensajes c join senal.whatsapp w using (numero_id)
      cross join lateral (select exists (select 1 from senal.agente_excluidos e where e.numero_id = c.numero_id and e.contacto = c.contacto) as e) ex
      cross join lateral (select exists (select 1 from senal.mensajes h where h.numero_id = c.numero_id and h.contacto = c.contacto and h.autor <> 'cliente' and not exists (select 1 from senal.sugerencias s2 where s2.envio is not null and (s2.envio = h.envio or h.envio::text in (select ae.envio from senal.agente_envios ae)))) as h) hu
      cross join lateral (select coalesce((select auto_desde is not null from senal.agente_reglas where id = 1), false) and not exists (select 1 from senal.mensajes y where y.numero_id = c.numero_id and y.contacto = c.contacto and y.fecha < (select auto_desde from senal.agente_reglas where id = 1)) as n) nu
      left join lateral (
        select a.creada as f, a.razon as r from senal.sugerencias a join senal.mensajes am on am.id = a.mensaje_id
        where am.numero_id = c.numero_id and am.contacto = c.contacto and a.accion = 'avisar'
          and not exists (select 1 from senal.mensajes h where h.numero_id = c.numero_id and h.contacto = c.contacto and h.autor <> 'cliente' and h.fecha > a.creada and not exists (select 1 from senal.sugerencias s3 where s3.envio is not null and (s3.envio = h.envio or h.envio::text in (select ae.envio from senal.agente_envios ae))))
        order by a.creada desc limit 1) es on true
      where c.fecha > now() - interval '30 days'
      group by c.numero_id, c.contacto, w.marca, ex.e, hu.h, nu.n, es.f, es.r
    ) x;
    return r;

  else raise exception 'acción desconocida: %', accion;
  end case;
end $$;
revoke all on function public.senal_agente(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_agente(text, jsonb) to service_role;
