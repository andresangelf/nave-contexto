-- Meta puede avisar que un mensaje no está disponible (131060) y mandarlo completo medio segundo después, con el mismo identificador.
-- Antes el completo se descartaba por repetido. Ahora reemplaza al vacío. No cambia nada más de la función ni toca mensajes guardados.
-- Se puede aplicar dos veces. Si la función no es la esperada, se detiene sin cambiar nada.
do $cambio$
declare
  d text := pg_get_functiondef('public.senal_mensajes(text, jsonb)'::regprocedure);
  viejo constant text := 'on conflict (id) do nothing;';
  nuevo constant text := $n$on conflict (id) do update set texto = excluded.texto, adjuntos = excluded.adjuntos, nombre = coalesce(excluded.nombre, mensajes.nombre), cambio = clock_timestamp()
        where mensajes.texto = '' and mensajes.adjuntos->0->>'clase' = 'otro' and (excluded.texto <> '' or coalesce(excluded.adjuntos->0->>'clase', 'otro') <> 'otro');$n$;
begin
  if position('on conflict (id) do update set texto' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, viejo, ''))) / length(viejo) <> 1 then raise exception 'La función senal_mensajes no es la esperada. No se cambió nada.'; end if;
  execute replace(d, viejo, nuevo);
end $cambio$;
