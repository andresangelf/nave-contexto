-- Reintentar un mensaje que el agente no tomó (más de 30 min o anterior a la reactivación) como pedido de fotos. Solo lo escribe el equipo.
create table if not exists senal.agente_reintentos (mensaje_id text primary key, creada timestamptz not null default now());
alter table senal.agente_reintentos enable row level security;
-- En senal_agente 'tomar': la condición de 30 minutos y de reactivación se salta si el mensaje está en agente_reintentos,
-- y cada pendiente trae 'forzar' (true si está en la tabla). Aplicado en producción el 31 dic.
