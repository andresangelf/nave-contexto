-- 29 dic 2026: respuesta más rápida (pedido de Ángel). Espera 20 s y el ciclo corre cada 15 s, pero solo llama a la función si hay un mensaje de cliente sin atender.
-- Medido con un mensaje inventado de un contacto excluido: 30.5 s desde que entra el mensaje hasta la decisión (27.5 s hasta tomarlo + 3 s del modelo).
update senal.agente_reglas set espera_segundos = 20 where id = 1;
select cron.schedule('senal-agente-ciclo', '15 seconds', $$
  select net.http_post(url := r.funcion_url, body := '{}'::jsonb)
  from senal.agente_reglas r
  where r.id = 1 and r.encendido and r.politica_publicada and r.funcion_url <> ''
    and exists (select 1 from senal.mensajes m
                where m.autor = 'cliente' and m.fecha > now() - interval '30 minutes'
                  and not exists (select 1 from senal.sugerencias s where s.mensaje_id = m.id)
                  and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha))
$$);
-- Comprobación previa al envío: public.senal_agente_vigente(mid) (el mensaje sigue siendo el último del chat).
create or replace function public.senal_agente_vigente(mid text) returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from senal.mensajes m where m.id = mid
    and not exists (select 1 from senal.mensajes o where o.numero_id = m.numero_id and o.contacto = m.contacto and o.fecha > m.fecha));
$$;
revoke all on function public.senal_agente_vigente(text) from public, anon, authenticated;
grant execute on function public.senal_agente_vigente(text) to service_role;
