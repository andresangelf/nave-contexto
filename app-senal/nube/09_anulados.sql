-- Mensajes que la persona anuló en Facebook o Instagram. Meta pide borrar su contenido al recibir el aviso.
-- El contenido se borra aquí y queda solo el identificador, para que la app de la Mac, que lee esos canales directo de Meta, también lo borre.
-- Queda «Mensaje eliminado», igual que en WhatsApp. Se puede aplicar dos veces. No toca senal_mensajes, senal_redes ni senal_agente.
create table if not exists senal.anulados (
  id text primary key,
  canal text not null check (canal in ('facebook', 'instagram')),
  contacto text not null,
  hora timestamptz not null default now()
);
alter table senal.anulados enable row level security;
revoke all on senal.anulados from public, anon, authenticated;
grant all on senal.anulados to service_role;

create or replace function public.senal_anulados(accion text default 'listar', datos jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare m jsonb; v_n int := 0;
begin
  case accion
  when 'anular' then
    for m in select * from jsonb_array_elements(coalesce(datos->'mensajes', '[]'::jsonb)) loop
      -- Solo cuentas que NAVE vinculó.
      continue when not exists (select 1 from senal.cuentas c where (m->>'canal' = 'facebook' and c.pagina_id = m->>'cuenta_id') or (m->>'canal' = 'instagram' and c.instagram_id = m->>'cuenta_id'));
      insert into senal.anulados (id, canal, contacto) values (m->>'id', m->>'canal', m->>'contacto') on conflict (id) do nothing;
      if found then v_n := v_n + 1; end if;
      update senal.mensajes set texto = 'Mensaje eliminado', adjuntos = '[]'::jsonb, cambio = clock_timestamp() where id = m->>'id' and canal = m->>'canal';
      -- La IA no contesta un mensaje que ya no existe, y lo que había propuesto deja de ofrecerse.
      if found then
        insert into senal.sugerencias (mensaje_id, accion, estado, resuelta) select m->>'id', 'nada', 'descartada', now() from senal.mensajes where id = m->>'id' and autor = 'cliente'
        on conflict (mensaje_id) do update set estado = 'descartada', resuelta = now() where sugerencias.estado = 'nueva';
      end if;
    end loop;
    delete from senal.anulados where hora < now() - interval '180 days';
    return jsonb_build_object('ok', true, 'anulados', v_n);
  when 'listar' then
    return coalesce((select jsonb_agg(jsonb_build_object('canal', canal, 'contacto', contacto, 'id', id) order by hora) from senal.anulados where hora > now() - interval '180 days'), '[]'::jsonb);
  else raise exception 'acción desconocida: %', accion;
  end case;
end $f$;
revoke all on function public.senal_anulados(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_anulados(text, jsonb) to service_role;

-- Meta reintenta los avisos que fallaron. Si el mensaje llega después de su anulación, no se guarda. WhatsApp no pasa por aquí.
create or replace function senal.no_guardar_anulados() returns trigger language plpgsql security definer set search_path = '' as $f$
begin
  if exists (select 1 from senal.anulados a where a.id = new.id) then return null; end if;
  return new;
end $f$;
revoke all on function senal.no_guardar_anulados() from public, anon, authenticated;
drop trigger if exists no_guardar_anulados on senal.mensajes;
create trigger no_guardar_anulados before insert on senal.mensajes for each row when (new.canal in ('facebook', 'instagram')) execute function senal.no_guardar_anulados();
