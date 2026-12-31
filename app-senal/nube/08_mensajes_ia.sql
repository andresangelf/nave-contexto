-- Qué mensajes de Facebook e Instagram escribió la IA. La app los lee directo de Meta, donde todos aparecen a nombre de la Página,
-- y con esta lista los distingue de lo que contestó una persona. Solo lee, y solo entrega identificadores.
create or replace function public.senal_mensajes_ia(accion text default 'listar', datos jsonb default '{}') returns jsonb
language sql stable security definer set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('canal', x.canal, 'contacto', x.contacto, 'mensajes', x.ids)), '[]'::jsonb)
  from (
    select m.canal, m.contacto, jsonb_agg(m.id order by m.fecha) as ids
    from senal.mensajes m
    where m.canal in ('facebook', 'instagram') and m.autor <> 'cliente' and m.envio is not null and m.id not like 'local:%'
      and (exists (select 1 from senal.sugerencias s where s.envio = m.envio) or exists (select 1 from senal.agente_envios e where e.envio = m.envio::text))
    group by m.canal, m.contacto
  ) x
$f$;
revoke all on function public.senal_mensajes_ia(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_mensajes_ia(text, jsonb) to service_role;
