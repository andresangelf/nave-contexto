-- Facebook e Instagram en la lista de conversaciones y en «excluir» (30 dic).
-- Parche con comprobación: si un reemplazo no encuentra su texto, falla y no cambia nada.
do $parche$
declare d text := pg_get_functiondef('public.senal_agente(text, jsonb)'::regprocedure); n text;
begin
  if d like '%''canal'', coalesce(c.canal%' then return; end if; -- ya aplicado
  n := replace(d, $a$select w.numero_id, datos->>'contacto' from senal.whatsapp w where w.marca = datos->>'marca' on conflict do nothing;$a$,
    $b$select x.id, datos->>'contacto' from (select w.numero_id as id from senal.whatsapp w where w.marca = datos->>'marca' and coalesce(datos->>'canal', 'whatsapp') = 'whatsapp' union all select case datos->>'canal' when 'facebook' then cu.pagina_id else cu.instagram_id end from senal.cuentas cu where cu.marca = datos->>'marca' and datos->>'canal' in ('facebook', 'instagram')) x where x.id is not null on conflict do nothing;$b$);
  if n = d then raise exception 'excluir: no encontré el texto'; end if; d := n;
  n := replace(d, $a$from senal.mensajes c join senal.whatsapp w using (numero_id)$a$,
    $b$from senal.mensajes c cross join lateral (select coalesce((select ww.marca from senal.whatsapp ww where ww.numero_id = c.numero_id), (select cu.marca from senal.cuentas cu where c.numero_id in (cu.pagina_id, cu.instagram_id))) as marca) w$b$);
  if n = d then raise exception 'conversaciones: join'; end if; d := n;
  n := replace(d, $a$where c.fecha > now() - interval '30 days'$a$, $b$where c.fecha > now() - interval '30 days' and w.marca is not null$b$);
  if n = d then raise exception 'conversaciones: where'; end if; d := n;
  n := replace(d, $a$'marca', w.marca, 'contacto', c.contacto, 'reactivada'$a$, $b$'marca', w.marca, 'canal', coalesce(c.canal, 'whatsapp'), 'contacto', c.contacto, 'reactivada'$b$);
  if n = d then raise exception 'conversaciones: canal'; end if; d := n;
  n := replace(d, $a$group by c.numero_id, c.contacto, w.marca,$a$, $b$group by c.numero_id, c.contacto, c.canal, w.marca,$b$);
  if n = d then raise exception 'conversaciones: group'; end if; d := n;
  n := replace(d, 'Quiso reservar|', 'Quiso reservar|Quiere reservar|');
  if n = d then raise exception 'conversaciones: razon'; end if;
  execute n;
end $parche$;
