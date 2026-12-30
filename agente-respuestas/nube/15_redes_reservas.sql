-- Reservas por Facebook e Instagram (30 dic). Interruptor APAGADO: sigue pasando a una persona hasta que se publique la política v7.
-- Encender: update senal.agente_reglas set redes_reservas = true where id = 1;
alter table senal.agente_reglas add column if not exists redes_reservas boolean not null default false;
