// Qué mensajes de Facebook e Instagram escribió la IA, en una base de prueba dentro de la memoria: deno run -A pruebas/probar-mensajes-ia.ts
import { PGlite } from "npm:@electric-sql/pglite@0.3.7";
let bien = 0, mal = 0;
const ver = (n: string, c: boolean, d: unknown = "") => { c ? bien++ : mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : JSON.stringify(d)); };
const db = new PGlite(), u = (n: number) => `00000000-0000-0000-0000-00000000000${n}`;
await db.exec(`create role anon; create role authenticated; create role service_role; create schema senal;
 create table senal.mensajes (id text primary key, canal text not null default 'whatsapp', contacto text, autor text, fecha timestamptz default now(), envio uuid unique);
 create table senal.sugerencias (mensaje_id text, envio uuid); create table senal.agente_envios (envio text);
 insert into senal.sugerencias values ('x', '${u(1)}'), ('y', '${u(4)}'), ('z', '${u(5)}'), ('w', '${u(6)}'); insert into senal.agente_envios values ('${u(2)}');
 insert into senal.mensajes (id, canal, contacto, autor, fecha, envio) values
  ('m_cliente','facebook','P1','cliente','2026-12-30 10:00Z',null), ('m_ia','facebook','P1','app','2026-12-30 10:01Z','${u(1)}'), ('m_ia2','facebook','P1','app','2026-12-30 10:02Z','${u(2)}'),
  ('m_persona','facebook','P1','otro','2026-12-30 10:03Z',null), ('m_equipo','facebook','P1','app','2026-12-30 10:04Z','${u(3)}'),
  ('m_ig','instagram','P1','app','2026-12-30 10:05Z','${u(4)}'), ('local:${u(5)}','facebook','P2','app','2026-12-30 10:06Z','${u(5)}'), ('wamid.1','whatsapp','SV.1','app','2026-12-30 10:07Z','${u(6)}');`);
await db.exec(await Deno.readTextFile(new URL("../nube/08_mensajes_ia.sql", import.meta.url)));
const r = (await db.query(`select public.senal_mensajes_ia('listar', '{}') r`)).rows[0] as any, de = (k: string) => r.r.find((x: any) => x.canal === k)?.mensajes;
ver("Entrega lo que escribió la IA, en orden, y no lo del equipo ni lo del cliente", JSON.stringify(de("facebook")) === '["m_ia","m_ia2"]', r);
ver("Separa Instagram aunque la persona tenga el mismo número", JSON.stringify(de("instagram")) === '["m_ig"]', r);
ver("No incluye WhatsApp ni lo que todavía no tiene identificador de Meta", r.r.length === 2, r);
const p = (await db.query(`select has_function_privilege('anon', 'public.senal_mensajes_ia(text, jsonb)', 'execute') a, has_function_privilege('authenticated', 'public.senal_mensajes_ia(text, jsonb)', 'execute') b, has_function_privilege('service_role', 'public.senal_mensajes_ia(text, jsonb)', 'execute') c`)).rows[0] as any;
ver("Solo la llave de servicio la puede usar", !p.a && !p.b && p.c, p);
await db.exec("truncate senal.mensajes"); ver("Sin mensajes entrega una lista vacía", JSON.stringify(((await db.query("select public.senal_mensajes_ia() r")).rows[0] as any).r) === "[]");
console.log(`\n${bien} bien, ${mal} mal`); Deno.exit(mal ? 1 : 0);
