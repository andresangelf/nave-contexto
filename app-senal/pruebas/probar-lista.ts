// Revisa la lista de la nube en una base de prueba dentro de la memoria: deno run -A pruebas/probar-lista.ts
import { PGlite } from "npm:@electric-sql/pglite@0.3.7";
let bien = 0, mal = 0;
const ver = (n: string, c: boolean, d: unknown = "") => { c ? bien++ : mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : JSON.stringify(d)); };
const leer = (f: string) => Deno.readTextFile(new URL(`../nube/${f}`, import.meta.url));
const db = new PGlite();
await db.exec("create role anon; create role authenticated; create role service_role; create schema senal;");
await db.exec((await leer("01_base.sql")).match(/create table if not exists senal\.trabajos[\s\S]*?\n\);/)![0]);
const sql = await leer("07_listar.sql"); await db.exec(sql); await db.exec(sql); ver("Se puede aplicar dos veces", true);
const poner = (n: string, estado: string, sale: string, creado = "1 hour", ensayo = false) => db.query(
  `insert into senal.trabajos (id, marca, publicar_el, paquete, estado, ensayo, creado, nota) values (gen_random_uuid(), 'cafe', now() + $1::interval, '{"red":"instagram"}', $2, $3, now() - $4::interval, $5)`, [sale, estado, ensayo, creado, n]);
await poner("mañana", "programado", "1 day"); await poner("saliendo", "en_proceso", "1 minute"); await poner("salió ayer", "publicado", "-1 day"); await poner("falló ayer", "fallido", "-2 days");
await poner("atrasada", "programado", "-20 days"); await poner("salió hace mucho", "publicado", "-8 days"); await poner("retirada", "cancelado", "1 day"); await poner("ensayo", "programado", "1 day", "1 hour", true); await poner("recién creada", "programado", "1 day", "30 seconds");
const antes = JSON.stringify((await db.query("select * from senal.trabajos order by id")).rows);
const lista = async () => (await db.query<{ r: any }>("select public.senal_listar() r")).rows[0].r;
const l = await lista(), n = l.trabajos.map((x: any) => x.nota);
ver("Trae lo que espera y lo reciente, en orden", JSON.stringify(n) === JSON.stringify(["atrasada", "falló ayer", "salió ayer", "saliendo", "mañana"]), n);
ver("Cada uno lleva lo que se va a publicar", l.trabajos.every((x: any) => x.paquete.red === "instagram" && x.id && x.marca === "cafe" && Array.isArray(x.ids_remotos)), l);
ver("Leer no cambia nada", antes === JSON.stringify((await db.query("select * from senal.trabajos order by id")).rows));
for (const rol of ["anon", "authenticated"]) { const p = (await db.query<{ p: boolean }>("select has_function_privilege($1, 'public.senal_listar()', 'execute') p", [rol])).rows[0].p; ver(`Las llaves públicas no la pueden usar (${rol})`, !p); }
await db.exec("delete from senal.trabajos"); ver("Sin nada responde una lista vacía", (await lista()).trabajos.length === 0);
console.log(`\n${bien} bien, ${mal} mal`); Deno.exit(mal ? 1 : 0);
