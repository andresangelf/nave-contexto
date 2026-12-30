// Revisa cómo se guardan los mensajes en una base de prueba dentro de la memoria: deno run -A pruebas/probar-mensajes.ts
import { PGlite } from "npm:@electric-sql/pglite@0.3.7";
import { leer } from "../nube/mensajes/leer.ts";
let bien = 0, mal = 0;
const ver = (n: string, c: boolean, d: unknown = "") => { c ? bien++ : mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : JSON.stringify(d)); };
const archivo = (n: string) => Deno.readTextFile(new URL(`../nube/${n}`, import.meta.url));
const db = new PGlite();
await db.exec("create role anon; create role authenticated; create role service_role; create schema senal; create schema vault; create table vault.secrets (id uuid, name text); create schema cron; create function cron.schedule(text, text, text) returns int language sql as 'select 1';");
const actual = await archivo("03_mensajes.sql"), cambio = await archivo("06_mensaje_completo.sql");
// La base publicada todavía descarta lo repetido. Se parte de ahí para comprobar el cambio.
const antes = actual.replace(/on conflict \(id\) do update set texto[\s\S]*?<> 'otro'\);/, "on conflict (id) do nothing;");
ver("La prueba parte de la función anterior", antes !== actual && antes.includes("on conflict (id) do nothing;"));
await db.exec(antes); await db.exec("insert into senal.whatsapp values ('cafe', '111', 'W', '', '', gen_random_uuid(), now())");
const pedir = async (accion: string, datos: unknown = {}) => (await db.query<{ r: any }>("select public.senal_mensajes($1, $2::jsonb) r", [accion, JSON.stringify(datos)])).rows[0].r;
const fila = async (id: string) => (await db.query<any>("select * from senal.mensajes where id = $1", [id])).rows[0];
const aviso = (m: object) => leer({ object: "whatsapp_business_account", entry: [{ changes: [{ field: "messages", value: { metadata: { phone_number_id: "111" }, contacts: [{ profile: { name: "Carla" }, wa_id: "50370000001", user_id: "SV.1" }], messages: [{ from: "50370000001", from_user_id: "SV.1", timestamp: "1798480000", ...m }] } }] }] });
const llega = (m: object) => { const { mensajes, cambios } = aviso(m); return pedir("recibir", { mensajes, cambios }); };
const vacio = (id: string) => ({ id, type: "unsupported", errors: [{ code: 131060 }], unsupported: { type: "unknown" } }), texto = (id: string, body: string) => ({ id, type: "text", text: { body } });

await llega(vacio("a")); let r = await llega(texto("a", "Quiero una sala")); ver("Antes: el mensaje completo se perdía", r.nuevos === 0 && (await fila("a")).texto === "");
await db.exec("delete from senal.mensajes"); await db.exec(cambio); await db.exec(cambio); ver("El cambio se puede aplicar dos veces", true);

await llega(vacio("a")); let f = await fila("a"); ver("El vacío se guarda, por si el completo no llega", f.texto === "" && f.adjuntos[0].clase === "otro");
const desde = (await db.query<any>("select clock_timestamp() t")).rows[0].t; r = await llega(texto("a", "Quiero una sala")); f = await fila("a");
ver("El completo reemplaza al vacío", r.nuevos === 1 && f.texto === "Quiero una sala" && f.adjuntos.length === 0 && f.autor === "cliente", f);
const l = await pedir("leer", { desde }); ver("La app lo recibe como un cambio", l.mensajes.length === 1 && l.mensajes[0].texto === "Quiero una sala", l);
await llega(vacio("a")); ver("Un vacío que llega tarde no borra el texto", (await fila("a")).texto === "Quiero una sala");
r = await llega(texto("a", "Otro texto")); ver("Lo repetido sigue sin cambiar nada", r.nuevos === 0 && (await fila("a")).texto === "Quiero una sala");
await llega(vacio("b")); await llega({ id: "b", type: "image", image: { id: "9", caption: "" } }); f = await fila("b"); ver("También recupera una foto sin texto", f.adjuntos[0].clase === "imagen" && f.adjuntos[0].referencia === "9", f);
await llega(vacio("c")); r = await llega(vacio("c")); ver("Dos vacíos seguidos cuentan como uno", r.nuevos === 0 && (await db.query("select 1 from senal.mensajes where id = 'c'")).rows.length === 1);
await llega(texto("d", "Hola")); await llega({ id: "d2", type: "revoke", revoke: { original_message_id: "d" } }); await llega(texto("d", "Hola")); ver("Un mensaje eliminado no reaparece", (await fila("d")).texto === "Mensaje eliminado");
const def = async () => (await db.query<any>("select pg_get_functiondef('public.senal_mensajes(text, jsonb)'::regprocedure) d")).rows[0].d.replace(/\s*--[^\n]*/g, ""), con = await def(); await db.exec(actual); ver("Queda igual que instalar la versión nueva desde cero", con === await def());
await db.exec("create or replace function public.senal_mensajes(accion text, datos jsonb default '{}'::jsonb) returns jsonb language sql as $$ select '{}'::jsonb $$"); let paro = false; try { await db.exec(cambio); } catch { paro = true; } ver("Si la función es otra, se detiene sin tocarla", paro);
console.log(`\n${bien} bien, ${mal} mal`); await db.close(); Deno.exit(mal ? 1 : 0);
