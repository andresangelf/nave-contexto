-- NAVE Señal · lista lo que hay en la nube, para que la app muestre también lo que no se programó en ella.
-- Es una función aparte y de solo lectura: no toca `senal_operar`, que es la que publica.
create or replace function public.senal_listar()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('hora', now(), 'trabajos', coalesce(jsonb_agg(jsonb_build_object(
      'id', t.id, 'marca', t.marca, 'publicar_el', t.publicar_el, 'paquete', t.paquete, 'estado', t.estado, 'ids_remotos', to_jsonb(t.ids_remotos),
      'enlace', t.enlace, 'error', t.error, 'nota', t.nota, 'intentos', t.intentos, 'publicado_el', t.publicado_el) order by t.publicar_el, t.creado), '[]'::jsonb))
  from (
    select * from senal.trabajos
    where not ensayo
      -- Dos minutos de espera: las redes de una misma publicación se programan una tras otra y así llegan juntas.
      and creado < now() - interval '2 minutes'
      and (estado in ('programado','en_proceso') or (estado in ('publicado','fallido') and publicar_el > now() - interval '7 days'))
    order by (estado in ('programado','en_proceso')) desc, publicar_el desc limit 200) t
$$;
revoke all on function public.senal_listar() from public, anon, authenticated;
grant execute on function public.senal_listar() to service_role;
