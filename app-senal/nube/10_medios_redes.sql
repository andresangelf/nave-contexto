-- Las notas de voz de Instagram llegan con su dirección solo en el aviso de Meta. Al leer la conversación, Meta dice que no están admitidas.
-- La app pregunta por los mensajes que recibió así y toma de aquí el archivo. Solo lee, y solo entrega la clase y la dirección. Se puede aplicar dos veces.
create or replace function public.senal_medios_redes(accion text default 'buscar', datos jsonb default '{}'::jsonb) returns jsonb
language sql stable security definer set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'adjuntos', (
      select jsonb_agg(jsonb_build_object('clase', a->>'clase', 'url', a->>'url')) from jsonb_array_elements(m.adjuntos) a where a->>'clase' <> 'otro' and a->>'url' like 'https://%'))), '[]'::jsonb)
  from senal.mensajes m
  where m.canal in ('facebook', 'instagram') and m.id in (select jsonb_array_elements_text(coalesce(datos->'ids', '[]'::jsonb)) limit 50)
    and exists (select 1 from jsonb_array_elements(m.adjuntos) a where a->>'clase' <> 'otro' and a->>'url' like 'https://%')
$f$;
revoke all on function public.senal_medios_redes(text, jsonb) from public, anon, authenticated;
grant execute on function public.senal_medios_redes(text, jsonb) to service_role;
