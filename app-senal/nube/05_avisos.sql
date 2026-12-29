-- NAVE Señal · registro de los avisos de Meta que no se guardan como mensaje, y de los cortes de conexión.
-- Solo tipo, motivo, hora y cuántas veces. Nunca contenido, nombres, teléfonos ni identificadores. Se borra a los 30 días.
create table if not exists senal.avisos (
  hora timestamptz not null,                                   -- agrupado por hora, para que nadie pueda llenar la tabla
  tipo text not null check (tipo ~ '^[a-z_]{1,40}$'),
  motivo text not null check (motivo ~ '^[a-z_]{1,40}( [a-z_]{1,40}){0,2}$'),
  veces int not null default 1,
  primera timestamptz not null default now(),
  ultima timestamptz not null default now(),
  primary key (hora, tipo, motivo)
);
alter table senal.avisos enable row level security;
revoke all on senal.avisos from public, anon, authenticated;
grant all on senal.avisos to service_role;

create or replace function public.senal_avisos(accion text, datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_total int := jsonb_array_length(coalesce(datos->'numeros', '[]'::jsonb)); v_ajenos int; v_repetidos int; v_avisos jsonb := coalesce(datos->'avisos', '[]'::jsonb);
begin
  case accion
  when 'anotar' then
    -- Los mensajes que la base no guardó: de un número que no es de NAVE, o repetidos porque Meta los mandó dos veces.
    -- El número se usa para contar y no se anota.
    if v_total > 0 then
      select count(*) into v_ajenos from jsonb_array_elements_text(datos->'numeros') n where not exists (select 1 from senal.whatsapp w where w.numero_id = n);
      v_repetidos := v_total - v_ajenos - coalesce((datos->>'nuevos')::int, 0);
      if v_ajenos > 0 then v_avisos := v_avisos || jsonb_build_object('tipo', 'mensaje', 'motivo', 'numero_sin_vincular', 'veces', v_ajenos); end if;
      if v_repetidos > 0 then v_avisos := v_avisos || jsonb_build_object('tipo', 'mensaje', 'motivo', 'repetido', 'veces', v_repetidos); end if;
    end if;
    insert into senal.avisos as a (hora, tipo, motivo, veces)
    select date_trunc('hour', now()), x->>'tipo', x->>'motivo', sum(coalesce((x->>'veces')::int, 1)) from jsonb_array_elements(v_avisos) x group by 2, 3
    on conflict (hora, tipo, motivo) do update set veces = a.veces + excluded.veces, ultima = now();
    delete from senal.avisos where hora < now() - interval '30 days';
    return '{"ok":true}'::jsonb;

  when 'ultimo_corte' then
    -- El último aviso de Meta de que sacó el número. Trae el evento y la hora; el motivo casi nunca viene. Si después entró algún mensaje, ese corte ya pasó.
    return coalesce((select jsonb_build_object('motivo', motivo, 'fecha', ultima) from senal.avisos where tipo = 'account_update' and motivo ~ '^(account_offboarded|partner_removed|account_deleted)'
      and ultima > coalesce((select max(fecha) from senal.mensajes where autor in ('cliente', 'telefono')), '-infinity') order by ultima desc limit 1), 'null'::jsonb);
  else
    raise exception 'acción desconocida: %', accion;
  end case;
end $$;
revoke all on function public.senal_avisos(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_avisos(text, jsonb) to service_role;
