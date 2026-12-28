-- NAVE Señal · reloj. Cada minuto revisa si toca publicar algo; solo llama a la función cuando hay trabajo.
-- Reemplaza PROYECTO por la referencia del proyecto antes de correrlo.
do $$ begin
  if not exists (select 1 from vault.secrets where name = 'senal_reloj') then
    perform vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'senal_reloj', 'Llave interna del reloj');
  end if;
end $$;

create or replace function senal.revisar() returns void language plpgsql security definer set search_path = '' as $$
begin
  update senal.latido set el = now() where uno;
  if exists (select 1 from senal.trabajos where estado in ('programado','en_proceso') and publicar_el <= now() + interval '8 minutes'
             and (proximo is null or proximo <= now()) and (tomado_hasta is null or tomado_hasta < now())) then
    perform net.http_post(
      url := 'https://PROYECTO.supabase.co/functions/v1/senal',
      headers := jsonb_build_object('Content-Type', 'application/json', 'x-nave-reloj', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_reloj')),
      body := '{"accion":"tick"}'::jsonb, timeout_milliseconds := 5000);
  end if;
end $$;
revoke all on function senal.revisar() from public, anon, authenticated;

select cron.schedule('senal-cada-minuto', '* * * * *', 'select senal.revisar()');
select cron.schedule('senal-limpieza', '17 9 * * *', $$delete from cron.job_run_details where end_time < now() - interval '3 days';
  select net.http_post(url := 'https://PROYECTO.supabase.co/functions/v1/senal',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-nave-reloj', (select decrypted_secret from vault.decrypted_secrets where name = 'senal_reloj')),
    body := '{"accion":"limpieza"}'::jsonb)$$);
