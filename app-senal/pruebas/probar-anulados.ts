// Lo que la persona anula en Facebook o Instagram, desde el aviso de Meta hasta lo que recibe la app. La base es de prueba, en memoria: deno run -A pruebas/probar-anulados.ts
import { PGlite } from "npm:@electric-sql/pglite@0.3.7";
import { conversaciones } from "../nube/mensajes/agente.ts";
import { leerRedes } from "../nube/mensajes/redes.ts";
let bien = 0, mal = 0;
const js = JSON.stringify, ver = (n: string, c: boolean, d: unknown = "") => { c ? bien++ : mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : js(d)); };
const aviso = (object: string, cuenta: string, ev: unknown) => ({ object, entry: [{ id: cuenta, time: 1, messaging: [ev] }] });
const borra = (object: string, cuenta: string, de: string, a: string, mid: string) => leerRedes(aviso(object, cuenta, { sender: { id: de }, recipient: { id: a }, timestamp: 1, message: { mid, is_deleted: true } }));

// El aviso
let r = borra("instagram", "IG1", "I9", "IG1", "m_ig");
ver("Aviso: un cliente anula en Instagram", js(r.anulados) === js([{ id: "m_ig", canal: "instagram", cuenta_id: "IG1", contacto: "I9" }]) && !r.mensajes.length && js(r.avisos) === js([{ tipo: "instagram", motivo: "mensaje_anulado" }]), r);
r = borra("page", "PAG", "PAG", "P1", "m_n"); ver("Aviso: si lo anula NAVE, la conversación es la del cliente", r.anulados[0]?.contacto === "P1" && r.anulados[0]?.canal === "facebook", r);
r = borra("page", "PAG", "PAG", "PAG", "m_x"); ver("Aviso: sin la otra persona no se guarda nada", !r.anulados.length && r.avisos.length === 1, r);
r = leerRedes(aviso("instagram", "IG1", { sender: { id: "I9" }, recipient: { id: "IG1" }, timestamp: 1, message: { mid: "m_1", text: "Hola" } })); ver("Aviso: un mensaje normal entra como siempre", r.mensajes.length === 1 && !r.anulados.length && !r.avisos.length, r);

// La base
const db = new PGlite();
await db.exec(`create role anon; create role authenticated; create role service_role; create schema senal; create schema vault; create table vault.decrypted_secrets (id uuid, decrypted_secret text);
 create table senal.cuentas (marca text primary key, pagina_id text, instagram_id text, secreto uuid); create table senal.agente_reglas (id int primary key, redes_activas boolean);
 create table senal.mensajes (id text primary key, numero_id text, contacto text, telefono text, nombre text, autor text, texto text, adjuntos jsonb default '[]', fecha timestamptz, estado text, error text, envio uuid unique, cambio timestamptz default clock_timestamp());
 create table senal.sugerencias (mensaje_id text primary key references senal.mensajes(id) on delete cascade, accion text not null, texto text not null default '', estado text not null default 'procesando', creada timestamptz default now(), resuelta timestamptz);
 insert into senal.agente_reglas values (1, true); insert into senal.cuentas values ('cafe', 'PAG', 'IG1', null);`);
for (const f of ["07_redes.sql", "09_anulados.sql", "09_anulados.sql"]) await db.exec(await Deno.readTextFile(new URL(`../nube/${f}`, import.meta.url)));   // dos veces: se puede repetir
const op = async (puerta: string, a: string, d: unknown = {}) => ((await db.query(`select public.${puerta}($1, $2::jsonb) r`, [a, js(d)])).rows[0] as any).r;
const uno = async (id: string) => (await db.query(`select texto, adjuntos, (select estado from senal.sugerencias where mensaje_id = m.id) s from senal.mensajes m where id = $1`, [id])).rows[0] as any;
const msg = (id: string, o = {}) => ({ id, canal: "instagram", cuenta_id: "IG1", contacto: "I9", autor: "cliente", texto: "Secreto", adjuntos: [{ clase: "imagen", url: "https://x.test/a.jpg" }], fecha: new Date().toISOString(), estado: null, ...o });
const an = (id: string, o = {}) => ({ id, canal: "instagram", cuenta_id: "IG1", contacto: "I9", ...o });
await op("senal_redes", "recibir", { mensajes: [msg("a"), msg("b"), msg("c"), msg("f", { canal: "facebook", cuenta_id: "PAG", contacto: "P1" })] });
await db.exec(`insert into senal.sugerencias (mensaje_id, accion, texto, estado) values ('b', 'sugerir', 'Hola', 'nueva'), ('c', 'automatico', 'Hola', 'enviada');
 insert into senal.mensajes (id, numero_id, contacto, autor, texto, fecha) values ('wamid.1', '111', 'SV.1', 'cliente', 'Hola', now());`);
const q = await op("senal_anulados", "anular", { mensajes: [an("a"), an("b"), an("c")] });
const [a, b, c, f] = [await uno("a"), await uno("b"), await uno("c"), await uno("f")];
ver("Base: borra el texto y los archivos", q.anulados === 3 && [a, b, c].every((x) => x.texto === "Mensaje eliminado" && js(x.adjuntos) === "[]"), [q, a]);
ver("Base: los demás mensajes quedan igual", f.texto === "Secreto" && f.adjuntos.length === 1 && (await uno("wamid.1")).texto === "Hola", f);
ver("Base: la IA no contesta lo anulado, y su propuesta deja de ofrecerse", a.s === "descartada" && b.s === "descartada", [a.s, b.s]);
ver("Base: lo que la IA ya había enviado sigue contando como enviado", c.s === "enviada", c.s);
ver("Base: el mismo aviso dos veces no suma", (await op("senal_anulados", "anular", { mensajes: [an("a")] })).anulados === 0);
ver("Base: una cuenta ajena no borra nada", (await op("senal_anulados", "anular", { mensajes: [an("f", { canal: "facebook", cuenta_id: "OTRA" })] })).anulados === 0 && (await uno("f")).texto === "Secreto");
ver("Base: un aviso de Instagram no toca un mensaje de Facebook", (await op("senal_anulados", "anular", { mensajes: [an("f")] }), (await uno("f")).texto === "Secreto"));
await op("senal_anulados", "anular", { mensajes: [an("tarde")] }); const t = await op("senal_redes", "recibir", { mensajes: [msg("tarde"), msg("d")] });
ver("Base: si el mensaje llega después de su anulación, no se guarda", t.nuevos === 1 && !(await uno("tarde")) && !!(await uno("d")), t);
await db.exec(`insert into senal.mensajes (id, numero_id, contacto, autor, texto, fecha) values ('tarde', '111', 'SV.1', 'cliente', 'Hola', now())`); ver("Base: WhatsApp no pasa por esa revisión", !!(await uno("tarde")));
await db.exec(`update senal.anulados set hora = now() - interval '181 days' where id = 'c'`);
const l = await op("senal_anulados", "listar"); ver("Base: entrega solo el canal, la persona y el identificador", l.length === 4 && js(Object.keys(l[0]).sort()) === '["canal","contacto","id"]' && !js(l).includes("Secreto"), l);
await op("senal_anulados", "anular", {}); ver("Base: a los 180 días también se olvida el identificador", Number(((await db.query("select count(*) n from senal.anulados")).rows[0] as any).n) === 4);
const p = (await db.query(`select has_function_privilege('anon', 'public.senal_anulados(text, jsonb)', 'execute') a, has_function_privilege('authenticated', 'public.senal_anulados(text, jsonb)', 'execute') b, has_function_privilege('service_role', 'public.senal_anulados(text, jsonb)', 'execute') c, has_table_privilege('anon', 'senal.anulados', 'select') d`)).rows[0] as any;
ver("Base: solo la llave de servicio la puede usar", !p.a && !p.b && p.c && !p.d, p);

// Lo que recibe la app
ver("App: recibe la lista, sin campos de más ni datos raros", js(conversaciones({}, [], [{ canal: "instagram", contacto: "I9", id: "a", texto: "x" }, { canal: "whatsapp", contacto: "1", id: "b" }, { canal: "facebook", id: "c" }, null]).anulados) === js([{ canal: "instagram", contacto: "I9", id: "a" }]) && js(conversaciones({}, [], null).anulados) === "[]");
console.log(`\n${bien} bien, ${mal} mal`); Deno.exit(mal ? 1 : 0);
