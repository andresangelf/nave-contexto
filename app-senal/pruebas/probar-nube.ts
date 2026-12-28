// Corre la lógica de la nube contra el Meta simulado: deno run -A pruebas/probar-nube.ts
import { avanzar, ErrorMeta, type Entorno, type Paquete, type Progreso } from "../nube/funcion/meta.ts";
const M = "http://127.0.0.1:8099";
const mp4 = Deno.readFileSync(Deno.args[0]), jpg = Deno.readFileSync(Deno.args[1]);
let bien = 0, mal = 0;
const ver = (n: string, c: boolean, d: unknown = "") => { c ? bien++ : mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : JSON.stringify(d)); };
const srv = Deno.serve({ port: 8098, onListen() {} }, (r) => { const v = r.url.endsWith("mp4"); return new Response(v ? mp4 : jpg, { headers: { "content-length": String(v ? mp4.length : jpg.length) } }); });
let guardado: Progreso = {};
const e: Entorno = { graph: M, graphVideo: M, subida: M, version: "v27.0", ahora: Date.now, direccion: (o) => Promise.resolve(`http://127.0.0.1:8098/${o}`),
  abrir: async (o) => { const r = await fetch(`http://127.0.0.1:8098/${o}`); return await r.arrayBuffer(); },
  anotar: (p) => { guardado = structuredClone(p); return Promise.resolve(); } };
const c = { pagina_id: "PAG1", instagram_id: "IG1", token: "t" };
const I = { clase: "imagen" as const, ruta: "a.jpg", peso: 1, alt: "Una taza", etiquetas: [] }, V = { clase: "video" as const, ruta: "b.mp4", peso: 1, alt: "", etiquetas: [], portadaMs: 500 };
const q = (red: Paquete["red"], clase: Paquete["clase"], archivos: Paquete["archivos"], x: Partial<Paquete> = {}): Paquete => ({ red, clase, texto: "Hola", enlace: "", titulo: "", primerComentario: "", parametros: {}, archivos, ...x });
async function correr(p: Paquete, prog: Progreso = {}) { for (let i = 0; i < 12; i++) { const r = await avanzar(p, c, prog, true, e); if (r.listo) return r; } throw new Error("no terminó"); }
const registro = async () => await (await fetch(`${M}/_registro`)).json() as any[];
const limpiar = () => fetch(`${M}/_limpiar`).then((r) => r.text());
const fallar = (x: unknown) => fetch(`${M}/_fallar`, { method: "POST", body: JSON.stringify(x) }).then((r) => r.text());
const publicaciones = (r: any[]) => r.filter((x) => x.ruta === "IG1/media_publish").length;

for (const [n, p] of [
  ["Instagram foto", q("instagram", "imagen", [I], { primerComentario: "#nave" })], ["Instagram carrusel mixto", q("instagram", "carrusel", [I, V, I])],
  ["Instagram reel", q("instagram", "reel", [V], { parametros: { share_to_feed: "true" } })], ["Instagram historias", q("instagram", "historia", [I, V], { texto: "" })],
  ["Facebook texto", q("facebook", "texto", [], { enlace: "https://nave.company" })], ["Facebook foto", q("facebook", "imagen", [I])], ["Facebook varias fotos", q("facebook", "carrusel", [I, I, I])],
  ["Facebook video", q("facebook", "video", [V])], ["Facebook reel", q("facebook", "reel", [V])], ["Facebook historias", q("facebook", "historia", [I, V], { texto: "" })],
] as [string, Paquete][]) { try { const r = await correr(p); ver(n, !!r.ids?.length && !r.nota, r); } catch (x) { ver(n, false, (x as Error).message); } }

await limpiar();
{ const g: Progreso = {}; let r = { listo: false }; for (let i = 0; i < 4; i++) r = await avanzar(q("instagram", "imagen", [I]), c, g, false, e);
  ver("Antes de la hora prepara, pero no publica", !r.listo && publicaciones(await registro()) === 0 && g.contenedores?.length === 1); }
await limpiar(); await fallar({ ruta: "media_publish", code: 2, mensaje: "se cortó", despues: true, status: 500 });
{ const g: Progreso = {}; const p = q("instagram", "imagen", [I]); let falló = false; try { await correr(p, g); } catch { falló = true; }
  const r = await correr(p, structuredClone(guardado)); ver("Un corte al publicar en Instagram no duplica", falló && !!r.ids?.length && publicaciones(await registro()) === 1, { falló, r }); }
await limpiar();
{ const p = q("facebook", "imagen", [I]); let m = ""; try { await correr(p, { publicando: true }); } catch (x) { m = (x as Error).message; }
  ver("Un corte al publicar en Facebook se detiene y avisa", m.startsWith("Se cortó") && !(await registro()).some((x) => x.ruta === "PAG1/feed"), m); }
{ let x: any; try { await avanzar(q("facebook", "texto", []), { ...c, token: "vencido" }, {}, true, e); } catch (y) { x = y; } ver("Permiso vencido: mensaje claro y sin reintento", x instanceof ErrorMeta && !x.reintentable && x.message.includes("caducó")); }
{ await fallar({ ruta: "feed", code: 4, mensaje: "limit" }); let x: any; try { await correr(q("facebook", "texto", [])); } catch (y) { x = y; } ver("Límite de ritmo: se reintenta", x?.reintentable === true); }
await limpiar(); await fallar({ ruta: "feed", code: 2, mensaje: "corte", despues: true, status: 500 });
{ const g: Progreso = {}; let x: any; try { await correr(q("facebook", "texto", []), g); } catch (y) { x = y; } ver("Error del servidor al publicar en Facebook: no se repite solo", x?.reintentable === false && g.publicando === true, x?.message); }
console.log(`\n${bien} bien, ${mal} mal`); await srv.shutdown(); Deno.exit(mal ? 1 : 0);
