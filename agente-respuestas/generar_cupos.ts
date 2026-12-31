// Genera nube/17_activar_cupos.sql y la tabla de la guía desde funcion/cupos.ts, para que los números estén en UN solo lugar.
// Correr desde agente-respuestas/:  bun generar_cupos.ts   (o node --experimental-strip-types generar_cupos.ts)
import { readFileSync, writeFileSync } from "node:fs";
import { CUPOS, capacidadMax, MAX_POR_CHAT_NUEVO } from "./funcion/cupos.ts";
import { SALAS } from "./funcion/cotizar.ts";

const salas = Object.values(SALAS).map((s) => ({ nombre: s.nombre, tarifa: s.tarifa, max: capacidadMax(s.nombre) }));
const consts = JSON.stringify(Object.fromEntries(salas.map((s) => [s.nombre, [s.tarifa, s.max]])));
const precios = salas.map((s) => `• *${s.nombre}*: hasta ${s.max} personas, $${s.tarifa}`).join("\\n");
const todo = `• Artemis, Atlantis y Founders Room: $15 (${["Artemis", "Atlantis", "Founders Room"].map((n) => `${n} hasta ${capacidadMax(n)}`).join(", ")})\\n• ${["Eagle", "Voyager", "Garage"].map((n) => `${n} $${SALAS[n.toLowerCase()].tarifa} (hasta ${capacidadMax(n)})`).join(" · ")}`;
const q = (t: string) => t.replace(/'/g, "''");

const sql = `-- Cupos por distribución (Ángel, 31 dic). PREPARADO, NO APLICADO. Ver GUIA_DEL_AGENTE.md, sección 13.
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
alter table senal.reservas add constraint reservas_personas_check check (personas >= 1 and personas <= ${MAX_POR_CHAT_NUEVO});

-- ───────── PASO 3: encender ─────────
do $do$
declare d text; n text;
begin
  -- 3a. Lo que la función local de reservas ofrece: tarifa y capacidad máxima de cada sala (la mejor distribución).
  d := pg_get_functiondef('public.senal_reservas(text,jsonb)'::regprocedure);
  n := replace(d, '{"Artemis":[15,6],"Atlantis":[15,6],"Founders Room":[15,6],"Voyager":[20,12],"Eagle":[25,10],"Garage":[30,16]}', '${q(consts)}');
  if n = d then raise exception 'senal_reservas: no encontré las capacidades de hoy'; end if;
  d := n;
  -- Descuento por tramos (10 % de 8 a 15 h, 15 % de 16 a 29 h, 20 % desde 30 h), como el sitio nuevo.
  n := replace(d, 'case hs when 8 then 10 when 16 then 15 when 30 then 20 else 0 end', 'case when hs >= 30 then 20 when hs >= 16 then 15 when hs >= 8 then 10 else 0 end');
  if n = d then raise exception 'senal_reservas: no encontré el descuento de hoy'; end if;
  execute n;

  -- 3b. Textos fijos que dicen cuánto cabe.
  update senal.agente_plantillas set texto = replace(texto,
    E'• *Artemis*, *Atlantis* y *Founders Room*: hasta 6 personas, $15\\n• *Voyager*: hasta 12 personas, $20\\n• *Eagle*: hasta 10 personas, $25\\n• *Garage*: hasta 16 personas, $30',
    E'${q(precios)}\\n\\nEl máximo es en la mejor distribución; cambia según el formato (auditorio, escuela, reunión, herradura o cóctel). Al reservar te digo cuáles te sirven.')
    where comando = '/precios';
  if (select texto from senal.agente_plantillas where comando = '/precios') not like '%${q(salas[salas.length - 1].nombre)}*: hasta ${salas[salas.length - 1].max} personas%' then raise exception '/precios: no encontré el texto de hoy'; end if;

  update senal.agente_plantillas set texto = replace(texto,
    E'• Hasta 6 personas: Artemis, Atlantis y Founders Room, $15\\n• Hasta 10 personas: Eagle $25 · hasta 12: Voyager $20 · hasta 16: Garage $30',
    E'${q(todo)}\\nEl máximo es en la mejor distribución; cambia según el formato.')
    where comando = '/todo';
  if (select texto from senal.agente_plantillas where comando = '/todo') not like '%Garage $30 (hasta ${capacidadMax("Garage")})%' then raise exception '/todo: no encontré el texto de hoy'; end if;

  -- 3c. El agente empieza a usar los cupos por distribución.
  update senal.agente_reglas set cupos_por_distribucion = true, actualizado = now() where id = 1;
end $do$;

-- ───────── PASO 4: retroceso (si algo falla, en este orden) ─────────
-- update senal.agente_reglas set cupos_por_distribucion = false, actualizado = now() where id = 1;
-- y, si hace falta, volver a los textos y capacidades de la mañana del 31 dic (Voyager 12, Garage 16, Eagle 10, el resto 6):
--   senal_reservas: reemplazar al revés la constante de 3a; plantillas /precios y /todo: ver 05_plantillas.sql.
-- Nota: la constante de 3a de este archivo parte de los números de la mañana; si ya se encendió y solo cambian cupos, reemplaza la constante vigente por la nueva.
`;
writeFileSync(new URL("./nube/17_activar_cupos.sql", import.meta.url), sql);

const col = ["escuela", "auditorio", "reunion", "herradura", "coctel", "sala"];
const nota = (sala: string, d: string) => (CUPOS[sala]?.[d] != null ? String(CUPOS[sala][d]) + (sala === "Garage" && d === "escuela" ? " (10 en mesa)" : "") : "–");
const tabla = `| Sala | Escuela | Auditorio | Reunión | Herradura | Cóctel | Sala |\n|---|---|---|---|---|---|---|\n${Object.keys(CUPOS).map((s) => `| ${s}${s === "Hangar" ? " (solo cotización)" : ""} | ${col.map((d) => nota(s, d)).join(" | ")} |`).join("\n")}`;
const guia = new URL("./GUIA_DEL_AGENTE.md", import.meta.url);
const g = readFileSync(guia, "utf8"), ini = g.indexOf("| Sala | Escuela |"), fin = g.indexOf("\n\n", ini);
if (ini < 0) throw new Error("no encontré la tabla de cupos en la guía");
writeFileSync(guia, g.slice(0, ini) + tabla + g.slice(fin));
console.log("listo; máximo por chat:", MAX_POR_CHAT_NUEVO);
