-- Cupos por distribución (Ángel, 31 dic). PREPARADO, NO APLICADO. Ver GUIA_DEL_AGENTE.md, sección 13.
-- GENERADO por generar_cupos.ts desde funcion/cupos.ts: no editar a mano; cambia los números en cupos.ts y vuelve a generar.
-- Orden para encender sin cortar el servicio:
--   PASO 1  (se puede aplicar antes de publicar el sitio nuevo; no cambia nada de lo que ve la gente)
--   PASO 2  desplegar senal-agente con el código de esta rama (con el interruptor apagado se comporta igual que hoy)
--   PASO 3  (el mismo día que se publica el sitio nuevo, ya comprobado que acepta esos cupos) encender
--   Si cambian los cupos después de encender: volver a generar y aplicar solo el paso 3b con las constantes nuevas (ver nota al final).
--   Retroceso: PASO 4.

-- ───────── PASO 1: la base acepta las distribuciones y cupos nuevos ─────────
alter table senal.agente_reglas add column if not exists cupos_por_distribucion boolean not null default false;
alter table senal.reservas drop constraint if exists reservas_distribucion_check;
alter table senal.reservas add constraint reservas_distribucion_check check (distribucion = any (array['auditorio','escuela','reunion','coctel','herradura','sala']));
alter table senal.reservas drop constraint if exists reservas_personas_check;
alter table senal.reservas add constraint reservas_personas_check check (personas >= 1 and personas <= 25);

-- ───────── PASO 3: encender ─────────
do $do$
declare d text; n text;
begin
  -- 3a. Lo que la función local de reservas ofrece: tarifa y capacidad máxima de cada sala (la mejor distribución).
  d := pg_get_functiondef('public.senal_reservas(text,jsonb)'::regprocedure);
  n := replace(d, '{"Artemis":[15,6],"Atlantis":[15,6],"Founders Room":[15,6],"Voyager":[20,12],"Eagle":[25,10],"Garage":[30,16]}', '{"Artemis":[15,12],"Atlantis":[15,12],"Founders Room":[15,10],"Voyager":[20,23],"Eagle":[25,15],"Garage":[30,25]}');
  if n = d then raise exception 'senal_reservas: no encontré las capacidades de hoy'; end if;
  d := n;
  -- Descuento por tramos (10 % de 8 a 15 h, 15 % de 16 a 29 h, 20 % desde 30 h), como el sitio nuevo.
  n := replace(d, 'case hs when 8 then 10 when 16 then 15 when 30 then 20 else 0 end', 'case when hs >= 30 then 20 when hs >= 16 then 15 when hs >= 8 then 10 else 0 end');
  if n = d then raise exception 'senal_reservas: no encontré el descuento de hoy'; end if;
  execute n;

  -- 3b. Textos fijos que dicen cuánto cabe.
  update senal.agente_plantillas set texto = replace(texto,
    E'• *Artemis*, *Atlantis* y *Founders Room*: hasta 6 personas, $15\n• *Voyager*: hasta 12 personas, $20\n• *Eagle*: hasta 10 personas, $25\n• *Garage*: hasta 16 personas, $30',
    E'• *Artemis*: hasta 12 personas, $15\n• *Atlantis*: hasta 12 personas, $15\n• *Founders Room*: hasta 10 personas, $15\n• *Voyager*: hasta 23 personas, $20\n• *Eagle*: hasta 15 personas, $25\n• *Garage*: hasta 25 personas, $30\n\nEl máximo es en la mejor distribución; cambia según el formato (auditorio, escuela, reunión, herradura o cóctel). Al reservar te digo cuáles te sirven.')
    where comando = '/precios';
  if (select texto from senal.agente_plantillas where comando = '/precios') not like '%Garage*: hasta 25 personas%' then raise exception '/precios: no encontré el texto de hoy'; end if;

  update senal.agente_plantillas set texto = replace(texto,
    E'• Hasta 6 personas: Artemis, Atlantis y Founders Room, $15\n• Hasta 10 personas: Eagle $25 · hasta 12: Voyager $20 · hasta 16: Garage $30',
    E'• Artemis, Atlantis y Founders Room: $15 (Artemis hasta 12, Atlantis hasta 12, Founders Room hasta 10)\n• Eagle $25 (hasta 15) · Voyager $20 (hasta 23) · Garage $30 (hasta 25)\nEl máximo es en la mejor distribución; cambia según el formato.')
    where comando = '/todo';
  if (select texto from senal.agente_plantillas where comando = '/todo') not like '%Garage $30 (hasta 25)%' then raise exception '/todo: no encontré el texto de hoy'; end if;

  -- 3c. El agente empieza a usar los cupos por distribución.
  update senal.agente_reglas set cupos_por_distribucion = true, actualizado = now() where id = 1;
end $do$;

-- ───────── PASO 4: retroceso (si algo falla, en este orden) ─────────
-- update senal.agente_reglas set cupos_por_distribucion = false, actualizado = now() where id = 1;
-- y, si hace falta, volver a los textos y capacidades de la mañana del 31 dic (Voyager 12, Garage 16, Eagle 10, el resto 6):
--   senal_reservas: reemplazar al revés la constante de 3a; plantillas /precios y /todo: ver 05_plantillas.sql.
-- Nota: la constante de 3a de este archivo parte de los números de la mañana; si ya se encendió y solo cambian cupos, reemplaza la constante vigente por la nueva.
